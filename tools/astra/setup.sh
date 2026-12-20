#!/usr/bin/env bash
# Run from a checkout of khoix/Roguewood as the repository owner.
set -euo pipefail
cd "$(dirname "$0")"
repo=khoix/Roguewood-Astra
branch=astra53/roguewood
[[ $(gh api user --jq .login) == khoix ]] || { echo "Sign in to gh as khoix first." >&2; exit 1; }
if ! gh api "repos/$repo" --silent 2>/dev/null; then
  gh repo create "$repo" --public --description "Endless Tour preview for khoix/Roguewood"
fi
[[ $(gh api "repos/$repo" --jq .visibility) == public ]]
# Only initialize an empty repository, or resume an interrupted installation.
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
url="https://github.com/$repo.git"
git_auth() { git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }
refs=$(git_auth ls-remote --heads "$url")
if [[ -z "$refs" ]]; then
  git init -q -b "$branch" "$tmp"
  git -C "$tmp" remote add origin "$url"
  echo 'Astra Pages for khoix/Roguewood (astra53/roguewood)' > "$tmp/README.md"
  git -C "$tmp" add README.md
  git -C "$tmp" commit -qm 'Initialize Astra preview'
  git_auth -C "$tmp" push -u origin "$branch"
else
  git_auth clone -q --depth 1 --branch "$branch" "$url" "$tmp"
  grep -Fxq 'Astra Pages for khoix/Roguewood (astra53/roguewood)' "$tmp/README.md" || {
    echo "Unexpected existing repository. Stopping." >&2
    exit 1
  }
fi
[[ $(gh api "repos/$repo" --jq .default_branch) == "$branch" ]]
if ! gh api "repos/$repo/pages" --silent 2>/dev/null; then
  gh api --method POST "repos/$repo/pages" -f build_type=workflow --silent
fi
[[ $(gh api "repos/$repo/pages" --jq .build_type) == workflow ]]
mkdir -p "$tmp/.github/workflows"
cp pages.yml "$tmp/.github/workflows/pages.yml"
git -C "$tmp" add .github/workflows/pages.yml
if git -C "$tmp" diff --cached --quiet; then
  gh workflow run pages.yml --repo "$repo" --ref "$branch"
else
  git -C "$tmp" commit -qm 'Build and publish the isolated Astra preview'
  git_auth -C "$tmp" push origin "$branch"
fi
echo "Follow the first deployment at https://github.com/$repo/actions"
