#!/usr/bin/env bash
# First publication of a standalone checkout or the downloaded source archive.
set -euo pipefail
cd "$(dirname "$0")/.."
export GH_HOST=github.com
owner=$(gh api user --jq .login)
repo="$owner/4kb-demos"
remote="https://github.com/$repo.git"

if [ ! -d .git ]; then
  git init -b main
  git add .gitignore README.md MONITOR.md Makefile src docs tests tools
  git commit -m 'Add Ascension, a 4 KB Motorola 68000 demo and web emulator'
fi
test "$(git branch --show-current)" = main
git diff --exit-code HEAD -- docs
git ls-files --error-unmatch docs/index.html docs/disks/ascension.bin >/dev/null
if ! gh api "repos/$repo" --silent; then
  gh repo create "$repo" --public --description '4KB Demos — miniature assembly films on a virtual Macintosh desk'
fi
if [ "$(gh api "repos/$repo" --jq .visibility)" != public ]; then
  echo "Expected a public repository at $repo." >&2
  exit 1
fi
git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push "$remote" HEAD:refs/heads/main
if [ "$(gh api "repos/$repo" --jq .has_pages)" = false ]; then
  gh api --method POST "repos/$repo/pages" -f 'source[branch]=main' -f 'source[path]=/docs' --silent
fi
gh api "repos/$repo/pages" --jq '[.html_url,.source.branch,.source.path] | join(" ")'
