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
# Stage 2: Serve with Nginx
# ============================================
FROM nginx:1-alpine AS production

# Add labels for container registry
LABEL org.opencontainers.image.source="https://github.com/muhdzakiy24/jago-community-dashboard"
LABEL org.opencontainers.image.description="Jago Community Dashboard - Financial Transaction Analytics"
LABEL org.opencontainers.image.licenses="Apache-2.0"

# Remove default nginx config
RUN rm /etc/nginx/conf.d/default.conf

# Copy custom nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy built assets from builder stage
COPY --from=builder /app/dist /usr/share/nginx/html

# Expose port 80
EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://localhost/ || exit 1

# Run nginx in foreground
CMD ["nginx", "-g", "daemon off;"]
