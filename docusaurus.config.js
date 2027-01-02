const config = {
  title: 'selfhost guide',
  tagline: 'vps -> pangolin + dockhand -> apps',
  favicon: undefined,

  url: 'https://biblolab.github.io',
  baseUrl: '/selfhost-guide/',

  organizationName: 'Biblolab',
  projectName: 'selfhost-guide',
  trailingSlash: false,

  onBrokenLinks: 'throw',

  i18n: {
    defaultLocale: 'en',
    locales: ['en'],
  },

  presets: [
    [
      'classic',
      {
        docs: {
          sidebarPath: require.resolve('./sidebars.js'),
          routeBasePath: '/',
          editUrl: 'https://github.com/Biblolab/selfhost-guide/tree/main/',
        },
        blog: false,
        theme: {
          customCss: require.resolve('./src/css/custom.css'),
        },
      },
    ],
  ],

  themeConfig: {
    colorMode: {
      defaultMode: 'dark',
      disableSwitch: false,
      respectPrefersColorScheme: true,
    },
    navbar: {
      title: 'selfhost guide',
      items: [
        { to: '/', label: 'start here', position: 'left', activeBaseRegex: '^/selfhost-guide/?$' },
        { to: '/vps-guide', label: 'vps guide', position: 'left' },
        { to: '/apps-guide', label: 'apps guide', position: 'left' },
        { to: '/phone-guide', label: 'phone guide (beta)', position: 'left' },
        {
          href: 'https://github.com/Biblolab/selfhost-guide',
          label: 'github',
          position: 'right',
        },
      ],
    },
    footer: {
      style: 'dark',
      links: [
        {
          title: 'guides',
          items: [
            { label: 'vps guide', to: '/vps-guide' },
            { label: 'apps guide', to: '/apps-guide' },
            { label: 'phone guide (beta)', to: '/phone-guide' },
          ],
        },
        {
          title: 'apps',
          items: [
            {
              label: 'Vmdroid',
              href: 'https://github.com/Biblolab/Vmdroid/releases/latest',
            },
            {
              label: 'Pangodroid',
              href: 'https://github.com/Biblolab/Pangodroid/releases/latest',
            },
            {
              label: 'Dockdroid',
              href: 'https://github.com/Biblolab/Dockdroid/releases/latest',
            },
          ],
        },
        {
          title: 'repo',
          items: [
            {
              label: 'selfhost-guide',
              href: 'https://github.com/Biblolab/selfhost-guide',
            },
            {
              label: 'installer script',
              href: 'https://github.com/Biblolab/selfhost-guide/blob/main/install-script/pangolin-dockhand-install-script.sh',
            },
          ],
        },
      ],
      copyright: 'Biblolab',
    },
  },
};

module.exports = config;
