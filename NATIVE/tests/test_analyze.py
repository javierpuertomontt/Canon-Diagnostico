import sys, unittest, struct
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from analyze_menu import BASE, SIZE, verify_state_sequence, check_rom, thumb_adr_near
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
    def test_adr(self):
        b=bytearray(128); struct.pack_into("<H",b,0,0xa103)
        self.assertEqual(list(thumb_adr_near(b,BASE+16)),[BASE])
if __name__=="__main__": unittest.main()
