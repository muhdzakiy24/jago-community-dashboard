# ============================================
# Stage 1: Build
# ============================================
FROM oven/bun:1 AS builder

WORKDIR /app

# Accept build-time base path (default "/" for Docker)
ARG VITE_BASE_PATH=/

# Copy dependency files first for better layer caching
COPY package.json bun.lock ./

# Install dependencies
RUN bun install --frozen-lockfile

# Copy source code
COPY . .

# Build the application
ENV VITE_BASE_PATH=${VITE_BASE_PATH}
RUN bun run build

# ============================================
# Stage 2: Serve with Nginx (hardened)
# ============================================
FROM nginx:1-alpine AS production

# Add labels for container registry
LABEL org.opencontainers.image.source="https://github.com/muhdzakiy24/jago-community-dashboard"
LABEL org.opencontainers.image.description="Jago Community Dashboard - Financial Transaction Analytics"
LABEL org.opencontainers.image.licenses="Apache-2.0"

# Remove default nginx content, configs, and unnecessary files
RUN rm -rf /usr/share/nginx/html/* \
           /etc/nginx/conf.d/default.conf \
           /docker-entrypoint.d/10-listen-on-ipv6-by-default.sh \
    && rm -rf /var/cache/apk/* /tmp/*

# Copy custom nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy built assets with restrictive ownership and permissions
COPY --from=builder --chown=nginx:nginx /app/dist /usr/share/nginx/html

# Set read-only permissions on static files, read+execute on directories
RUN find /usr/share/nginx/html -type f -exec chmod 444 {} \; \
    && find /usr/share/nginx/html -type d -exec chmod 555 {} \;

# Ensure nginx can write to required runtime directories
RUN chown -R nginx:nginx /var/cache/nginx /var/log/nginx \
    && chmod -R 755 /var/cache/nginx /var/log/nginx

# Expose port 80
EXPOSE 80

# Health check using busybox wget (included in Alpine, no extra install)
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO /dev/null http://localhost/health || exit 1

# Run nginx in foreground
CMD ["nginx", "-g", "daemon off;"]
