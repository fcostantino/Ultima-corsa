extends RefCounted

const Map = preload("res://ticinese.gd")
const SCALE = 18.0
const ANGLE = -1.14
# The quiet route favours fewer crossings. Its cost is never shown as metres.
const CROSSING_COST = 28.0 * SCALE
const CACHE_SIZE = 8
const PREVIEW = 42.0 * SCALE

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
var _trees = {}
var _path_ids = []
var _approach = -1
var _turn_offset = 0.0
var _turn_exit = Vector2.ZERO
var _turn_text = ""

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

# A crossing has weight one and a signal has weight two. Include the
# additional marshal stops defined by the game as well as the map nodes.
static func _crossing_weight(node):
	return maxi(1 if node in [926,515,48,936,832] else 0, Map.NODES[node][2])

# A bounded cache of reverse shortest-path trees allows comparing café
# orders without changing the route under the rider's tyres.
func _tree(goal,quiet):
	var key=goal*2+int(quiet)
	if _trees.has(key): return _trees[key]
	var cost={}
	cost[goal]=0.0
	var lengths={}
	lengths[goal]=0.0
	var stops={}
	stops[goal]=0
	var exits={}
	var q=[goal]
	while not q.is_empty():
		var v=q.pop_back()
		var weight=_crossing_weight(v)
		var base=cost[v]+(CROSSING_COST*weight if quiet else 0.0)
		for u in incoming[v]:
			var length=incoming[v][u]
			var total=base+length
			if total>=cost.get(u,INF): continue
			exits[u]=v
			cost[u]=total
			lengths[u]=lengths[v]+length
			stops[u]=stops[v]+int(weight>0)
			if u not in q: q.append(u)
		q.sort_custom(func(a,b): return cost[a]>cost[b])
	if _trees.size()>=CACHE_SIZE: _trees.erase(_trees.keys()[0])
	_trees[key]={"via":exits, "lengths":lengths, "stops":stops}
	return _trees[key]

func refresh(node,goal):
	if goal!=end or cached_safe!=safe:
		end=goal
		cached_safe=safe
		last=-1
		var active=_tree(goal,safe)
		via=active.via
		distances=active.lengths
	if last==node: return
	last=node
	_approach=-1
	path.clear()
	_path_ids.clear()
	while true:
		_path_ids.append(node)
		path.append(points[node])
		if not via.has(node): break
		node=via[node]

func meters_between(a,b):
	return _tree(b,false).lengths.get(a,INF)/SCALE

func meters_to(city,goal):
	return maxf(0,city.distance-city.along)/SCALE+meters_between(city.b,goal)

func remaining(city):
	return (maxf(0,city.distance-city.along)+distances.get(city.b,0.0))/SCALE

func has_alternative(city):
	if end<0 or city.b==end: return false
	var fast=_tree(end,false)
	var quiet=_tree(end,true)
	return quiet.stops.get(city.b,0)<fast.stops.get(city.b,0)

func alternative_info(city):
	if not has_alternative(city): return "Itinerario unico"
	var fast=_tree(end,false)
	var quiet=_tree(end,true)
	var saved=fast.stops[city.b]-quiet.stops[city.b]
	var extra=roundi((quiet.lengths[city.b]-fast.lengths[city.b])/SCALE)
	var noun="attraversamento" if saved==1 else "attraversamenti"
	return "+%d m   •   −%d %s" % [extra,saved,noun]

# OSM inserts points on bends, crossings and traffic lights. Skip these
# if there is no actual choice of exit to communicate to the player.
func _find_turn(city):
	if _approach==city.a: return
	_approach=city.a
	_turn_text=""
	_turn_offset=0.0
	_turn_exit=Vector2.ZERO
	var previous=city.a
	var approach=city.heading
	for i in range(path.size()-1):
		var node=_path_ids[i]
		var outgoing=path[i].direction_to(path[i+1])
		var turn=approach.angle_to(outgoing)
		var options=links[node].size()-int(links[node].has(previous))
		if absf(turn)>2.57 or options>1:
			_turn_exit=outgoing
			if absf(turn)>2.57:
				_turn_text="Inversione"
			elif absf(turn)<.42:
				_turn_text="Dritto"
			else:
				_turn_text="A destra" if turn>0 else "A sinistra"
			return
		_turn_offset+=path[i].distance_to(path[i+1])
		previous=node
		approach=outgoing

func guidance(city):
	_find_turn(city)
	if _turn_text!="" and city.distance-city.along+_turn_offset<=PREVIEW:
		return _turn_exit
	return city.heading

func turn_info(city):
	_find_turn(city)
	if _turn_text=="": return "Arrivo  ·  %d m" % ceili(remaining(city))
	var metres=maxf(0,city.distance-city.along+_turn_offset)/SCALE
	return _turn_text+"  ·  "+("ora" if metres<4 else "%d m" % ceili(metres))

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
