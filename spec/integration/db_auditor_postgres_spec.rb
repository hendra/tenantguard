# frozen_string_literal: true

require "spec_helper"
require "active_record"
require "pg"

RSpec.describe "Database auditor (PostgreSQL)" do
  before(:all) do
    @host = ENV.fetch("TENANTGUARD_PGHOST", "127.0.0.1")
    @port = Integer(ENV.fetch("TENANTGUARD_PGPORT", "32768"))
    @user = ENV.fetch("TENANTGUARD_PGUSER", "postgres")
    @password = ENV.fetch("TENANTGUARD_PGPASSWORD", "postgres")
    @database = ENV.fetch("TENANTGUARD_PGDATABASE", "tenantguard_test")
    @pg_available = false
    @pg_skip_reason = nil

    begin
      @admin = PG.connect(host: @host, port: @port, user: @user, password: @password, dbname: @database)
      @pg_available = true
    rescue PG::Error, Errno::ECONNREFUSED, Errno::EHOSTUNREACH => e
      if ENV["TENANTGUARD_REQUIRE_PG"] == "1"
        raise "PostgreSQL required but unavailable: #{e.message}"
      end
      @pg_skip_reason = "PostgreSQL not available (#{e.class}). Set TENANTGUARD_PGPORT or TENANTGUARD_REQUIRE_PG=1."
    end

    next unless @pg_available

    @admin.exec("DROP TABLE IF EXISTS audit_projects CASCADE;")
    @admin.exec("DROP TABLE IF EXISTS audit_organizations CASCADE;")
    @admin.exec("CREATE TABLE audit_organizations (id serial primary key, name text not null);")
    @admin.exec(<<~SQL)
      CREATE TABLE audit_projects (
        id serial primary key,
        organization_id integer,
        name text
      );
    SQL
    @admin.exec("INSERT INTO audit_organizations (name) VALUES ('A'), ('B');")
    @admin.exec("INSERT INTO audit_projects (organization_id, name) VALUES (1, 'A1'), (2, 'B1');")

    # non-superuser for RLS tests
    @admin.exec("DO $$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='tg_app') THEN CREATE ROLE tg_app LOGIN PASSWORD 'tg_app'; END IF; END $$;")
    @admin.exec("GRANT CONNECT ON DATABASE #{@database} TO tg_app;")
    @admin.exec("GRANT USAGE ON SCHEMA public TO tg_app;")
    @admin.exec("GRANT SELECT, INSERT, UPDATE, DELETE ON audit_projects TO tg_app;")
    @admin.exec("GRANT SELECT ON audit_organizations TO tg_app;")

    ActiveRecord::Base.establish_connection(
      adapter: "postgresql",
      host: @host,
      port: @port,
      username: @user,
      password: @password,
      database: @database
    )

    Object.const_set(:AuditOrganization, Class.new(ActiveRecord::Base)) unless defined?(AuditOrganization)
    AuditOrganization.table_name = "audit_organizations"
    Object.const_set(:AuditProject, Class.new(ActiveRecord::Base)) unless defined?(AuditProject)
    AuditProject.table_name = "audit_projects"
  end

  before(:each) do
    skip(@pg_skip_reason) unless @pg_available
  end

  after(:all) do
    if defined?(ActiveRecord::Base) && ActiveRecord::Base.connected?
      ActiveRecord::Base.connection_pool.disconnect!
    end
    if @admin
      @admin.exec("DROP TABLE IF EXISTS audit_projects CASCADE;")
      @admin.exec("DROP TABLE IF EXISTS audit_organizations CASCADE;")
      @admin.exec("REVOKE ALL PRIVILEGES ON DATABASE #{@database} FROM tg_app;") rescue nil
      @admin.exec("DROP ROLE IF EXISTS tg_app;") rescue nil
      @admin.close
    end
  end

  before do
    TenantGuard.reset_configuration!
    TenantGuard.configure do |c|
      c.tenant_model = "AuditOrganization"
      c.tenant_column = :organization_id
      c.protected_models = ["AuditProject"]
    end
  end

  it "reports missing not-null, index, FK and RLS issues" do
    result = TenantGuard::Database::Auditor.new(TenantGuard.configuration).audit
    ids = result.findings.map(&:rule_id)
    expect(ids).to include("TGDB002") # nullable
    expect(ids).to include("TGDB003") # missing index
    expect(ids).to include("TGDB004") # missing FK
    expect(ids).to include("TGDB010") # RLS not enabled
  end

  it "reports RLS enabled but no policies and not forced" do
    @admin.exec("ALTER TABLE audit_projects ENABLE ROW LEVEL SECURITY;")
    result = TenantGuard::Database::Auditor.new(TenantGuard.configuration).audit
    ids = result.findings.map(&:rule_id)
    expect(ids).to include("TGDB011")
    expect(ids).to include("TGDB012")
  ensure
    @admin.exec("ALTER TABLE audit_projects DISABLE ROW LEVEL SECURITY;")
  end

  it "verifies cross-tenant DB exposure without RLS and isolation with RLS for non-superuser" do
    # Without RLS: non-superuser can see all rows (cross-tenant exposure).
    app = PG.connect(host: @host, port: @port, user: "tg_app", password: "tg_app", dbname: @database)
    res = app.exec("SELECT count(*)::int AS c FROM audit_projects;")
    expect(res[0]["c"].to_i).to eq(2) # sees both tenants

    # Enable RLS with tenant policy based on GUC.
    @admin.exec("ALTER TABLE audit_projects ENABLE ROW LEVEL SECURITY;")
    @admin.exec("DROP POLICY IF EXISTS tenant_isolation ON audit_projects;")
    @admin.exec(<<~SQL)
      CREATE POLICY tenant_isolation ON audit_projects
      USING (organization_id = NULLIF(current_setting('app.current_tenant', true), '')::int)
      WITH CHECK (organization_id = NULLIF(current_setting('app.current_tenant', true), '')::int);
    SQL

    # As tg_app (non-superuser), RLS is enforced.
    app.exec("SET app.current_tenant = '1';")
    res1 = app.exec("SELECT organization_id::int AS org_id FROM audit_projects;")
    expect(res1.map { |r| r["org_id"].to_i }).to eq([1])

    app.exec("SET app.current_tenant = '2';")
    res2 = app.exec("SELECT organization_id::int AS org_id FROM audit_projects;")
    expect(res2.map { |r| r["org_id"].to_i }).to eq([2])

    # Auditor should see RLS enabled and policy exists (from superuser/admin connection).
    result = TenantGuard::Database::Auditor.new(TenantGuard.configuration).audit
    ids = result.findings.map(&:rule_id)
    expect(ids).not_to include("TGDB010")
    expect(ids).not_to include("TGDB011")
  ensure
    app&.close
    @admin.exec("DROP POLICY IF EXISTS tenant_isolation ON audit_projects;")
    @admin.exec("ALTER TABLE audit_projects DISABLE ROW LEVEL SECURITY;")
  end

  it "marks DB findings as verified classification" do
    result = TenantGuard::Database::Auditor.new(TenantGuard.configuration).audit
    expect(result.findings).not_to be_empty
    expect(result.findings.all? { |f| f.classification == "verified" }).to be(true)
  end
end
