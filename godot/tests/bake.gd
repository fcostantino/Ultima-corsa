extends SceneTree

# Precompute the complete score, road Foley and cues once at build time.
func _initialize():
	var studio = preload("res://sound.gd").new()
	var total = 0
	for k in studio.DURATIONS.size():
		var length_sec = studio.DURATIONS[k]
		var clip = studio.synthesize(k,length_sec,k in studio.LOOPS)
		if absf(clip.get_length()-length_sec)>.001 or clip.data.count(0)==clip.data.size():
			push_error("Missing or silent track %d" % k)
			studio.free()
			quit(1)
			return
		total+=clip.data.size()
		if ResourceSaver.save(clip,"res://voice%d.res"%k)!=OK:
			studio.free()
			quit(1)
			return
	print("AUDIO ",studio.DURATIONS.size()," tracks · ",total," bytes mono PCM")
	studio.free()
	quit()
