FROM node:24-alpine AS base
RUN corepack enable
RUN corepack prepare pnpm@10.33.0 --activate
WORKDIR /app

################## DEV ################################################
FROM base AS dev
# No COPY, no RUN pnpm install — everything comes via volumes.
# The entrypoint just starts the dev server.
CMD ["sh", "-c", "pnpm --filter backend dev"]

################## BUILD ##############################################
FROM base AS build
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml tsconfig.base.json ./
COPY backend/package.json ./backend/
COPY packages/contracts/package.json ./packages/contracts/
COPY packages/game/package.json ./packages/game/

RUN pnpm install --frozen-lockfile --filter 'backend...'

COPY backend/ ./backend/
COPY packages/ ./packages/

RUN pnpm --filter @exploding-cats/game-core build
RUN pnpm --filter @exploding-cats/contracts build

RUN pnpm --filter backend prisma:generate && pnpm --filter backend build

################## PRODUCTION DEPS #########################################
FROM base AS prod-deps
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml tsconfig.base.json ./
COPY backend/package.json ./backend/
COPY packages/contracts/package.json ./packages/contracts/
COPY packages/game/package.json ./packages/game/

RUN pnpm install --frozen-lockfile --prod --filter 'backend...'

################## PRODUCTION #########################################
FROM node:24-alpine AS prod
WORKDIR /app

COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=build /app/backend/dist ./backend/dist
COPY --from=prod-deps /app/backend/node_modules ./backend/node_modules
COPY --from=build /app/packages/game/dist ./packages/game/dist
COPY --from=prod-deps /app/packages/game/node_modules ./packages/game/node_modules
COPY --from=build /app/packages/contracts/dist ./packages/contracts/dist
COPY --from=prod-deps /app/packages/contracts/node_modules ./packages/contracts/node_modules

WORKDIR /app/backend
CMD ["node", "dist/main.mjs"]
