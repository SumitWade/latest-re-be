
FROM node:20-alpine

WORKDIR /app

# Copy package files
COPY --chown=node:node package*.json ./

# Give node user ownership of application directory
RUN chown -R node:node /app

# Switch to non-root user
USER node

# Install production dependencies
RUN npm ci --omit=dev

# Copy only required application files
COPY --chown=node:node index.js app.js ./
COPY --chown=node:node src ./src

EXPOSE 3044

CMD ["npm", "start"]
