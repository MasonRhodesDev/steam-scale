#!/bin/sh
set -eu
build=$(cat "$(dirname "$0")/steam-client-build")
case $build in
'' | *[!0-9]*)
    echo "packaging/steam-client-build must hold one number" >&2
    exit 1
    ;;
esac
if [ -n "$(git tag -l "v0.$build.*")" ]; then
    echo "Steam client build $build already has a release"
    exit 0
fi
tag=v0.$build.0
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git tag -a "$tag" -m "$tag"
git push origin "refs/tags/$tag"
gh workflow run release.yml --ref "$tag"
