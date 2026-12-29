"""Build desktop packages in an isolated project. GODOT and TEMPLATES can be overridden."""
from pathlib import Path
import os, sys, shutil, subprocess, platform

base=Path(__file__).resolve().parents[1]
os.chdir(base)
output=base/'release'
kit=base.parent.parent/'.devkit'
engine=Path(os.environ.get('GODOT',kit/'Godot.app/Contents/MacOS/Godot'))
tool=str(engine) if engine.is_file() else (shutil.which(str(engine)) or shutil.which('godot') or shutil.which('/Applications/Godot.app/Contents/MacOS/Godot'))
if not tool:raise SystemExit('Set GODOT to the Godot executable')
tpl=Path(os.environ.get('TEMPLATES',kit/'templates')).resolve()
work=base/'.work'
logs=work/'logs'
project=os.getenv('PROJECT','Lab')
if project not in ('Lab','Voyage'):raise ValueError('Unknown export')
prefix='voyage' if project=='Voyage' else 'package'
title='Voyage' if project=='Voyage' else 'CenDu'
stage=work/(prefix+'-stage')
output.mkdir(exist_ok=True)
logs.mkdir(parents=True,exist_ok=True)
def run(name,*args):
    name=name.replace('package-',prefix+'-build-')
    with (logs/(name+'.log')).open('w') as log:
        cmd=[tool,'--headless','--path',str(stage),*map(str,args)]
        r=subprocess.run(cmd,stdout=log,stderr=subprocess.STDOUT)
    s=(logs/(name+'.log')).read_text()
    for line in s.splitlines():
        if 'WARNING:' in line or 'ERROR:' in line:print(line)
    if r.returncode or 'ERROR:' in s:
        print(s[-1200:])
        raise SystemExit('Build failed: '+name)
def templates():
    text=(base/project/'export_presets.cfg').read_text()
    for i,key in enumerate(['macos.zip','windows_release_x86_64.exe']):
        if (tpl/key).is_file():
            left,split,right=text.partition(f'[preset.{i}.options]')
            if not split:raise ValueError('Missing export preset '+str(i))
            text=left+split+right.replace('custom_template/release=""','custom_template/release="'+(tpl/key).as_posix()+'"',1)
    (stage/'export_presets.cfg').write_text(text)
if stage.exists():shutil.rmtree(stage)
shutil.copytree(base/project,stage,ignore=shutil.ignore_patterns('.godot','.DS_Store','*.tmp'))
templates()
run('package-import','--editor','--import')
targets=sys.argv[1:] or ['macOS','Windows']
if 'macOS' in targets:
    path=output/(title+'.app')
    scratch=work/(title+'.app')
    if scratch.exists():shutil.rmtree(scratch)
    run('package-macos','--export-release','macOS',scratch)
    if platform.system()=='Darwin':
        subprocess.run(['codesign','--force','--deep','--sign','-',str(scratch)],check=True)
        subprocess.run(['codesign','--verify','--deep','--strict',str(scratch)],check=True)
    if path.exists():shutil.rmtree(path)
    scratch.rename(path)
    print('Created',path)
if 'Windows' in targets:
    folder=output/('Voyage-Windows' if project=='Voyage' else 'Windows')
    folder.mkdir(exist_ok=True)
    path=folder/(title+'.exe')
    run('package-windows','--export-release','Windows',path)
    print('Created',path)

