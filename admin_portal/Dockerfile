# Build from the repository root:
# docker build -f admin_portal/Dockerfile -t atmadeepa-admin .
FROM node:22-bookworm-slim
WORKDIR /app/admin_portal
COPY admin_portal/package.json admin_portal/package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY admin_portal/server.js ./server.js
COPY admin_portal/lib ./lib
COPY admin_portal/public ./public
COPY backend/content_schema.js /app/backend/content_schema.js
ENV NODE_ENV=production HOST=0.0.0.0 PORT=3000
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s \
  CMD node -e "fetch('http://127.0.0.1:'+process.env.PORT+'/api/config').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "server.js"]
