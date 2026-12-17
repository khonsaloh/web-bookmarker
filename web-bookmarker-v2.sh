#!/bin/sh

# Browser-independent Web Bookmarker & Search Launcher (POSIX sh)

urlfile="${XDG_DATA_HOME:-$HOME/.local/share}/webbookmarks"
bakdir="${XDG_DATA_HOME:-$HOME/.local/share}/bak"
default_se='https://www.google.com/search?q='
#default_se='https://duckduckgo.com/?q='
#default_se='https://www.startpage.com/do/dsearch?query='

mkdir -p "${urlfile%/*}"
[ -f "$urlfile" ] || printf '# nombre | url\n' > "$urlfile"

# Auto-detect browser if $BROWSER is unset
browser="${BROWSER:-}"
if [ -z "$browser" ]; then
    for b in brave brave-browser firefox firefox-esr chromium google-chrome xdg-open; do
        if command -v "$b" >/dev/null 2>&1; then
            browser="$b"
            break
        fi
    done
fi

_notify() {
    printf '%s\n' "$1"
    command -v notify-send >/dev/null 2>&1 && notify-send "$1" 2>/dev/null
}

_open_url() {
    target="$1"
    [ -z "$target" ] && return
    if pidof -q "$browser" 2>/dev/null; then
        "$browser" "$target" >/dev/null 2>&1 &
    else
        setsid -f "$browser" "$target" >/dev/null 2>&1 || "$browser" "$target" >/dev/null 2>&1 &
    fi
}

help() {
    cat <<EOF
USO: ${0##*/} [OPCION]
  (sin opciones)  Abrir menu dmenu para lanzar marcador o buscar en la web
  -a              Anadir marcador nuevo
  -d              Eliminar entradas (multi-seleccion con fzf)
  -e              Editar archivo de marcadores
  -i              Importar marcadores desde Brave, Chromium, Chrome y Firefox
  -x              Exportar marcadores a HTML estandar (Netscape Bookmark File)
  -H              Buscar en historial reciente (Firefox / Brave / Chromium)
  -b              Crear copia de seguridad de los marcadores
  -h              Mostrar esta ayuda
EOF
}

import_bookmarks() {
    command -v awk >/dev/null 2>&1 || { printf 'Error: awk requerido.\n' >&2; exit 1; }
    tmp_imp=$(mktemp)
    trap 'rm -f "$tmp_imp"' EXIT

    # 1. Chromium-based browsers (JSON)
    if command -v jq >/dev/null 2>&1; then
        for candidate in             "$HOME/.config/BraveSoftware/Brave-Browser/Default/Bookmarks"             "$HOME/.config/chromium/Default/Bookmarks"             "$HOME/.config/google-chrome/Default/Bookmarks"; do
            if [ -f "$candidate" ]; then
                jq -r '
                    .roots[]
                    | recurse(.children?[]?)
                    | select(.type? == "url")
                    | "\(.name) | \(.url)"
                ' "$candidate" >> "$tmp_imp" 2>/dev/null
            fi
        done
    fi

    # 2. Firefox / Firefox-ESR (SQLite)
    if command -v sqlite3 >/dev/null 2>&1; then
        for db in             "$HOME"/.mozilla/firefox/*.default*/places.sqlite             "$HOME"/snap/firefox/common/.mozilla/firefox/*.default*/places.sqlite; do
            if [ -f "$db" ]; then
                tmp_db=$(mktemp)
                cp -f "$db" "$tmp_db" 2>/dev/null
                sqlite3 -separator ' | ' "$tmp_db"                     "SELECT COALESCE(NULLIF(b.title, ''), p.url), p.url
                     FROM moz_bookmarks b
                     JOIN moz_places p ON b.fk = p.id
                     WHERE b.type = 1 AND p.url LIKE 'http%';" >> "$tmp_imp" 2>/dev/null
                rm -f "$tmp_db"
            fi
        done
    fi

    if [ ! -s "$tmp_imp" ]; then
        _notify "No se encontraron marcadores nuevos para importar."
        return
    fi

    before=$(grep -cvE '^[[:space:]]*(#|$)' "$urlfile" 2>/dev/null || printf '0')

    # Merge avoiding duplicate URLs
    awk -F' \| ' '
    NR == FNR {
        if ($0 !~ /^[[:space:]]*(#|$)/ && NF >= 2) {
            url = $NF
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", url)
            seen[url] = 1
        }
        next
    }
    NF >= 2 {
        name = $1
        url = $NF
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", url)
        gsub(/\|/, "-", name)
        if (url ~ /^https?:\/\// && !seen[url]++) {
            printf "%s | %s\n", name, url
        }
    }' "$urlfile" "$tmp_imp" >> "$urlfile"

    after=$(grep -cvE '^[[:space:]]*(#|$)' "$urlfile" 2>/dev/null || printf '0')
    added=$((after - before))
    _notify "Importados $added marcadores nuevos (total: $after)."
}

export_bookmarks() {
    out_html="${1:-$HOME/bookmarks_export_$(date +%Y%m%d_%H%M%S).html}"

    {
        cat <<'HEADER'
<!DOCTYPE NETSCAPE-Bookmark-file-1>
<!-- This is an automatically generated file. It will be read and overwritten. DO NOT EDIT! -->
<META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
<TITLE>Bookmarks</TITLE>
<H1>Bookmarks</H1>
<DL><p>
    <DT><H3 ADD_DATE="0" LAST_MODIFIED="0" PERSONAL_TOOLBAR_FOLDER="true">Web Bookmarker</H3>
    <DL><p>
HEADER
        awk -F' \| ' '
        $0 !~ /^[[:space:]]*(#|$)/ && NF >= 2 {
            name = $1
            url = $NF
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", url)
            gsub(/&/, "\&amp;", name)
            gsub(/</, "\&lt;", name)
            gsub(/>/, "\&gt;", name)
            printf "        <DT><A HREF=\"%s\">%s</A>\n", url, name
        }' "$urlfile"
        cat <<'FOOTER'
    </DL><p>
</DL><p>
HEADER
    } > "$out_html"

    _notify "Marcadores exportados a: $out_html"
}

show_history() {
    command -v sqlite3 >/dev/null 2>&1 || { printf 'Error: sqlite3 requerido para el historial.\n' >&2; exit 1; }
    tmp_hist=$(mktemp)
    trap 'rm -f "$tmp_hist"' EXIT

    # Firefox history
    for db in         "$HOME"/.mozilla/firefox/*.default*/places.sqlite         "$HOME"/snap/firefox/common/.mozilla/firefox/*.default*/places.sqlite; do
        if [ -f "$db" ]; then
            tmp_db=$(mktemp)
            cp -f "$db" "$tmp_db" 2>/dev/null
            sqlite3 -separator ' | ' "$tmp_db"                 "SELECT COALESCE(NULLIF(title, ''), url), url FROM moz_places
                 WHERE url LIKE 'http%' ORDER BY last_visit_date DESC LIMIT 500;" >> "$tmp_hist" 2>/dev/null
            rm -f "$tmp_db"
        fi
    done

    # Chromium / Brave / Chrome history
    for db in         "$HOME/.config/BraveSoftware/Brave-Browser/Default/History"         "$HOME/.config/chromium/Default/History"         "$HOME/.config/google-chrome/Default/History"; do
        if [ -f "$db" ]; then
            tmp_db=$(mktemp)
            cp -f "$db" "$tmp_db" 2>/dev/null
            sqlite3 -separator ' | ' "$tmp_db"                 "SELECT COALESCE(NULLIF(title, ''), url), url FROM urls
                 WHERE url LIKE 'http%' ORDER BY last_visit_time DESC LIMIT 500;" >> "$tmp_hist" 2>/dev/null
            rm -f "$tmp_db"
        fi
    done

    [ ! -s "$tmp_hist" ] && { _notify "No se encontro historial disponible."; return; }

    sel=$(awk -F' \| ' '!seen[$NF]++ { printf "%-55.55s | %s\n", $1, $NF }' "$tmp_hist"         | dmenu -i -l 25 -sb '#898818' -fn 'Mono' -p 'historial web: ') || return

    url=$(printf '%s\n' "$sel" | awk -F' \| ' '{ print $NF }')
    _open_url "$url"
}

case "${1:-}" in
    -a)
        printf 'Nombre del marcador: ' && read -r nombre || exit 1
        printf 'URL: ' && read -r url || exit 1
        [ -z "$nombre" ] || [ -z "$url" ] && exit 1
        printf '%s | %s\n' "$nombre" "$url" >> "$urlfile"
        _notify "Anadido: $nombre"
        exit 0
        ;;
    -d)
        command -v fzf >/dev/null 2>&1 || { printf 'Error: fzf requerido.\n' >&2; exit 1; }
        to_del=$(grep -vE '^[[:space:]]*(#|$)' "$urlfile" | fzf --cycle --reverse --prompt='Eliminar marcador (Tab=multi): ' -m) || exit 0
        [ -z "$to_del" ] && exit 0
        tmp_clean=$(mktemp)
        awk '
        NR == FNR { del[$0] = 1; next }
        !del[$0] { print }
        ' - "$urlfile" <<EOF > "$tmp_clean"
$to_del
EOF
        mv -f "$tmp_clean" "$urlfile"
        _notify "Marcador(es) eliminado(s)."
        exit 0
        ;;
    -e)
        "${EDITOR:-vi}" "$urlfile" 2>/dev/null || xdg-open "$urlfile"
        exit 0
        ;;
    -i)
        import_bookmarks
        exit 0
        ;;
    -x)
        export_bookmarks "$2"
        exit 0
        ;;
    -H)
        show_history
        exit 0
        ;;
    -b)
        mkdir -p "$bakdir"
        dest_bak="$bakdir/webbookmarks.$(date +%Y%m%d_%H%M%S)"
        cp -f "$urlfile" "$dest_bak" && _notify "Backup guardado en $dest_bak"
        exit 0
        ;;
    -h|--help)
        help
        exit 0
        ;;
    -*)
        printf 'Opcion desconocida: %s\n' "$1" >&2
        help
        exit 1
        ;;
esac

# Default mode: display formatted bookmarks in dmenu (or search web if query doesn't match)
selection=$(awk -F' \| ' '
    $0 !~ /^[[:space:]]*(#|$)/ && NF >= 2 {
        name = $1
        url = $NF
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", url)
        printf "%-55.55s | %s\n", name, url
    }' "$urlfile" | dmenu -i -l 20 -sb '#898818' -fn 'Mono' -p 'marcadores web: ') || exit 0

[ -z "$selection" ] && exit 0

case "$selection" in
    *" | "*)
        url=$(printf '%s\n' "$selection" | awk -F' \| ' '{ print $NF }')
        _open_url "$url"
        ;;
    *)
        query=$(printf '%s' "$selection" | tr ' ' '+')
        _open_url "${default_se}${query}"
        ;;
esac
