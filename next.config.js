/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  // Don't leak the framework in response headers.
  poweredByHeader: false,
  images: {
    // Images are served straight from Supabase's CDN (already fast + cached).
    // Skip Vercel's Image Optimization so we don't burn Function Invocations
    // and Fast Origin Transfer re-optimizing files that are already optimized.
    unoptimized: true,
    remotePatterns: [
      {
        protocol: 'https',
        hostname: '**.supabase.co',
      },
    ],
  },
  async headers() {
    return [
      {
        source: '/:path*',
        headers: [
          { key: 'X-Content-Type-Options', value: 'nosniff' },
          { key: 'X-Frame-Options', value: 'SAMEORIGIN' },
          { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
          { key: 'Permissions-Policy', value: 'camera=(), microphone=(), geolocation=()' },
          {
            key: 'Strict-Transport-Security',
            value: 'max-age=63072000; includeSubDomains; preload',
          },
        ],
      },
    ]
  },
}
module.exports = nextConfig
