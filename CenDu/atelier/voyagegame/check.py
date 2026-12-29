"""Serial acceptance checks for the adventure source and exported executables.

Every game script that writes progress uses its own temporary vault.
No controller, live project or user save is required.
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
BASE = HERE.parents[1]
PROJECT = BASE / "Voyage"
LOGS = BASE / ".work" / "logs"
DEFAULT = BASE.parents[1] / ".devkit" / "Godot.app" / "Contents" / "MacOS" / "Godot"

def inventory(quick):
    yield "ui", None, ["--windspire-check"], r"UI \d+ checks passed, 0 failures"
    for key in ("combat","edges","state","saves","wayfinding","visitors","courier","motion","attention",
                "footing","fittings","drape","recovery","outfit"):
        flags = {"recovery":["--all"], "outfit":["--require-models"]}.get(key,[])
        yield key, HERE / (key+".gd"), flags, (r"installed visual kit=true, failures=0" if key=="outfit" else r"\b0 failures")
    if quick:return
    yield "winch", BASE/"atelier"/"bellworks"/"lifetime.gd", [], r'FOUNDRY .*"failures":0\b'
    yield "landing", BASE/"atelier"/"bellworks"/"landing.gd", [], r'SHOULDER .*"errors":0\b'
    yield "wrist", BASE / "atelier" / "weapons" / "edge_qa.gd", [], r"EDGE_QA [1-9][0-9]* checks, 0 failures"
    yield "return-camera", HERE / "return_camera.gd", [], r"CAMERA RETURN .* 0 failures"
    yield "stagger", HERE / "grade_recovery.gd", [], r"RAMP RISE [1-9][0-9]* checks / 0 failures"
    yield "incline", HERE / "slope_pose.gd", [], r"RAMP PLAYBACK .* 0 failures"
    yield "cliffs", BASE / "atelier" / "terrain" / "islands.gd", [], r"ESCARPMENT .* 0 failures"
    yield "atlas", HERE / "atlas_journey.gd", [], r"ROUTE_UI [1-9]\d* checks passed, 0 failures"
    yield "groom", HERE / "groom.gd", [], r"COIFFURE [1-9]\d* checks passed, 0 failures"
    yield "devices", HERE / "device_labels.gd", [], r"DEVICE_TEXT [1-9]\d* checks passed, 0 failures"
    yield "shortcuts", HERE / "shortcuts.gd", [], r"SHORTCUTS [1-9]\d* checks passed, 0 failures"
    yield "party", HERE / "party_room.gd", [], r"PARTY_SCREEN [1-9]\d* checks passed, 0 failures"
    yield "company", HERE / "company.gd", [], r"COMPANY [1-9]\d* checks passed, 0 failures"
    yield "byways", HERE / "byways.gd", [], r"CROWD 14 people, .* 0 failures"
    yield "lightbox", HERE / "lightbox.gd", [], r"Lightbox checks [1-9]\d* failed 0\b"
    yield "folio", BASE / "atelier" / "folio_accept.gd", ["vcheck","full"], r"Shelf checks [1-9]\d* failed 0\b"
    yield 'impress', BASE/'atelier'/'desk'/'sequence.gd', [], r'STAMP [1-9]\d* checks, 0 failures'
    yield 'curtain', BASE/'atelier'/'curtain'/'check.gd', [], r'CURTAIN [1-9]\d* checks, 0 failures'
    yield 'branches', BASE/'atelier'/'curtain'/'branches.gd', [], r'BRANCHES [1-9]\d* checks, 0 failures'
    tests = BASE / 'atelier'
    for name, file, marker in (
        ('market', 'fair/market_test', r'MARKET [1-9]\d* checks 0 failures'),
        ('botany', 'herbal/route', r'Herbarium route [1-9]\d* checks and 0 faults'),
        ('parity', 'herbal/parity', r'Layout parity [1-9]\d* checks and 0 faults'),
        ('hall', 'invest_hall/verify', r'HALL [1-9]\d* passed / 0 failed'),
        ('blueprint', 'invest/hall', r'HALL [1-9]\d* checks, 0 failures'),
        ('estate', 'invest/estate', r'ESTATE [1-9]\d* checks, 0 failures'),
        ('route', 'invest/route', r'ROUTE [1-9]\d* checks, 0 failures'),
        ('investiture', 'invest/interval', r'CEREMONY [1-9]\d* checks, 0 failures'),
    ):
        yield name, tests/(file+'.gd'), [], marker
    yield 'inside', tests/'folio_test.gd', ['atrium'], r'Folio checks [1-9]\d* failures 0'
    for key,flag in (("native","--voyage-native-skin"),("joints","--voyage-joints")):
        yield "locals-"+key, HERE / "residents.gd", [flag], r"RESIDENTS 14 people, .* 0 failures"
    for key in ("gears","letters"):
        script=BASE.parent / "tests" / (key+".gd")
        if script.exists():
            yield key,script,[],r"\b0 failures"
        else:
            print("Optional companion test unavailable",script,flush=True)
    for i in range(1,5):
        yield "journey-"+str(i), HERE / "traverse.gd", [str(i)], "Party %d completed all 41 stages and restored victory"%i
    yield "movie", HERE / "reel.gd", ["dry"], r"Recorded \d+ physics ticks / \d+ movie frames"

def suite(cmd,label,marker,timeout):
    now=time.monotonic()
    dest=LOGS/("voyage-accept-"+label+".log")
    with dest.open("w") as out:
        try:
            result=subprocess.run([str(x) for x in cmd],stdout=out,stderr=subprocess.STDOUT,timeout=timeout)
            code=result.returncode
        except subprocess.TimeoutExpired:
            code=124
    report=dest.read_text(errors="replace")
    lines=report.splitlines()
    bad=[s for s in lines if re.search(r"(?:ERROR|WARNING):|^FAIL",s)]
    ok=not code and not bad and re.search(marker,report) is not None
    if label=="movie":
        ok=ok and report.count("VOYAGE_CUT ")==len(re.findall(r'^\s*\["\w+",\d+,"',(HERE/"reel.gd").read_text(),re.M))
    summary=next((line for line in reversed(lines) if re.search(marker,line)),"")
    if ok and label in {"landing","winch"}:
        note = json.loads(summary.split(" ",1)[1])
        if label == "landing":
            ok = note['samples']>0 and note['uncovered']==0 and note['errors']==0
            summary=f"West landing {note['samples']} probes, {note['uncovered']} uncovered, {note['errors']} errors"
        else:
            ok = note['checks']>0 and len(note['cases'])==5 and note['failures']==0
            summary=f"Bellworks {note['checks']} checks, {note['failures']} failures in five party configurations"
    elapsed=round(time.monotonic()-now,3)
    print(("ok" if ok else "FAIL"),label,elapsed,summary[:144],flush=True)
    if not ok:print("\n".join((bad or lines[-6:])[:7]),flush=True)
    return dict(case=label,passed=ok,result=summary,seconds=elapsed,status=code,log=dest.name)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--quick",action="store_true",help="omit the exhibition, campaign traversals, dialogue suite and scene rehearsal")
    parser.add_argument("--only",nargs="+",metavar="NAME",help="run named source checks, e.g. --only folio outfit")
    parser.add_argument("--release",type=Path,help="run the built-in acceptance test on this exported executable")
    parser.add_argument("--import-assets",action="store_true",help="run the editor import before source testing")
    parser.add_argument("--engine",default=os.environ.get("GODOT",str(DEFAULT) if DEFAULT.is_file() else "godot"))
    parser.add_argument("--timeout",type=int,default=210)
    args=parser.parse_args()
    if args.only and (args.quick or args.release):
        parser.error("--only selects individual source checks and cannot be combined with --quick or --release")
    LOGS.mkdir(parents=True,exist_ok=True)
    if args.release:
        queue=[("release",None,["--windspire-check"],r"UI \d+ checks passed, 0 failures")]
        program=[args.release.resolve(),"--headless"]
    else:
        program=[args.engine,"--path",PROJECT,"--headless"]
        if args.import_assets:
            entry=suite(program+["--editor","--import"],"import","Godot Engine",args.timeout)
            if not entry["passed"]:return 1
        queue=list(inventory(args.quick))
        if args.only:
            names=[row[0] for row in queue]
            missing=sorted(set(args.only)-set(names))
            if missing:parser.error("Unknown checks "+", ".join(missing)+". Available: "+", ".join(names))
            queue=[row for row in queue if row[0] in args.only]
    results=[]
    for label,script,arguments,marker in queue:
        cmd=list(program)
        if script:cmd.extend(["--script",script])
        else:cmd.extend(["--quit-after","2200"])
        if label=="movie":cmd.extend(["--fixed-fps","30"])
        if arguments:cmd.extend(["--",*arguments])
        results.append(suite(cmd,label,marker,args.timeout))
    key="release" if args.release else ("-".join(row[0] for row in queue) if args.only else "source")
    summary=LOGS/("voyage-accept-"+key+".json")
    summary.write_text(json.dumps(results,indent=2,ensure_ascii=False))
    n=sum(int(r["passed"]) for r in results)
    print("Passed",n,"of",len(results),"suites. Log index",summary)
    return 0 if n==len(results) else 1
if __name__=="__main__":
    sys.exit(main())
