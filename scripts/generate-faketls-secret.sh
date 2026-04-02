#!/bin/bash
# generate-faketls-secret.sh - Generate a Fake-TLS secret for MTProto proxy
#
# Usage: ./scripts/generate-faketls-secret.sh [domain]
#
# Generates a 32-char hex secret and the full ee-prefix client secret
# with the domain encoded in hex.

DOMAIN="${1:-www.google.com}"
SECRET=$(openssl rand -hex 16)
DOMAIN_HEX=$(printf '%s' "$DOMAIN" | xxd -p | tr -d '\n')

echo "Domain: $DOMAIN"
echo ""
echo "Secret (for .env MTP_SECRET): $SECRET"
echo ""
echo "Client secret (fake-tls/ee-prefix): ee${SECRET}${DOMAIN_HEX}"
echo ""
echo "Set in .env:"
echo "  MTP_SECRET=$SECRET"
echo "  MTP_MODE=faketls"
echo "  TLS_DOMAIN=$DOMAIN"
