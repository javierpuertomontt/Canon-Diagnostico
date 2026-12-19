import sys, unittest, struct
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from analyze_menu import BASE, SIZE, verify_state_sequence, check_rom, thumb_adr_near, verify_func_sequence
class Tests(unittest.TestCase):
    def test_wrong_size(self):
        with self.assertRaises(ValueError): check_rom(b"bad")
    def test_wrong_version(self):
        with self.assertRaises(ValueError): check_rom(bytes(SIZE))
    def test_wrong_crc(self):
        b=bytearray(SIZE); b[0x15c1f9:0x15c200]=b"GM1.00H"
        with self.assertRaisesRegex(ValueError,"CRC"): check_rom(b)
    def test_known_thumb_comparison(self):
        b=bytearray(0x300000)
        for a,words in [(0xfc2f55ec,[0x4cba,0x1d21,0x68a0,0x4288]),
                        (0xfc2f562a,[0xf7b8,0xfd88,0x60a0])]:
            struct.pack_into("<"+"H"*len(words),b,a-BASE,*words)
        struct.pack_into("<I",b,0xfc2f58d8-BASE,0xc238)
        s=verify_state_sequence(b)
        self.assertEqual(s["state_ram"],"0x0000C240")
        self.assertEqual(s["closed_value"],"0x0000C23C")
        self.assertEqual(s["producer_candidate"],"0xFC2AE13E")
        b[0xfc2f55f2-BASE]=0
        with self.assertRaises(ValueError): verify_state_sequence(b)
    def test_func_landmarks(self):
        # Minimal synthetic sparse fixture, no camera file required.
        b=bytearray(0x4d0000)
        def put(a,n,size=2):
            struct.pack_into("<H" if size==2 else "<I",b,a,n)
        def ldr(at,r,pool,value):
            offset=pool-((at+4)&~3)
            self.assertTrue(0<=offset<1024 and offset%4==0)
            put(at,0x4800+(r<<8)+offset//4)
            put(pool,value,4)
        for i,t in enumerate((0xfc2de933,0xfc2dea2f,0xfc2de94f,0xfc2de96b)):
            ldr(0x2deb48-i*2,i,0x2dec80-i*4,t)
        put(0x2deb4a,0xf8bdf1f0,4)
        ldr(0x4cecca,4,0x4cf07c,0x2d0380)
        put(0x4ceccc,0xc40f)
        for a,r in [(0x2de932,1),(0x2dea32,5),(0x2de954,0),(0x2de972,4)]:
            ldr(a,r,0x2dec64,0x27064)
        put(0x2de938,0x398c)
        put(0x2de3a8,0x26fd8,4)
        put(0x2de95a,0x1046f8a0,4)
        for a,n in [(0x2de98e,0x8020),(0x2de982,0x8061),(0x2de998,0x80a1),
                    (0x2deb3e,0x2823),(0x2deb7a,0x2923),(0x2de0e6,0x2c23),
                    (0x2df684,0x2c0e)]:
            put(a,n)
        put(0x2deb8c,0x1301eb01,4)
        put(0x2deb90,0x0023f846,4)
        ldr(0x2deb8a,6,0x2dec68,0x246124)
        ldr(0x2debd2,3,0x2dec70,0x246a70)
        ldr(0x2deb24,1,0x2dec70,0x246a70)
        self.assertEqual(verify_func_sequence(b)["option_candidate"],"0x000270AA")
        for addr in (0x2deb42,0x2deb4a,0x2dec64,0x2de982,0x2de95a,0x2deb7a,0x2dec70):
            b[addr]^=1
            with self.assertRaises(ValueError): verify_func_sequence(b)
            b[addr]^=1

    def test_adr(self):
        b=bytearray(128); struct.pack_into("<H",b,0,0xa103)
        self.assertEqual(list(thumb_adr_near(b,BASE+16)),[BASE])
if __name__=="__main__": unittest.main()
