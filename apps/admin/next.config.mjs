/** @type {import('next').NextConfig} */
const nextConfig = {
  transpilePackages: [
    '@ayahatlas/design-system',
    '@ayahatlas/domain',
    '@ayahatlas/shared-types',
  ],
};

export default nextConfig;
