extends Node

# Original score in D minor. All four stems share a beat clock and are
# rendered to mono PCM during export. No synthesis happens on a baked build.
const RATE = 16000
const BEAT = .625
const DURATIONS = [.5, 2.0, 40.0, 1.4, .72, .4, 10.0, 40.0, 40.0, 1.0, .48]
const LOOPS = [0, 1, 2, 6, 7, 8, 9]
const TEMPOS = [1.0, .944, 1.059, 1.0, 1.122]
const CHORDS = [
	[38,53,60,64,69], [43,53,58,62,69], [36,52,58,62,67], [41,52,57,60,67],
	[34,53,57,62,65], [40,55,58,62,65], [45,55,61,64,70], [38,53,57,60,64],
	[43,53,58,62,69], [36,52,58,62,67], [41,52,57,60,67], [34,53,57,62,65],
	[40,55,58,62,65], [45,55,61,64,70], [38,53,57,60,64], [45,55,61,64,69]
]
const MELODY = [
	[69,72,76,74], [70,69,67,62], [64,67,74,72], [69,65,64,60],
	[62,65,69,72], [70,67,65,62], [61,64,70,69], [65,64,62,57],
	[62,67,70,69], [67,64,62,60], [65,69,72,76], [74,72,69,65],
	[67,70,74,77], [76,73,70,69], [65,69,64,62], [64,67,61,57]
]

var motor: AudioStreamPlayer
var air: AudioStreamPlayer
var music: AudioStreamPlayer
var bell: AudioStreamPlayer
var drums: AudioStreamPlayer
var keys: AudioStreamPlayer
var reeds: AudioStreamPlayer
var tyres: AudioStreamPlayer
var warning: AudioStreamPlayer
var cues = []
var muted := false
var _night := 0
var _leg := 0
var _ending := ""
var _waiting := ""
var _old_wait := ""
var _moving := false
var _last_speed := 0.0
var _braking := 0.0
var _cooldown := 0.0
var _phrase := 0
var _last_bar := 0

# Mix individual notes into the offline buffer. Piano, bass, muted guitar
# and reed have separate attack, overtone and decay curves.
func _note(buf:PackedFloat32Array, beat:float, length:float, midi:int, gain:float, instrument:int):
	var start = roundi(beat*BEAT*RATE)
	var count = mini(roundi(length*BEAT*RATE),buf.size()-start)
	var omega = TAU*440.0*pow(2.0,(midi-69)/12.0)
	var attack = [160.0,90.0,290.0,17.0][instrument]
	var decay = [2.4,3.8,5.6,.95][instrument]
	for i in count:
		var t = float(i)/RATE
		var a = omega*t
		var env = minf(1,t*attack)*minf(1,(count-i)/720.0)*exp(-t*decay)
		var v = 0.0
		match instrument:
			0: v = sin(a+.7*exp(-7*t)*sin(2.003*a))+.16*sin(a*1.004)
			1: v = sin(a)+.32*sin(a*2)+.15*sin(a*3)
			2: v = sin(a)+.34*sin(a*2.002)+.22*exp(-10*t)*sin(a*4.01)
			3:
				a += .27*sin(32*t)
				v = sin(a)+.39*sin(a*1.006)+.18*sin(a*3)
		buf[start+i]+=gain*env*v

func _score(kind:int,buf:PackedFloat32Array):
	for bar in 16:
		var beat = bar*4.0
		var chord = CHORDS[bar]
		var line = MELODY[bar]
		match kind:
			2:
				_note(buf,beat,1.38,chord[0],.36,1)
				_note(buf,beat+1.58,.69,chord[0]+7,.22,1)
				_note(buf,beat+2.55,1.38,chord[0]+12,.27,1)
				for k in range(1,5):
					_note(buf,beat+.06*k,2.4,chord[k],.097,0)
					if bar%4!=3: _note(buf,beat+2.57+.025*k,1.27,chord[k],.061,0)
			7:
				var pos = [.05,.58,1.55,2.58] if bar%2==0 else [.58,1.1,2.58,3.0]
				for k in 4:
					if bar%4==3 and k>1: break
					_note(buf,beat+pos[k],1.2,line[k],.31 if k==0 else .22,2)
			8:
				_note(buf,beat+.12,1.75,line[0]-12,.18,3)
				_note(buf,beat+1.64,.85,line[1]-12,.15,3)
				_note(buf,beat+2.56,1.34,line[3]-12,.19,3)
				if bar%2: _note(buf,beat+2.6,1.32,chord[3],.09,3)

func synthesize(kind:int,seconds:float,repeat:bool):
	var stream = AudioStreamWAV.new()
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var count = roundi(seconds*RATE)
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 9481+kind
	var hiss = 0.0
	var buf = PackedFloat32Array()
	buf.resize(count)
	if kind in [2,7,8]:
		_score(kind,buf)
	else:
		for k in count:
			var t = float(k)/RATE
			var a = t*TAU
			var noise = rng.randf_range(-1,1)
			hiss = .84*hiss+.16*noise
			var s = 0.0
			match kind:
				0: s = .48*sin(a*56+.38*sin(a*8))+.24*sin(a*112)+.14*sin(a*168+.4*sin(a*16))
				1: s = hiss*1.5
				3:
					for onset in [0.0,.243]:
						if t>=onset:
							var x = t-onset
							s += (.34*sin(TAU*x*841)+.21*sin(TAU*x*1750)+.07*sin(TAU*x*3126))*exp(-5.4*x)
				4:
					for n in 3:
						var x = t-.081*n
						if x>0: s += .39*sin(TAU*x*[587.33,698.46,880][n])*exp(-9*x)
				5: s = (noise*.52+.48*sin(a*79))*exp(-22*t)
				6:
					var tick = int(t/BEAT)
					var x = fmod(t,BEAT)
					var hat = x if x<BEAT*.56 else x-BEAT*.56
					s = (noise-hiss)*.21*exp(-55*hat)
					if tick%2==0:
						s += .57*sin(345*x+8*(1-exp(-65*x)))*exp(-13*x)
					else:
						s += (.18*sin(1165*x)+.43*hiss)*exp(-21*x)
					if tick%8==7 and x>.39: s += .31*hiss*exp(-31*(x-.39))
				9: s = .7*(noise-hiss)+.13*sin(a*939+.42*sin(a*19))
				10:
					var x = t if t<.14 else t-.14
					s = .45*sin(TAU*x*(659.25 if t<.14 else 493.88))*exp(-15*x)
			buf[k]=s
	for k in count:
		var ramp = minf(1,minf(k,count-k)/64.0)
		bytes.encode_s16(k*2,roundi(clampf(buf[k]*ramp,-1,1)*31600))
	stream.data = bytes
	if repeat:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream

func voice(kind:int,seconds:float,repeat:bool):
	var path = "res://voice%d.res"%kind
	var stream = load(path) if ResourceLoader.exists(path) else synthesize(kind,seconds,repeat)
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -80 if repeat else -15
	add_child(player)
	return player

func _ready():
	var tracks = []
	for k in DURATIONS.size():
		tracks.append(voice(k,DURATIONS[k],k in LOOPS))
	motor=tracks[0]
	air=tracks[1]
	music=tracks[2]
	bell=tracks[3]
	cues=[tracks[4],tracks[5]]
	drums=tracks[6]
	keys=tracks[7]
	reeds=tracks[8]
	tyres=tracks[9]
	warning=tracks[10]
	# Start together after loading the last resource to avoid timing drift.
	for k in LOOPS: tracks[k].play()

func scene(night:int,leg:int,ending:String,waiting:String):
	_night=clampi(night,0,4)
	_leg=leg
	_ending=ending
	_waiting=waiting

func _fade(player:AudioStreamPlayer,db:float,dt:float):
	player.volume_db=lerpf(player.volume_db,db,1.0-exp(-dt*5.0))

func mix(b,active:bool):
	var dt=clampf(get_process_delta_time(),.001,.12)
	var speed=b.v.length()
	var ratio=clampf(speed/250.0,0,1)
	var club=_ending=="Club"
	var yard=_ending=="Cortile"
	var bar=int(music.get_playback_position()/(BEAT*4))
	if bar<_last_bar: _phrase=(_phrase+1)%4
	_last_bar=bar
	var answer=(bar/4+_night+_phrase)%4
	var tempo=TEMPOS[_night]
	for track in [music,drums,keys,reeds]: track.pitch_scale=tempo
	_fade(music,-13 if club or yard else (-16 if active else -19),dt)
	var groove=-13 if club else -27
	if active: groove=[-19,-23,-15][clampi(_leg,0,2)]+(2 if _night==2 else 0)
	_fade(drums,groove if active or club or yard else -80,dt)
	var pluck=club or (active and (answer==0 or (_leg==2 and answer!=2)))
	var reed=yard or (active and (answer==2 or (_night==4 and answer==1)))
	_fade(keys,-12 if pluck else -75,dt)
	_fade(reeds,-12 if reed else -75,dt)
	_cooldown=maxf(0,_cooldown-dt)
	if not active:
		motor.volume_db=-80
		air.volume_db=-80
		tyres.volume_db=-80
		if _moving:
			bell.stop()
			warning.stop()
			cues[1].stop()
			if _ending.is_empty(): cues[0].stop()
		_braking=0.0
		_old_wait=""
	else:
		if _moving and (_last_speed-speed)/dt>280 and speed>18 and b.impact<=0:
			_braking=1.0
		_braking=move_toward(_braking,0,dt*3.2)
		if _waiting!="" and _old_wait=="" and _cooldown<=0:
			warning.play()
			_cooldown=2.2
		_old_wait=_waiting
		motor.pitch_scale=lerpf(motor.pitch_scale,.84+ratio*1.8+(.15 if b.boost else 0),1-exp(-14*dt))
		_fade(motor,-27+ratio*9-_braking*4,dt)
		_fade(air,(-30 if _night==1 else -45)+ratio*13,dt)
		var friction=maxf(_braking,absf(b.lean)*ratio*.8)
		tyres.pitch_scale=.72+ratio*.46
		tyres.volume_db=-23+linear_to_db(maxf(.001,friction))
	_last_speed=speed
	_moving=active

func toggle():
	muted=not muted
	AudioServer.set_bus_mute(0,muted)

func _exit_tree():
	for player in get_children(): player.stop()
