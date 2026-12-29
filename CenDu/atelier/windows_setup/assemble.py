"""Build the Chinese user-level Windows setup from the tested portable edition.
Usage (from CenDu): python3 atelier/windows_setup/assemble.py
Requirements: Python 3.9+, makensis 3.11+ and FFmpeg on PATH.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess as sp
from zipfile import ZipFile

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[1]
RELEASE=ROOT/"release"
WORK=ROOT/".work/setup21"
BUILD=WORK/"build"
NAME="Windspire-Voyage-3.0.0-Windows-x64-Setup.exe"
ARCHIVE=RELEASE/"Voyage-Windows-x64.zip"
DOCS=("Credits.txt","Guiting-OFL.txt","NOTICE.txt","OFL.txt","巡剑与造境.md","巡剑篇说明.txt")
APP="Voyage.exe"


def require(value, error):
    if not value:
        raise ValueError(error)


def fingerprint(f):
    h=hashlib.sha256()
    with f.open("rb") as s:
        for data in iter(lambda:s.read(1024*1024),b""):
            h.update(data)
    return h.hexdigest()


def export_icon(game, output):
    """Read the game's Windows group icon, keeping its embedded bitmaps intact."""
    with game.open("rb") as f:
        def get(at, fmt):
            f.seek(at)
            return struct.unpack("<"+fmt, f.read(struct.calcsize("<"+fmt)))
        pe=get(60,"I")[0]
        magic,machine,count=get(pe,"4sHH")
        require((magic,machine)==(b"PE\0\0",0x8664),"Expected the x64 Windows game")
        size=get(pe+20,"H")[0]
        sections=[get(pe+24+size+i*40,"8sIIII") for i in range(count)]
        _,_,address,length,offset=next(item for item in sections if item[0].rstrip(b"\0")==b".rsrc")
        f.seek(offset)
        resources=f.read(length)

    def members(parent):
        named,ids=struct.unpack_from("<HH",resources,parent+12)
        pairs={}
        for i in range(named+ids):
            k,start=struct.unpack_from("<II",resources,parent+16+8*i)
            pairs[k]=start&0x7fffffff
        return pairs

    def data(node):
        leaf=next(iter(members(node).values()))
        addr,amount=struct.unpack_from("<II",resources,leaf)
        start=addr-address
        require(start>=0 and start+amount<=length,"Invalid icon resource")
        return resources[start:start+amount]

    root=members(0)
    images=members(root[3])
    group=data(next(iter(members(root[14]).values())))
    null,kind,n=struct.unpack_from("<HHH",group)
    require(null==0 and kind==1 and n>0,"Missing Windows icon")
    entries=bytearray(group[:6])
    pixels=bytearray()
    sizes=[]
    for i in range(n):
        record=group[6+14*i:20+14*i]
        icon=data(images[struct.unpack_from("<H",record,12)[0]])
        require(len(icon)==struct.unpack_from("<I",record,8)[0],"Truncated icon")
        entries.extend(record[:12]+struct.pack("<I",6+n*16+len(pixels)))
        pixels.extend(icon)
        sizes.append(record[0] or 256)
    output.write_bytes(entries+pixels)
    print("Embedded icon sizes",sizes,flush=True)


def prepare():
    BUILD.mkdir(parents=True, exist_ok=True)
    content=BUILD/"payload"
    content.mkdir(exist_ok=True)
    records={}
    with ZipFile(ARCHIVE) as z:
        require(set(z.namelist())=={"Voyage/"+name for name in [APP,*DOCS,"看岑渡.cmd"]},"Unexpected portable package")
        require(b"-- --cen-du" in z.read("Voyage/看岑渡.cmd"),"Unexpected inspection flags")
        for name in (APP,*DOCS):
            target=content/name
            with z.open("Voyage/"+name) as src, target.open("wb") as out:
                shutil.copyfileobj(src,out,1024*1024)
            records[name]=fingerprint(target)
    game=content/APP
    require(game.stat().st_size>500_000_000,"Windows executable must include the PCK")
    export_icon(game, BUILD/"game.ico")
    # Fit the original in-game artwork to the NSIS welcome rail.
    sp.run(["ffmpeg","-v","error","-nostdin","-y","-threads","1","-i",ROOT/"preview/Portrait.png",
            "-vf","scale=328:628:force_original_aspect_ratio=increase:flags=lanczos,crop=328:628,setsar=1",
            "-frames:v","1","-pix_fmt","bgr24",BUILD/"cover.bmp"],check=True)
    (BUILD/"payload.json").write_text(json.dumps(records,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print("Validated payload",sum((content/name).stat().st_size for name in records),"bytes",flush=True)
    return records


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--prepare-only",action="store_true")
    ap.add_argument("--reuse",action="store_true",help="Reuse the verified payload in the staging directory")
    ap.add_argument("--compiler",default=os.environ.get("MAKENSIS","makensis"))
    ap.add_argument("--check-script",action="store_true",help="Compile the wizard against the icon instead of the game")
    args=ap.parse_args()
    if args.reuse:
        records=json.loads((BUILD/"payload.json").read_text(encoding="utf-8"))
        for name,h in records.items():
            require(fingerprint(BUILD/"payload"/name)==h,name)
    else:
        records=prepare()
    if args.prepare_only:
        return
    size=sum((BUILD/"payload"/name).stat().st_size for name in records)
    flag="/" if os.name=="nt" else "-"
    draft=args.check_script
    mode="Wizard-Test.exe" if draft else NAME
    shutil.copyfile(HERE/"Voyage.nsi",BUILD/"Voyage.nsi")
    cmd=[args.compiler,flag+"V3",flag+"INPUTCHARSET","UTF8",flag+"DOUTFILE="+mode,
         flag+"DESTIMATE_KB="+str((size+1023)//1024+256)]
    if draft:
        cmd.append(flag+"DTEST_WIZARD")
    env=os.environ.copy()
    runtime=Path(shutil.which(args.compiler) or args.compiler).resolve().parent.parent/"share/nsis"
    if (runtime/"Stubs").is_dir():
        env.setdefault("NSISDIR",str(runtime))
    sp.run([*cmd,"Voyage.nsi"],cwd=BUILD,env=env,check=True)
    dest=BUILD/mode
    if not draft:
        require(dest.stat().st_size>320_000_000,"Installer too small for this payload")
    print("Compiled",mode,dest.stat().st_size,fingerprint(dest),flush=True)


if __name__=="__main__":
    main()
