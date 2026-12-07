#!/bin/sh
# Two players, one shared folder, the real Huginn binary, then the real addon code.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
(cd "$root/huginn" && go build -o "$tmp/huginn" .)
mkdir -p "$tmp/shared"
for who in Elif Kaan; do
  mkdir -p "$tmp/$who/WTF/Account/ACC/SavedVariables" "$tmp/$who/Interface/AddOns/Ravenwatch"
  cp "$root/Ravenwatch.toc" "$tmp/$who/Interface/AddOns/Ravenwatch/"
  printf '{"name":"%s","wow":"%s","shared":"%s"}' "$who" "$tmp/$who" "$tmp/shared" > "$tmp/$who.json"
done
cp "$root/tests/fixture_sv.lua" "$tmp/Elif/WTF/Account/ACC/SavedVariables/Ravenwatch.lua"
"$tmp/huginn" -once -config "$tmp/Elif.json"
"$tmp/huginn" -once -config "$tmp/Kaan.json"
cd "$root"
lua tests/smoke.lua "$tmp/Kaan/Interface/AddOns/Ravenwatch_Muninn/Data.lua"
