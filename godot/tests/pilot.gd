extends RefCounted

func next(s):
	var c=s.city
	var aim=c.heading
	var gap=c.distance-c.along
	if gap<140 and s.nav.path.size()>1:
		aim=s.nav.path[0].direction_to(s.nav.path[1])
	var stop=s.leg==1 or (s.leg==2 and s.stage in [0,4])
	var brake=c.b==s.goal() and stop and gap<80+s.bike.v.length_squared()/980
	if c.blocked(c.b)!="" and gap<90+s.bike.v.length_squared()/950: brake=true
	if gap>c.distance-2 and gap<90 and (not stop or c.b!=s.goal()): brake=false
	return [aim,not brake,brake,false]
