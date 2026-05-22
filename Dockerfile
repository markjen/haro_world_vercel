# syntax=docker/dockerfile:1.7
# Next.js standalone-output Dockerfile for the fbinfra / K8s / CoreWeave
# deploy path. The same source tree also deploys via `vercel deploy` from
# the same git working copy; that path doesn't use this Dockerfile.

FROM node:20-alpine AS build
WORKDIR /workspace/app
RUN corepack enable
COPY --from=haro / /workspace/haro
COPY package.json ./
COPY tsconfig.json next.config.js ./
COPY app ./app
COPY configs ./configs

RUN cd /workspace/haro/sdks/typescript && pnpm install --frozen-lockfile && pnpm build
RUN pnpm install
RUN pnpm exec next build

FROM node:20-alpine
WORKDIR /workspace/app
ENV NODE_ENV=production
ENV PORT=3000
ENV HOSTNAME=0.0.0.0
COPY --from=build /workspace/app/.next/standalone ./
COPY --from=build /workspace/app/.next/static ./.next/static
EXPOSE 3000
CMD ["node", "server.js"]
