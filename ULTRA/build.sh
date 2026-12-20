#!/bin/sh
set -eu
src=chdk-src
pin=cc5012cda189a364418ff5d903bb13256234efe6
git config --global --add safe.directory "$(pwd)/$src"
test "$(git -C "$src" rev-parse HEAD)" = "$pin"
test -z "$(git -C "$src" status --porcelain)"
grep -Fq GM1.00H "$src/platform/sx60hs/sub/100h/firmware_crc_data.h"
git -C "$src" apply ../ULTRA/chdk.patch
cp ULTRA/ultra_ui.h "$src/core/"
mkdir -p "$src/bin" "$src/CHDK/MODULES" dist/SD
cc -std=c99 -Wall -Werror -I"$src/include" ULTRA/test_ui.c -o "$src/bin/test_ui"
"$src/bin/test_ui" > dist/vista-previa.svg
export SOURCE_DATE_EPOCH=$(git -C "$src" show -s --format=%ct HEAD)
make -C "$src" PLATFORM=sx60hs PLATFORMSUB=100h fir
test -s "$src/bin/DISKBOOT.BIN"
grep -aFq 'SX60 Ultra  V1.0' "$src/platform/sx60hs/sub/100h/main.elf"
cp "$src/bin/DISKBOOT.BIN" dist/SD/
mkdir -p dist/SD/SX60/MODULES
cp "$src/CHDK/MODULES/fwcrc.flt" dist/SD/SX60/MODULES/FWCRC.FLT
cp "$src/COPYING" dist/
(cd dist && sha256sum SD/DISKBOOT.BIN SD/SX60/MODULES/FWCRC.FLT > SHA256SUMS && sha256sum -c SHA256SUMS)
