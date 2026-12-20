extends "res://src/ink.gd"
## Hit tests share each rotating part's transform with the illustration.
const PIVOT := Vector2(918,407)
const PIN := Vector2(1017,423)
const SWING_TIME := .38
const ARM := 133.
const BRONZE := [-13,57,-22,63,-27,74,-30,106,-38,126,-44,131,-44,139,
	44,139,44,131,38,126,30,106,27,74,22,63,13,57]
var gong := Transform2D.IDENTITY
var hammer := Transform2D.IDENTITY
var lift := 0.
var guest := Vector2.ZERO
var glow_phase := 0.


func pose(t: float, opened: float, swing: float, sound: float, feet: Vector2, present: bool) -> void:
	lift = smoothstep(0., .72, opened)
	var angle := -.98 + .012 * sin(t * 2.3)
	if swing > 0.:
		angle = -.98 + 1.33 * pow(clampf(swing/SWING_TIME,0.,1.),1.72)
		if swing > SWING_TIME:
			var u := swing - SWING_TIME
			angle = .35 * cos(u*11.) * exp(-u*3.7)
	hammer = Transform2D(angle,PIN)
	var sway := .009 * sin(1.74*t)
	if sound >= 0.:
		sway += .34 * sin(sound*11.) * exp(-sound*2.2)
	gong = Transform2D(sway,PIVOT)
	guest = feet if present else Vector2.INF
	glow_phase = .6 + .18 * sin(3.7*t) + .09 * cos(8.4*t)
	queue_redraw()


func covered(at: Vector2) -> bool:
	return Rect2(817,395,315,216.-lift*204.).has_point(at)


func pick(at: Vector2) -> String:
	if lift == 0. or covered(at):
		return ""
	var b := gong.affine_inverse() * at
	if Geometry2D.is_point_in_polygon(b,pts(BRONZE)) or b.distance_to(V(0,140)) < 12.:
		return "bell"
	var head := hammer.affine_inverse() * at
	if head.distance_to(V(0,ARM)) < 23. or Rect2(-5,0,10,ARM).has_point(head):
		return "hammer"
	return ""


func _draw() -> void:
	if lift > 0.:
		draw_set_transform_matrix(gong)
		_bronze()
		draw_set_transform_matrix(hammer)
		_hammer()
		draw_set_transform_matrix(Transform2D.IDENTITY)
		glow(V(917,530), 152., Color(1.,.6,.23,.26*glow_phase), .54)
	# The relief folds like a bellows, leaving the gilt bottom rail rigid.
	var bottom := 611.-204.*lift
	g("341133","a12630", [817,395,1132,395,1132,bottom,817,bottom])
	for i in 16:
		var x := 818.+19.5*i
		g("2b0c2b80","e7553760",[x,395,x+17,395,x+17,bottom,x,bottom],0)
	l("f5ad54",[817,bottom-6,1132,bottom-6],2.)
	if lift < .96:
		draw_set_transform(V(974,395.+(bottom-395.)*.53),0.,V(1.,1.-lift))
		for i in 2:
			var k := 1.-.37*i
			p("d88744" if i==0 else "992837",[-65*k,0,0,-75*k,65*k,0,0,75*k])
			p("7e1c36" if i==0 else "3a122e",[-60*k,0,0,-69*k,60*k,0,0,69*k])
		star("f7b255",0,0,29.)
		dot("962035",0,0,10.)
		for side in [-1.,1.]:
			l("eeba6180",[side*76.,0,side*132.,0],2.)
			star("ffbd55",side*132.,0,9.)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	g("ab764f","321027",[814,bottom-2,1135,bottom-2,1129,bottom+6,818,bottom+6])
	l("ffd092",[814,bottom-2,1134,bottom-2],1.45)
	# When the counterweight breaks, the spring pushes this brass catch
	# up and winds the screen onto the roller above the gate.
	var y := 594.-lift*8.
	g("f8ba58","a54a2d",[708,y,768,y,765,595,711,595])
	l("ffda83",[709,y,769,y],1.7)
	l("15102b",[766,y+2,792,595,805,583,805,410],6.)
	l("a56549",[766,y,790,593,803,581,803,410],2.)
	for pin in [Vector2(790,595), Vector2(805,583), Vector2(805,410)]:
		dot("170f2a",pin.x,pin.y,9.)
		dot("a8643f",pin.x,pin.y,7.)
		draw_set_transform(pin,lift*PI*2.)
		star("ffca71",0,0,6.)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if guest.is_finite():
		var lean := (guest.x-935.)*.2
		p("12102a8c",[guest.x-26.,684,guest.x+21.,684,guest.x+lean+32.,709,guest.x+lean-29.,704])
		glow(guest,54.,"080420be",.14)


func _bronze() -> void:
	box("1d0e24",-2,-13,4,70)
	for i in 4:
		draw_arc(V(0,9+12*i),6.,0.,TAU,12,Color("451c21"),3.)
		draw_arc(V(0,9+12*i),6.,PI*.8,PI*1.35,8,Color("efaa58"),1.4)
	dot("632333",0,140,12)
	dot("feae46",-3,143,7)
	g("561a28","ffb246",BRONZE,0)
	p("992f28", [-22,67,-7,59,4,60,11,101,31,132,-15,132])
	g("fed76e","b64b28",[-24,69,-9,60,-13,92,-12,117,-21,131,-38,131,-29,105])
	p("fff4ad",[-24,72,-20,69,-24,107,-34,127,-27,106])
	p("8d2c23",[14,60,24,69,30,106,38,125,21,110])
	for y in [75,98,106,129,136]:
		var w := 28. if y < 106 else 31. if y < 129 else 44.
		g("ffcf61","67212b",[-w,y-2,w,y-2,w,y+2,-w,y+2],0)
		l("fff1a3",[-w,y-2,w*.37,y-2],1.3)
	for x in [-19.,0.,19.]:
		p("692022",[x-5,87,x,79,x+5,87,x,95])
		p("fdab47",[x-3,87,x,84,x+3,87,x,90])
	glass_glint(V(-24,76),21.,Color("ffdb8680"))


func _hammer() -> void:
	g("ffc36d","471b2a",[-5,0,6,0,6,ARM,-5,ARM],0)
	dot("230e24",0,0,14.)
	dot("b15c33",0,0,10.)
	dot("ffd57e",-2,-2,5.)
	dot("4a1122",0,ARM,23.)
	dot("c3252a",0,ARM,20.)
	dot("f96432",-4,ARM-4,14.)
	dot("ffb853",-7,ARM-8,8.)
	for i in [-10.,10.]:
		l("ffc572", [i,ARM-16,i,ARM+16],2.)
