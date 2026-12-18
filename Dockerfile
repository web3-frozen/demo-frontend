FROM node:26-alpine AS builder
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci
COPY . .
RUN npm run build

FROM nginx/nginx-unprivileged:1.31.11-alpine

# Patch OS packages in the nginx base image (trivy CRITICAL/HIGH gate).
# BuildKit keys this layer on the command + parent digest, not on the Alpine
# repository index, so an unchanged `apk upgrade` layer can stay CACHED and
# keep vulnerable packages (e.g. CVE-2026-38754 in busybox 1.37.0-r32).
# `--available` matches the sibling defi-lending-frontend Dockerfile and
# forces this layer to re-run against a fresh apk index.
USER root
RUN apk update --no-cache && apk upgrade --no-cache --available
USER nginx

COPY --from=builder /app/dist /usr/share/nginx/html
EXPOSE 80
USER nginx
