#!/usr/bin/env nix-shell
#!nix-shell -i bash -p jq nix-prefetch-git
# Aktualisiert Artemis auf den neuesten Commit von master und erzeugt deps.json neu.
# Aufruf: ./pkgs/artemis/update.sh   (aus dem Wurzelverzeichnis der Flake)
set -euo pipefail

cd "$(dirname "$0")"

info=$(nix-prefetch-git --quiet --url https://github.com/Artemis-RGB/Artemis --rev refs/heads/master)
rev=$(jq -r .rev <<<"$info")
hash=$(jq -r .hash <<<"$info")
date=$(jq -r '.date[0:10]' <<<"$info")

sed -i \
  -e "s|rev = \".*\";|rev = \"$rev\";|" \
  -e "s|hash = \".*\";|hash = \"$hash\";|" \
  -e "s|version = \".*\";|version = \"0-unstable-$date\";|" \
  package.nix

cd ../..
nix build .#artemis.passthru.fetch-deps -o fetch-deps
./fetch-deps pkgs/artemis/deps.json
rm fetch-deps
echo "Artemis auf $rev ($date) aktualisiert."
