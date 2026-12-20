#!/bin/sh
set -eu

bindir="${PREFIX:-$HOME/.local}/bin"
cfgdir="${XDG_CONFIG_HOME:-$HOME/.config}/webbookmarker"
datadir="${XDG_DATA_HOME:-$HOME/.local/share}/webbookmarker"

printf 'Instalando Web Bookmarker...\n'

mkdir -p "$bindir" "$cfgdir" "$datadir"

if [ ! -f "./webbookmarker.sh" ]; then
    printf 'Error: Ejecuta este instalador desde el directorio del repositorio.\n' >&2
    exit 1
fi

cp -f "./webbookmarker.sh" "$bindir/webbookmarker"
chmod 755 "$bindir/webbookmarker"

if [ ! -f "$cfgdir/config" ] && [ -f "./config.example" ]; then
    cp "./config.example" "$cfgdir/config"
    printf ' -> Creada configuracion en %s/config\n' "$cfgdir"
fi

if [ ! -f "$datadir/webbookmarks.tsv" ] && [ -f "./webbookmarks.example.tsv" ]; then
    cp "./webbookmarks.example.tsv" "$datadir/webbookmarks.tsv"
    printf ' -> Creados marcadores de ejemplo en %s/webbookmarks.tsv\n' "$datadir"
fi

printf 'Instalacion completada en %s/webbookmarker\n' "$bindir"
case ":$PATH:" in
    *":$bindir:"*) ;;
    *) printf 'AVISO: %s no esta en tu $PATH. Anadelo a tu ~/.profile o ~/.bashrc.\n' "$bindir" ;;
esac
