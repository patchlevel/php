ARG VERSION
FROM php:$VERSION

ARG EXTENSIONS

RUN apt-get update && apt-get install -y \
    git \
    zip \
    unzip \
    curl \
    tini \
 && rm -rf /var/lib/apt/lists/*

COPY --from=composer /usr/bin/composer /usr/bin/composer

ADD https://github.com/mlocati/docker-php-extension-installer/releases/latest/download/install-php-extensions /usr/local/bin/

RUN chmod +x /usr/local/bin/install-php-extensions && \
    install-php-extensions $EXTENSIONS

# PHP 8.6 images ship without pecl, third-party extensions are installed with PIE there
ARG PIE_EXTENSIONS=""
ARG PIE_BUILD_DEPS=""
RUN --mount=type=bind,from=ghcr.io/php/pie:1-bin,source=/pie,target=/usr/local/bin/pie \
    --mount=type=secret,id=composer_auth,env=COMPOSER_AUTH \
    set -eux; \
    if [ -n "$PIE_EXTENSIONS" ]; then \
        apt-get update; \
        apt-get install -y --no-install-recommends $PIE_BUILD_DEPS; \
        for extension in $PIE_EXTENSIONS; do \
            pie install --no-cache --no-interaction "$extension"; \
        done; \
        rm -rf /root/.pie /var/lib/apt/lists/*; \
    fi

ENTRYPOINT ["/usr/bin/tini", "--"]

CMD ["php", "-a"]