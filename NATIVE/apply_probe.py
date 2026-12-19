#!/usr/bin/env python3
"""Apply only to locally checked-out, exact CHDK 1.6.1 revision 6355."""
import argparse
from pathlib import Path
import re
import subprocess
import shutil

here=Path(__file__).resolve().parent
def apply(source):
    revision=subprocess.check_output(["svn","info","--show-item","revision",str(source)],text=True).strip()
    if revision!="6355":
        raise ValueError("Exact SVN revision 6355 required; found "+revision)
    version=(source/"version.inc").read_text()
    if not re.search(r"(?m)^\s*BUILD_NUMBER\s*:?=\s*1\.6\.1\s*$",version):
        raise ValueError("Expected CHDK 1.6.1")
    stubs=(source/"platform/sx60hs/sub/100h/stubs_entry.S").read_text().lower()
    if not re.search(r"def\(canon_menu_active\s*,\s*0x0000c240\)",stubs):
        raise ValueError("Expected SX60HS/100h symbol missing")
    crc=(source/"platform/sx60hs/sub/100h/firmware_crc_data.h").read_text().lower()
    for x in ("48b8905b","8b847cf2","568e698c","91e51fd1","gm1.00h"):
        if x not in crc: raise ValueError("Incompatible reference CRC metadata")
    main=source/"core/main.c"; old=main.read_text()
    includes='#include "kbd_common.h"'
    startup='    shooting_init();'
    poll='        mode_get();'
    for marker in (includes,startup,poll):
        if old.count(marker)!=1: raise ValueError("Unexpected CHDK core structure: "+marker)
    if "ultra_menu_" in old: raise ValueError("Already modified")
    # The source itself enforces that the global symbol is at the expected
    # address before reading. Never change stubs or any Canon firmware blob.
    new=old.replace(includes,includes+'\n#include "ultra_probe_chdk.h"')
    new=new.replace(startup,startup+'\n    ultra_menu_start();')
    new=new.replace(poll,poll+'\n        ultra_menu_poll();')
    shutil.copyfile(here/"probe_logic.h",source/"core/ultra_probe_logic.h")
    shutil.copyfile(here/"probe_chdk.h",source/"core/ultra_probe_chdk.h")
    main.write_text(new)
    print("Applied passive probe to CHDK 1.6.1 r6355; target sx60hs/100h ONLY")

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("source",type=Path)
    args=p.parse_args()
    try: apply(args.source)
    except (ValueError,OSError,subprocess.CalledProcessError) as e: p.exit(2,f"Refused: {e}\n")
