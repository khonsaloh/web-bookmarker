# Web Bookmarker & Search Launcher

Un lanzador minimalista de marcadores web y busquedas escrito en **POSIX `sh` puro** (`#!/bin/sh`), sin dependencias pesadas y orientado al uso rapido por teclado mediante `dmenu` (o `rofi`/`wofi`/`fuzzel`) y `fzf`.

##
<p align="center">
<img src="./assets/hola.gif" alt="sample" width="100%">>
</p>

## Caracteristicas

- **Arranque instantaneo (~2 ms):** Procesamiento en un solo paso con `awk` y expansiones nativas de shell.
- **Almacenamiento TSV limpio:** Guarda `titulo\turl` en texto plano (`~/.local/share/webbookmarker/webbookmarks.tsv`), respetando barras verticales (`|`) en los titulos.
- **Bangs de busqueda:** Escribe `!g`, `!ddg`, `!yt`, `!gh` o `!w` directamente en el menu para buscar en Google, DuckDuckGo, YouTube, GitHub o Wikipedia.
- **Importacion y exportacion estandar:** Importa directamente desde Brave, Chromium, Google Chrome, Firefox o desde cualquier archivo `.html` (Netscape Bookmark File) con `-i [archivo]`, y exporta con `-x`.
- **Historial reciente:** Consulta y abre las ultimas 500 URLs visitadas en tus navegadores con `-H`.
- **Sincronizacion Git opcional:** Enlaza un repositorio privado con `-s <url_repo>` una sola vez y el script sincronizara cambios en segundo plano automaticamente.

## Instalacion rapida

### Opcion 1: Usando `make`
```sh
make install
```
*(Por defecto instala en `~/.local/bin/webbookmarker` y crea el archivo de configuracion de ejemplo en `~/.config/webbookmarker/config` si no existe).*

### Opcion 2: Script instalador
```sh
chmod +x install.sh
./install.sh
```

## Uso

| Comando | Accion |
| :--- | :--- |
| `webbookmarker` | Abre `dmenu` con tus marcadores o lanza una busqueda web |
| `webbookmarker -a` | Anade un nuevo marcador interactivamente |
| `webbookmarker -d` | Elimina marcadores con seleccion multiple en `fzf` |
| `webbookmarker -e` | Abre `webbookmarks.tsv` en `$EDITOR` |
| `webbookmarker -i` | Importa marcadores desde navegadores locales |
| `webbookmarker -i file.html` | Importa marcadores desde un HTML estandar |
| `webbookmarker -x [ruta]` | Exporta marcadores a formato HTML estandar |
| `webbookmarker -H` | Busca en el historial reciente de tus navegadores |
| `webbookmarker -s [url_repo]` | Inicializa o fuerza sincronizacion con Git |
| `webbookmarker -b` | Crea una copia de seguridad con fecha y hora |

## Dependencias

- **Requeridas:** POSIX `sh`, `awk`, `dmenu` (o cualquier menu compatible con `-dmenu`).
- **Opcionales:** `fzf` (para `-d`), `sqlite3` (para importar/historial de Firefox), `jq` (para importar de Chromium y codificacion URL rapida), `git` (para sincronizacion), `notify-send` (notificaciones de escritorio).

## Licencia

MIT
