#!/usr/bin/env bash
# Prints tag=<next version> and new=<true|false> for the commit at HEAD.
#
# If HEAD already has a release tag (a re-run), that tag is reused. Otherwise
# the latest vX.Y.Z tag is bumped: BUMP=patch|minor|major forces the part,
# BUMP=auto (the default) picks major or minor when a commit message since the
# last tag has [major] or [minor], and patch otherwise. With no tags yet the
# first release is v0.2.0, the version the CLI was split out of the main repo
# at.
set -euo pipefail

semver='^v[0-9]+\.[0-9]+\.[0-9]+$'

existing=$(git tag --points-at HEAD | grep -E "$semver" | sort -V | tail -n1 || true)
if [ -n "$existing" ]; then
  echo "tag=$existing"
  echo "new=false"
  exit 0
fi

latest=$(git tag --list 'v*' | grep -E "$semver" | sort -V | tail -n1 || true)
if [ -z "$latest" ]; then
  echo "tag=v0.2.0"
  echo "new=true"
  exit 0
fi

bump=${BUMP:-auto}
if [ "$bump" = auto ]; then
  messages=$(git log --format=%B "$latest..HEAD")
  if grep -qF '[major]' <<<"$messages"; then
    bump=major
  elif grep -qF '[minor]' <<<"$messages"; then
    bump=minor
  else
    bump=patch
  fi
fi

IFS=. read -r major minor patch <<<"${latest#v}"
case "$bump" in
  major) major=$((major + 1)) minor=0 patch=0 ;;
  minor) minor=$((minor + 1)) patch=0 ;;
  patch) patch=$((patch + 1)) ;;
  *) echo "unknown bump $bump" >&2; exit 1 ;;
esac

echo "tag=v$major.$minor.$patch"
echo "new=true"
