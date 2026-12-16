#!/bin/sh
# Turns the real app icons into pixel-art tiles, locally: find the icon file,
# rasterise it, box-downscale to the pixel grid, cut the palette down, then blow
# it back up with no filtering so every block is a hard square.
#   usage: pixelate-icons.sh <out-dir> <grid> <id> <icon> [<id> <icon> ...]
# <icon> is an icon name ("foot") or an absolute file path.
# Prints "OK<TAB>id<TAB>path" per icon, "ERR<TAB>id<TAB>why" on failure.
set -eu

out_dir=${1:?output dir missing}
grid=${2:?grid missing}
shift 2

mkdir -p "$out_dir"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# One file index for the whole batch; the launcher has tens of icons, not thousands.
index="$work/index.txt"
# bfd (blood fd) took over from find: "" matches everything, the dirs follow.
bfd -H -I -t f -e png -e svg -e svgz '' \
    "$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons \
    /usr/local/share/icons /usr/share/pixmaps \
    /var/lib/flatpak/exports/share/icons /var/lib/snapd/desktop/icons \
    2>/dev/null > "$index" || true

# Biggest available raster, preferring vectors.
lookup() {
    name=$1
    case "$name" in
        /*) [ -f "$name" ] && { printf '%s' "$name"; return 0; }; ;;
    esac
    best=$(awk -v name="$name" '
        BEGIN { best = ""; top = -1; svg = "/" name ".svg"; png = "/" name ".png" }
        {
            line = $0
            if (index(line, svg)) {
                size = 100000
            } else if (index(line, png)) {
                size = 0
                if (match(line, /[0-9]+x[0-9]+/)) {
                    split(substr(line, RSTART, RLENGTH), parts, "x")
                    size = parts[1] + 0
                }
            } else {
                next
            }
            if (size > top) { top = size; best = line }
        }
        END { printf "%s", best }' "$index")
    printf '%s' "$best"
}

while [ $# -ge 2 ]; do
    id=$1
    src=$2
    shift 2

    safe=$(printf '%s' "$id" | tr -c 'A-Za-z0-9._-' '_')
    out="$out_dir/$safe.png"

    file=$(lookup "$src")
    if [ -z "$file" ]; then
        printf 'ERR\t%s\tиконка не найдена: %s\n' "$id" "$src"
        continue
    fi

    case "$file" in
        *.svg|*.svgz)
            if command -v rsvg-convert >/dev/null 2>&1; then
                rsvg-convert -w 512 -h 512 "$file" -o "$work/big.png" 2>/dev/null \
                    || magick "$file" -background none -resize 512x512 "$work/big.png" || {
                        printf 'ERR\t%s\tне читается svg\n' "$id"
                        continue
                    }
            else
                magick "$file" -background none -resize 512x512 "$work/big.png" || {
                    printf 'ERR\t%s\tне читается svg\n' "$id"
                    continue
                }
            fi
            ;;
        *)
            cp "$file" "$work/big.png"
            ;;
    esac

    if magick "$work/big.png" -background none -resize 512x512 \
        -gravity center -extent 512x512 \
        -filter Box -resize "${grid}x${grid}!" \
        -colors 16 -dither None \
        -filter point -resize "$((grid * 2))x$((grid * 2))" "$out" 2>/dev/null; then
        printf 'OK\t%s\t%s\n' "$id" "$out"
    else
        printf 'ERR\t%s\tошибка обработки\n' "$id"
    fi
done
