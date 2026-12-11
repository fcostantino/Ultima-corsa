extends RefCounted
const Map = preload("res://ticinese.gd")
const SCALE = 18.0
const ANGLE = -1.14
var points = PackedVector2Array()
var links = []
var incoming = []
var safe = false
var cached_safe = false
var end = -1
var via = {}
var distances = {}
var path = PackedVector2Array()
var last = -1

static func world(x,y):
	return Vector2(x,y).rotated(ANGLE)*SCALE

func _init():
	for n in Map.NODES:
		points.append(world(n[0],n[1]))
		links.append({})
		incoming.append({})
	for e in Map.SEGS:
		connect_edge(e[0],e[1],e)
		if not e[3]: connect_edge(e[1],e[0],e)

func connect_edge(a,b,e):
	links[a][b]=e
	incoming[b][a]=points[a].distance_to(points[b])

# Reverse Dijkstra. Reuse the tree until a destination or preference changes.
func refresh(node,goal):
	if goal!=end or cached_safe!=safe:
		end=goal
		cached_safe=safe
		last=-1
		via.clear()
		distances.clear()
		distances[goal]=0.0
		var q=[goal]
		while q.size():
			var v=q.pop_back()
			for u in incoming[v]:
				var cost=incoming[v][u]
				if safe and not links[u][v][5]: cost*=1.6
				var total=cost+distances[v]
				if total>=distances.get(u,INF): continue
				via[u]=v
				distances[u]=total
				if u not in q: q.append(u)
			q.sort_custom(func(a,b): return distances[a]>distances[b])
	if last==node: return
	last=node
	path.clear()
	path.append(points[node])
	while via.has(node):
		node=via[node]
		path.append(points[node])

func choose(a,b,aim):
	var next=-1
	var best=-INF
	var forward=points[a].direction_to(points[b])
	var dir=forward if aim==Vector2.ZERO else aim
	for c in links[b]:
		var score=points[b].direction_to(points[c]).dot(dir)
		if c==a and links[b].size()>1: score-=.28
		if score>best:
			best=score
			next=c
	return next
