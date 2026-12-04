#!/usr/bin/env bash

# requires imagemagick(-full) >= 7.1.2

set -eu

mkdir -p output/client output/web output/tmp

colours=('purple' 'pink' 'red' 'bronze' 'silver' 'gold' 'blue' 'grey' 'green')
offset='+10+4'

check_dimensions() {
    local file_path="$1"
    width=$(sed -nE 's/<svg.+width="([^"]+)".*/\1/p' "$file_path")
    height=$(sed -nE 's/<svg.+height="([^"]+)".*/\1/p' "$file_path")
    view_box=$(sed -nE 's/<svg.+viewBox="([^"]+)".*/\1/p' "$file_path")
    if [[ "$width" != "388" ]]; then
        echo "'width' attribute of $file_path must be 388, was '$width'"
        error=
    fi
    if [[ "$height" != "420" ]]; then
        echo "'height' attribute of $file_path must be 420, was '$height'"
        error=
    fi
    if [[ "$view_box" != "0 0 388 420" ]]; then
        echo "'viewBox' attribute of $file_path must be '0 0 388 420', was '$view_box'"
        error=
    fi
}

prepare_base() {
    local base_colour="$1"
    magick -background none "base/medal-$base_colour.svg" $"output/tmp/client-$base_colour.png"
    magick base/dropshadow.png -resize 408x439 -background none "base/medal-$base_colour.svg" -geometry "$offset" -composite "output/tmp/web-$base_colour.png"
}

render_medal() {
    local base_colour="$1"
    local file_path="$2"
    file=$(basename "$file_path")
    magick "output/tmp/client-$base_colour.png" -background none "$file_path" -composite -resize 385x417 "output/client/${file%.*}@2x.png"
    magick "output/tmp/client-$base_colour.png" -background none "$file_path" -composite -resize 193x209 "output/client/${file%.*}.png"
    magick "output/tmp/web-$base_colour.png" -background none "$file_path" -geometry "$offset" -composite -resize 248x248 "output/web/${file%.*}@2x.png"
    magick "output/tmp/web-$base_colour.png" -background none "$file_path" -geometry "$offset" -composite -resize 111x119 "output/web/${file%.*}.png"
}

if [ $# -gt 0 ]; then
    file_path="$1"
    if [ ! -f "$file_path" ]; then
        echo "error: file not found: $file_path" >&2
        exit 1
    fi
    base_colour=$(basename "$(dirname "$file_path")")
    echo "Checking svg dimensions..."
    check_dimensions "base/medal-$base_colour.svg"
    check_dimensions "$file_path"
    if [[ -v error ]]; then
        exit 1
    fi
    echo "Processing medal: $file_path"
    prepare_base "$base_colour"
    render_medal "$base_colour" "$file_path"
else
    echo "Checking svg dimensions..."
    for base_colour in "${colours[@]}"; do
        check_dimensions "base/medal-$base_colour.svg"
        for file_path in "$base_colour"/*.svg; do
            check_dimensions "$file_path"
        done
    done
    if [[ -v error ]]; then
        exit 1
    fi
    for base_colour in "${colours[@]}"; do
        echo "Processing $base_colour medals..."
        prepare_base "$base_colour"
        for file_path in "$base_colour"/*.svg; do
            echo "* $file_path"
            render_medal "$base_colour" "$file_path"
        done
    done
fi

rm -r output/tmp
