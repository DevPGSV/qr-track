FROM composer:2 AS vendor

WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install \
    --no-dev \
    --prefer-dist \
    --no-interaction \
    --no-progress \
    --no-scripts \
    --optimize-autoloader

FROM php:8.3-apache-bookworm

ENV APACHE_RUN_USER=www-data \
    APACHE_RUN_GROUP=www-data

RUN set -eux; \
    savedAptMark="$(apt-mark showmanual)"; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        libfreetype6-dev \
        libjpeg62-turbo-dev \
        libpng-dev; \
    docker-php-ext-configure gd --with-freetype --with-jpeg; \
    docker-php-ext-install -j"$(nproc)" gd; \
    php -m | awk 'BEGIN { ok = 1 } /^(curl|fileinfo|gd|mbstring|PDO|pdo_sqlite|sqlite3)$/ { found[$1] = 1 } END { required[1] = "curl"; required[2] = "fileinfo"; required[3] = "gd"; required[4] = "mbstring"; required[5] = "PDO"; required[6] = "pdo_sqlite"; required[7] = "sqlite3"; for (i = 1; i <= 7; i++) { if (!found[required[i]]) { print "Missing PHP extension: " required[i] > "/dev/stderr"; ok = 0 } } exit ok ? 0 : 1 }'; \
    a2enmod rewrite headers; \
    { \
        echo 'ServerName localhost'; \
        echo '<Directory /var/www/html>'; \
        echo '    AllowOverride All'; \
        echo '    Require all granted'; \
        echo '</Directory>'; \
    } > /etc/apache2/conf-available/qr-track.conf; \
    a2enconf qr-track; \
    mkdir -p /var/lib/qr-track/db /var/lib/qr-track/uploads; \
    chown -R www-data:www-data /var/lib/qr-track; \
    apt-mark auto '.*' > /dev/null; \
    apt-mark manual $savedAptMark libfreetype6 libjpeg62-turbo libpng16-16; \
    apt-get purge -y --auto-remove -o APT::AutoRemove::RecommendsImportant=false; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html
COPY . .
COPY --from=vendor /app/vendor ./vendor
COPY docker-entrypoint.sh /usr/local/bin/qr-track-entrypoint

RUN set -eux; \
    rm -f /var/www/html/docker-entrypoint.sh; \
    chmod +x /usr/local/bin/qr-track-entrypoint; \
    find /var/www/html -type d -exec chmod 755 {} +; \
    find /var/www/html -type f -exec chmod 644 {} +; \
    chown -R www-data:www-data /var/lib/qr-track

VOLUME ["/var/lib/qr-track/db", "/var/lib/qr-track/uploads"]
EXPOSE 80

ENTRYPOINT ["qr-track-entrypoint"]
CMD ["apache2-foreground"]
