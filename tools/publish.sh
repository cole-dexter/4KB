#!/usr/bin/env bash
# Publish the source and the static site as separate branches.
set -euo pipefail
cd "$(dirname "$0")/.."
export GH_HOST=github.com
owner=$(gh api user --jq .login)
repo="$owner/4KB"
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
github_git() {
  git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"
}
github_git push "$remote" HEAD:refs/heads/main
tree=$(git rev-parse HEAD:docs)
parents=()
if github_git ls-remote --exit-code "$remote" refs/heads/gh-pages >/dev/null; then
  github_git fetch "$remote" refs/heads/gh-pages
  if [ "$(git rev-parse 'FETCH_HEAD^{tree}')" = "$tree" ]; then
    echo "Published tree already matches docs."
    exit 0
  fi
  parents=(-p "$(git rev-parse FETCH_HEAD)")
fi
site=$(git commit-tree "$tree" "${parents[@]}" -m "Publish docs from $(git rev-parse --short HEAD)")
github_git push "$remote" "$site:refs/heads/gh-pages"
