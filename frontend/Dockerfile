FROM node:16-alpine
# use node.js 16 with a lightweight alpine linux image
WORKDIR /app
#create and set up /app as the working directory inside the container
COPY package*.json ./
#copies all the configuratioins and dependencies from package.json and package-lock.json
RUN npm ci
#install the exact dependency versions from package-lock.json
COPY . . 
#copy the rest of the React frontend source code into the container
ENV HOST=0.0.0.0
# make sure the react development server can accept connections
# from outside the docker container
EXPOSE 3000
# port we want React to run on
CMD ["npm", "start"]