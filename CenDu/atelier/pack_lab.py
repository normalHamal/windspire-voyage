"""Bundle native exports with the quick guide and third-party notices."""
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
import sys,shutil,subprocess,os,tempfile
base=Path(__file__).resolve().parents[1]
pub=base/'release'
os.chdir(base)
project=os.getenv('PROJECT','Lab')
if project not in ('Lab','Voyage'):raise ValueError('Unknown export')
title='Voyage' if project=='Voyage' else 'CenDu'
guides=['巡剑篇说明.txt','Credits.txt','OFL.txt','Voyage/NOTICE.txt'] if project=='Voyage' else ['演武场说明.txt','Credits.txt','OFL.txt','Lab/NOTICE.txt']
win='Voyage-Windows' if project=='Voyage' else 'Windows'
for platform in (sys.argv[1:] or ['macOS','Windows-x64']):
 stage=base/'.work'/('bundle-'+platform)/title
 if stage.exists():shutil.rmtree(stage)
 stage.mkdir(exist_ok=True,parents=True)
 notices={Path(f).name:f for f in guides}
 if project=='Voyage':
  notices.update({'Guiting-OFL.txt':'Voyage/desk/OFL.txt','巡剑与造境.md':'Voyage/HOWTO.md'})
  if platform=='Windows-x64':
   script=b'@echo off\r\nstart "" "%~dp0Voyage.exe" -- --cen-du\r\n'
   (stage/'看岑渡.cmd').write_bytes(script)
   (pub/win/'看岑渡.cmd').write_bytes(script)
  else:
   launcher=stage/'看岑渡.command'
   launcher.write_text('#!/bin/sh\nset -eu\ncd "$(dirname "$0")"\nexec open -n "$PWD/Voyage.app" --args -- --cen-du\n')
   launcher.chmod(0o755)
 for name,f in notices.items():
  raw=Path(f).read_text(encoding='utf-8-sig')
  if platform=='Windows-x64':raw=raw.replace('\n','\r\n')
  (stage/name).write_bytes(raw.encode('utf-8-sig'))
 final=pub/(title+'-'+platform+'.zip')
 dest=stage.parent/(title+'-verified.zip')
 if dest.exists():dest.unlink()
 if platform=='macOS':
  subprocess.run(['ditto',str(pub/(title+'.app')),str(stage/(title+'.app'))],check=True)
  subprocess.run(['codesign','--verify','--strict','--deep',str(stage/(title+'.app'))],check=True)
  # Store UTF-8 names explicitly. The app bundle has no framework symlinks.
  with ZipFile(dest,'w',compression=ZIP_DEFLATED,compresslevel=5) as z:
   for f in sorted(stage.rglob('*')):
    if f.is_symlink():raise ValueError('Unexpected bundle symlink '+str(f))
    z.write(f,f.relative_to(stage.parent).as_posix())
 else:
  with ZipFile(dest,'w',compression=ZIP_DEFLATED,compresslevel=6) as z:
   for f in sorted(stage.iterdir()):
    if f.is_file():z.write(f,title+'/'+f.name)
   z.write(pub/win/(title+'.exe'),title+'/'+title+'.exe')
 with ZipFile(dest) as z:
  broken=z.testzip()
  if broken:raise ValueError('Bad member '+broken)
  for entry in notices:
   if not z.read(title+'/'+entry).startswith(b'\xef\xbb\xbf'):
    raise ValueError('Missing UTF-8 guide '+entry)
  if project=='Voyage':
   launch=z.getinfo(title+'/看岑渡.'+('command' if platform=='macOS' else 'cmd'))
   if platform=='macOS' and not launch.external_attr >> 16 & 0o111:
    raise PermissionError(launch.filename)
   if b'--cen-du' not in z.read(launch):raise ValueError('Bad portrait launcher')
 if platform=='macOS':
  # Check the exact files a user receives, including executable bits and localized filenames.
  with tempfile.TemporaryDirectory(dir=stage.parent,prefix='解压验证 ') as scratch:
   root=Path(scratch)/title
   subprocess.run(['ditto','-x','-k',str(dest),scratch],check=True)
   subprocess.run(['codesign','--verify','--strict','--deep',str(root/(title+'.app'))],check=True)
   if project=='Voyage' and not os.access(root/'看岑渡.command',os.X_OK):raise PermissionError('看岑渡.command')
   for name in notices:
    if (root/name).read_bytes()!=(stage/name).read_bytes():raise ValueError(name)
 os.replace(dest,final)
 print(final,final.stat().st_size)

