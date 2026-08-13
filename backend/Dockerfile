FROM node:16-alpine
#uses a lightweight Node 16 image
WORKDIR /app
#creates/uses /app inside the container
COPY package*.json ./ 
#copies the package.json and package-lock.json files
RUN npm ci --omit=dev
#installs the exact production dependencies
COPY . .
#copies the backend source code into the image
EXPOSE 8080
#documents that the backend listens on port 8080
CMD ["npm", "start"]
#starts the node express app when the container launches