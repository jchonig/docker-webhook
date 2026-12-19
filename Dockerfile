FROM golang:alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS build

ENV \
        CGO_ENABLED=0 \
	WEBHOOK_VERSION=2.8.3

WORKDIR /src/
# webhook pins github.com/go-chi/chi/v5 v5.0.12, which has
# GHSA-rjr7-jggh-pgcp (fixed in v5.3.0), so build it with v5.3.0. The
# build fails once a webhook release requires any other chi version:
# when Renovate's pull request for that release fails here, remove the
# override and check the release's own chi version.
RUN \
    echo "*** install build packages ***" && \
    apk add --no-cache curl tar git unzip && \
    echo "*** Build webhook ***" && \
        cd /src && \
        git clone https://github.com/adnanh/webhook.git && \
        cd webhook && \
        git checkout ${WEBHOOK_VERSION} && \
        upstream_chi=$(awk '$1 == "github.com/go-chi/chi/v5" { print $2 }' go.mod) && \
        if [ "${upstream_chi}" != "v5.0.12" ]; then \
            echo "webhook ${WEBHOOK_VERSION} requires chi ${upstream_chi:-(none)}, not v5.0.12: remove the chi override from the Dockerfile" >&2; \
            exit 1; \
        fi && \
        go get github.com/go-chi/chi/v5@v5.3.0 && \
        go mod tidy && \
        go mod vendor && \
        go build -o /usr/local/bin/webhook

FROM lsiobase/alpine:3.25@sha256:3f24289803ab07ed1a6326031e1580dd8ee3770b0f4731d3b75e3549805202fa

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
