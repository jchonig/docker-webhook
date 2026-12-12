FROM golang:alpine@sha256:116c17d8c68fa18fe4d06e6701246279c4640780f2b45d91282fa33b3bc8e3b1 AS build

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

FROM lsiobase/alpine:3.25@sha256:76d42714c745a8f4c6592ca6f714bb82978488f57801219d264ff060b2a137c7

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
