## Awarding hand, other hand and individual expression beats. Times in frames.
extends RefCounted

const S:=Vector3(-.083,1.171,0.)
const START:=Vector3(-.126,1.312,.110)
const EARLY:=[15.,8.,18.,13.,11.,21.,16.]
const HOME:=[204.,201.,199.,209.,192.,205.,202.]
const BLINKS=[
 [13.,88.,172.,221.,273.,310.],
 [33.,116.,198.,264.],
 [16.,93.,174.,248.,302.],
 [24.,103.,189.,246.,289.],
 [10.,76.,81.,159.,219.,293.],
 [30.,129.,207.,282.],
 [19.,109.,180.,257.,315.]]
var index:=0
var f:=.0
var beat:=.0
var time:=.0
var tempo:=.0
var nod:=.0
var blink:=.0
var look_down:=.0
var head_down:=.0
var lead:=.0
var roll:=.0
var lift:=.0
var tension:=.0
var smile:=.0
var lips:=.0
var response:=.0
var contract:Dictionary

func s(a:float,b:float)->float:return smoothstep(a,b,f)
func pulse(a:float,b:float,c:float,d:float)->float:return s(a,b)-s(c,d)
func arc(a:float,b:float,c:float)->float:return s(a,b)-s(b,c)
func pose(frame:float,id:int,setup:Dictionary):
 index=id
 f=frame
 contract=setup
 time=(f-1.)/30.
 beat=sin(time*(1.632+.113*id)+.81*id)
 tempo=sin(time*2.796+1.242*id)
 blink=.0
 for opening in BLINKS[id]:
  var a:float=opening
  var length:=1. if id in [0,4] else 1.16
  blink=maxf(blink,pulse(a,a+1.53*length,a+2.17*length,a+4.89*length))
 var observe:float=EARLY[id]
 var return_at:float=HOME[id]
 look_down=pulse(observe+1.,observe+15.3,return_at,return_at+13.4)
 head_down=pulse(observe+1.66,observe+15.72,return_at+.5,return_at+13.95)
 lead=pulse(10.,57.,85.,136.)
 response=s(208.,246.)
 nod=.0
 roll=.0
 lift=.0
 smile=.0
 lips=.0
 tension=.0
 match index:
  0:
   # The pilot fights the impulse to hurry, then gives a brisk second cue.
   smile=.38+.31*s(50.,94.)+.42*s(217.,238.)
   roll=.032-.042*lead-.101*pulse(203.,230.,267.,308.)
   tension=-.22+.38*arc(71.,89.,113.)-.42*arc(198.,220.,246.)
   nod=.084*arc(220.,229.,243.)+.143*arc(249.,258.,276.)-.032*arc(282.,298.,317.)
   lift=.041*pulse(232.,242.,277.,289.)
   lips=.21*arc(218.,230.,248.)+.27*arc(241.,248.,263.)
  1:
   # Verify, draw back, and formally assent after the carrier looks up.
   smile=-.061+.219*s(251.,307.)
   roll=.007+.028*arc(159.,185.,205.)
   tension=.724+.191*arc(112.,142.,166.)-.321*s(232.,283.)
   lift=.023*pulse(159.,181.,200.,224.)
   nod=.135*arc(232.,248.,276.)+.026*arc(278.,293.,313.)
   lips=.116*arc(225.,233.,248.)
  2:
   # The physician checks the receiving hand before relaxing her brow.
   smile=.28+.28*s(141.,218.)+.319*arc(241.,282.,317.)
   roll=.03+.063*pulse(138.,185.,218.,270.)
   tension=.041+.307*arc(113.,148.,197.)-.251*s(202.,236.)
   nod=.073*arc(228.,243.,268.)+.044*arc(278.,296.,312.)
   lift=.033*arc(100.,164.,188.)
   lips=.139*arc(218.,232.,243.)+.069*arc(255.,273.,289.)
  3:
   # A pause for the weight to settle, then a two-beat forge salute.
   smile=.134+.483*s(185.,235.)
   roll=-.031+.037*lead
   tension=.53+.132*arc(31.,48.,68.)-.296*s(214.,263.)
   nod=.053*arc(85.,98.,123.)+.136*arc(217.,230.,245.)+.078*arc(248.,259.,280.)
   lift=.026*arc(143.,169.,196.)
   lips=.204*arc(204.,218.,231.)+.156*arc(238.,249.,263.)
  4:
   # A clockmaker who catches himself silently counting the teeth.
   smile=.375+.819*s(163.,227.)-.236*s(284.,317.)
   roll=-.047+.108*arc(167.,195.,228.)-.06*arc(256.,281.,314.)
   tension=-.231+.503*arc(90.,131.,181.)-.34*arc(193.,214.,237.)
   nod=.059*arc(210.,216.,225.)+.076*arc(228.,236.,243.)+.112*arc(245.,255.,272.)
   lift=.035*arc(176.,197.,219.)
   lips=.165*arc(204.,214.,225.)+.161*arc(226.,235.,244.)+.245*arc(244.,255.,267.)
  5:
   # Finds the other person's eyes, salutes, then allows a small smile.
   smile=-.036+.342*s(249.,295.)
   roll=.009-.019*arc(223.,249.,281.)
   tension=.766-.363*s(219.,279.)
   nod=.192*pulse(230.,244.,252.,281.)
   lift=.026*arc(187.,206.,222.)
   lips=.108*arc(258.,268.,284.)
  6:
   # Trace the missing spoke. Leave the open gesture unanswered for a beat.
   smile=.028+.309*s(256.,301.)
   roll=-.014-.043*arc(151.,194.,234.)
   tension=.316-.264*s(233.,291.)
   nod=.082*arc(231.,252.,286.)
   lift=.034*arc(117.,178.,225.)
   lips=.138*arc(221.,239.,265.)

func matrix_pose()->Transform3D:
 var q:=s(7.,64.)
 var curve:=arc(1.,25.,53.)
 var start:=1.-s(1.,52.)
 var a:float=[-.053,.026,-.041,.031,-.046,.018,.052][index]
 var p:=START.lerp(S,q)+Vector3(-.012,.031,-.004)*curve
 var turn:=Basis.from_euler(Vector3(-.069*start+.027*curve,a*start-.032*curve,.014*curve+a*.49*start))
 return Transform3D(Basis(Vector3.UP,PI)*turn,p)

const Partner=preload("res://invest_resident/recipient.gd")

func receiver_mark()->Vector3:
 return Partner.mark(f)

func receiver_eye()->Vector3:
 return Partner.eye(f,index)

func focus(for_head:bool)->Vector3:
 var mark:=matrix_pose().origin if f<115. else receiver_mark()
 mark.y+=.009
 var other:=receiver_eye()
 var side:=1. if index in [0,3,6] else -1.
 var shift:=side*(.008+.018*pulse(213.,216.,247.,250.)-.021*pulse(272.,275.,297.,300.))
 if not for_head:
  other.x+=shift
  other.y+=.0018*beat
  mark.x+=.002*tempo
  mark.y+=.0027*beat
 var amount:=head_down if for_head else look_down
 return other.lerp(mark,amount)

func frame_for(direction:Vector3,back:Vector3)->Basis:
 var z:=direction.normalized()
 var x:=back.cross(z).normalized()
 return Basis(x,z.cross(x).normalized(),z)
func glove(left:bool,wrist:Vector3,forward:Vector3,dorsal:Vector3)->Transform3D:
 var bind:Basis=contract.left if left else contract.right
 return Transform3D(frame_for(forward,dorsal)*bind,wrist)
func choose(a:Transform3D,b:Transform3D,t:float)->Transform3D:
 return Transform3D(a.basis.slerp(b.basis,t).orthonormalized(),a.origin.lerp(b.origin,t))

func rest_limit(p:Transform3D,side:bool)->Transform3D:
 # Keep the released fingertips above the inner lip or on our own side.
 var basis:Basis=contract.left if side else contract.right
 var reach:float=(p.basis*basis.inverse()).z.z
 var room:=.194+.063*smoothstep(1.207,1.321,p.origin.y)
 room+=.061*(1.-smoothstep(.24,.667,reach))*smoothstep(1.249,1.317,p.origin.y)
 # Smooth clipping of the curve, including the first derivative.
 var dx:=p.origin.z-room
 p.origin.z=.052+.5*(p.origin.z+room-sqrt(dx*dx+.000064))
 var across:float=[.0,.076,.0,.109,.0,.101,.026][index]
 if side:p.origin.z+=across*smoothstep(1.135,1.236,p.origin.y)
 return p

func carry(anchor:Transform3D)->Transform3D:
 var grasp:Transform3D=anchor*contract.held
 var clear:=s(64.,74.)
 var retreat:=s(72.,89.)
 var rest:=s(89.,139.)
 var rise:=arc(75.,84.,119.)
 var style:float=[.039,.016,.024,.013,.052,.019,.027][index]
 grasp.origin+=Vector3(.008,.053,.002)*clear
 grasp.origin+=Vector3(.078,.034+style,-.234)*retreat
 grasp.origin+=Vector3(.006,.012,.0)*rise
 var slow:=glove(true,Vector3(.244,1.279+style,.264),Vector3(-.259,-.551,.796),Vector3(.842,.61,.11))
 if index in [1,5]:
  slow.origin.z+=.055
  slow.origin.x+=.031
 grasp=choose(grasp,slow,s(76.,93.))
 var p:=glove(true,Vector3(.242,1.122,.138),Vector3(.08,-.879,.446),Vector3(1.,.032,.092))
 var response_pose:=p
 var amount:=.0
 match index:
  0:
   p=glove(true,Vector3(.308,1.149,.131),Vector3(.101,-.819,.439),Vector3(.956,.165,-.041))
   response_pose=glove(true,Vector3(.236,1.364,.209),Vector3(-.205,.861,.392),Vector3(.922,.129,-.394))
   amount=pulse(187.,224.,249.,306.)
  1:
   p=glove(true,Vector3(.259,1.191,.177),Vector3(-.359,-.756,.483),Vector3(.763,.288,.561))
   response_pose=glove(true,Vector3(.206,1.28,.208),Vector3(-.847,.367,.239),Vector3(.198,.119,.965))
   amount=pulse(171.,226.,268.,322.)
  2:
   p=glove(true,Vector3(.219,1.263,.186),Vector3(-.516,-.473,.627),Vector3(.942,.148,.116))
   response_pose=glove(true,Vector3(.18,1.348,.211),Vector3(-.796,.484,.291),Vector3(.231,.012,.992))
   amount=pulse(159.,212.,264.,326.)
  3:
   p=glove(true,Vector3(.307,1.114,.175),Vector3(.013,-.875,.431),Vector3(.854,.258,.05))
   response_pose=glove(true,Vector3(.223,1.336,.206),Vector3(-.715,.451,.106),Vector3(.342,.109,.915))
   amount=pulse(177.,220.,269.,316.)
  4:
   p=glove(true,Vector3(.232,1.237,.157),Vector3(-.236,-.526,.723),Vector3(.838,.401,.082))
   response_pose=glove(true,Vector3(.238,1.322,.2),Vector3(.082,.965,.223),Vector3(.157,.301,-.913))
   amount=pulse(159.,205.,271.,318.)
  5:
   p=glove(true,Vector3(.323,1.16,.146),Vector3(.029,-.943,.318),Vector3(.939,.124,.079))
   response_pose=glove(true,Vector3(.197,1.345,.212),Vector3(-.914,.321,.142),Vector3(.317,.258,.938))
   amount=pulse(171.,223.,267.,313.)
  6:
   p=glove(true,Vector3(.24,1.209,.146),Vector3(-.173,-.678,.58),Vector3(.829,.442,.16))
   response_pose=glove(true,Vector3(.251,1.337,.186),Vector3(-.244,.724,.474),Vector3(.871,.3,-.375))
   amount=pulse(151.,211.,262.,326.)
 var endpoint:=choose(p,response_pose,amount)
 endpoint.origin.y+=.005*beat-.083*nod
 endpoint.origin.z+=.006*tempo
 var place:=choose(grasp,rest_limit(endpoint,true),rest)
 if index==5:place.origin.z+=.026*arc(86.,109.,133.)
 return place

func other()->Transform3D:
 var calm:=glove(false,Vector3(-.302,1.061,.146),Vector3(.048,-.912,.307),Vector3(-.979,.076,.057))
 var open:=glove(false,Vector3(-.212,1.22,.177),Vector3(.174,-.558,.724),Vector3(-.954,.148,.111))
 var t:=.0
 match index:
  0:
   t=.18+.42*arc(42.,79.,127.)+.37*arc(209.,240.,282.)
  1:
   open=glove(false,Vector3(-.166,1.317,.227),Vector3(.8,.37,.166),Vector3(-.12,.32,.958))
   t=1.-.92*s(67.,142.)
  2:
   open=glove(false,Vector3(-.168,1.232,.217),Vector3(.343,.15,.688),Vector3(-.661,-.75,.12))
   t=.57+.13*lead-.31*s(120.,209.)
  3:
   calm.origin.x=-.371
   t=.064+.27*arc(140.,195.,219.)
  4:
   t=.219+.29*lead+.47*arc(221.,254.,311.)
  5:
   calm.origin.x=-.318
   t=.013+.08*lead
  6:
   calm.origin.z-=.028
   open=glove(false,Vector3(-.233,1.326,.175),Vector3(.091,.781,.372),Vector3(-.884,.12,-.339))
   t=.26+.044*lead+.649*pulse(143.,210.,255.,323.)
 var p:=choose(calm,open,t)
 p.origin.y+=.004*beat-.041*nod
 p.origin.z+=.005*tempo
 return rest_limit(p,false)

