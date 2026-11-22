# Stage 1: Install production dependencies
FROM node:24-alpine AS dependencies

WORKDIR /app

# Copy the AWS RDS certificate bundle
COPY certs/ ./certs/

COPY package*.json ./

RUN npm ci --omit=dev


# Stage 2: Production runtime
FROM node:24-alpine AS production

WORKDIR /app

# Remove npm and other unnecessary package managers
RUN rm -rf /usr/local/lib/node_modules/npm \
    /usr/local/lib/node_modules/corepack \
    /usr/local/bin/npm \
    /usr/local/bin/npx \
    /usr/local/bin/corepack \
    /opt/yarn-v1.22.22 \
    /usr/local/bin/yarn \
    /usr/local/bin/yarnpkg

# Copy installed production dependencies
COPY --from=dependencies /app/node_modules ./node_modules

# Copy backend application
COPY . .

EXPOSE 8080

USER node

# Start Express directly with Node.js
CMD ["node", "index.js"]