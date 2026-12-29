## Each camera carries its own atmospheric perspective. A teammate can descend
## into the sump without darkening another view in the sunlit quay.
extends RefCounted
# fog tint, ambient bounce, strength, clear radius, full haze distance, scatter.
const ZONES={
 "court":["a5bbbe","c6d4de",.494,6.8,94.2,.132],
 "bridge":["b1bdbe","c7d9ec",.497,8.7,99.3,.111],
 "fen":["83a698","aed0bc",.503,4.6,59.16,.118],
 "kiln":["b7a79c","bfd1e9",.516,6.4,69.76,.167],
 "keep":["769aad","a3bdd4",.404,5.8,44.96,.065],
 "spire":["beac9e","c6c9d8",.441,7.3,72.32,.123],
 "bell":["a39584","a3bbdd",.394,5.4,51.796,.06],
 "pendulum":["87999d","a2b8cc",.377,4.2,46.112,.069],
 "drain":["648784","8db5be",.387,3.7,36.617,.051],
 "forge":["bf845e","c0acac",.398,5.9,45.841,.08],
 "climb":["b1afa7","a4c2de",.466,6.7,84.86,.121],
 "choir":["b6c5ce","c3dbef",.515,7.2,109.41,.117],
 "lift":["c1b6a8","c3d5e9",.469,6.3,77.443,.127]
}
var baseline:Environment
var layer:Environment
var zone:=""
var blended=1.
var last_ending=""
var prior=Vector3.INF
func setup(camera:Camera3D,env:Environment):
 baseline=env
 layer=baseline.duplicate()
 camera.environment=layer
func approach(actor,dt:float,ending:String):
 var key:String=actor.region
 var snap:bool=prior==Vector3.INF or prior.distance_squared_to(actor.pos)>49. or last_ending!=ending
 prior=actor.pos
 if not snap and key==zone and blended>.99999:return
 if key!=zone or snap:
  zone=key
  blended=.0
 last_ending=ending
 var prop=ZONES.get(key,[])
 var fog:Color=baseline.fog_light_color
 var ambient:Color=baseline.ambient_light_color
 var power=baseline.ambient_light_energy
 var start=baseline.fog_depth_begin
 var end=baseline.fog_depth_end
 var sun=baseline.fog_sun_scatter
 if not prop.is_empty():
  var ratio=.419 if ending!="" else 1.
  fog=fog.lerp(Color(prop[0]),ratio)
  ambient=ambient.lerp(Color(prop[1]),ratio)
  power=prop[2]
  start=prop[3]
  end=prop[4]
  sun=prop[5]
 var rate=1. if snap else 1.-exp(-dt*2.589)
 blended=lerpf(blended,1.,rate)
 layer.fog_light_color=layer.fog_light_color.lerp(fog,rate)
 layer.ambient_light_color=layer.ambient_light_color.lerp(ambient,rate)
 layer.ambient_light_energy=lerpf(layer.ambient_light_energy,power,rate)
 layer.fog_depth_begin=lerpf(layer.fog_depth_begin,start,rate)
 layer.fog_depth_end=lerpf(layer.fog_depth_end,end,rate)
 layer.fog_sun_scatter=lerpf(layer.fog_sun_scatter,sun,rate)

