# Stage 1: Build the React application
FROM node:24-alpine AS build

WORKDIR /app

# Install dependencies using the lockfile
COPY package*.json ./
RUN npm ci

# Copy application source
COPY . .

# Generate production files using Vite
RUN npm run build

# Run Nginx as a non-root user for improved container security
FROM nginxinc/nginx-unprivileged:stable-alpine AS production

# Temporarily use root to update Alpine packages
USER root

RUN apk update \
    && apk del nginx-module-geoip nginx-module-image-filter nginx-module-njs nginx-module-xslt \
    && apk upgrade --no-cache \
    && apk add --no-cache 'nginx>=1.30.7-r0'

# Return to the unprivileged Nginx user
USER 101

# Copy compiled frontend into Nginx
COPY --from=build /app/dist /usr/share/nginx/html

# Expose the frontend port
EXPOSE 8080

# Run Nginx in the foreground
CMD ["nginx", "-g", "daemon off;"]