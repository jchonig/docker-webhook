FROM golang:alpine@sha256:cf2fc05a29c7c40e7e14c6528ed5ca016d2b82daa1104c8004d9679589c7ed4d AS build

ENV \
        CGO_ENABLED=0 \
	WEBHOOK_VERSION=2.8.3

WORKDIR /src/
RUN \
    echo "*** install build packages ***" && \
    apk add --no-cache curl tar git unzip && \
    echo "*** Build webhook ***" && \
        cd /src && \
        git clone https://github.com/adnanh/webhook.git && \
        cd webhook && \
        git checkout ${WEBHOOK_VERSION} && \
        go build -o /usr/local/bin/webhook

FROM lsiobase/alpine:3.24@sha256:a57dfeed7fa7f1c4ae4586fc6ec694bd8d05e5874ed6e8cb77cc245899e26b64

ENV \
        HOOK_SECRET= \
        HOOK_ARGS= \
	TZ=UTC

WORKDIR /tmp

RUN \
    echo "*** Upgrade base image packages ***" && \
    apk upgrade --no-cache

COPY root /
COPY --from=build /usr/local/bin/webhook /usr/local/bin/webhook

EXPOSE 9000

VOLUME [ "/config" ]
