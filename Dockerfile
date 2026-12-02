FROM node:24-slim AS builder

RUN corepack enable

ENV NODE_ENV=production

WORKDIR /app

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml .npmrc ./

RUN pnpm install --frozen-lockfile

COPY . .

ARG PUBLIC_OPENPANEL_CLIENT_ID
ENV PUBLIC_OPENPANEL_CLIENT_ID=$PUBLIC_OPENPANEL_CLIENT_ID

RUN pnpm build

# OpenResty provides NGINX + LuaJIT required by the CrowdSec nginx bouncer.
FROM openresty/openresty:bookworm AS runner

# Pinned upstream releases, so the image does not change under us.
ARG CROWDSEC_NGINX_BOUNCER_VERSION=v1.2.6
ARG CROWDSEC_LUA_BOUNCER_VERSION=v1.0.19

# The Debian package depends on `nginx`, which conflicts with OpenResty, so the
# bouncer is assembled from source the same way upstream's Makefile does:
# Lua library from lua-cs-bouncer + pure-Lua deps vendored in cs-nginx-bouncer.
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl \
 && curl -fsSL "https://github.com/crowdsecurity/cs-nginx-bouncer/archive/refs/tags/${CROWDSEC_NGINX_BOUNCER_VERSION}.tar.gz" -o /tmp/cs-nginx-bouncer.tar.gz \
 && curl -fsSL "https://github.com/crowdsecurity/lua-cs-bouncer/archive/refs/tags/${CROWDSEC_LUA_BOUNCER_VERSION}.tar.gz" -o /tmp/lua-cs-bouncer.tar.gz \
 && tar -xzf /tmp/cs-nginx-bouncer.tar.gz -C /tmp \
 && tar -xzf /tmp/lua-cs-bouncer.tar.gz -C /tmp \
 && mv /tmp/cs-nginx-bouncer-* /tmp/cs-nginx-bouncer \
 && mv /tmp/lua-cs-bouncer-* /tmp/lua-cs-bouncer \
 && mkdir -p /usr/local/lua/crowdsec /etc/crowdsec/bouncers /var/lib/crowdsec/lua/templates \
 && cp /tmp/cs-nginx-bouncer/nginx/crowdsec_nginx.conf /etc/nginx/crowdsec_nginx.conf \
 && cp -r /tmp/lua-cs-bouncer/lib/* /usr/local/lua/crowdsec/ \
 && for dep in /tmp/cs-nginx-bouncer/vendor/*/; do cp -r "${dep}lib/"* /usr/local/lua/crowdsec/; done \
 && cp -r /tmp/lua-cs-bouncer/templates/* /var/lib/crowdsec/lua/templates/ \
 && cp /tmp/lua-cs-bouncer/config_example.conf /etc/crowdsec/bouncers/crowdsec-nginx-bouncer.conf.template \
 && rm -rf /tmp/cs-nginx-bouncer /tmp/lua-cs-bouncer /tmp/cs-nginx-bouncer.tar.gz /tmp/lua-cs-bouncer.tar.gz \
 && rm -rf /var/lib/apt/lists/*

# The OpenResty image includes /etc/nginx/conf.d/*.conf from nginx.conf.
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/build/ /usr/local/openresty/nginx/html/
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

RUN chmod +x /usr/local/bin/docker-entrypoint.sh

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD curl -fsS http://127.0.0.1/health || exit 1

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["/usr/local/openresty/bin/openresty", "-g", "daemon off;"]
