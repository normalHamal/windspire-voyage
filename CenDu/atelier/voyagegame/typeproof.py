"""Review the real Chinese UI at desktop display sizes.

A private disposable project copy records the rectangles used by Ink and the
menu. The check never modifies the development project, distribution or saves.
Run after Godot --import. The --read option can inspect an existing trace.
"""
import argparse
import collections
import itertools
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import sys

HERE = Path(__file__).resolve().parent
BASE = HERE.parents[1]
PROJECT = BASE / "Voyage"
DEFAULT = BASE.parents[1] / ".devkit" / "Godot.app" / "Contents" / "MacOS" / "Godot"


def instrument(project):
    ink = project / "ui" / "ink.gd"
    menu = project / "ui" / "menu.gd"
    for path, before, after in [
        (ink, "\tif shadow:\n\t\tdraw_string_outline",
         '\tif get_tree().has_meta("voyage_types"):get_tree().get_meta("voyage_types").call(self,s,Rect2(p.x,y-pt*.49,w,pt*.98),pt,max_width,align)\n\tif shadow:\n\t\tdraw_string_outline'),
        (menu, 'func register(id:String,r:Rect2):targets[id]=r',
         'func register(id:String,r:Rect2):\n\tif get_tree().has_meta("voyage_targets"):get_tree().get_meta("voyage_targets").call(id,r)\n\ttargets[id]=r'),
    ]:
        text = path.read_text()
        if text.count(before) != 1:
            raise RuntimeError("Recheck instrumentation hook for " + path.name)
        path.write_text(text.replace(before, after))


def cjk(text):
    return bool(re.search(r"[\u3400-\u9fff]", text))


def inspect(folder):
    flags = collections.defaultdict(list)
    pages = 0
    labels = 0
    sizes = collections.Counter()
    unique = set()
    hud_sizes = collections.Counter()
    for line in (folder / "labels.jsonl").read_text().splitlines():
        data = json.loads(line)
        page = data["label"]
        width, height = data["canvas"]
        sx, sy = (data["pixels"][0] / width, data["pixels"][1] / height)
        rows = data["rows"]
        pages += 1
        labels += len(rows)
        seen = set()

        def add(why, sample):
            if (why,sample) not in seen:
                flags[why].append([page,sample])
            seen.add((why,sample))

        for key, boxes in data["targets"].items():
            if len(boxes)>1:
                add("duplicate", key + " " + str(boxes))
        for node,name,x,y,w,h,pt,limit,align,*frame in rows:
            unique.add(name)
            if frame and frame[0]:
                left,top,right,bottom=frame[0]
                if min(x-left, y-top, right-x-w, bottom-y-h) < -1.2:
                    add("split", "%s %s (%d,%d,%d,%d) outside %r" % (node,name,x,y,w,h,frame[0]))
                if cjk(name):
                    hud_sizes[round(h*sy/.98,1)] += 1
            if min(x, y, width-x-w, height-y-h) < -1.2:
                add("outside", "%s %s (%d,%d,%d,%d)" % (node,name,x,y,w,h))
            if limit and w > limit + 1:
                add("wider_than_limit", "%s %s actual %.1f > %.1f" % (node,name,w,limit))
            if cjk(name) and node not in ("dials","hud"):
                sizes[round(h*sy/.98,1)] += 1
                if h*sy/.98 < 10.4:
                    add("small", "%s %s %.1f px" % (node,name,h*sy/.98))
                if len(name) > 2 and name[0] in "，。！？、）】」":
                    add("punctuation", name)
        for a,b in itertools.combinations(rows, 2):
            if a[0]!=b[0] and not ({a[0],b[0]} <= {"hud","dials"}):
                continue
            xx=min(a[2]+a[4],b[2]+b[4])-max(a[2],b[2])
            yy=min(a[3]+a[5],b[3]+b[5])-max(a[3],b[3])
            if xx*sx > 1.2 and yy > min(a[5],b[5])*.17:
                add("overlap", "%s [%s] [%s] %.1f x %.1f px (%d,%d)" % (a[0],a[1],b[1],xx*sx,yy*sy,a[2],a[3]))
    result = {
        "pages": pages, "labels": labels, "unique":len(unique), "flags":flags,
        "smallest_cjk_px": min(sizes) if sizes else None,
        "smallest_hud_cjk_px": min(hud_sizes) if hud_sizes else None,
    }
    (folder / "review.json").write_text(json.dumps(result, ensure_ascii=False, indent=2))
    print(folder.name,pages,"pages",labels,"runs",len(unique),"distinct",result["smallest_cjk_px"],"px")
    print("HUD",result["smallest_hud_cjk_px"],"px. Review", {k:len(v) for k,v in flags.items()})
    for kind, issues in flags.items():
        for label,issue in issues[:7]:
            print(kind, label, issue)
    return result


def render(args):
    project=args.project.resolve()
    if not (project/".godot").exists():
        raise FileNotFoundError("Import project with the Godot editor first")
    reports=[]
    with tempfile.TemporaryDirectory(prefix="voyage-typeproof-") as tmp:
        clone=Path(tmp)/"Scene"
        if sys.platform=="darwin":
            subprocess.run(["cp","-cR",str(project),str(clone)],check=True)
        else:
            shutil.copytree(project,clone)
        instrument(clone)
        for resolution in args.sizes:
            folder=args.output.resolve()/resolution
            folder.mkdir(parents=True,exist_ok=True)
            flags = ["--trace","--all-folio" if args.all_folio else "--folio","--photo"]
            if args.all_split:
                flags.append("--all-split")
            if args.brief:
                flags.append("--brief")
            with (folder/"capture.log").open("w") as f:
                subprocess.run(
                    [args.godot,"--path",str(clone),"--no-focus","--audio-driver","Dummy",
                     "--disable-vsync","--max-fps","24","--resolution",resolution,
                     "--script",str(HERE/"typeproof.gd"),"--",*flags],
                    stdout=f,stderr=subprocess.STDOUT,
                    env=dict(os.environ,ATLAS_REVIEW=str(folder)),
                    check=True,
                )
            lines=(folder/"capture.log").read_text()
            if "ERROR:" in lines or "0 failures" not in lines:
                raise RuntimeError("Check "+str(folder/"capture.log"))
            reports.append(inspect(folder))
    return reports


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--read",type=Path,nargs="+")
    parser.add_argument("--output",type=Path,default=BASE/".work"/"voyage"/"typography")
    parser.add_argument("--project",type=Path,default=PROJECT)
    parser.add_argument("--godot",default=os.getenv("GODOT",str(DEFAULT)))
    parser.add_argument("--sizes",nargs="+",default=["1280x720","1366x768"])
    parser.add_argument("--all-folio",action="store_true")
    parser.add_argument("--all-split",action="store_true",help="also draw single-player, both two-player layouts and trio HUDs")
    parser.add_argument("--brief",action="store_true")
    parser.add_argument("--strict",action="store_true",help="return nonzero for any layout flags")
    args=parser.parse_args()
    reports=[inspect(item) for item in args.read] if args.read else render(args)
    if args.strict and any(report["flags"] for report in reports):
        raise SystemExit("Check the layouts flagged in review.json")
