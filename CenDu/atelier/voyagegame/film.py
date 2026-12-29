"""Capture the adventure in Godot 4.8, including the original stereo mix.

Set GODOT to use another editor binary. The main project stays untouched.
MovieWriter reads its dimensions before processing command-line --resolution.
Retina output is therefore requested in a private copy of project.godot.
"""
from pathlib import Path
import argparse
import json
import os
import re
from shutil import copytree
from subprocess import Popen, STDOUT, PIPE, run
import sys
from tempfile import TemporaryDirectory

HERE=Path(__file__).resolve().parent
BASE=HERE.parents[1]
WORK=BASE/".work"/"voyage"
PROJECT=BASE/"Voyage"
DEFAULT=BASE.parents[1]/".devkit"/"Godot.app"/"Contents"/"MacOS"/"Godot"

def stage(target):
    if sys.platform=="darwin":
        run(["cp","-cR",str(PROJECT),str(target)],check=True)
    else:
        copytree(PROJECT,target)
    f=target/"project.godot"
    data=f.read_text()
    for key,src,dest in [("width_override","1280","1920"),("height_override","720","1080"),
                         ("allow_hidpi","false","true")]:
        current=key+"="+src
        if current not in data:
            raise ValueError("Check the source project display setting "+key)
        data=data.replace(current,key+"="+dest)
    f.write_text(data)

if __name__=="__main__":
    args=argparse.ArgumentParser()
    args.add_argument("take")
    args.add_argument("cut",nargs="*")
    cfg=args.parse_args()
    if not re.fullmatch("[a-zA-Z0-9_-]+",cfg.take):raise ValueError(cfg.take)
    cuts=re.findall(r'^\s*\["([a-z0-9_]+)",(\d+),"',(HERE/"reel.gd").read_text(),re.M)
    if set(cfg.cut)-set(dict(cuts)):raise ValueError("Unknown cut")
    expected=[(key,int(ticks)//2) for key,ticks in cuts if not cfg.cut or key in cfg.cut]
    output=WORK/cfg.take
    output.mkdir(parents=True,exist_ok=True)
    if (output/"take.wav").exists() or next(output.glob("take*.png"),None):
        raise FileExistsError("Choose a fresh take directory.")
    godot=os.environ.get("GODOT",str(DEFAULT))
    with TemporaryDirectory(prefix="capture-",dir=WORK) as scratch:
        project=Path(scratch)/"Voyage"
        stage(project)
        cmd=[godot,"--path",str(project),"--no-focus","--disable-vsync","--disable-render-loop","--fixed-fps","30",
             "--write-movie",str(output/"take.png"),"--script",str(HERE/"reel.gd"),
             "--","film",*cfg.cut]
        log=[]
        with Popen(cmd,stdout=PIPE,stderr=STDOUT,text=True,bufsize=1) as proc:
            for line in proc.stdout:
                print(line,end="",flush=True)
                log.append(line)
            status=proc.wait()
    (output/"capture.log").write_text("".join(log))
    if status or any("ERROR:" in line or line.startswith("FAILED ") for line in log):
        raise RuntimeError("Godot reported a capture error.")
    records=[json.loads(line[11:]) for line in log if line.startswith("VOYAGE_CUT ")]
    if [(r["id"],r["frames"]) for r in records]!=expected:
        raise RuntimeError("Check the capture order and frame counts.")
    frame=0
    for entry in records:
        if entry["first_frame"]!=frame:raise RuntimeError("Non-contiguous cuts.")
        frame+=entry["frames"]
    report={"fps":30,"physics_hz":60,"first_image":1,"first_sample":0,"frames":frame,"cuts":records}
    (output/"cuts.json").write_text(json.dumps(report,ensure_ascii=False,indent=2))
    print("Verified",len(records),"cuts,",frame,"frames.")

