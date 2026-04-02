#!/bin/bash
# render-config.sh - Generate Erlang sys.config from environment variables
set -euo pipefail

: "${MTP_PORT:=443}"
: "${MTP_MODE:=faketls}"
: "${MTP_SECRET:?MTP_SECRET is required}"
: "${MTP_TAG:=}"
: "${TLS_DOMAIN:=www.google.com}"
: "${MAX_CONNECTIONS:=100}"
: "${POLICY_ENABLED:=false}"
: "${LOG_LEVEL:=info}"
: "${LOG_TO_STDOUT:=true}"
: "${LOG_DIR:=/var/log/mtproto-proxy}"
: "${NUM_ACCEPTORS:=60}"
: "${MAX_CONNECTIONS_TOTAL:=64000}"
: "${EXTERNAL_IP:=}"

# Determine allowed_protocols based on mode
case "$MTP_MODE" in
    classic)
        PROTOCOLS="mtp_fake_tls, mtp_secure, mtp_abridged, mtp_intermediate"
        ;;
    faketls)
        PROTOCOLS="mtp_fake_tls, mtp_secure"
        ;;
    faketls_only)
        PROTOCOLS="mtp_fake_tls"
        ;;
    *)
        echo "ERROR: Unknown MTP_MODE: $MTP_MODE (use: classic, faketls, faketls_only)" >&2
        exit 1
        ;;
esac

# Build a single port entry
build_port_entry() {
    local name="$1" port="$2" secret="$3" tag="$4"
    echo -n "     #{name => $name, listen_ip => \"0.0.0.0\", port => $port, secret => <<\"$secret\">>"
    if [ -n "$tag" ]; then
        echo -n ", tag => <<\"$tag\">>"
    fi
    echo "}"
}

# Build ports list
PORTS="$(build_port_entry mtp_handler_1 "$MTP_PORT" "$MTP_SECRET" "$MTP_TAG")"

if [ -n "${MTP_PORT_2:-}" ] && [ -n "${MTP_SECRET_2:-}" ]; then
    PORTS="$PORTS,
$(build_port_entry mtp_handler_2 "$MTP_PORT_2" "$MTP_SECRET_2" "${MTP_TAG_2:-}")"
fi

if [ -n "${MTP_PORT_3:-}" ] && [ -n "${MTP_SECRET_3:-}" ]; then
    PORTS="$PORTS,
$(build_port_entry mtp_handler_3 "$MTP_PORT_3" "$MTP_SECRET_3" "${MTP_TAG_3:-}")"
fi

# Build policy section
POLICY_LINE=""
if [ "$POLICY_ENABLED" = "true" ]; then
    POLICY_LINE="   {policy, [{max_connections, [port_name, client_ipv4], $MAX_CONNECTIONS}]},"
fi

# Build IP config
IP_CONFIG=""
if [ -n "$EXTERNAL_IP" ]; then
    IP_CONFIG="   {external_ip, \"$EXTERNAL_IP\"},"
else
    IP_CONFIG='   {ip_lookup_services,
    ["http://ipv4.seriyps.com/",
     "http://v4.ident.me/",
     "http://ipv4.icanhazip.com/",
     "https://digitalresistance.dog/myIp"]},'
fi

# Build logging config
if [ "$LOG_TO_STDOUT" = "true" ]; then
    LOG_HANDLER="    {handler, default, logger_std_h,
      #{level => $LOG_LEVEL,
        config => #{type => standard_io}}}"
else
    LOG_HANDLER="    {handler, default, logger_std_h,
      #{level => $LOG_LEVEL,
        config => #{type => file,
                    file => \"$LOG_DIR/application.log\",
                    max_no_bytes => 104857600,
                    max_no_files => 10,
                    filesync_repeat_interval => no_repeat}}}"
fi

# Output the Erlang sys.config
cat << ERLCONFIG
%% -*- mode: erlang -*-
[
 {mtproto_proxy,
  [
   {ports,
    [
$PORTS
    ]},
   {allowed_protocols, [$PROTOCOLS]},
$POLICY_LINE
   {num_acceptors, $NUM_ACCEPTORS},
   {max_connections, $MAX_CONNECTIONS_TOTAL},
   {init_timeout_sec, ${INIT_TIMEOUT:-60}},
   {hibernate_timeout_sec, ${HIBERNATE_TIMEOUT:-60}},
   {ready_timeout_sec, ${READY_TIMEOUT:-1200}},
$IP_CONFIG
   {upstream_socket_buffer_size, ${UPSTREAM_BUFFER:-51200}},
   {downstream_socket_buffer_size, ${DOWNSTREAM_BUFFER:-512000}}
  ]},
 {kernel,
  [{logger_level, $LOG_LEVEL},
   {logger,
    [
$LOG_HANDLER
    ]}]},
 {sasl,
  [{errlog_type, error}]}
].
ERLCONFIG
