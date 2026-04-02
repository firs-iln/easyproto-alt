#!/bin/bash
set -euo pipefail

# Defaults
: "${MTP_PORT:=443}"
: "${MTP_MODE:=faketls}"
: "${TLS_DOMAIN:=www.google.com}"
: "${MAX_CONNECTIONS:=100}"
: "${POLICY_ENABLED:=false}"
: "${LOG_LEVEL:=info}"
: "${LOG_TO_STDOUT:=true}"
: "${LOG_DIR:=/var/log/mtproto-proxy}"

# Auto-generate secret if not provided
if [ -z "${MTP_SECRET:-}" ]; then
    MTP_SECRET=$(openssl rand -hex 16)
    echo "=========================================="
    echo "WARNING: MTP_SECRET not set, auto-generated:"
    echo "  $MTP_SECRET"
    echo "Set MTP_SECRET in .env for persistence!"
    echo "=========================================="
fi

export MTP_PORT MTP_MODE MTP_SECRET TLS_DOMAIN
export MAX_CONNECTIONS POLICY_ENABLED LOG_LEVEL LOG_TO_STDOUT LOG_DIR
export MTP_TAG="${MTP_TAG:-}"
export MTP_PORT_2="${MTP_PORT_2:-}" MTP_SECRET_2="${MTP_SECRET_2:-}" MTP_TAG_2="${MTP_TAG_2:-}"
export MTP_PORT_3="${MTP_PORT_3:-}" MTP_SECRET_3="${MTP_SECRET_3:-}" MTP_TAG_3="${MTP_TAG_3:-}"
export NUM_ACCEPTORS="${NUM_ACCEPTORS:-60}"
export MAX_CONNECTIONS_TOTAL="${MAX_CONNECTIONS_TOTAL:-64000}"
export EXTERNAL_IP="${EXTERNAL_IP:-}"
export ERLANG_COOKIE="${ERLANG_COOKIE:-mtproto-proxy-cookie}"

# Render configs
/usr/local/bin/scripts/render-config.sh > /tmp/sys.config

cat > /tmp/vm.args << VMEOF
-name mtproto_proxy@127.0.0.1
-setcookie ${ERLANG_COOKIE}
+K true
+A 2
+SDio 2
VMEOF

# Copy configs into release directory
RELEASE_DIR=$(find /opt/mtp_proxy/releases -maxdepth 1 -mindepth 1 -type d | head -1)
cp /tmp/sys.config "$RELEASE_DIR/sys.config"
cp /tmp/vm.args "$RELEASE_DIR/vm.args"

echo "--- Generated sys.config ---"
cat /tmp/sys.config
echo "--- End sys.config ---"
echo ""

# Print proxy links
/usr/local/bin/scripts/show-link.sh

echo ""
echo "Starting mtproto_proxy..."
exec /opt/mtp_proxy/bin/mtp_proxy foreground
