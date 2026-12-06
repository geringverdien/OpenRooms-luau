#!/bin/sh
set -eu

cd "$(dirname "$0")"
mkdir -p dist

darklua process bundle/entry.luau dist/OpenRooms.luau --config darklua.bundle.json
rojo build default.project.json --output dist/OpenRooms.rbxlx
ldoc .

printf 'Standalone library: %s/dist/OpenRooms.luau\n' "$PWD"
printf 'Place file:         %s/dist/OpenRooms.rbxlx\n' "$PWD"
printf 'API documentation:  %s/docs/api/index.html\n' "$PWD"