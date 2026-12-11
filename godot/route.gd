extends RefCounted

const City = preload("res://city.gd")
const STEP = Vector2(640,480)
var path := PackedVector2Array()
var key = Vector2i(-1,-1)
var finish = Vector2i(-1,-1)
var safe = false

func node(p:Vector2):
	return Vector2i((p/STEP).round().clamp(Vector2.ZERO,Vector2(20,16)))

func edge(a:Vector2i,b:Vector2i):
	if b.x<0 or b.y<0 or b.x>20 or b.y>16: return false
	if a.x==b.x and a.x%2==0: return true
	if a.y==b.y and a.y%2==0: return true
	if safe: return false
	var cell = Vector2i(mini(a.x,b.x)/2,mini(a.y,b.y)/2)
	return City.vertical(cell.x,cell.y)==(a.x==b.x)

func refresh(p:Vector2,goal:Vector2):
	var start = node(p)
	var end = node(goal)
	if start==key and finish==end: return
	key = start
	finish = end
	# A* over half-blocks. The rider can always leave a passage already entered.
	var cost = {}
	var parent = {}
	var pending = [start]
	cost[start] = 0.0
	while not pending.is_empty():
		var at = pending.pop_back()
		if at==end: break
		for direction in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var next = at+direction
			var was_safe = safe
			if at==start and at.x%2 and at.y%2: safe=false
			var allowed = edge(at,next)
			safe=was_safe
			if not allowed: continue
			var segment = 640 if direction.x else 480
			var narrow = (direction.x!=0 and at.y%2) or (direction.y!=0 and at.x%2)
			var value = cost[at]+segment*(1.06 if narrow else 1.0)
			if value>=cost.get(next,INF): continue
			cost[next]=value
			parent[next]=at
			if next not in pending: pending.append(next)
		pending.sort_custom(func(a,b): return cost[a]+heuristic(a,end)>cost[b]+heuristic(b,end))
	path.clear()
	var here = end
	while parent.has(here):
		path.append(Vector2(here)*STEP)
		here = parent[here]
	path.append(Vector2(start)*STEP)
	path.reverse()

func heuristic(a,b):
	var d = (a-b).abs()
	return d.x*640+d.y*480

func lead(p:Vector2,goal:Vector2):
	if path.size()<2 or p.distance_to(goal)<175: return goal
	var axis = path[0].direction_to(path[1])
	var offset = (p-path[0]).dot(axis.orthogonal())
	if absf(offset)>109: return path[0]
	if path.size()>2 and p.distance_to(path[1])<115:
		return path[1]+path[1].direction_to(path[2])*115
	if path.size()==2: return goal
	return path[1]
