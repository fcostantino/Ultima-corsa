extends RefCounted

# Body space in metres. The GLB stores leg membership in UV2.x, independent
# of stance and of overlapping shoe silhouettes.
const PELVIS := [Vector3(-.20,1.128,.104),Vector3(-.22,1.128,-.104)]
const KNEE := [Vector3(.024,.70,.108),Vector3(-.145,.70,-.081)]
const ANKLE := [Vector3(-.003,.319,.025),Vector3(-.228,.319,.009)]
const PREFIX := ["support_","rear_"]
var hip_delta:=Vector3.ZERO
var foot:=Transform3D.IDENTITY
var plant:=0.

func solve(mat:ShaderMaterial,i:int,goal:Vector3,angle:float):
	var hip:Vector3=PELVIS[i]+hip_delta
	var a:Vector3=KNEE[i]-PELVIS[i]
	var b:Vector3=ANKLE[i]-KNEE[i]
	var axis:=(goal-hip).normalized()
	var along:=(goal-hip).length()
	var x:=(a.length_squared()-b.length_squared()+along*along)/(2*along)
	var pole:=Vector3(1.,0.,.16 if i==0 else -.16).slide(axis).normalized()
	var knee:=hip+axis*x+pole*sqrt(maxf(0.,a.length_squared()-x*x))
	var thigh_basis:=Basis(Quaternion(a.normalized(),(knee-hip).normalized()))
	var shin_basis:=Basis(Quaternion(b.normalized(),(goal-knee).normalized()))
	var shoe_basis:=Basis(Vector3.UP,angle)
	var thigh:=Transform3D(thigh_basis,hip-thigh_basis*PELVIS[i])
	var shin:=Transform3D(shin_basis,goal-shin_basis*ANKLE[i])
	foot=Transform3D(shoe_basis,goal-shoe_basis*ANKLE[i])
	mat.set_shader_parameter(PREFIX[i]+"thigh",thigh)
	mat.set_shader_parameter(PREFIX[i]+"shin",shin)
	mat.set_shader_parameter(PREFIX[i]+"shoe",foot)

func update(mat:ShaderMaterial,t:float,crouch:float,shift:float):
	# Swing outside the deck first. Keep the sole level through contact.
	var outwards:=smoothstep(.0,.13,t)*(1.-smoothstep(.48,.72,t))
	plant=smoothstep(.115,.285,t)*(1.-smoothstep(.405,.565,t))
	var recovery:=sin(PI*smoothstep(.405,.72,t))
	var swing:=.16*smoothstep(.00,.24,t)-.31*smoothstep(.238,.46,t)+.15*smoothstep(.48,.72,t)
	var drop:=.216*plant
	hip_delta=Vector3(shift*.48,-crouch-.195*plant,-.049*outwards)
	var torso:=Vector3(shift,-crouch-.118*plant,-.032*outwards)
	mat.set_shader_parameter("pelvis_delta",hip_delta)
	mat.set_shader_parameter("torso_delta",torso)
	solve(mat,0,Vector3(-.009,.319,.054),.59)
	solve(mat,1,Vector3(-.286+swing,.319-drop+.048*recovery,-.049-.211*outwards),-1.11-.22*outwards)
	return torso
