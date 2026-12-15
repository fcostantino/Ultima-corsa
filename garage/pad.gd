extends Control
var game
var fingers:={}
var origin:=Vector2.ZERO
var analog:=0.
var steering_id:=-1
const W:=Color("fff3dc")
const Y:=Color("ffb446")
const DARK:=Color("101725df")
const GREEN:=Color("56e6c6")
func release():
	fingers.clear()
	steering_id=-1
	analog=0.

func touch(e):
	var p:Vector2=e.position
	var id:int=e.index
	if e is InputEventScreenTouch:
		if not e.pressed or e.canceled:
			fingers.erase(id)
			if id==steering_id:
				analog=0
				steering_id=-1
			return
		if p.y<110:
			if p.x>size.x-110: game.reset_run()
			elif p.x>size.x-220: game.muted=not game.muted
			elif p.x>size.x-345: game.stats=not game.stats
			return
		if p.x<size.x*.53 and steering_id==-1:
			steering_id=id
			origin=p
			return
	if id==steering_id:
		var x:=clampf((p.x-origin.x)/103.,-1,1)
		analog=signf(x)*pow(maxf(absf(x)-.055,0)/.945,1.35)
	elif p.x>size.x-405 and p.y>size.y-375:
		fingers[id]="brake" if p.x<size.x-236 else ("boost" if p.y<size.y-198 else "gas")
	else: fingers.erase(id)

func panel(rect:Rect2,color:Color,r:=22):
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(r)
	draw_style_box(style,rect)

func label(p:Vector2,t:String,n:=22,c:=W):
	draw_string(ThemeDB.fallback_font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func pedal(center:Vector2,w:float,title:String,key:String,c:Color):
	var held:bool=game.held(key)
	panel(Rect2(center-Vector2(w/2,58),Vector2(w,116)),c if held else DARK,32)
	draw_arc(center-Vector2(0,37),w*.28,1.24,1.9,14,c if not held else DARK,4,true)
	var font:=ThemeDB.fallback_font
	var l:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	label(center+Vector2(-l/2,6),title,24,DARK if held else c)

func _draw():
	if not game:return
	var w:=size.x
	var h:=size.y
	panel(Rect2(42,25,191,74),DARK)
	label(Vector2(61,78),"%02d"%roundi(game.speed*3.6),45)
	label(Vector2(136,75),"km/h",21,Y)
	panel(Rect2(w/2-162,25,324,74),DARK)
	label(Vector2(w/2-139,72),"%05.2f s" % game.clock,29)
	label(Vector2(w/2+21,70),"VARCHI  %d/8"%game.score,18,GREEN)
	draw_line(Vector2(w/2-137,89),Vector2(w/2-137+274*game.progress,89),Y,4)
	panel(Rect2(w-330,25,300,74),DARK)
	label(Vector2(w-304,70),"FPS" if not game.stats else str(Engine.get_frames_per_second()),19)
	label(Vector2(w-213,70),"MUTO" if game.muted else "AUDIO",18)
	label(Vector2(w-115,70),"RESET",18,Y)
	var o:=origin if steering_id!=-1 else Vector2(192,h-145)
	panel(Rect2(o-Vector2(133,52),Vector2(266,104)),DARK,52)
	label(o+Vector2(-115,10),"‹",38)
	label(o+Vector2(100,10),"›",38)
	draw_circle(o+Vector2(analog*86,0),37,Y if steering_id!=-1 else W,true,-1,true)
	pedal(Vector2(w-315,h-121),151,"FRENO","brake",Color("ff8669"))
	pedal(Vector2(w-136,h-121),179,"GAS","gas",W)
	pedal(Vector2(w-136,h-263),179,"SPINTA","boost",Y)
	var msg:String=game.notice if game.hint_time>0 else ""
	if game.clock==0 and not (game.simple and game.hint_time>0):msg="Pollice sinistro: sterza  ·  Tieni GAS o SPINTA"
	if msg!="":
		var width:=ThemeDB.fallback_font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		panel(Rect2((w-width)/2-19,119,width+38,44),DARK)
		label(Vector2((w-width)/2,148),msg,20,W)
