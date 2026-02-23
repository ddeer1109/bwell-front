# ================================
# Build Stage
# ================================
FROM node:20-alpine AS builder

WORKDIR /app

# Copy package files first for dependency caching
COPY package.json package-lock.json ./

# Install dependencies (cached layer if package files unchanged)
RUN npm ci --no-audit --progress=false

# Copy source code
COPY . .

# Build the application
RUN npm run build

# ================================
# Runtime Stage
# ================================
FROM nginx:alpine AS runtime

# Remove default nginx config
RUN rm -rf /etc/nginx/conf.d

# Copy custom nginx config
COPY conf /etc/nginx

# Copy built static files
COPY --from=builder /app/build /usr/share/nginx/html/

# Copy environment injection scripts
WORKDIR /usr/share/nginx/html
COPY ./env.sh .
COPY .env .

# Install bash for env.sh script
RUN apk add --no-cache bash && \
    chmod +x env.sh

# Expose port
EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:80/ || exit 1

# Start nginx with environment injection
CMD ["/bin/bash", "-c", "/usr/share/nginx/html/env.sh && nginx -g 'daemon off;'"]
