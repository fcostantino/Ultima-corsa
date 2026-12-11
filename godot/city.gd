extends RefCounted

const X = 1280
const Y = 960
const END = Vector2(12800,7680)
const RAIL = 3840
const HALF = 112
const COURT = 47

# Each block has two wings. A gold passage connects streets halfway along the block.
static func vertical(i:int,j:int):
	return i==4 or (i+2*j)%3 != 1

static func wings(i:int,j:int):
	var origin = Vector2(i*X,j*Y)+Vector2.ONE*HALF
	var size = Vector2(X,Y)-Vector2.ONE*HALF*2
	var axis = Vector2.RIGHT if vertical(i,j) else Vector2.DOWN
	var wing = size-axis*(size.dot(axis)*.5+COURT)
	return [Rect2(origin,wing),Rect2(origin+axis*(size.dot(axis)*.5+COURT),wing)]

static func tram(t:float,k:int=0):
	return Vector2(fposmod(6350+t*153+k*13700.0/3,13700)-450,RAIL)

static func closest(t:float,x:float):
	var best = tram(t)
	for k in [1,2]:
		var candidate = tram(t,k)
		if absf(candidate.x-x)<absf(best.x-x): best = candidate
	return best

static func resolve(b,t:float):
	var crash = false
	var edge = b.p.clamp(Vector2.ONE*-88,END+Vector2.ONE*88)
	if edge != b.p:
		crash = b.hit(b.p.direction_to(edge))
		b.p = edge
	var i = clampi(floori(b.p.x/X),0,9)
	var j = clampi(floori(b.p.y/Y),0,7)
	for box in wings(i,j):
		crash = eject(b,box.grow(16)) or crash
	var car = closest(t,b.p.x)
	if absf(b.p.x-car.x)<136 and absf(b.p.y-car.y)<46:
		var normal = Vector2.UP if b.p.y<=car.y else Vector2.DOWN
		b.p.y = car.y+normal.y*46
		if b.impact<=0:
			b.v *= .22
			b.impact = 1
			crash = true
	return crash

static func eject(b,box:Rect2):
	if not box.has_point(b.p): return false
	var d = b.p-box.get_center()
	var gap = box.size*.5-d.abs()
	var n = Vector2(signf(d.x),0) if gap.x<gap.y else Vector2(0,signf(d.y))
	b.p += n*(minf(gap.x,gap.y)+.1)
	return b.hit(n)

static func alley(p:Vector2):
	return absf(wrapf(p.x,-640,640))>HALF and absf(wrapf(p.y,-480,480))>HALF
