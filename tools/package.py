from pathlib import Path
import shutil,zipfile,hashlib,re
tools=Path(__file__).resolve().parent
here=tools.parent/'build'
def make(src,dest,portal=False):
 dest.mkdir(parents=True,exist_ok=True)
 for p in src.glob('index.*'):
  if p.name not in ('index.png','index.wasm','index.pck'):shutil.copy2(p,dest/p.name)
 # Serve standard WebAssembly so the browser can stream compilation and
 # the hosting server can negotiate gzip/Brotli through Content-Encoding.
 name='index.wasm'
 shutil.copy2(src/name,dest/name)
 pack=src/'index.pck'
 packname='data-'+hashlib.sha256(pack.read_bytes()).hexdigest()[:10]+'.pck'
 shutil.copy2(pack,dest/packname)
 js=dest/'index.js'
 s=js.read_text()
 fetch='return fetch(file).then(function (response)'
 if s.count(fetch)!=1: raise RuntimeError('Check file loader for this Godot template')
 s=s.replace(fetch,"return fetch(file.endsWith('.pck')?'"+packname+"':file).then(function (response)")
 # This single-threaded export draws a complete frame on the browser's
 # main canvas. Let requestAnimationFrame present it directly. The explicit
 # offscreen swap otherwise queries GL state and waits for the GPU every frame.
 swap='if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer){contextAttributes.renderViaOffscreenBackBuffer=true}'
 if s.count(swap)!=1: raise RuntimeError('Check WebGL swap path for this Godot template')
 s=s.replace(swap, 'if(typeof HTMLCanvasElement!=="undefined"&&canvas instanceof HTMLCanvasElement&&contextAttributes.majorVersion===2){contextAttributes.renderViaOffscreenBackBuffer=false;contextAttributes.preserveDrawingBuffer=false}else '+swap)
 # Keep text and input in the same pixel space. Cap large/high-DPI surfaces at 1600x900 equivalent.
 scale='const scale=GodotDisplayScreen.getPixelRatio();if(isFullscreen||wantsFullWindow)'
 if s.count(scale)!=1: raise RuntimeError('Check canvas sizing for this Godot template')
 s=s.replace(scale,scale.replace('GodotDisplayScreen.getPixelRatio()', 'Math.min(GodotDisplayScreen.getPixelRatio(),Math.sqrt(1440000/(window.innerWidth*window.innerHeight)))'))
 # WARBOUND uses linear tonemapping, a solid ambient color and no web shadow maps.
 # Godot 4.7 GLES3 compiles the generic area-light loop even for scenes without
 # area lights. Keep the sun and material-based Harbor reflections. Use Godot's own variant flags.
 submit='GLctx.shaderSource(GL.shaders[shader],source)'
 if s.count(submit)!=1: raise RuntimeError('Check GLES3 binding for this Godot template')
 flags=''.join('#ifndef '+f+'\n#define '+f+'\n#endif\n' for f in ('DISABLE_LIGHT_AREA','DISABLE_LIGHT_OMNI','DISABLE_LIGHT_SPOT','DISABLE_LIGHTMAP','SHADOWS_DISABLED'))
 s=s.replace(submit, "if(source.includes('#define MAX_FORWARD_LIGHTS') && source.startsWith('#version 300 es')){source=source.replace('#define USE_RADIANCE_MAP\\n','').replace('#define APPLY_TONEMAPPING\\n','');var split=source.indexOf('\\n')+1;source=source.slice(0,split)+"+repr(flags)+"+source.slice(split)}"+submit)
 # Use the small Godot-generated touch icon for browser tabs as well.
 if (dest/'index.apple-touch-icon.png').exists():
  shutil.copy2(dest/'index.apple-touch-icon.png',dest/'index.icon.png')
 js.write_text(s)
 html=dest/'index.html'
 s=re.sub(r'<img id="status-splash"[^>]*>','',html.read_text())
 s=s.replace('<progress id="status-progress"', '<img src="index.icon.png" alt=""><span>WARBOUND</span><progress id="status-progress"')
 s=s.replace('<script src="index.js"></script>',(tools/'loading.html').read_text()+'<script src="index.js"></script>')
 s=s.replace('</title>','</title>'+''.join('<link rel="preload" as="fetch" crossorigin href="'+x+'">' for x in [name,packname]))
 s=s.replace('<script src="index.js"></script>',((tools/'portal.html').read_text() if portal else '')+'<script src="index.js?v='+hashlib.sha256(js.read_bytes()).hexdigest()[:10]+'"></script>')
 html.write_text(s)
 return {name,packname,'index.html','index.js','index.icon.png','index.apple-touch-icon.png','index.audio.worklet.js','index.audio.position.worklet.js'}
def archive(folder,file,include=None):
 with zipfile.ZipFile(file,'w',zipfile.ZIP_DEFLATED,compresslevel=2) as z:
  for f in (folder.iterdir() if include is None else (folder/name for name in sorted(include))):
   if f.is_file() and not f.name.startswith('.'):z.write(f,f.name)
 with zipfile.ZipFile(file) as z:assert z.testzip() is None
if __name__=='__main__':
 for platform in ['itch','gamepix']:
  files=make(here/'public',here/platform,platform=='gamepix')
  archive(here/platform,here/('WARBOUND-'+platform+'.zip'),files)
 archive(tools.parent/'media',here/'WARBOUND-Media.zip')
