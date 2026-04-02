#!/bin/bash
# show-link.sh - Print tg://proxy links for configured ports
#
# Usage: ./scripts/show-link.sh
# Reads configuration from environment variables.

: "${PUBLIC_HOST:=YOUR_SERVER_IP}"
: "${MTP_PORT:=443}"
: "${MTP_SECRET:?MTP_SECRET is required}"
: "${MTP_MODE:=faketls}"
: "${TLS_DOMAIN:=www.google.com}"

# Build client secret based on mode
build_client_secret() {
    local secret="$1" mode="$2" domain="$3"
    case "$mode" in
        classic)
            # dd-prefix (secure) is the recommended default for classic mode
            echo "dd${secret}"
            ;;
        faketls|faketls_only)
            local domain_hex
            domain_hex=$(printf '%s' "$domain" | xxd -p | tr -d '\n')
            echo "ee${secret}${domain_hex}"
            ;;
    esac
}

print_link() {
    local host="$1" port="$2" secret="$3" label="$4"
    local encoded_secret
    encoded_secret=$(build_client_secret "$secret" "$MTP_MODE" "$TLS_DOMAIN")
    echo "=== $label ==="
    echo "  tg://proxy?server=${host}&port=${port}&secret=${encoded_secret}"
    echo "  https://t.me/proxy?server=${host}&port=${port}&secret=${encoded_secret}"
    echo ""
}

echo ""
echo "========== Proxy Links =========="
echo ""

print_link "$PUBLIC_HOST" "$MTP_PORT" "$MTP_SECRET" "Port 1 (${MTP_MODE})"

if [ -n "${MTP_PORT_2:-}" ] && [ -n "${MTP_SECRET_2:-}" ]; then
    print_link "$PUBLIC_HOST" "$MTP_PORT_2" "$MTP_SECRET_2" "Port 2 (${MTP_MODE})"
fi

if [ -n "${MTP_PORT_3:-}" ] && [ -n "${MTP_SECRET_3:-}" ]; then
    print_link "$PUBLIC_HOST" "$MTP_PORT_3" "$MTP_SECRET_3" "Port 3 (${MTP_MODE})"
fi

echo "================================="
