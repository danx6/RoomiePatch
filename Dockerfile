# PHP-FPM container for RoomiePatch.
# Official PHP image, same PHP version as Laragon (8.3), FPM variant (runs PHP for Nginx).
FROM php:8.3-fpm-bookworm

# pdo_pgsql = PHP's PostgreSQL driver. It needs the PostgreSQL client library (libpq) to build.
# mbstring, fileinfo, session and json (also used by the app) are already included in this image.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libpq-dev \
    && docker-php-ext-install pdo_pgsql \
    && rm -rf /var/lib/apt/lists/*

# Our PHP settings (upload size, time zone) and PHP-FPM setting (pass environment variables to PHP)
COPY docker/php/php.ini /usr/local/etc/php/conf.d/roomiepatch.ini
COPY docker/php/www.conf /usr/local/etc/php-fpm.d/zz-roomiepatch.conf

# The application code. In development docker-compose.yml also mounts the project folder
# over this path, so code changes show up without rebuilding.
WORKDIR /var/www/roomiepatch
COPY . .

# PHP runs as the www-data user: it must be able to save uploaded images
RUN chown -R www-data:www-data uploads
