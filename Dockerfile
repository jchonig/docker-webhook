FROM golang:alpine@sha256:5f45016684b61f62471a0fb44e9f5db16a4583df2cd2897c8e601123415c124d AS build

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

FROM lsiobase/alpine:3.25@sha256:75fb495be405060eed0ce213616ed584540ccef08d3f386e48720b8c9a1a1ded

ENV \
        HOOK_SECRET= \
        HOOK_ARGS= \
	TZ=UTC

WORKDIR /tmp

RUN \
    echo "*** Upgrade base image packages ***" && \
    apk upgrade --no-cache && \
    echo "*** Install packages for hook commands ***" && \
    apk add --no-cache \
        apprise \
        curl \
        flock \
        git \
        openssh-client \
        python3 \
        rsync

COPY --chmod=u=rwX,go=rX root /
COPY --from=build /usr/local/bin/webhook /usr/local/bin/webhook

EXPOSE 9000

VOLUME [ "/config" ]
