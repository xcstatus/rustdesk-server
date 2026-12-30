#!/bin/bash
# Use the fork sources and a pre-fetched Linux Cargo cache.
set -euo pipefail
cd "$(dirname "$0")/../.."
registry=${CARGO_REGISTRY:?absolute path to offline cargo registry}
vendor=${VENDOR_GIT:?absolute path to vendored git dependencies}
test -f libs/hbb_common/Cargo.toml || { echo "Initialize libs/hbb_common first" >&2; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
# Only upstream schema/SQLx inputs, never use a working server's DB or .env.
git archive HEAD .env db_v2.sqlite3 | tar -xf - -C "$tmp"
cp -R Cargo.toml Cargo.lock build.rs LICENSE src tests "$tmp/"
mkdir -p "$tmp/libs/hbb_common" "$tmp/.cargo"
git -C libs/hbb_common archive HEAD | tar -xf - -C "$tmp/libs/hbb_common"
cp -R "$vendor" "$tmp/vendor-git"
cp deploy/geo/config.offline.toml "$tmp/.cargo/"
cp deploy/geo/entrypoint.sh "$tmp/deploy-entrypoint.sh"
cp deploy/geo/dockerignore "$tmp/.dockerignore"
cp deploy/geo/Dockerfile "$tmp/"
docker buildx build --platform linux/amd64 --load \
  --build-context cargo_registry="$registry" \
  -t "rustdesk-hbbs-pr734:${1:-geo-20261230}" "$tmp"
