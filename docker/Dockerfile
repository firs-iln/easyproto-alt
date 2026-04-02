FROM erlang:26-alpine AS builder

RUN apk add --no-cache git make bash

WORKDIR /build
RUN git clone https://github.com/seriyps/mtproto_proxy.git . && \
    chmod +x rebar3

RUN cp config/sys.config.example config/prod-sys.config && \
    cp config/vm.args.example config/prod-vm.args && \
    ./rebar3 as prod release

FROM alpine:3.19

RUN apk add --no-cache openssl ncurses-libs dumb-init bash

COPY --from=builder /build/_build/prod/rel/mtp_proxy /opt/mtp_proxy

COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY scripts /usr/local/bin/scripts

RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/scripts/*.sh && \
    mkdir -p /var/log/mtproto-proxy /etc/mtp_proxy

ENTRYPOINT ["/usr/bin/dumb-init", "--", "/usr/local/bin/entrypoint.sh"]
