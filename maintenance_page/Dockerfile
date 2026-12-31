# Each base image is pinned by digest, which Dependabot keeps current (docs/technical/security/dependabot.md#pins).
FROM nginx/nginx-unprivileged:1.31.10-alpine3.24@sha256:0b6e0a5899ea3f5f9cb08ffa346501ffce05bc2e7b88f45e1289386667eaaf97

COPY nginx.conf /etc/nginx/nginx.conf
COPY ./html/ /usr/share/nginx/html
