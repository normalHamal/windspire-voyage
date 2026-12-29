"""Encode the native MovieWriter PNG sequence and its own original game mix.

Run from anywhere. A subset take stays next to its source images. Only a
complete, fully checked 1080p movie is eligible for the preview directory.
"""
import argparse
import filecmp
import json
import math
import struct
from pathlib import Path
import re
from subprocess import run
import wave

HERE = Path(__file__).resolve().parent
BASE = HERE.parents[1]
WORK = BASE / ".work" / "voyage"
FPS = 30

def capture_info(folder: Path, selection):
    source = (HERE / "reel.gd").read_text()
    keys = re.findall(r'^\s*\["([a-z0-9_]+)",(\d+),"', source, re.M)
    expected = sum(int(ticks) for cut, ticks in keys if not selection or cut in selection) // 2
    if not selection or (folder/"cuts.json").exists():
        meta=json.loads((folder/"cuts.json").read_text())
        order=[(key,int(n)//2)for key,n in keys if not selection or key in selection]
        if meta["frames"]!=expected or [(r["id"],r["frames"])for r in meta["cuts"]]!=order:
            raise ValueError("Incomplete capture metadata")
        position=0
        for cut in meta["cuts"]:
            if cut["first_frame"]!=position:
                raise ValueError("Gap before "+cut["id"])
            position+=cut["frames"]
    sequence = sorted(folder.glob("take????????.png"))
    if expected < 1 or len(sequence) != expected + 1:
        raise ValueError(f"Expected {expected} frames. Found {len(sequence)}.")
    if not all(p.stem == f"take{i:08d}" and p.stat().st_size > 1000 for i,p in enumerate(sequence)):
        raise ValueError("Incomplete frame sequence.")
    images=sequence[1:]
    if any(f.stat().st_size<85_000 for f in images):raise ValueError("Unexpected flat frame.")
    sizes=set()
    for path in images:
        with path.open("rb") as f:
            header=f.read(24)
            if header[12:16]!=b"IHDR":raise ValueError(f"Invalid PNG {path.name}")
            sizes.add(struct.unpack(">II",header[16:24]))
    if len(sizes)!=1 or (not selection and sizes!={(1920,1080)}):
        raise ValueError(f"Unexpected capture dimensions {sizes}")
    same = [i for i in range(1,expected) if filecmp.cmp(images[i-1],images[i],shallow=False)]
    # A static page can legitimately hold the same frame. A moving shot cannot.
    motion_dupes = list(same)
    if (folder/"cuts.json").exists():
        meta=json.loads((folder/"cuts.json").read_text())
        static=set()
        for cut in meta["cuts"]:
            if cut["id"] in ("bag","book","edit"):
                static.update(range(cut["first_frame"],cut["first_frame"]+cut["frames"]))
            if cut["id"]=="signet":
                # In reel.gd the player lifts at tick 120, turns at 205,
                # presses at 264 and opens the transcript at 519. The seal
                # also rests briefly on the inkstone and on the paper.
                # Keep testing all moving sections of this physical shot.
                for a,b in ((48,60),(93,103),(119,132),(164,169),(203,212),(249,303)):
                    static.update(cut["first_frame"]+j for j in range(a,b))
        motion_dupes=[i for i in same if i not in static]
    audit={"frames":expected,"dimensions":list(sizes)[0],"duplicates":same,"unexpected":motion_dupes}
    if (folder/"cuts.json").exists():
        audit["holds"]={c["id"]:[i-c["first_frame"] for i in same if
            c["first_frame"]<=i<c["first_frame"]+c["frames"]]for c in meta["cuts"]}
    with wave.open(str(folder / "take.wav"), "rb") as stream:
        if stream.getnchannels() != 2 or stream.getframerate() != 48000:
            raise ValueError("Expected stereo 48 kHz MovieWriter audio.")
        if abs(stream.getnframes() - len(sequence) * 1600) > 3:
            raise ValueError("Capture audio length mismatch.")
        clips=[{"id":"sample","first_frame":0,"frames":expected}]
        if (folder/"cuts.json").exists():clips=meta["cuts"]
        peaks={}
        for clip in clips:
            stream.setpos(clip["first_frame"]*1600)
            raw=stream.readframes(clip["frames"]*1600)
            if stream.getsampwidth() not in (2,4):raise ValueError("Unexpected PCM depth")
            data=memoryview(raw).cast("i" if stream.getsampwidth()==4 else "h")
            peak=max(abs(min(data)),abs(max(data)))/2**(stream.getsampwidth()*8-1)
            if not peak:raise ValueError("No game audio for "+clip["id"])
            peaks[clip["id"]]=round(20*math.log10(peak),2)
        audit["peak_dbfs"]=peaks
    (folder/"audit.json").write_text(json.dumps(audit,indent=2))
    if motion_dupes:
        raise ValueError(f"Repeated active frames in capture {motion_dupes[:12]}")
    return expected

def encode(folder: Path, frames: int, final: bool):
    duration = frames / FPS
    out = folder / "Voyage.mp4"
    vfilter = (
        f"trim=end_frame={frames},"
        "scale=in_range=full:out_range=tv:out_color_matrix=bt709:flags=accurate_rnd+full_chroma_int,"
        "format=yuv420p,"
        f"fade=t=out:st={duration-.57:.6f}:d=0.56"
    )
    afilter = f"atrim=end_sample={frames*1600},afade=t=out:st={duration-.72:.6f}:d=0.7"
    metadata=[]
    markers=[]
    if (folder/"cuts.json").is_file():
        meta=json.loads((folder/"cuts.json").read_text())
        file=folder/"chapters.txt"
        rows=[";FFMETADATA1"]
        for i,cut in enumerate(meta["cuts"]):
            start=cut["first_frame"]
            stop=start+cut["frames"]
            title=cut['title']
            if any(c in title for c in "#=;\\\\\n"):raise ValueError(title)
            rows.extend(["[CHAPTER]",f"TIMEBASE=1/{FPS}",f"START={start}",f"END={stop}",f"title={title}"])
            markers.append((title,start,stop))
        if not markers or stop!=frames:raise ValueError("Chapter duration mismatch")
        file.write_text("\n".join(rows)+"\n",encoding='utf8')
        metadata=["-f","ffmetadata","-i",str(file),"-map_chapters","2"]
    ceiling=min(9440,int(765000/duration)-196)
    for rate in (ceiling,int(ceiling*.933)):
        run(["ffmpeg","-nostdin","-y","-xerror","-hide_banner","-loglevel","warning",
             "-thread_queue_size","24","-threads","2","-framerate",str(FPS),"-start_number","1","-i",str(folder / "take%08d.png"),
             "-i",str(folder / "take.wav"),*metadata,"-map","0:v:0","-map","1:a:0",
             "-filter_threads","2","-vf",vfilter,"-af",afilter,
             "-c:v","libx264","-threads","3","-profile:v","high","-level:v","4.1",
             "-preset","medium","-crf","17","-pix_fmt","yuv420p",
             "-maxrate",f"{rate}k","-bufsize",f"{rate*2}k",
             "-color_primaries","bt709","-color_trc","bt709","-colorspace","bt709",
             "-g","60","-keyint_min","14","-movflags","+faststart",
             "-c:a","aac","-ar","48000","-b:a","192k",
             "-metadata","title=风栖遗境 · 七钟回信 · 巡剑篇",
             "-metadata","comment=Godot in-engine gameplay and the native stereo mix",
             str(out)],check=True)
        if out.stat().st_size < 99_000_000:break
    if out.stat().st_size >= 99_000_000:raise ValueError("Over size budget.")
    details=json.loads(run(["ffprobe","-v","error","-show_streams","-show_chapters","-show_format",
                             "-of","json",str(out)],capture_output=True,text=True,check=True).stdout)
    video,sound=[s for s in details["streams"]if s["codec_type"]in ("video","audio")]
    if markers:
        assert len(details.get("chapters",[]))==len(markers)
        for entry,(s,start,stop) in zip(details["chapters"],markers):
            assert entry["tags"]["title"]==s
            assert abs(float(entry["start_time"])-start/FPS)<.002
            assert abs(float(entry["end_time"])-stop/FPS)<.002
    if video["codec_name"]!="h264" or video["pix_fmt"]!="yuv420p" or sound["codec_name"]!="aac":
        raise ValueError("Unexpected streams.")
    if (video["avg_frame_rate"]!="30/1" or sound["sample_rate"]!="48000" or sound["channels"]!=2):
        raise ValueError("Unexpected playback rate.")
    if int(video["nb_frames"])!=frames or abs(float(sound["duration"])-duration)>.04:
        raise ValueError("Unexpected final duration.")
    if final and (video["width"],video["height"])!=(1920,1080):
        raise ValueError("Expected 1920 by 1080.")
    run(["ffmpeg","-nostdin","-v","error","-xerror","-threads","2","-i",str(out),
         "-f","null","-"],check=True)
    (folder / "movie.json").write_text(json.dumps(details,indent=2,ensure_ascii=False))
    if final:
        target=BASE / "preview" / out.name
        target.parent.mkdir(parents=True,exist_ok=True)
        library=target.with_suffix(".json")
        library.write_text(json.dumps({"frames":frames,"width":video["width"],"height":video["height"],
         "fps":FPS,"chapters":[dict(id=c["id"],name=c["title"],frame=c["first_frame"],frames=c["frames"])for c in meta["cuts"]]},indent=1,ensure_ascii=False)+"\n",encoding='utf8')
        out.replace(target)
        out=target
    print(out,video["width"],video["height"],frames,round(duration,3),out.stat().st_size)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("session")
    parser.add_argument("cut",nargs="*")
    options=parser.parse_args()
    if not re.fullmatch("[a-zA-Z0-9_-]+",options.session):
        raise ValueError("Use a folder in .work/voyage")
    session=WORK/options.session
    encode(session,capture_info(session,options.cut),not options.cut)
