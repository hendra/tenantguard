---
title: Getting Started
description: Install and run TenantGuard.
---

## Install

Add the gem:

```ruby
gem "tenantguard", group: [:development, :test]
```

Then run:

```bash
bundle install
bundle exec tenantguard init
bundle exec tenantguard doctor
bundle exec tenantguard audit --path app
```

## Safe default

Runtime instrumentation is disabled by default. Enable only when you intentionally want it:

```ruby
TenantGuard.configure do |config|
  config.runtime_mode = :report # or :strict
end
```
