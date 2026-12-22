from pathlib import Path
import shutil,gzip,zipfile,hashlib,re
tools=Path(__file__).resolve().parent
here=tools.parent/'build'
def make(src,dest,portal=False):
 dest.mkdir(parents=True,exist_ok=True)
 for p in src.glob('index.*'):
  if p.name not in ('index.png','index.wasm','index.pck'):shutil.copy2(p,dest/p.name)
 raw=(src/'index.wasm').read_bytes()
 name='engine-'+hashlib.sha256(raw).hexdigest()[:10]+'.bin'
 (dest/name).write_bytes(gzip.compress(raw,compresslevel=5,mtime=0))
 pack=src/'index.pck'
 packname='data-'+hashlib.sha256(pack.read_bytes()).hexdigest()[:10]+'.pck'
 shutil.copy2(pack,dest/packname)
 js=dest/'index.js'
 s=js.read_text()
 a=s.index('return fetch(file).then(function (response)')
 b=s.index('return tr.arrayBuffer();',a)
 s=s[:a]+"""const binary=file.endsWith('.wasm');
        return fetch(binary?'"""+name+"""':file.endsWith('.pck')?'"""+packname+"""':file).then(function(response){
            if(!response.ok) throw Error('Load failed: '+file);
            if(binary) {
                const decoded=response.body.pipeThrough(new DecompressionStream('gzip'));
                response=new Response(decoded,{headers:{'Content-Type':'application/wasm'}});
            }
            const tr=getTrackedResponse(response,tracker[file]);
            if(raw)return tr;
            """+s[b:]
 s=s.replace('const scale=GodotDisplayScreen.getPixelRatio();if(isFullscreen||wantsFullWindow)','const scale=Math.min(GodotDisplayScreen.getPixelRatio(),Math.sqrt(575000/(window.innerWidth*window.innerHeight)));if(isFullscreen||wantsFullWindow)')
 js.write_text(s)
 html=dest/'index.html'
 s=re.sub(r'<img id="status-splash"[^>]*>','',html.read_text())
 s=s.replace('<title>Signal Run</title>','<title>Signal Run</title>'+''.join('<link rel="preload" as="fetch" crossorigin href="'+x+'">' for x in [name,packname]))
 s=s.replace('<script src="index.js"></script>',((tools/'portal.html').read_text() if portal else '')+'<script src="index.js?v='+hashlib.sha256(js.read_bytes()).hexdigest()[:10]+'"></script>')
 html.write_text(s)
def archive(folder,file):
 with zipfile.ZipFile(file,'w',zipfile.ZIP_DEFLATED,compresslevel=2) as z:
  for f in folder.iterdir():
   if f.is_file() and not f.name.startswith('.'):z.write(f,f.name)
 with zipfile.ZipFile(file) as z:assert z.testzip() is None
if __name__=='__main__':
 for platform in ['itch','gamepix']:
  make(here/('review' if platform=='local' else 'public'),here/platform,platform=='gamepix')
  if platform!='local':archive(here/platform,here/('Signal-Run-'+platform+'.zip'))
 archive(tools.parent/'media',here/'Signal-Run-Media.zip')
