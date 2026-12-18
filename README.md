# docker-webhook

A container running [webhook](https://github.com/adnanh/webhook) based
on [linuxserver.io](https://www.linuxserver.io/) s6 overlay based
container.

Image hosted at: `ghcr.io/jchonig/webhook`

The purpose is to catch webhook posts from a git server and run g10k to
build puppet environments.

## Usage

### docker

```bash
docker create \
  --name=webhook \
  -e TZ=Europe/London \
  --expose 9000 \
  --restart unless-stopped \
  ghcr.io/jchonig/webhook
```

### docker-compose

Compatible with docker-compose v2 schemas.

```yaml
---
version: "3"
services:
  webhook:
    image: ghcr.io/jchonig/webhook
    container_name: webhook
    environment:
      TZ: Europe/London
      HOOK_ARGS: "-hooks /config/hooks.json -hotreload"
    volumes:
      - </path/to/appdata/config>:/config
    expose:
      - 9000
    restart: unless-stopped
```

## Parameters

### Ports (--expose)

| Port | Function     |
| ---- | --------     |
| 9000 | Webhook port |

### Environment Variables (-e)

| Env          | Function                                |
|--------------|-----------------------------------------|
| PUID=1000    | for UserID - see below for explanation  |
| PGID=1000    | for GroupID - see below for explanation |
| TZ=UTC       | Specify a timezone to use EG UTC        |
| HOOK_ARGS    | Arguments to the webhook command        |
| HOOK_SECRET  | Webhook secret                          |
| HOOK_COMMAND | Command to run when using a git webhook |

### Volume Mappings (-v)

| Volume               | Function                                 |
| ------               | --------                                 |
| /config              | All the config files reside here         |

## Application Setup

* Environment variables can also be passed in a file named `env` in
  the `config` directory. This file is sourced by the shell.
* To use a git webhook:
  * Set `HOOK_SECRET` to the shared secret.
  * Set `HOOK_COMMAND` to the command to run when a webhook is
    received.
  * Set `HOOK_ARGS` to
    `-template -hooks /etc/webhook/githook.yaml.tmpl`.
  * The webhook will run in the /config directory. If other files
    are needed (such as a `.ssh` directory) put it there.
* The image includes packages that hook commands commonly need:
  `apprise`, `curl`, `flock`, `git`, `openssh-client`, `python3` and
  `rsync`. Installing them at container start (for example with
  `apk add` in `/custom-cont-init.d`) fails when the container has no
  working DNS yet.
* Scripts in `/custom-cont-init.d` run at startup, but services in
  `/custom-services.d` don't start: the image uses s6-overlay's
  `user-bundles.d` layout, and linuxserver's custom-services support
  still registers them in the old location. Run extra services in
  their own container.

## Updates and security

* [Renovate](https://docs.renovatebot.com) opens pull requests for new
  webhook releases, new `golang:alpine` and `lsiobase/alpine` images
  (pinned by digest, so each rebuild of them is a pull request) and
  GitHub Actions versions. CI builds those pull requests but doesn't
  publish an image for Renovate's branches.
* The daily build only builds and pushes when the published image has
  Alpine package updates. Run the Build and Push workflow by hand with
  `force` to rebuild anyway.
* Each image pushed from `main` triggers a rebuild of
  [docker-g10k](https://github.com/jchonig/docker-g10k), which is built
  on this image.
* A scan runs [Trivy](https://trivy.dev) daily, and after each build
  from `main`, on the published image, which covers the webhook
  binary's Go modules as well as the Alpine packages, and reports
  fixable HIGH and CRITICAL vulnerabilities in the repository's
  Security tab. The scan fails while any are found.
* webhook 2.8.3 pins `github.com/go-chi/chi/v5` v5.0.12, which has
  GHSA-rjr7-jggh-pgcp, so the Dockerfile builds it with chi v5.3.0.
  The build fails once a webhook release requires a different chi
  version, so Renovate's pull request for that release fails as a
  reminder to remove the override.
