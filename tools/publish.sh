#!/usr/bin/env bash
# Publish the committed static desk to 4kb.co-dex.io.
# Run cf auth login first, or set CLOUDFLARE_API_TOKEN.
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(git branch --show-current)" = main
git diff --exit-code HEAD -- docs cloudflare.config.ts
git ls-files --error-unmatch docs/index.html docs/disks/ascension.bin >/dev/null
git push origin HEAD:refs/heads/main

# Package only tracked files. Local test outputs stay off the public site.
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
git archive HEAD:docs | tar -x -C "$stage"
cf deploy "$stage" --message "Publish $(git rev-parse --short HEAD)"
