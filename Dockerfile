FROM node:22.22.0-alpine AS base

# ---------------- deps ----------------
FROM base AS deps
WORKDIR /app

RUN apk add --no-cache libc6-compat
RUN corepack enable \
 && corepack prepare yarn@1.22.22 --activate

COPY package.json yarn.lock ./
RUN echo 'nodeLinker: "node-modules"' > ./.yarnrc.yml
#RUN yarn install --frozen-lockfile

# ---------------- builder ----------------
FROM base AS builder
WORKDIR /app

RUN corepack enable \
 && corepack prepare yarn@1.22.22 --activate

#COPY --from=deps /app/node_modules ./node_modules
COPY . .

ENV NODE_ENV=production
#RUN yarn build

# ---------------- runner ----------------
FROM base AS runner
WORKDIR /app

ENV NODE_ENV=production

# Security hardening
RUN rm -rf /usr/local/lib/node_modules/npm \
           /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm \
           /usr/local/bin/npx

RUN addgroup --system --gid 1001 nodejs \
 && adduser --system --uid 1001 nextjs

COPY --from=builder /app/public ./public
#COPY --from=builder /app/.next/standalone ./
#COPY --from=builder /app/.next/static ./.next/static
COPY entrypoint.sh ./entrypoint.sh

RUN mkdir -p /app/logs .next \
 && chown -R nextjs:nodejs /app

USER nextjs

EXPOSE 3000
ENV PORT=3000
ENV HOSTNAME=0.0.0.0

ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["node", "server.js"]
