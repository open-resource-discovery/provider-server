FROM node:26.15.1-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33 AS builder

ARG GIT_COMMIT_HASH=unknown
ENV ORD_PROVIDER_SERVER_VERSION_HASH=${GIT_COMMIT_HASH}

# Create a non-root user
RUN addgroup -g 1001 -S nodejs && adduser -S nodejs -u 1001

WORKDIR /app

COPY package*.json tsconfig*.json ./

RUN npm ci

COPY ./src ./src
COPY ./public ./public
COPY ./scripts ./scripts
COPY ./ui ./ui
COPY ./vite.config.ts ./

RUN npm run build:all \
    && npm prune --production \
    && chown -R nodejs:nodejs /app

FROM node:26.15.1-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33

# Create non-root user
RUN addgroup -g 1001 -S nodejs && adduser -S nodejs -u 1001

WORKDIR /app

# Copy only necessary files from builder
COPY --from=builder --chown=nodejs:nodejs /app/dist ./dist
COPY --from=builder --chown=nodejs:nodejs /app/node_modules ./node_modules
COPY --from=builder --chown=nodejs:nodejs /app/package.json ./
COPY --from=builder --chown=nodejs:nodejs /app/public ./public
COPY --from=builder --chown=nodejs:nodejs /app/scripts ./scripts

# Set environment
ARG NODE_ENV=production
ENV NODE_ENV=${NODE_ENV}

# Create data directory with proper permissions
RUN mkdir -p /app/data && chown -R nodejs:nodejs /app/data

# Create documents directory with proper permissions
RUN mkdir -p /app/data/documents && chown -R nodejs:nodejs /app/data/documents

# Switch to non-root user
USER nodejs

# Make the application executable
RUN chmod +x ./dist/cli.js

EXPOSE 8080

ENTRYPOINT ["/app/scripts/bootstrap"]
