#!/bin/sh
# Byggjer Snjofokk for Mac, Windows og nettlesar til build/.
#   tools/eksporter.sh [mac] [windows] [web]    (ingen val = alle)
set -eu
cd "$(dirname "$0")/.."
[ $# -gt 0 ] || set -- mac windows web

for target in "$@"; do
    case "$target" in
        mac) file=build/Snjofokk-mac.zip ;;
        windows) file=build/windows/Snjofokk.exe ;;
        web) file=build/web/index.html ;;
        *) echo "Ukjend utgåve: $target (vel mac, windows eller web)" >&2; exit 1 ;;
    esac
    mkdir -p "$(dirname "$file")"
    rm -f "$file"
    echo "Byggjer $target ..."
    godot --headless --export-release "$target" "$file"
    [ -s "$file" ] || { echo "Eksporten av $target feila" >&2; exit 1; }
    # Pakk mappene, så dei er klare til å delast.
    if [ "$target" != mac ]; then
        rm -f "build/Snjofokk-$target.zip"
        (cd "build/$target" && zip -qr "../Snjofokk-$target.zip" . -x '.*')
    fi
done
ls -lh build/*.zip
