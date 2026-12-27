extends RefCounted

const Geo=preload("res://milano/percorsi.gd")
var points:=PackedVector2Array()
var lengths:=PackedFloat32Array([0])
var length:=0.0

func _init(id:int):
	for p in Geo.POINTS[id]:
		var next:=Vector2(p[0],p[1])
		if points.size():
			length+=points[-1].distance_to(next)
			lengths.append(length)
		points.append(next)

func xy(s:float)->Vector2:
	var j:=clampi(lengths.bsearch(s),1,lengths.size()-1)
	return points[j-1].lerp(points[j],(s-lengths[j-1])/(lengths[j]-lengths[j-1]))

func frame(s:float,x:=0.)->Transform3D:
	var p:=xy(s)
	var tangent:=(xy(s+11.)-xy(s-11.)).normalized()
	var along:=Vector3(tangent.x,0,tangent.y)
	var right:=along.cross(Vector3.UP)
	return Transform3D(Basis(along,Vector3.UP,right),Vector3(p.x,0,p.y)+right*x)
