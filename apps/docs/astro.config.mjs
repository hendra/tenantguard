import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

export default defineConfig({
  site: 'https://hendra.github.io/tenantguard',
  integrations: [
    starlight({
      title: 'TenantGuard',
      description: 'Multitenancy isolation verification and security auditing for Ruby on Rails.',
      social: [
        { icon: 'github', label: 'GitHub', href: 'https://github.com/hendra/tenantguard' }
      ],
      sidebar: [
        { label: 'Overview', slug: '' },
        { label: 'Getting Started', slug: 'getting-started' },
        { label: 'Configuration', slug: 'configuration' },
        { label: 'Static Analysis', slug: 'static-analysis' },
        { label: 'Runtime Verification', slug: 'runtime-verification' },
        { label: 'Database Audit', slug: 'database-audit' },
        { label: 'CI Integration', slug: 'ci-integration' },
        { label: 'Threat Model', slug: 'threat-model' },
        { label: 'Security', slug: 'security' }
      ],
    }),
  ],
});
