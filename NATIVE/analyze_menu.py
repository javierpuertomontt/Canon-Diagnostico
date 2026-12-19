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

def thumb_bl(data,call):
    first,second=u16(data,call),u16(data,call+2)
    if first&0xF800!=0xF000 or second&0xD000!=0xD000:
        raise ValueError("Expected Thumb BL")
    s=(first>>10)&1
    j1=(second>>13)&1
    j2=(second>>11)&1
    i1=1^(j1^s); i2=1^(j2^s)
    imm=(s<<24)|(i1<<23)|(i2<<22)|((first&1023)<<12)|((second&2047)<<1)
    if s: imm-=1<<25
    return call+4+imm


def literal(data,at,reg):
    op=u16(data,at)
    if op>>8!=0x48+reg:
        raise ValueError(f"Expected Thumb literal load at {hx(at)}")
    return u32(data,((at+4)&~3)+4*(op&255))

def verify_func_sequence(data):
    """Cross-check independent references to FUNC. without invoking any code."""
    def expect(actual,wanted,label):
        if actual!=wanted:
            raise ValueError(f"Unexpected FUNC. {label}")
    # The setup code loads r3,r2,r1,r0 and passes all four to a single store.
    callbacks=[literal(data,0xFC2DEB48-2*r,r) for r in range(4)]
    expect(callbacks,[0xFC2DE933,0xFC2DEA2F,0xFC2DE94F,0xFC2DE96B],"callbacks")
    store=thumb_bl(data,0xFC2DEB4A)
    expect(store,0xFC4CECC8,"registration target")
    expect(u16(data,store+4),0xC40F,"STM r4!,r0-r3")
    expect(literal(data,store+2,4),0x2D0380,"callback slots")
    # Independently decode the same root for the state, reset, option and navigation routines.
    root=literal(data,callbacks[0]-1,1)
    expect(root,0x27064,"panel root")
    for addr,reg in [(0xFC2DEA32,5),(0xFC2DE954,0),(0xFC2DE972,4)]:
        expect(literal(data,addr,reg),root,"shared panel root")
    expect(u16(data,0xFC2DE938),0x398C,"state offset")
    expect(u32(data,0xFC2DE3A8),root-140,"state base")
    expect(u32(data,0xFC2DE95A),0x1046F8A0,"option store")
    expect([u16(data,a) for a in (0xFC2DE98E,0xFC2DE982,0xFC2DE998)],
           [0x8020,0x8061,0x80A1],"item, row and group stores")
    # The same 35-id bound appears in initialization, registration and lookup.
    for addr,reg in [(0xFC2DEB3E,0),(0xFC2DEB7A,1),(0xFC2DE0E6,4)]:
        expect(u16(data,addr),0x2823+(reg<<8),"identifier bound")
    expect(u16(data,0xFC2DF684),0x2C0E,"position loop")
    expect(u32(data,0xFC2DEB8C),0x1301EB01,"index times 17")
    expect(u32(data,0xFC2DEB90),0x0023F846,"index times four")
    table=literal(data,0xFC2DEB8A,6)
    pairs=literal(data,0xFC2DEBD2,3)
    expect(table,0x246124,"descriptor table")
    expect(pairs,table+35*68,"descriptor extent")
    expect(literal(data,0xFC2DEB24,1),pairs,"pair table")
    return {"callbacks":len(callbacks),"descriptor_count":35,"descriptor_bytes":68,
            "position_loop_bound":14,"state_candidate":hx(root-140),
            "item_candidate":hx(root),"row_candidate":hx(root+2),
            "group_candidate":hx(root+4),"option_candidate":hx(root+70),
            "note":"Static relationships only. Physical row and option mapping unverified."}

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
    if u16(data,call+4)!=0x60A0:
        raise ValueError("Native menu producer signature absent")
    dest=thumb_bl(data,call)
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
            "func":verify_func_sequence(data),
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
        print("FUNC.",report["func"])
        print("Native menu landmarks:",len(report["menu_landmarks"]))
        for item in report["menu_landmarks"]:
            print(item["name"],item["address"],"ptr",len(item["aligned_pointer_refs"]),
                  "ADR16",len(item["thumb_adr16_candidates"]))
        print(report["note"])

if __name__=="__main__": main()
