"""Record the original game render and mix, then verify before publishing.

No footage of the player's own saves is used. Failed captures stay in the
working directory for diagnosis. A named capture can be checked again later.
"""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

from film import WORK, HERE
from encode import capture_info, encode


def preserve(root, cuts):
    published = WORK/'release-capture'
    published.mkdir(exist_ok=True, parents=True)
    for src in ('audit.json', 'movie.json', 'chapters.txt', 'cuts.json', 'capture.log'):
        shutil.copy2(root/src, published/src)
    for cut in cuts:
        frame = cut['first_frame'] + int(cut['frames']*.57) + 1
        shutil.copy2(root/f'take{frame:08d}.png', published/(cut['id']+'.png'))
    print('QA sample set', published, len(cuts), flush=True)


def finish(path, clips):
    frames = capture_info(path, clips)
    if not clips and frames != 3420:
        raise RuntimeError(f'Full reel should have 3420 frames, found {frames}')
    encode(path, frames, not clips)
    if not clips:
        preserve(path, json.loads((path/'cuts.json').read_text())['cuts'])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=['full','proof'], nargs='?', default='full')
    parser.add_argument('--recorded', help='Reuse a completed session in .work/voyage')
    parser.add_argument('--keep', action='store_true', help='Retain a new frame cache even on success')
    args = parser.parse_args()
    clips = ['title','orbit'] if args.mode=='proof' else []
    WORK.mkdir(parents=True, exist_ok=True)
    if args.recorded:
        if not re.fullmatch(r'[a-zA-Z0-9_-]+', args.recorded):
            parser.error('Pass a session name, not a path.')
        finish(WORK/args.recorded, clips)
        return
    space = (2 if clips else 15)*1024**3
    if shutil.disk_usage(WORK).free < space:
        raise RuntimeError('Allow room for the 1080p frame cache.')
    path = Path(tempfile.mkdtemp(dir=WORK, prefix='proof_' if clips else 'full_'))
    print('Recording', path, flush=True)
    subprocess.run([sys.executable, str(HERE/'film.py'), path.name, *clips], check=True)
    finish(path, clips)
    if not args.keep and not clips:
        shutil.rmtree(path)


if __name__ == '__main__':
    main()

