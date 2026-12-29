"""Offline reference geometry for the prone and rolling terrain pass.

This works with the released 91-joint, full-detail player. For each pose, retain
the vertices which could reach a supported slope first. The simulation never
depends on this data. Observation and evaluation happen outside the game.
"""
from pathlib import Path
import math,sys
import numpy as np
HOME=Path(__file__).resolve().parent
sys.path.insert(0,str(HOME.parent/'stage'))
from layout import ROOT,Stage,unpack,read
import json
CACHE=ROOT/'.work/surface'
CACHE.mkdir(exist_ok=True,parents=True)
CLIPS=['Fall','Rise','Death','Roll']
EXTEND=['Idle','Crouch_Idle','Hit_Heavy','Guard','Bow_Aim','Spear_Jab','Sword_03','Repelled']
def geometry(db,source=False):
 g,b=unpack(ROOT/'model/CenDu.Voyage.glb')
 s=g['skins'][0]
 keys=[g['nodes'][k]['name'] for k in s['joints']]
 inverse=read(g,b,s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
 ids=[];weights=[];points=[]
 for shell in g['meshes'][:3]:
  for q in shell['primitives']:
   a=q['attributes']
   p=read(g,b,a['POSITION'])
   points.append(p);ids.append(read(g,b,a['JOINTS_0']));weights.append(read(g,b,a['WEIGHTS_0']))
 p=np.vstack(points);ids=np.vstack(ids);weights=np.vstack(weights)
 identity=weights.argmax(1)
 dominant=ids[np.arange(len(p)),identity]
 if source:return p,keys,ids,weights,inverse
 links=[]
 # Per-joint dense arrays, no scratch skin matrices per vertex.
 for j,k in enumerate(keys):
  rows,slots=np.where((ids==j)&(weights>.000001))
  if not len(rows):continue
  w=weights[rows,slots][:,None].astype('f')
  local=p[rows]@inverse[j,:3,:3].T+inverse[j,:3,3]
  links.append((k,rows,np.column_stack((local*w,w))))
 def pose(row):
  all_points=np.zeros_like(p)
  for k,idx,part in links:all_points[idx]+=part@row[k][:3].astype('f').T
  return all_points
 assert np.max(abs(pose(db.body)-p))<1.e-5
 return pose,keys,dominant
def series(clip,db,pose):
 poses=db.forward(db.motion[clip])
 for i in range(len(db.motion[clip])):yield pose({k:t[i]for k,t in poses.items()})
def bake(db):
 pose,keys,names=geometry(db)
 mins={}
 for key in CLIPS+EXTEND:
  fixed=[];identified=[];lowest=[]
  for j,p in enumerate(series(key,db,pose)):
   low=p[:,1].argmin()
   who=keys[names[low]]
   lowest.append([round(float(p[low,1]),5),who])
   if key not in CLIPS:continue
   # A vertex at least 2.5 mm above the bottom of its 3 mm square
   # cannot support the maximum 48.84% gradient before that bottom.
   mask=np.flatnonzero(p[:,1]<.829)
   tile=np.rint(p[mask][:,[0,2]]/.003).astype('i')
   cell=tile[:,0]*2304+tile[:,1]
   order=np.lexsort((p[mask,1],cell));bucket=cell[order]
   pick=mask[order[np.r_[True,bucket[1:]!=bucket[:-1]]]]
   fixed.append(p[pick].copy());identified.append(names[pick].copy())
  if fixed:
   np.savez(CACHE/(key+'.npz'),sizes=np.array([len(x)for x in fixed],dtype='i'),points=np.vstack(fixed),joint=np.concatenate(identified),keys=np.asarray(keys))
  mins[key]=lowest
  fmin=int(np.argmin([p[0] for p in lowest]))
  print('contact',key,len(lowest),min(lowest),fmin,'last',lowest[-1],'pts',sum(map(len,fixed)),flush=True)
 (CACHE/'minima.json').write_text(json.dumps(mins))
def gather(k):
 z=np.load(CACHE/(k+'.npz'))
 splits=np.cumsum(z['sizes'])[:-1]
 return list(zip(np.split(z['points'],splits),np.split(z['joint'],splits))),z['keys']


def support(db):
 """Build a tiny set of weighted contact points, independent of draw LOD.

 For a planar support any orientation up to the steepest slope is possible.
 An inward corner needs the max of two planar supports. An outward corner
 additionally tests a clipped plane along the changing line of contact.
 """
 posed,keys,dom=geometry(db)
 picked=[]
 rest,_,joint,w,bind=geometry(db,True)
 slopes=np.asarray([[math.cos(q)*g,-1.,math.sin(q)*g] for g in (.12,.29,.49) for q in np.arange(24)*np.pi/12]+[[0.,-1.,0.]],dtype='f').T
 edges=slopes[:,48:72]
 base=np.linspace(-.48,.48,17,dtype='f')
 def select(values,candidates):
  # Grow only where the existing witness points leave a gap.
  best=values.max(0)
  active=np.isin(candidates,picked)
  lower=values[active].max(0)if active.any()else best-10.
  while (best-lower).max()>.005:
   gap=best-lower
   idx=values[:,gap.argmax()].argmax()
   assert not active[idx]
   picked.append(int(candidates[idx]))
   active[idx]=True
   lower=np.maximum(lower,values[idx])
 for k in ['Death','Roll','Rise','Fall']:
  for frame,p in enumerate(series(k,db,posed)):
   idx=np.flatnonzero(p[:,1]<.62)
   select(p[idx]@slopes,idx)
   # A convex break near the contact area. Points above both ends
   # of the tilted support vector are dominated in either direction.
   pts=idx[p[idx,1]<.28]
   # Only include potential contacts with the break.
   fy=p[pts,1]
   d=p[pts]@edges+fy[:,None]
   tests=np.minimum(d[:,:,None]-base,0.)-.5*(d[:,:,None]-base)-fy[:,None,None]
   select(tests.reshape(len(pts),-1),pts)
  print(k,len(picked),flush=True)
 np.save(CACHE/'chosen.npy',np.array(picked,dtype='i'))
def kneel(db):
 """Additional witnesses on a bent knee, the coat vents and the weapon hand."""
 posed,keys,dom=geometry(db)
 chosen=set(np.load(CACHE/'chosen.npy'))
 first=len(chosen)
 dirs=np.array([[math.cos(a)*r,-1.,math.sin(a)*r]for r in (.0,.24,.5) for a in np.arange(20)*np.pi/10],dtype='f').T
 hem=np.isin(dom,[j for j,key in enumerate(keys)if key.startswith(('skirt','tabard'))])
 garment=set()
 cap=set()
 leg=np.isin(dom,[keys.index(key)for key in ('calf_r','thigh_r')])
 def grow(p,mask,s):
  if len(mask)==0:return
  scores=p[mask]@dirs
  active=np.isin(mask,list(s))
  best=scores.max(0)
  found=scores[active].max(0)if active.any()else best-3.
  while (best-found).max()>.003:
   i=scores[:,(best-found).argmax()].argmax()
   s.add(mask[i]);found=np.maximum(found,scores[i])
 for key in ('Hit_Heavy','Hit_Medium','Block_Heavy','Spear_Charge','Sword_03','Spear_Lunge','Repelled','Crouch_Walk'):
  for frame,p in enumerate(series(key,db,posed)):
   if key=='Hit_Heavy':
    grow(p,np.flatnonzero(p[:,1]<.526),chosen)
    if 16<=frame<=35:grow(p,np.flatnonzero(leg&(p[:,1]<.301)),cap)
   if frame%2==0:
    grow(p,np.flatnonzero(hem&(p[:,1]<.502)),garment)
 data=np.unique(list(chosen)+list(garment)+list(cap))
 print('Knee',len(chosen)-first+len(cap),'hem',len(garment),'all',len(data))
 np.savez(CACHE/'knees.npz',body=data,hem=np.sort(list(garment)))
def emit(db,dest):
 rest,keys,joint,w,bind=geometry(db,True)
 support=np.load(CACHE/'knees.npz')
 ix=support['body']
 # An arched leg can straddle both landings. In that case a whole row
 # of vertices on the calf may become the only support at the convex rim.
 posed,_,dom=geometry(db)
 fallen=posed({k:v[-1]for k,v in db.forward(db.motion['Death']).items()})
 extra=[]
 for name in ('calf_l','calf_r'):
  tab=np.flatnonzero(dom==keys.index(name))
  distance=fallen[tab,2]
  bands=np.floor(distance/.018).astype(int)
  for j in np.unique(bands):
   near=tab[bands==j]
   toe=near[fallen[near,1].argmin()]
   if fallen[toe,1]<.2:extra.append(int(toe))
 ix=np.r_[ix,np.setdiff1d(extra,ix)]
 used=np.unique(joint[ix][w[ix]>.00001])
 active={j:k for k,j in enumerate(used)}
 lines=['## Contact witnesses in each joint’s rest space, metres.','## Generated by atelier/voyagegame/slope_fit.py from the full-detail skin.','extends RefCounted','const JOINTS='+json.dumps([str(keys[i])for i in used]),'const CONTACT=[']
 count=0
 for idx in ix:
  parts=[]
  for j,weight in zip(joint[idx],w[idx]):
   if weight<=.00001:continue
   pt=rest[idx]@bind[j,:3,:3].T+bind[j,:3,3]
   parts.append('%d,Vector3(%.6f,%.6f,%.6f),%.6f'%(active[j],*pt,weight))
   count+=1
  lines.append(' ['+', '.join(parts)+'],')
 lines.extend([']','const HEM='+json.dumps(np.flatnonzero(np.isin(ix,support['hem'])).tolist()),''])
 print(len(ix),'contacts,',len(used),'joints,',count,'influences',flush=True)
 dest.write_text('\n'.join(lines))
if __name__=='__main__':
 if 'bake' in sys.argv:bake(Stage())
 if 'select' in sys.argv:support(Stage())
 if 'kneel' in sys.argv:kneel(Stage())
 if 'emit' in sys.argv:emit(Stage(),Path(sys.argv[2]))

