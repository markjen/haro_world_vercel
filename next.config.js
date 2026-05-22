/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  // Emit a self-contained Node.js server at .next/standalone/ so the
  // Dockerfile can ship `node server.js` without bundling the full
  // dependency tree. The same source tree then runs as both a Vercel
  // function bundle (no standalone needed) and a long-lived Node
  // process inside fbinfra / K8s / CoreWeave.
  output: "standalone",
};

export default nextConfig;
