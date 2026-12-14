extends Node
var live=[]
func _ready():
	if DisplayServer.get_name()=="headless":return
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

func drive(r:float,load_amount:float,brake:float,impact:float,muted:bool):
	var gain=[.37*r*r,.18*r+.13*brake, (.07+.18*load_amount)*minf(1,r*6),.5*impact]
	var pitch=[.66+r,.47+1.47*r,.72+2.35*r,.7]
	for i in live.size():
		live[i].pitch_scale=pitch[i]
		live[i].volume_db=linear_to_db(.0001 if muted else maxf(.0001,gain[i]))

func _exit_tree():
	for voice in live: voice.stop()
