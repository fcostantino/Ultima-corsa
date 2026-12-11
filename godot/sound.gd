extends Node

var motor: AudioStreamPlayer
var air: AudioStreamPlayer
var music: AudioStreamPlayer
var bell: AudioStreamPlayer
var cues = []
var muted := false

func synthesize(kind:int,seconds:float,repeat:bool):
	var stream = AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var count = int(seconds*22050)
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 9
	var hiss = 0.0
	for k in count:
		var t = k/22050.0
		var a = t*TAU
		var s = 0.0
		match kind:
			0: s = .46*sin(a*56+.38*sin(a*8))+.2*sin(a*112)+.12*sin(a*168+.4*sin(a*16))
			1:
				hiss = .84*hiss+.16*rng.randf_range(-1,1)
				s = hiss
			2:
				var beat = int(t*4)
				var chord = int(t/4)
				var root = [146.83,116.54,174.61,130.81][chord]
				var note = [1,1.5,2,2.3784,3,2,1.5,2.245][(beat+chord*3)%8]
				var x = fmod(t,.25)
				var y = fmod(t,1.0)
				s = .23*sin(TAU*x*root*note)*exp(-15*x)*minf(1,x*150)
				s += .36*sin(TAU*y*root*.5)*exp(-4*y)*minf(1,y*80)
				s += .18*sin(360*y+6*(1-exp(-60*y)))*exp(-16*y)
			3,4:
				var f = 784 if kind==3 else 523
				s = (.45*sin(a*f)+.17*sin(a*f*2.01))*exp(-6*t)
				if t>.115: s += .32*sin((t-.115)*TAU*f*1.5)*exp(-7*(t-.115))
			5: s = (rng.randf_range(-.5,.5)+.47*sin(a*79))*exp(-22*t)
		bytes.encode_s16(2*k,int(clampf(s,-1,1)*32000))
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
	player.volume_db = -16
	add_child(player)
	if repeat: player.play()
	return player

func _ready():
	motor = voice(0,.5,true)
	air = voice(1,1,true)
	music = voice(2,16,true)
	bell = voice(3,.9,false)
	cues = [voice(4,.9,false),voice(5,.4,false)]

func mix(b,active:bool):
	var ratio = b.v.length()/362
	motor.pitch_scale = .85+ratio*2.4
	motor.volume_db = -26+ratio*9 if active else -80
	air.volume_db = -34+ratio*22 if active else -80
	music.volume_db = -16 if active else -13

func toggle():
	muted = not muted
	AudioServer.set_bus_mute(0,muted)

func _exit_tree():
	for player in get_children(): player.stop()
