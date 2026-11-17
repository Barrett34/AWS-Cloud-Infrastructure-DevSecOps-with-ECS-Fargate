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


# Stage 2: Serve the application with Nginx
FROM nginx:stable-alpine AS production

# Upgrade Alpine packages to include available security fixes
RUN apk upgrade --no-cache

# Copy compiled frontend into Nginx
COPY --from=build /app/dist /usr/share/nginx/html

# Expose the frontend port
EXPOSE 80

# Run Nginx in the foreground
CMD ["nginx", "-g", "daemon off;"]