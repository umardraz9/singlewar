"""Make a disposable Godot 4.7 web project. Original art and desktop imports stay intact."""
import argparse
from pathlib import Path
import re
import shutil
import struct
import subprocess
from package import make, archive

ROOT = Path(__file__).resolve().parents[1]
# Small animated cells are drawn at 40-160px. Keep at least 300px per hero.
# Keep full-size backgrounds, commander portraits, bosses and UI.
LIMITS = {
    'battle/casts.png': 1024, 'battle/pounce.png': 1024,
    'battle/relay.png': 1024, 'battle/vanguard.png': 960,
    'battle/armory.png': 960, 'battle/burst.png': 960,
    'battle/heroes.png': 1152, 'battle/captain.png': 1152,
    'battle/medic.png': 1152, 'battle/scout.png': 1152,
    'battle/deck.png': 1024, 'scenery/roadside/flags.png': 960,
    'scenery/roadside/lights.png': 960,
    **{f'battle/elite_v{i}.png': 1024 for i in (1,2,3)},
}
def stage(out):
    out.mkdir(parents=True,exist_ok=True)
    for p in ROOT.iterdir():
        if p.is_file() and p.suffix in {'.gd','.uid','.gdshader','.godot','.tscn','.cfg','.json','.import','.png'}:
            shutil.copy2(p,out/p.name)
    for name in ('battle','ui','audio','scenery'):
        shutil.copytree(ROOT/name,out/name,dirs_exist_ok=True)
    tune_textures(out)

def tune_textures(out):
    for p in out.rglob('*.png.import'):
        key=p.relative_to(out).as_posix().removesuffix('.import')
        limit=LIMITS.get(key,0)
        if key=='ui/warbound-icon.png': limit=192
        if key=='ui/warbound-logo.png': limit=1024
        if key.startswith('scenery/') or key=='sunscar_backdrop.png': limit=limit or 1536
        data=p.read_text(encoding="utf8").replace('compress/mode=0','compress/mode=1')
        q='0.88' if key.startswith('ui/') or key in LIMITS else '0.83'
        data=re.sub(r'compress/lossy_quality=.*','compress/lossy_quality='+q,data)
        data=re.sub('process/size_limit=.*','process/size_limit='+str(limit),data)
        if key=='ui/warbound-logo.png':
            data=data.replace('mipmaps/generate=false','mipmaps/generate=true')
        p.write_text(data,encoding="utf8")
    p=out/'export_presets.cfg'
    p.write_text(p.read_text().replace('sunscar_helicopter.png"','sunscar_helicopter.png,ui/title.png,ui/lobby.png,battle/pads.png"'))

def register_atlases(out):
    # Godot GST2 v1 keeps the logical drawing dimensions separate from the
    # encoded image. Restore source coordinates for sprite regions and UVs.
    for key,limit in LIMITS.items():
        src=out/key
        dims=struct.unpack_from('>II',src.read_bytes(),16)
        ref=re.search(r'^path="res://([^"]+\.ctex)"',Path(str(src)+'.import').read_text(),re.M)
        if not ref: raise ValueError('Unexpected import format '+key)
        tex=(out/ref[1]).resolve()
        if not tex.is_relative_to((out/'.godot/imported').resolve()): raise ValueError(tex)
        with tex.open('r+b') as f:
            header=f.read(52)
            if header[:8]!=b'GST2\x01\x00\x00\x00' or max(struct.unpack_from('<HH',header,40))!=limit:
                raise ValueError('Check Godot import version/size for '+key)
            f.seek(8)
            f.write(struct.pack('<II',*dims))

if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('godot')
    cli.add_argument('--review',action='store_true')
    args=cli.parse_args()
    build=ROOT/'build'
    out=build/'web-stage'
    stage(out)
    def godot(*flags):
        result=subprocess.run([args.godot,'--headless','--path',str(out),*flags],
                              check=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        errors=[line for line in result.stdout.splitlines() if b'ERROR:' in line]
        if errors: raise RuntimeError(b'\n'.join(errors).decode('utf8','replace'))
    godot('--import')
    register_atlases(out)
    raw=build/('review' if args.review else 'public')
    raw.mkdir(exist_ok=True)
    godot('--export-release','Review Web' if args.review else 'Web',str(raw/'index.html'))
    if args.review:
        make(raw,build/'review-platforms/web')
    else:
        files=make(raw,build/'web')
        archive(build/'web',build/'WARBOUND-Web.zip',files)
