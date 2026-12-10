# Dockerfile  —  KB_Discord_Bot + panel web
# Compila desde el código del repo (TypeScript + panel Vite) y deja una imagen ligera.
# En el VPS: /srv/discord-bot es un clon de este repo y se despliega con
#   git pull && docker compose up -d --build

# 1) Compilación. Imagen completa: better-sqlite3 es nativo y puede necesitar
#    python3/make/g++ si no hay binario precompilado.
FROM node:22-bookworm AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund

COPY web/package.json web/package-lock.json ./web/
RUN npm --prefix web ci --no-audit --no-fund

COPY . .
RUN npx tsc && npm --prefix web run build

# Solo dependencias de producción para la imagen final
RUN npm prune --omit=dev

# 2) Imagen final
FROM node:22-bookworm-slim
ENV NODE_ENV=production
WORKDIR /app
RUN chown node:node /app

COPY --chown=node:node --from=build /app/node_modules ./node_modules
COPY --chown=node:node --from=build /app/dist ./dist
COPY --chown=node:node --from=build /app/web/dist ./web/dist
COPY --chown=node:node package.json ./

USER node
CMD ["node", "dist/index.js"]
