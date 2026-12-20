from playwright.sync_api import sync_playwright
from pathlib import Path
import struct,zipfile,shutil,sys
def cfg(start=0,script=b'A/CHDK/SCRIPTS/OTHER.LUA'):
    fields=[(1,12954),(53,start),(54,script.ljust(100,b'\0')),(86,92),(220,9),(224,0),(999,0)]
    b=struct.pack('<II',0x33204741,1000)
    for k,v in fields:
        v=struct.pack('<I',v) if isinstance(v,int) else v
        b+=struct.pack('<HH',k,len(v))+v
    return b
with sync_playwright() as p:
    br=p.chromium.launch(executable_path=shutil.which('google-chrome') or shutil.which('chromium'))
    ctx=br.new_context(offline=True,viewport={'width':1320,'height':920},accept_downloads=True)
    page=ctx.new_page()
    page.set_default_timeout(4500)
    errors=[]
    page.on("pageerror",lambda m:errors.append(str(m)))
    page.on("console",lambda m:print(m.type,m.text[:120]) if m.type=='error' else None)
    page.goto(Path(sys.argv[1]).resolve().as_uri())
    assert page.locator('#download').is_disabled()
    def select(data):
        with page.expect_file_chooser() as chooser:page.locator('#pick').click()
        chooser.value.set_files({'name':'CCHDK4.CFG','mimeType':'application/octet-stream','buffer':data})
    select(cfg())
    page.wait_for_selector('#cfgMsg.ok')
    with page.expect_download() as download:page.locator('#download').click()
    d=download.value
    print(d.suggested_filename,d.failure())
    with zipfile.ZipFile(d.path()) as z:
        print(z.namelist(),z.testzip())
        assert len(z.namelist())==4 and not z.testzip()
        assert z.read('RESPALDO-PC/CCHDK4.CFG')==cfg()
        assert z.read('PRUEBA/CHDK/CCHDK4.CFG')==cfg(2,b'A/CHDK/SCRIPTS/SX60FUNC.LUA')
        assert z.read('PRUEBA/CHDK/SCRIPTS/SX60FUNC.LUA')==Path('NATIVE/SX60FUNC.LUA').read_bytes()
        guide=z.read('LEEME.txt').decode('utf-8-sig')
        assert all(v in guide for v in ['FUNC./SET','CCHDK4.CFG','UF4001.LOG','SX60FUNC.LUA','Error tarjeta memoria','RESPALDO-PC'])
    select(cfg()[:-2]);page.wait_for_selector('#cfgMsg.error')
    assert page.locator('#download').is_disabled()
    hdr='SX60HS FUNC N0.4\nSTAGE START\nSTAGE TRACE\nms,state,pending,item,row,group,option,keys,mode,general,format,size,quality\n'
    log=hdr+''.join(f'{i*50},0,1,3,2,6,2,{k},32773,0,1,0,2\n' for i,k in enumerate([1,0,2,0,16,0,1]))+'END count=7 reason=time\n'
    page.locator('#log').set_input_files({'name':'UF4001.LOG','mimeType':'text/plain','buffer':log.encode()})
    page.wait_for_selector('#logMsg.ok')
    print(page.locator('#logMsg').inner_text())
    page.locator('#log').set_input_files({'name':'UF4001.LOG','mimeType':'text/plain','buffer':b'SX60HS FUNC N0.4\nSTAGE START\nEND count=0 reason=identity'})
    page.wait_for_function("document.getElementById('logMsg').textContent.includes('identity')")
    for w in (1440,820,390,320):
        page.set_viewport_size({'width':w,'height':820})
        assert page.evaluate('document.documentElement.scrollWidth')<=w
    assert not errors,errors
    br.close()
