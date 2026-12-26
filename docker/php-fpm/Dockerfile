# PHP-FPM app image. Build from repo root:
#   docker build -f docker/php-fpm/Dockerfile .

FROM composer:2 AS vendor
WORKDIR /app
COPY app/composer.json app/composer.lock ./
RUN composer install --no-dev --no-interaction --prefer-dist --no-autoloader \
      --ignore-platform-req=ext-pdo_mysql
COPY app/ ./
RUN composer dump-autoload --no-dev --optimize

FROM php:8.6-fpm-alpine
RUN docker-php-ext-install pdo_mysql opcache \
 && mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"
COPY docker/php-fpm/zz-app.conf /usr/local/etc/php-fpm.d/zz-app.conf
COPY docker/php-fpm/opcache.ini /usr/local/etc/php/conf.d/opcache.ini

WORKDIR /var/www/html
COPY --from=vendor --chown=www-data:www-data /app/public ./public
COPY --from=vendor --chown=www-data:www-data /app/src ./src
COPY --from=vendor --chown=www-data:www-data /app/vendor ./vendor

EXPOSE 9000
