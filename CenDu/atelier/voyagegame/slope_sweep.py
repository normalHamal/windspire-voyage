"""Measure the clearance of the actual rendered body, without the runtime witness set.

Run slope_pose.gd headless with --dump /path/file.bin, then run
python slope_sweep.py /path/file.bin. Requires numpy and a C++17 compiler.
"""
from slope_fit import CACHE, HOME, geometry
import numpy as np
import argparse,ctypes,sys,json,subprocess,os
from pathlib import Path

def measure(path):
 target=CACHE/('evaluate.dll'if sys.platform=='win32'else 'evaluate.so')
 source=HOME/'slope_sweep.cpp'
 if not target.is_file()or source.stat().st_mtime>target.stat().st_mtime:
  subprocess.run([os.environ.get('CXX','c++'),'-std=c++17','-O3','-shared','-fPIC',str(source),'-o',str(target)],check=True)
 evaluate=ctypes.CDLL(str(target)).sweep
 evaluate.restype=None
 evaluate.argtypes=[ctypes.c_int]*3+[ctypes.c_void_p]*6
 names=json.loads(Path(str(path)+'.json').read_text())
 n=len(names)
 samples=np.memmap(path,mode='r',dtype='f').reshape(-1,10+n*8)
 p,keys,ids,weights,inv=geometry(None,True)
 p,ids,weights=[np.ascontiguousarray(x,dtype=t)for x,t in ((p,'f'),(ids,'i'),(weights,'f'))]
 subset=[names.index(j)for j in keys]
 result=np.empty((len(samples),4),dtype='f')
 print('Testing',len(samples),'poses x',len(p),'actual rest vertices',flush=True)
 for i in range(0,len(samples),1024):
  section=samples[i:i+1024]
  dim=section[:,10:].reshape(len(section),n,2,4)
  matrices=np.ascontiguousarray(dim[:,subset]@inv,dtype='f')
  conditions=np.ascontiguousarray(section[:,:10])
  arrays=[matrices,conditions,ids,weights,p,result[i:i+len(section)]]
  evaluate(len(section),len(keys),len(p),*[int(x.ctypes.data)for x in arrays])
 worst=result[:,1].astype(int)
 profile=result[:,0]*1000
 np.savez(path.with_suffix('.sweep.npz'),points=result[:,0],vertices=worst,position=result[:,2],y=result[:,3],raw=samples[:,:10].copy(),joint=np.asarray(keys)[ids[worst,weights[worst].argmax(axis=1)]])
 print('Contact mm',np.round(np.percentile(profile,[0,1,50,99,100]),2),'counts below -2 mm',np.sum(profile< -2.),'below zero',np.sum(profile<0.))
 moves=Path(str(path)+'.moves.json')
 labels=[take[5]for take in json.loads(moves.read_text())]if moves.exists()else ['Fall','Rise','Roll','Death']
 for j,k in enumerate(labels):
  sub=np.flatnonzero(samples[:,5]==j);who=sub[profile[sub].argmin()]
  print(k,'mm',np.round(np.percentile(profile[sub],[0,5,50,95,100]),2),'worst frame,yaw,station,joint',*np.round(samples[who,[6,7,3]],3),keys[ids[worst[who],weights[worst[who]].argmax()]])
 return np.min(profile)
if __name__=='__main__':
 parser=argparse.ArgumentParser(description=__doc__)
 parser.add_argument("dumps",nargs="+",type=Path)
 parser.add_argument("--assert-clear",action="store_true",help="fail the sweep on any negative body clearance")
 args=parser.parse_args()
 checks=[measure(path) for path in args.dumps]
 if args.assert_clear and min(checks)<0:raise SystemExit("Body below the visual support surface")

