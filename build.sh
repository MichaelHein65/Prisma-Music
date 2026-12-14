#!/bin/bash
set -eu
cd "$(dirname "$0")"
swift build -c release
app="Prisma.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp .build/release/Prisma "$app/MacOS/Prisma.new"
mv -f "$app/MacOS/Prisma.new" "$app/MacOS/Prisma"
cp Tools/Info.plist "$app/"
if [ ! -f Tools/Prisma.icns ]; then
 swift Tools/Icon.swift
 mkdir -p .build/Prisma.iconset
 for size in 16 32 128 256 512; do
  sips -z $size $size Tools/Icon.png --out ".build/Prisma.iconset/icon_${size}x${size}.png" >/dev/null
  sips -z $((size*2)) $((size*2)) Tools/Icon.png --out ".build/Prisma.iconset/icon_${size}x${size}@2x.png" >/dev/null
 done
 iconutil -c icns .build/Prisma.iconset -o Tools/Prisma.icns
fi
cp Tools/Prisma.icns "$app/Resources/"
codesign --force --sign - Prisma.app
