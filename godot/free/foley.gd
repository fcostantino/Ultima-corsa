extends Node
var live=[]
func _ready():
	var rng=RandomNumberGenerator.new()
	rng.seed=1804
	for k in 4:
		var wave=AudioStreamWAV.new()
		wave.format=AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate=16000
		wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wave.loop_end=16000
		var bytes=PackedByteArray()
		bytes.resize(32000)
		var filtered=0.
		for i in 16000:
			var t=float(i)/16000
			var noise=rng.randf_range(-1.,1.)
			filtered=filtered*.85+noise*.15
			var value=filtered*.76+noise*.04
			if k==1: value=filtered*.3+noise*.34*exp(-fmod(t*23,1)*18.)
			if k==2: value=(.38+sin(t*TAU*23)*.23)*(sin(t*TAU*69)*.5+sin(t*TAU*115)*.28+filtered)
			if k==3: value=filtered*.65+noise*.55*exp(-fmod(t*6,1)*27.)
			bytes.encode_s16(i*2,clampi(int(value*30000),-32767,32767))
		wave.data=bytes
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		voice.stream=wave
		voice.volume_db=-65
		voice.play()
		live.append(voice)

func update(m,quiet,braking):
	var ratio=m.speed/m.MAXIMUM[m.kind]
	for i in live.size():
		var v=live[i]
		var level=0.
		if i==0: level=.25*ratio+(.29 if braking and ratio>.1 else 0.)+m.bump*.8
		elif i==3: level=.52*clampf(1.-m.pos.distance_to(Vector2(m.tram_x,m.TRACK))/700.,0.,1.)
		elif i==m.kind: level=.22*ratio+(.06 if i==2 else 0.)
		v.pitch_scale=1. if i==3 else .65+1.4*ratio
		v.volume_db=linear_to_db(.0001 if quiet else maxf(level,.0001))

func silence():
	for voice in live: voice.stop()

func _exit_tree():
	silence()
