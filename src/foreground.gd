extends Node2D
## Screen-space silhouettes. The fronds move as individual cutouts and the
## smoke separates from the moving barrel at the moment of the shot.
const INK := Color("090b24")
const NIGHT := Color("0d1031")
const BLUE := Color("171a42")
const BLACK := Color("070818")
const STEEL := Color("161632")
const EDGE := Color("343055")
const COPPER := Color("cc6a51")
const CROWN := Vector2(69, 102)
const TIP := Vector2(413, -1)
var raise := 0.
var _clock := 0.
var _aim := Vector2.ZERO
var _kick := 0.
var _focus := 0.
var _shot := -10.
var _smoke := Vector2.ZERO
var _glow := GradientTexture2D.new()

func _init() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("ffefcce0"), Color("ffad5266"), Color("fc4f2100")])
	g.offsets = PackedFloat32Array([0., .29, 1.])
	_glow.width = 128
	_glow.height = 128
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(.5,.5)
	_glow.fill_to = Vector2(1.,.5)

func update_scene(time:float, drift:Vector2, kick:float, zoom:float) -> void:
	if time < _clock:
		_shot = -10.
	if kick > _kick + .14 and zoom < 1.29:
		_shot = time
		_smoke = _stock() + TIP.rotated(_pitch())
	_clock = time
	_aim = drift
	_kick = kick
	_focus = smoothstep(1.,1.3,zoom)
	visible = _focus < 1.
	modulate.a = 1. - _focus
	if visible:
		queue_redraw()

func _p(c:Color, xy:Array) -> void:
	var path := PackedVector2Array()
	path.resize(xy.size() >> 1)
	for i in path.size():
		path[i] = Vector2(xy[i*2],xy[i*2+1])
	draw_colored_polygon(path,c)

func _oval(c:Color, centre:Vector2, size:Vector2) -> void:
	var path := PackedVector2Array()
	for i in 24:
		path.append(centre + size * Vector2.from_angle(TAU*i/24.))
	draw_colored_polygon(path,c)

func _palm() -> void:
	var wind := sin(_clock*.91)*.66 + sin(_clock*2.32)*.21 + sin(_clock*.31)*.45
	var shift := Vector2(-13.*_aim.x,-7.*_aim.y) - Vector2(90,112)*_focus
	var base := CROWN + shift
	draw_set_transform(shift)
	# The irregular wedges on the trunk catch the blue light above the quay.
	_p(INK,[-83,719,-71,526,-48,408,-36,350,-11,239,20,158,61,86,97,101,
		72,153,69,170,57,185,42,236,40,262,31,297,18,374,12,450,2,538,-5,643,-25,724])
	_p(NIGHT,[-10,333,-8,262,24,162,55,107,79,101,44,187,25,272])
	for i in 10:
		var h := 126.+i*(28.+2.3*i)
		var x := 93.-105.*(1.-exp((110.-h)*.005))
		var w := 41.+i*1.3
		_p(INK,[x-w,h+6,x+2,h-8,x-12,h+25,x-w,h+24])
		_p(BLUE,[x-w,h+6,x+2,h-8,x-4,h+1])
	draw_set_transform(base,.031*wind)
	_p(NIGHT,[-11,4,-90,-43,-105,-113,-47,-63,2,-3, -16,-49,21,-101,
		14,-61,67,-122,52,-67,39,-54,52,-55,14,0])
	_p(INK,[-90,-19,-64,-21,-79,-35,-19,-16,3,11,-59,8,-45,1,-112,8])
	_p(INK,[0,-10,-48,9,-72,34,-52,30,-98,78,-103,140,-67,89,-64,107,
		-38,64,-34,84,-15,42,17,12])
	# Three overlapping fans, each with its own arc, notches and gust timing.
	draw_set_transform(base,-.018*wind)
	_p(NIGHT,[-2,16,33,-39,90,-91,175,-127,137,-103,216,-117,298,-112,
		229,-106,258,-99,185,-90,199,-81,133,-66,141,-62,88,-35,37,7])
	_p(INK,[0,-2,43,-40,79,-54,115,-78,110,-64,167,-95,215,-93,204,-84,
		254,-84,305,-71,271,-72,306,-54,361,-8,311,-27,325,-6,267,-36,
		281,-17,239,-38,248,-21,191,-38,200,-27,153,-33,171,-24,85,-13,6,19])
	_p(BLUE,[12,3,78,-32,187,-56,132,-36])
	draw_set_transform(base,-.157+.032*sin(_clock*1.28-.4)+.018*wind,Vector2(.747,.674))
	_p(NIGHT,[-6,7,53,-11,133,-9,170,5,207,12,249,39,218,28,261,54,
		293,91,337,166,254,86,276,130,214,72,236,119,184,60,201,96,157,57,
		145,47,141,58,105,36,42,22,2,27])
	_p(INK,[6,9,87,1,169,19,223,42,281,91,337,166,254,86,276,130,214,72,
		236,119,184,60,201,96,157,57,143,45,141,58,105,36,42,22,2,27])
	_p(BLUE,[18,7,91,1,152,16,88,9])
	draw_set_transform(base,.049*wind+.021*sin(_clock*1.76),Vector2(.921,.835))
	_p(INK,[0,-1,39,7,82,27,112,56,136,95,107,72,153,128,179,188,108,112,126,160,
		90,106,101,143,69,91,76,118,47,84,38,53,33,74,16,39,8,20,-20,14])
	_p(NIGHT,[8,8,47,15,118,85,46,27])
	draw_set_transform(base,-.09+.043*sin(_clock*1.56+.27))
	_p(INK,[7,6,69,25,106,51,94,38,149,67,217,126,150,88,161,105,127,73,
		136,89,88,54,105,73,61,39,74,54])

func _stock() -> Vector2:
	return Vector2(286.+_aim.x*20.-_kick*29.,892.+_aim.y*5.+sin(_clock*1.62)*1.8+161.*_focus+207.*(1.-raise))

func _pitch() -> float:
	return -.137 + _aim.y*.045 - _kick*.109 + .003*sin(_clock*1.97) + _focus*.149

func _rifle() -> void:
	draw_set_transform(_stock(),_pitch())
	# A solid shape with just enough cold metal along the lit edge.
	_p(BLACK,[-105,11,-45,-16,19,-25,105,-25,217,-15,241,-10,244,8,
		218,18,87,31,31,85,-197,95])
	_p(STEEL,[-45,-16,19,-25,105,-25,217,-15,157,-15,94,-18,9,-18])
	_p(INK,[51,-18,112,-16,243,-6,209,4,65,2])
	_p(EDGE,[30,-24,101,-25,157,-20,59,-22])
	_p(BLACK,[181,-12,396,-10,396,9,178,12])
	_p(STEEL,[183,-11,395,-10,392,-5,211,-5])
	_p(EDGE,[179,-12,393,-10,390,-8,216,-10])
	_p(COPPER,[301,-10,369,-10,389,-9,332,-9])
	_p(BLACK,[384,-13,406,-13,412,-8,412,8,407,12,384,12])
	_oval(BLACK,Vector2(408,0),Vector2(6,11))
	_p(STEEL,[384,-13,405,-13,410,-8,383,-8])
	_p(EDGE,[384,-13,404,-13,406,-11,386,-11])
	_p(COPPER,[401,-13,406,-13,409,-10])
	# Mounts are closer to the viewer than the long flat-cut fore-end.
	_p(BLACK,[11,-26,21,-34,132,-34,149,-26,148,-16,9,-20])
	_p(STEEL,[23,-33,134,-33,139,-30,27,-29])
	for x in [41,112]:
		_p(BLACK,[x,-72,x+18,-72,x+18,-39,x+25,-30,x-7,-30,x,-39])
		_p(STEEL,[x,-58,x+4,-54,x+3,-35,x,-38])
	# The lens tube has a gentler slope than the barrel in perspective.
	draw_set_transform(_stock() + Vector2(0,-75).rotated(_pitch()),_pitch()+.103)
	_p(BLACK,[0,-16,160,-14,185,-24,211,-24,211,25,181,25,153,16,0,17])
	_oval(BLACK,Vector2(210,0),Vector2(12,24))
	_p(STEEL,[35,-16,157,-14,186,-24,211,-24,218,-19,185,-18,151,-10,42,-11])
	_p(EDGE,[156,-14,186,-24,209,-24,185,-22])
	_p(COPPER,[179,-22,186,-24,203,-24,188,-23])
	_p(BLACK,[71,-24,103,-24,103,-10,71,-10])
	_p(BLACK,[66,-29,107,-29,107,-19,66,-19])
	_p(STEEL,[66,-29,107,-29,103,-26,66,-26])
	_oval(INK,Vector2(85,1),Vector2(17,18))
	_oval(BLACK,Vector2(82,2),Vector2(14,15))
	_p(BLACK,[-30,-35,41,-35,58,-16,49,25,29,36,-30,36])
	_p(INK,[-29,-35,38,-35,49,-21,31,35,-30,36])
	_p(STEEL,[-29,-35,39,-35,44,-29,-14,-21])
	_p(EDGE,[-29,-35,38,-35,44,-29,36,-33,-24,-30])
	_oval(BLACK,Vector2(-29,0),Vector2(27,36))
	_oval(NIGHT,Vector2(-30,0),Vector2(22,30))
	_oval(INK,Vector2(-28,2),Vector2(20,28))
	_p(BLUE,[-47,-15,-40,-24,-25,-28,-39,-21])
	_p(EDGE,[-50,5,-47,-11,-45,-14])

func _blast() -> void:
	var age := _clock-_shot
	if age < 0. or age > 1.16:
		return
	if age < .12:
		var hot := 1.-age/.12
		var muzzle := _stock()+TIP.rotated(_pitch())
		draw_set_transform(muzzle,_pitch(),Vector2.ONE*(.4+.6*hot))
		draw_texture_rect(_glow,Rect2(-87,-125,277,250),false,Color(1,1,1,hot))
		_p(Color("ff8128"),[-4,6,3,1,-15,-48,31,-15,127,-47,66,-11,163,0,50,13,100,38,19,18,4,38])
		_p(Color("fff39b"),[1,-7,19,-5,83,-27,52,-5,111,1,26,9,5,21])
		_p(Color("fff8df"),[0,-5,52,1,0,6])
	var u := age/1.16
	var fade := smoothstep(.01,.18,u)*(1.-smoothstep(.22,1.,u))
	var shift := Vector2(-126.*u*u, -115.*u)
	draw_set_transform(_smoke+shift, .34*sin(5.*u), Vector2.ONE*(.49+u*1.18))
	_p(Color(.92,.72,.75,.235*fade),[-15,17,12,4,16,-14,51,-36,16,-4,21,6,2,17,-36,22])
	_p(Color(.99,.78,.74,.206*fade),[23,-25,62,-38,84,-64,76,-43,54,-34])
	_p(Color(1.,.76,.59,.11*fade),[-26,25,-8,-2,9,-3,30,-39,71,-66,40,-34,33,-4])
	if age > .01 and age < .35:
		var a := age/.35
		draw_set_transform(_smoke)
		for i in 5:
			var d := Vector2.from_angle(-1.417+.366*i)
			var tip := d*(67.+i*33.)*a + Vector2.DOWN*(55.*a*a)
			draw_line(tip,tip-d*13.*(1.-a),Color(1.,.68,.32,1.-a),1.9,true)

func _draw() -> void:
	_palm()
	if raise > 0.:
		_rifle()
		_blast()
