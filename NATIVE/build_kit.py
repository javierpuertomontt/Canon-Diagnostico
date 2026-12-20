"""Assemble the self-contained offline tool from local sources."""
import json
from pathlib import Path
import sys
root = Path(__file__).resolve().parent
def build():
    html = (root/'preparar.html').read_text(encoding='utf-8')
    js = (root/'kit.js').read_text(encoding='utf-8')
    lua = (root/'SX60FUNC.LUA').read_text(encoding='ascii')
    if html.count('/*KIT_SOURCE*/')!=1 or '</script' in js.lower():
        raise ValueError('Unexpected source delimiter')
    return html.replace('/*KIT_SOURCE*/', js+'\nconst LUA='+json.dumps(lua).replace('<',r'\u003c')+';')
if __name__=='__main__':
    if len(sys.argv)!=2 or Path(sys.argv[1]).name!='SX60_FUNC_Prueba_N04.html':
        raise SystemExit('Use: python3 NATIVE/build_kit.py SX60_FUNC_Prueba_N04.html')
    Path(sys.argv[1]).write_bytes(build().encode('utf-8'))
