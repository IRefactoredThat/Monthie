#!/usr/bin/env bash
# Creates the app icons of all platforms from assets/icon. Needs resvg and ImageMagick:
#   nix shell nixpkgs#resvg nixpkgs#imagemagick -c scripts/icons.sh
set -euo pipefail
cd "$(dirname "$0")/.."

source=assets/icon
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT

sed 's/rx="0"/rx="200"/' "$source/icon.svg" > "$work/rounded.svg"
# macOS icons have a margin around them.
sed 's/rx="0"/rx="230"/; s/viewBox="0 0 1024 1024"/viewBox="-124 -124 1272 1272"/' \
  "$source/icon.svg" > "$work/macos.svg"

res=android/app/src/main/res
for density in mdpi:2 hdpi:3 xhdpi:4 xxhdpi:6 xxxhdpi:8; do
  folder=$res/mipmap-${density%:*}
  scale=${density#*:} # In halves, as hdpi is 1.5.
  resvg -w $((48 * scale / 2)) "$work/rounded.svg" "$folder/ic_launcher.png"
  resvg -w $((108 * scale / 2)) "$source/android_foreground.svg" "$folder/ic_launcher_foreground.png"
  resvg -w $((108 * scale / 2)) "$source/android_monochrome.svg" "$folder/ic_launcher_monochrome.png"
done

for file in ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png; do
  resvg -w "$(magick identify -format %w "$file")" "$source/icon.svg" "$work/ios.png"
  magick "$work/ios.png" -alpha off "PNG24:$file" # The App Store refuses transparency.
done

for size in 16 32 64 128 256 512 1024; do
  resvg -w $size "$work/macos.svg" "macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$size.png"
done

windows=()
for size in 16 20 24 32 40 48 64 256; do
  resvg -w $size "$work/rounded.svg" "$work/$size.png"
  windows+=("$work/$size.png")
done
magick "${windows[@]}" windows/runner/resources/app_icon.ico

resvg -w 256 "$work/rounded.svg" linux/runner/monthie.png
