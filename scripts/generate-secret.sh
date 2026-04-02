#!/bin/bash
# generate-secret.sh - Generate a random MTProto proxy secret
#
# Usage: ./scripts/generate-secret.sh
#
# Generates a 32-character hex secret for use as MTP_SECRET.
# For classic or secure (dd-prefix) mode.

SECRET=$(openssl rand -hex 16)
echo "Secret (for .env MTP_SECRET): $SECRET"
echo ""
echo "Client secret (secure/dd-prefix): dd${SECRET}"
echo ""
echo "Set in .env:"
echo "  MTP_SECRET=$SECRET"
