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

# OpenResty provides NGINX + LuaJIT required by crowdsec-nginx-bouncer
FROM openresty/openresty:bookworm AS runner

RUN apt-get update \
 && apt-get install -y --no-install-recommends curl git ca-certificates luarocks \
 && luarocks install lua-resty-http \
 && git clone --depth 1 https://github.com/crowdsecurity/cs-nginx-bouncer.git /tmp/cs-nginx-bouncer \
 && mkdir -p /usr/local/openresty/lualib/plugins/crowdsec /etc/crowdsec/bouncers \
 && cp -r /tmp/cs-nginx-bouncer/lua-mod/lib/* /usr/local/openresty/lualib/plugins/crowdsec/ \
 && cp /tmp/cs-nginx-bouncer/nginx/crowdsec_nginx.conf /usr/local/openresty/nginx/conf/conf.d/crowdsec_nginx.conf \
 && cp /tmp/cs-nginx-bouncer/lua-mod/config_example.conf /etc/crowdsec/bouncers/crowdsec-nginx-bouncer.conf \
 && rm -rf /tmp/cs-nginx-bouncer \
 && apt-get purge -y git luarocks \
 && apt-get autoremove -y \
 && rm -rf /var/lib/apt/lists/*

COPY nginx.conf /usr/local/openresty/nginx/conf/conf.d/default.conf
COPY --from=builder /app/build/ /usr/local/openresty/nginx/html/

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD curl -fsS http://127.0.0.1/health || exit 1
