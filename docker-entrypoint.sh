#!/bin/sh
set -eu

CONF=/etc/crowdsec/bouncers/crowdsec-nginx-bouncer.conf
TEMPLATE=/etc/crowdsec/bouncers/crowdsec-nginx-bouncer.conf.template

# Generate the bouncer config from env vars unless one was mounted in.
# If no API key is provided, start with the bouncer disabled so the site
# still comes up instead of nginx failing during init_by_lua_block.
if [ ! -s "$CONF" ]; then
	if [ -n "${CROWDSEC_API_KEY:-}" ]; then
		CROWDSEC_LAPI_URL="${CROWDSEC_LAPI_URL:-http://crowdsec:8080}"
		export CROWDSEC_LAPI_URL
		export API_KEY="$CROWDSEC_API_KEY"
		envsubst '${CROWDSEC_LAPI_URL} ${API_KEY}' <"$TEMPLATE" >"$CONF"
		echo "crowdsec: bouncer enabled for ${CROWDSEC_LAPI_URL}"
	else
		echo "crowdsec: CROWDSEC_API_KEY is not set - starting with the bouncer disabled" >&2
		sed -e 's/^ENABLED=true$/ENABLED=false/' -e 's|^API_URL=.*$|API_URL=|' "$TEMPLATE" >"$CONF"
	fi
fi

exec "$@"
