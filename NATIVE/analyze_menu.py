#!/usr/bin/env python3
"""Local read-only SX60HS/GM1.00H analysis. Never writes or uploads the ROM."""
import argparse
import json
import struct
import zlib
from pathlib import Path

BASE = 0xFC000000
SIZE = 0x2000000
CRC = [(0xFC020000,0x55BEA8,0x48B8905B),
       (0xFC57C0D0,0x4FC8C,0x8B847CF2),
       (0xFCAD2AF0,0x112388,0x568E698C),
       (0xFCCEC5A8,0x570B0,0x91E51FD1)]
NAMES = ("RecMenu.c","RecMyMenu.c","MenuContainer.c","MenuContainerWithoutTab.c",
         "BaseMenu.c","MenuTab.c","MenuItemList.c","RecMenuItem.c",
         "MyMenuRegist.c","MyMenuSort.c","SetupMenu.c","StandardMenu.c",
         "RecFuncMenu.c","PlayMenu.c","MenuNavi","Menu Container","RecMyMenu",
         "MyMenuSettingMenu","MyMenuRegistMenu","MyMenuSortMenu")
def hx(n): return f"0x{n:08X}"

def u16(data, addr): return struct.unpack_from("<H",data,addr-BASE)[0]
def u32(data, addr): return struct.unpack_from("<I",data,addr-BASE)[0]

def check_rom(data):
    if len(data)!=SIZE:
        raise ValueError(f"Expected 32 MiB, got {len(data)} bytes")
    if data[0x15C1F9:0x15C200]!=b"GM1.00H":
        raise ValueError("Version is not GM1.00H")
    for addr, length, expected in CRC:
        if zlib.crc32(data[addr-BASE:addr-BASE+length])!=expected:
            raise ValueError(f"CRC mismatch {hx(addr)}")

def occurrences(data, pattern, start=0, end=None):
    end=len(data) if end is None else end
    p=data.find(pattern,start,end)
    while p!=-1:
        yield p
        p=data.find(pattern,p+1,end)

def thumb_adr_near(data, target):
    # Thumb T1 ADR, Rd = Align(PC,4) + imm8*4. A 16-bit match is only
    # a possible code reference until disassembled in context.
    lo=max(BASE,target-1032)
    hi=min(BASE+len(data)-2,target+4)
    for addr in range(lo+(lo&1),hi,2):
        op=u16(data,addr)
        if op&0xF800==0xA000 and ((addr+4)&~3)+(op&255)*4==target:
            yield addr

def direct_ptrs(data, target):
    return [BASE+p for p in occurrences(data,struct.pack("<I",target))
            if p%4==0]

def verify_state_sequence(data):
    # Decode, rather than guess, the small known Thumb sequence from 100h.
    # LDR r4,[pc,#imm]; ADDS r1,r4,#4; LDR r0,[r4,#8]; CMP r0,r1.
    addr=0xFC2F55EC
    op=u16(data,addr)
    if op&0xFF00!=0x4C00 or [u16(data,addr+i) for i in (2,4,6)]!=[0x1D21,0x68A0,0x4288]:
        raise ValueError("Native state comparison signature does not match")
    pool=((addr+4)&~3)+(op&255)*4
    root=u32(data,pool)
    if root!=0xC238:
        raise ValueError("Unexpected state base")
    # BL at 0xfc2f562a followed by STR r0,[r4,#8]; this is a static
    # candidate producer of the value, not a callable API.
    call=0xFC2F562A
    first,second=u16(data,call),u16(data,call+2)
    if first&0xF800!=0xF000 or second&0xD000!=0xD000 or u16(data,call+4)!=0x60A0:
        raise ValueError("Native menu producer signature absent")
    s=(first>>10)&1
    j1=(second>>13)&1
    j2=(second>>11)&1
    i1=1^(j1^s); i2=1^(j2^s)
    imm=(s<<24)|(i1<<23)|(i2<<22)|((first&1023)<<12)|((second&2047)<<1)
    if s: imm-=1<<25
    dest=call+4+imm
    return {"comparison_rom":hx(addr+6),"literal_pool":hx(pool),"state_ram":hx(root+8),
            "closed_value":hx(root+4),"producer_candidate":hx(dest),
            "store_rom":hx(call+4),
            "confidence":"static confirmation of same state comparison used by CHDK; producer ABI UNKNOWN"}

def analyze(data):
    check_rom(data)
    names=[]
    for label in NAMES:
        for pos in occurrences(data,label.encode()+b"\0"):
            # Avoid partial match inside a longer identifier.
            if pos and chr(data[pos-1]).isalnum() and data[pos-1]<128: continue
            addr=BASE+pos
            names.append({"name":label,"address":hx(addr),
                          "aligned_pointer_refs":[hx(a) for a in direct_ptrs(data,addr)],
                          "thumb_adr16_candidates":[hx(a) for a in thumb_adr_near(data,addr)]})
    return {"model":"SX60HS","firmware":"GM1.00H","bytes":len(data),
            "reference_crc_matches":4,"state":verify_state_sequence(data),
            "menu_landmarks":names,"note":"Names and candidate xrefs are not proof of a registration API. No ROM modified."}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("rom",type=Path,help="Private final BIN, local only")
    p.add_argument("--json",action="store_true",help="Print JSON instead of summary")
    args=p.parse_args()
    try: report=analyze(args.rom.read_bytes())
    except (OSError,ValueError,struct.error) as e: p.exit(2,f"Rejected: {e}\n")
    if args.json: print(json.dumps(report,indent=2,ensure_ascii=False))
    else:
        print("SX60HS GM1.00H: 32 MiB; 4/4 CRC matches")
        for key,value in report["state"].items(): print(f"{key}: {value}")
        print("Native menu landmarks:",len(report["menu_landmarks"]))
        for item in report["menu_landmarks"]:
            print(item["name"],item["address"],"ptr",len(item["aligned_pointer_refs"]),
                  "ADR16",len(item["thumb_adr16_candidates"]))
        print(report["note"])

if __name__=="__main__": main()
