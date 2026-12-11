extends SceneTree

# Move synthesis off the phone. Save native PCM resources, with no codec or plugin.
func _initialize():
	var studio = preload("res://sound.gd").new()
	var lengths = [.5,1.0,16.0,.9,.9,.4]
	for k in 6:
		var clip = studio.synthesize(k,lengths[k],k<3)
		if ResourceSaver.save(clip,"res://voice%d.res"%k)!=OK:
			quit(1)
			return
	studio.free()
	quit()
