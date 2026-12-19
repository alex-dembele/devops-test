# Nginx front. Serves /static and proxies the rest to PHP-FPM.
#   docker build -f docker/nginx/Dockerfile .

FROM nginx:1.28-alpine

# Cloud Run sets PORT. PHP-FPM runs as a sidecar on localhost.
ENV PORT=8080 \
    PHP_FPM_HOST=127.0.0.1:9000

# The official image runs envsubst on /etc/nginx/templates at startup.
COPY docker/nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY app/public/static /var/www/html/public/static

EXPOSE 8080
