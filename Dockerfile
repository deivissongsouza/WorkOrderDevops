FROM php:8.4.8-fpm-alpine3.22

ARG COMPOSER_VERSION=2.8.10
ARG XDEBUG_VERSION=3.4.5
ARG NODE_VERSION=24.7.0
ARG UID=1000
ARG GID=1000

ARG TZ='America/Sao_Paulo'

RUN apk update && apk add --no-cache \
    git \
    nano \
    tzdata \
    bash \
    unzip \
    curl \
    gnupg \
    ca-certificates \
    make \
    autoconf \
    gcc \
    g++ \
    libpng-dev \
    zlib-dev \
    libzip-dev \
    jpeg-dev \
    freetype-dev \
    oniguruma-dev \
    libxml2-dev \
    openssl-dev \
    xz \
    linux-headers \
  && docker-php-ext-configure gd --with-freetype --with-jpeg \
  && docker-php-ext-install pdo pdo_mysql gd zip

RUN curl -sS https://getcomposer.org/installer | php -- --version=${COMPOSER_VERSION} --install-dir=/usr/local/bin --filename=composer

RUN curl -fsSL https://unofficial-builds.nodejs.org/download/release/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64-musl.tar.xz \
    | tar -xJ -C /usr/local --strip-components=1 --no-same-owner \
 && ln -s /usr/local/bin/node /usr/bin/node \
 && ln -s /usr/local/bin/npm /usr/bin/npm \
 && ln -s /usr/local/bin/npx /usr/bin/npx

RUN echo "date.timezone = ${TZ}" > /usr/local/etc/php/conf.d/99-timezone.ini \
  && mkdir -p /var/run/php && chown www-data:www-data /var/run/php

RUN cp /usr/share/zoneinfo/$TZ /etc/localtime && \
  echo $TZ > /etc/timezone

RUN pecl install xdebug-${XDEBUG_VERSION} \
  && docker-php-ext-enable xdebug \
  && echo "xdebug.mode=debug" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
  && echo "xdebug.start_with_request=yes" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
  && echo "xdebug.client_host=host.docker.internal" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
  && echo "xdebug.discover_client_host=1" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
  && echo "xdebug.client_port=9003" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
  && echo "xdebug.idekey=VSCODE" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
  && echo "xdebug.log_level=7" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
  && echo "xdebug.log=/tmp/xdebug.log" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini
  
# Criar grupo e usuário não-root
RUN addgroup -g ${GID} appgroup \
  && adduser -D -u ${UID} -G appgroup appuser \
  && mkdir -p /var/www/html /var/run/php \
  && chown -R appuser:appgroup /var/www/html /var/run/php

# Definir diretório de trabalho
WORKDIR /var/www/html

# Copiar script de entrypoint
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Configurar entrypoint
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Expor porta do PHP-FPM
EXPOSE 9000

# Rodar como usuário não-root
USER appuser
