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
mkdir -p "$src/bin" dist/SD
make -C "$src" PLATFORM=sx60hs PLATFORMSUB=100h fir
test -s "$src/bin/DISKBOOT.BIN"
grep -aFq 'SX60 Ultra  V1.0' "$src/platform/sx60hs/sub/100h/main.elf"
cp "$src/bin/DISKBOOT.BIN" dist/SD/
cp "$src/COPYING" dist/
(cd dist && sha256sum SD/DISKBOOT.BIN > SHA256SUMS && sha256sum -c SHA256SUMS)
