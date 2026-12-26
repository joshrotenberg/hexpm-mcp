#!/usr/bin/env bash
set -euo pipefail

assets=$1

verify_linux() {
  docker build -t "$1" -
  docker run --rm --user nobody --read-only --tmpfs /tmp:exec,mode=1777 \
    -v "$PWD:/comparison:ro" -w /comparison "$1" \
    python3 scripts/verify_release_asset.py "$assets"
}

case "$RUNNER_OS" in
  Linux)
    verify_linux hexpm-release-ubuntu <<'DOCKERFILE'
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates python3 libstdc++6 libtinfo6 libssl3t64 zlib1g
DOCKERFILE
    verify_linux hexpm-release-alpine <<'DOCKERFILE'
FROM alpine:3.23
RUN apk add --no-cache ca-certificates python3
DOCKERFILE
    ;;
  macOS)
    profile='(version 1) (allow default)
      (deny file-read* (subpath "/opt/homebrew") (subpath "/usr/local"))'
    if [[ "$RUNNER_ARCH" == ARM64 ]]; then
      brew=/opt/homebrew/bin/brew
    else
      brew=/usr/local/bin/brew
    fi
    /bin/cat "$brew" >/dev/null
    if /usr/bin/sandbox-exec -p "$profile" /bin/cat "$brew" >/dev/null 2>&1; then
      echo "Expected the sandbox to deny Homebrew reads" >&2
      exit 1
    fi
    /usr/bin/sandbox-exec -p "$profile" /usr/bin/python3 scripts/verify_release_asset.py "$assets"
    ;;
  Windows)
    python scripts/verify_release_asset.py "$assets"
    ;;
  *)
    echo "Unsupported verification runner $RUNNER_OS" >&2
    exit 1
    ;;
esac
