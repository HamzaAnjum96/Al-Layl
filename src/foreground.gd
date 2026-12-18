extends "res://src/ink.gd"
## Each foreground layer is a cached batch of cut-paper shapes. Move the
## cutouts as units. A handful of beads and recoil accents follow the steel.
class Cutout extends "res://src/batch/plane.gd":
	var illustrate: Callable

	func _paint_plane() -> void:
		illustrate.call(self)

	func oval(c: String, x: float, y: float, rx: float, ry: float) -> void:
		var poly := PackedVector2Array()
		for i in 36:
			poly.append(Vector2(x,y) + Vector2(rx,ry) * Vector2.from_angle(TAU*i/36.))
		fill_shape(poly, Color(c))

const CROWN := Vector2(65,101)
const TIP := Vector2(413,-1)
const BEAD_ROW := [-35.,-31.,-31.,-16.,-17.,-21.,-24.]
const INK := "090a20"
const BLACK := "060619"
enum {MOON, CITY, ROOFS}
var _sky := MOON
var tokyo := false:
	set(value):
		if value == tokyo: return
		tokyo = value
		if is_node_ready():
			_set_foliage()
			_trunk.queue_redraw()
var _trunk: Cutout
var _high: Cutout
var _middle: Cutout
var _low: Cutout
var _barrel: Cutout
var _optic: Cutout
var _glint: Cutout
var raise := 0.:
	set(value):
		if raise == value: return
		raise = value
		if is_node_ready(): _pose_rifle()
var _clock := 0.
var _aim := Vector2.ZERO
var _kick := 0.
var _shoulder := 0.
var _focus := 0.
var _shot := -10.
var _smoke := Vector2.ZERO
const RifleAction := preload("res://src/rig/action.gd")
var _action: RifleAction
var _cutouts: Node2D
var _fired := false
var _wet := false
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

func _cutout(illustration: Callable) -> Cutout:
	var piece := Cutout.new()
	piece.illustrate = illustration
	_cutouts.add_child(piece)
	return piece

func _ready() -> void:
	_cutouts = Node2D.new()
	_cutouts.show_behind_parent = true
	add_child(_cutouts)
	_action = RifleAction.new()
	_action.z_index = 15 # Between the scope glass and the HUD.
	add_child(_action)
	_trunk = _cutout(_draw_trunk)
	_high = _cutout(_draw_high)
	_high.scale = Vector2(.81, .84)
	_middle = _cutout(_draw_middle)
	_middle.scale = Vector2(.846, 1.01)
	_low = _cutout(_draw_low)
	_barrel = _cutout(_draw_barrel)
	_optic = _cutout(_draw_optic)
	_glint = _cutout(_draw_glint)
	_set_foliage()

func _set_foliage() -> void:
	for piece in [_high, _middle, _low]:
		piece.visible = not tokyo and _sky != CITY

# Screen-space hardware sits in front of the scope. Its position is
# independent of the camera field, including on expanded displays.
func cycle(age: float, recovery: float, lens: float, _field: Rect2) -> void:
	_fired = age < _action.elapsed and lens < 1.29
	_action.sample(age, recovery, lens)

func update_scene(time:float, drift:Vector2, kick:float, zoom:float) -> void:
	var scene := get_parent()
	var light := MOON
	if scene and "contract" in scene and scene.contract:
		_wet = scene.stage.rain
		# Keep the whole optic clear of the cartridge row when a display
		# cutout moves the HUD inward. The palm remains at the screen edge.
		_shoulder = scene.hud.position.x
		match scene.contract.motif:
			"watch": light = ROOFS
			"city": light = CITY
	if light != _sky:
		_sky = light
		_set_foliage()
		for piece in _cutouts.get_children():
			piece.queue_redraw()
	var previous := _clock - _shot
	if time < _clock:
		_shot = -10.
	# A heavy crate landing also shakes the view. Only a fresh shot
	# gets a muzzle flash and a spent casing.
	if _fired:
		_fired = false
		_shot = time
		_smoke = _stock() + TIP.rotated(_pitch())
	_clock = time
	_aim = drift
	_kick = kick
	_focus = smoothstep(1.,1.3,zoom)
	visible = _focus < 1. or _action.visible
	_cutouts.visible = _focus < 1.
	_cutouts.modulate.a = 1. - _focus
	self_modulate.a = 1. - _focus
	if (_wet and _cutouts.visible) or previous <= 1.16 or _clock - _shot <= 1.16:
		queue_redraw()
	if _cutouts.visible:
		_pose_frame()
		_pose_rifle()
	if _action.visible:
		_action.place(_barrel.transform, _shoulder)

func _pose_frame() -> void:
	var shift := Vector2(-13.*_aim.x,-7.*_aim.y) - Vector2(90,112)*_focus
	_trunk.position = shift
	if tokyo:
		_trunk.position.y -= position.y
		return
	if _sky == CITY: return
	var gust := sin(_clock*.91)*.66 + sin(_clock*2.32)*.21 + sin(_clock*.31)*.45
	var base := CROWN + shift
	_high.position = base
	_high.rotation = -.026*gust
	_middle.position = base
	_middle.rotation = .032*sin(_clock*1.28-.4) + .018*gust
	_low.position = base
	_low.rotation = .074 + .049*gust + .021*sin(_clock*1.76)

func _draw_mast(a: Cutout) -> void:
	# The near pole leans out of frame before the bicycle and the crowd.
	# Its drooping cables pass behind the objective, clear of the poster.
	for i in 3:
		var line := PackedVector2Array()
		for j in 29:
			var t := j/28.
			line.append(V(98.+t*385.,112.+i*5.-t*(207.+i*26.)+4.*t*(1.-t)*(27.+i*6.)))
		a.stroke(line,Color(BLACK),4.-i*.8)
	a.p(BLACK,[-62,524,-4,-66,51,-66,-27,524])
	a.p("10122b",[26,-28,47,-39,-15,419,-26,419])
	a.p("232343",[45,-22,49,-22,-7,392,-14,410])
	a.p("623453",[25,152,27,151,10,290,4,311])
	a.p(BLACK,[22,221,98,131,109,133,19,246])
	a.p("343459",[28,216,98,131,102,132,42,206])
	a.p("14112e",[-31,136,117,124,118,144,-23,157])
	a.p(BLACK,[-23,144,117,134,118,145,-23,158])
	a.p("3d406a",[-22,135,117,123,117,126,8,135])
	a.p("614064",[94,147,117,144,116,141])
	for x in [59.,97.]:
		a.box(BLACK,x-3.,105.,6.,27.)
		for j in 3:
			var y: float = 109.+j*5.-x*.041
			a.p(BLACK,[x-5,y,x+4,y-1,x+9,y+4,x-9,y+5])
			a.p("434472",[x-4,y,x+4,y-1,x+6,y+1,x-5,y+2])
		a.dot("323558",x,136,3.)
		a.dot(BLACK,x,137,2.)
	a.l(BLACK,[68,143,67,154,61,165,48,171,36,170,26,163,24,158],3.5)
	for y in [173.,185.,274.,324.]:
		var x: float = 43.-.127*y
		a.p(BLACK,[-55,y+6,x+5,y,x+4,y+9,-55,y+15])
		a.p("3c395c",[x-18,y+2,x+5,y,x+5,y+2,x-12,y+4])
		a.p("794558",[x,y+10,x+4,y+6,x+4,y+10])
	a.p("997990",[107,146,110,146,109,154])
	a.oval("9e9ed1",109,154,1.15,1.7)

func _draw_trunk(a: Cutout) -> void:
	if tokyo:
		_draw_mast(a)
		return
	if _sky == CITY:
		return
	var side := "17163d" if _sky == ROOFS else "101336"
	var rim := "5b61a3" if _sky == ROOFS else "464064"
	a.p(INK,[-80,720,-52,355,-14,220,51,86,96,101,70,158,67,172,55,185,40,236,40,262,
		31,297,18,374,12,450,2,538,-5,643,-25,724])
	a.p(side,[-25,373,-8,246,41,135,81,101,26,245,-2,335])
	for i in 9:
		var y := 126.+i*(28.+2.3*i)
		var x := 93.-105.*(1.-exp((110.-y)*.005))
		var w := 41.+i*1.3
		a.p(INK,[x-w,y+6,x+2,y-8,x-12,y+25,x-w,y+24])
		a.p(side,[x-w,y+9,x+2,y-8,x-18,y+7])
		a.p(rim,[x-20,y-1,x+2,y-8,x-1,y-3,x-12,y+11,x-6,y-3])
	# Shadowed tufts close to the stem, behind the three swaying fans.
	a.p(INK,[-72,49,-11,58,65,100,41,59,94,4,85,41,144,-24,100,70,69,110,48,135,
		23,175,23,156,-13,203,1,153,-30,160,31,118,-27,121,-6,114,-60,109,29,96])

func _draw_high(a: Cutout) -> void:
	var edge := "20204f" if _sky == ROOFS else "161841"
	var rim := ["464377","3e5d76","5862a1"][_sky] as String
	a.p(INK,[-8,5,17,-28,78,-87,185,-119,134,-95,226,-115,308,-111,
		221,-101,247,-96,152,-77,183,-76,115,-54,125,-56,33,-5])
	a.p(INK,[-3,-5,35,-29,76,-46,50,-28,123,-58,185,-65,158,-55,211,-60,266,-43,
		237,-43,274,-29,311,-7,255,-25,276,-9,224,-22,251,-1,180,-18,200,-2,126,-10,
		160,1,69,-3,32,1,9,17])
	a.p(edge,[6,-2,89,-28,134,-34,183,-32,139,-29,66,-12])
	# Wide sickle, split into longer strokes towards the tip.
	a.p(INK,[0,0,48,-15,93,-18,70,-13,127,-20,183,-11,161,-7,207,0,253,20,
		229,15,262,36,281,56,297,81,258,53,245,48,257,64,196,33,217,52,159,25,
		177,40,116,14,126,25,70,6,12,8])
	a.p(edge,[20,-4,79,-10,143,-9,173,-2,124,-5,74,-2])
	a.p(edge,[91,-2,169,8,212,22,158,9])
	a.p(rim,[231,16,253,20,243,15,225,10])
	a.p(rim,[262,36,281,56,294,76,280,59])

func _draw_middle(a: Cutout) -> void:
	var tone := "1c204a" if _sky == ROOFS else "181a43"
	var rim := "373972" if _sky == ROOFS else "31335a"
	a.p(INK,[1,-4,53,9,115,26,98,16,140,29,174,47,166,37,211,66,246,106,
		210,81,225,95,178,67,194,88,151,61,167,80,119,51,136,65,84,34,94,44,
		55,23,61,32,17,14,-1,20])
	a.p(tone,[30,9,73,17,110,30,157,55,85,25])
	a.p(rim,[169,42,201,61,216,74,197,60])

func _draw_low(a: Cutout) -> void:
	var tone := "161a44" if _sky == ROOFS else "14173e"
	var rim := "414583" if _sky == ROOFS else "34335a"
	a.p(INK,[-4,-2,29,8,48,22,35,12,72,34,108,64,99,52,137,85,163,136,145,115,
		158,148,137,127,112,94,119,118,98,95,87,77,99,109,65,71,68,91,42,48,
		43,63,18,32,15,51,-5,19])
	a.p(tone,[6,4,48,30,83,59,104,82,80,63,43,36])
	a.p(rim,[128,110,139,126,155,145,143,129])
	a.p(INK,[-4,2,21,25,40,62,35,54,45,87,40,79,38,113,31,83,24,95,20,71,8,85,7,54,-2,67,-9,35,-15,47,-12,14])
	a.p(tone,[3,22,24,51,34,83,22,61])
	if _sky != ROOFS:
		# The harbor lamp just grazes the downward-facing tips.
		a.p("67405c",[23,91,21,76,25,85])
		a.p("835063",[31,84,38,113,39,104])

func _stock() -> Vector2:
	# Leave the near wheel contact and curb visible in New York.
	var seat := 932. if _sky == CITY else 892.
	return Vector2(286.+_shoulder+_aim.x*20.-_kick*29.,seat-21.*_action.lift+_aim.y*5.+sin(_clock*1.62)*1.8+161.*_focus+207.*(1.-raise))

func _pitch() -> float:
	return (-.204 if _sky == CITY else -.137) + _aim.y*.045 - _kick*.109 + .003*sin(_clock*1.97) + _focus*.149

func _pose_rifle() -> void:
	var up := raise > 0.
	_barrel.visible = up
	_optic.visible = up
	_glint.visible = up
	if not up: return
	var angle := _pitch()
	_barrel.position = _stock()
	_barrel.rotation = angle
	_optic.position = _barrel.position + Vector2(0,-75).rotated(angle)
	_optic.rotation = angle+.103
	# The small coating reflection slides over the glass as the eye moves.
	var shift := Vector2(-2.6*_aim.x, 3.*_aim.y + sin(_clock*1.62) + 2.*_kick)
	_glint.position = _optic.position + shift.rotated(_optic.rotation)
	_glint.rotation = _optic.rotation
	_glint.modulate.a = .73+.14*sin(_clock*.97) + .12*_aim.x

func _draw_barrel(a: Cutout) -> void:
	var metal := ["605f94","396073","515b9f"][_sky] as String
	var rim := ["a28dc0","7bb8ad","a7b6f1"][_sky] as String
	var wood := "34254e" if _sky == ROOFS else "311b41"
	# Blued metal with two clean, uninterrupted bands of reflected skyline.
	a.p(BLACK,[177,-12,396,-9,396,9,178,12])
	a.p("161831",[181,-11,395,-9,384,-4,187,-3])
	a.p(metal,[190,-12,395,-10,380,-8,223,-9])
	a.p(rim,[257,-11,376,-10,351,-9])
	a.p(BLACK,[368,-12,377,-12,377,11,368,11])
	a.p(metal,[368,-12,376,-12,376,-8,367,-7])
	a.p(BLACK,[383,-13,405,-13,411,-10,413,1,409,11,406,13,383,13])
	a.p(metal,[383,-13,405,-13,409,-10,393,-10,382,-7])
	a.p(rim,[400,-13,405,-13,409,-10,404,-11])
	a.p("20203d",[387,-5,404,-7,406,-5,391,-2])
	a.p("7d433f",[386,-11,388,-11,387,10,385,8])
	# Raised cheek, low walnut fore-end and a sliver of polished brass.
	a.p(BLACK,[-110,11,-45,-16,19,-25,119,-25,187,-16,246,-15,250,-11,
		244,8,220,18,87,31,31,85,-279,117])
	a.g(wood,INK,[-93,7,-45,-15,-2,-20,128,-20,192,-9,246,-12,237,-6,99,-1,38,2,-34,1])
	a.p(metal,[-43,-16,-1,-21,30,-20,-13,-18])
	a.p("0a0a21",[69,-23,125,-19,235,-13,176,-9,73,-13])
	a.p("7d433f",[138,-16,241,-14,214,-12])
	a.p("d67946",[231,-15,246,-15,241,-13])
	a.p(BLACK,[18,-24,30,-35,130,-35,148,-31,153,-22,30,-18])
	a.p(metal,[28,-33,134,-34,145,-31,90,-30])
	a.p(rim,[126,-34,134,-34,145,-31,137,-32])
	a.p("292349",[47,-26,136,-28,136,-26,72,-23])
	a.p("151632",[24,-12,52,-15,133,-12,108,-6,58,-4])
	for x in [40,119]:
		a.p(BLACK,[x,-70,x+18,-69,x+18,-40,x+25,-33,x-6,-33,x,-40])
		a.p(metal,[x+13,-53,x+17,-58,x+17,-41,x+21,-36,x+13,-39])
		a.p(INK,[x-6,-40,x+22,-41,x+22,-34,x-5,-34])
		a.p(metal,[x+1,-40,x+20,-41,x+22,-39,x+8,-38])
		a.oval("363155",x+3,-37,2,2)
		a.oval("18132f",x+3,-36,1,1)

func _draw_optic(a: Cutout) -> void:
	var steel := ["292d56","193450","252852"][_sky] as String
	var edge := ["646895","487588","5f6cb1"][_sky] as String
	var rim := ["9b95c4","99dcd3","95b1f2"][_sky] as String
	# The objective narrows into a shallow conical shoulder.
	a.p(BLACK,[0,-16,147,-15,180,-24,208,-24,208,25,181,25,148,16,0,17])
	a.oval(BLACK,208,0,11,24)
	a.p(steel,[35,-16,147,-15,180,-24,208,-24,216,-18,183,-14,153,-6,43,-5])
	a.p(edge,[35,-16,147,-15,180,-24,208,-24,185,-21,149,-12,42,-12])
	a.p(rim,[136,-15,148,-15,180,-24,162,-17,151,-14])
	a.p(INK,[151,3,181,-1,206,-3,203,15,183,17])
	a.p(BLACK,[193,-24,200,-24,196,-10,196,8,201,25,195,25,190,7,190,-9])
	a.p("a25a40",[194,-24,197,-24,194,-12,193,4,195,17,192,9,191,-8])
	a.p("ffc271",[194,-24,197,-24,195,-17,192,-16])
	# Fine focus rings and knurled turret. Keep the far side in deep shadow.
	for x in [51,117]:
		a.p(BLACK,[x,-19,x+20,-19,x+17,-8,x+17,9,x+20,19,x,19,x-3,7,x-3,-8])
		a.p(steel,[x,-19,x+19,-19,x+17,-10,x-2,-7])
		a.p(edge,[x,-19,x+19,-19,x+19,-16,x,-15])
		a.p(rim,[x+11,-19,x+19,-19,x+19,-17])
	a.box(BLACK,74,-26,30,19)
	a.box(BLACK,69,-31,40,11)
	a.p(steel,[69,-29,109,-30,109,-24,69,-23])
	a.p(edge,[69,-31,109,-31,109,-29,69,-28])
	for j in 5: a.box(BLACK,73+6*j,-29,2,6)
	a.p(rim,[98,-31,108,-31,108,-29,103,-29])
	a.oval(INK,89,1,19,19)
	a.oval(steel,85,1,17,18)
	a.oval(BLACK,83,2,16,17)
	a.oval(steel,83,2,11,12)
	a.oval(INK,82,3,10,11)
	a.star("aa6248",82,3,6.)
	a.oval(BLACK,82,3,2.8,2.8)
	# Flared hood around the eyepiece.
	a.p(BLACK,[-30,-35,32,-35,59,-14,53,20,28,36,-30,36])
	a.p(INK,[-29,-34,33,-34,46,-22,31,35,-30,36])
	a.p(steel,[-29,-35,33,-35,43,-26,19,-24,-1,-15])
	a.p(edge,[-29,-35,33,-35,42,-27,32,-32,-16,-29])
	a.p(rim,[9,-35,33,-35,37,-31,31,-33])
	a.p(BLACK,[10,-35,20,-35,12,-21,9,-1,13,22,20,36,10,36,3,23,-1,-1,2,-21])
	a.p("99553e",[14,-35,17,-35,11,-25,6,-5,7,12,4,5,4,-12,9,-28])
	a.p("ffc271",[14,-35,18,-35,14,-29,10,-28])
	a.oval(BLACK,-29,0,28,37)
	a.oval(edge,-29,-1,25,34)
	a.oval(BLACK,-30,0,25,33)
	a.oval(steel,-30,0,21,29)
	a.oval("0b0d27",-31,1,19,26)
	# The horizon repeats in the dark glass, with one amber slit below it.
	var glass := ["334373","1e5b69","455596"][_sky] as String
	a.g("11132d",glass,[-49,-6,-46,-14,-41,-20,-35,-24,-29,-25,-23,-23,-18,-19,-14,-14,
		-12,-5,-13,2,-24,5,-45,11,-49,8])
	a.p(INK,[-49,6,-39,5,-39,0,-34,-1,-34,-9,-32,-13,-30,-10,-30,2,-26,2,
		-26,-3,-19,-4,-19,1,-13,-1,-15,10,-43,13])
	a.p("965041",[-43,12,-29,7,-14,4,-30,10,-20,11,-33,12,-29,13,-41,15])
	a.p("ffae60",[-27,7,-15,4,-23,7])
	a.p(steel,[-47,14,-36,23,-29,26,-22,24,-27,27,-35,27,-41,23])
	a.p(rim,[-53,-11,-48,-22,-43,-28,-49,-18])

func _draw_glint(a: Cutout) -> void:
	var accent := "b1d8ff" if _sky == ROOFS else "9ae7d7"
	a.p(accent,[-46,-5,-42,-14,-34,-20,-29,-20,-40,-11])
	a.p(accent,[-39,-10,-32,-15,-34,-12])
	a.oval("fff9d8",-40,-14,1.9,1.9)

# Rain beads cling to the edges of the optic, briefly streak down
# the housing and run off. Keep them attached in local coordinates.
func _beads() -> void:
	draw_set_transform(_optic.position,_optic.rotation)
	for i in 7:
		var t := fposmod(i*.459+_clock*(.42+.05*(i%4)),1.)
		var alpha := smoothstep(0.,.26,t)*(1.-smoothstep(.82,1.,t))
		var x := 8.+i*32.
		var y: float = BEAD_ROW[i]
		var slip := smoothstep(.55,1.,t)
		var lead := V(x-slip*4.,y+slip*32.)
		var tail := V(-.94, -1.-slip*8.)
		var tint := Color("acebff",alpha*.79)
		draw_line(lead+tail,lead,Color("55749b",.76*alpha),1.42,true)
		draw_circle(lead,1.42,Color("080a2a",alpha),true,-1.,true)
		draw_circle(lead+V(-.36,-1.1),1.09,tint,true,-1.,true)
	draw_set_transform(_barrel.position,_barrel.rotation)
	for i in 4:
		var phase := fposmod(i*.37+_clock*.678,1.)
		var alpha := smoothstep(0.,.17,phase)*(1.-smoothstep(.74,1.,phase))
		var x := 267.+i*38.-phase*14.
		var y := -11.+i*.42
		p(Color("badbff",alpha*.79),[x-4.,y,x-1.,y-1.5,x+9.,y,x,y+.68])


# Trailing threads break into separate strokes as the initial gas
# jet fans out. The recoil of the barrel never drags old smoke with it.
func _curl(u: float, opacity: float) -> void:
	if opacity<.01: return
	var height := (1.-exp(-4.*u))*69.
	draw_set_transform(_smoke+Vector2(-101.*u*u,-93.*u))
	for band in 2:
		var a := PackedVector2Array()
		var b := PackedVector2Array()
		for i in 14:
			var t := i/13.
			var phase := t*7.2+u*5.1+band*.87
			var x := (31.+19.*band)*t+sin(phase)*t*(15.+31.*u)-u*t*t*71.
			var y := -height*t
			var width := .48+sin(t*PI)*(2.+3.*band+7.*u)*(.6+.4*cos(phase+.3))
			a.append(V(x-width,y))
			b.append(V(x+width,y))
		b.reverse()
		a.append_array(b)
		draw_colored_polygon(a,Color("d3d8ff",opacity*(.29-.14*band)))


func _blast() -> void:
	var age := _clock-_shot
	if age < 0. or age > 1.16:
		return
	if age < .12:
		var hot := 1.-age/.12
		# Reflect the flare along the top plane and briefly in the viewer's glass.
		draw_set_transform(_barrel.position, _barrel.rotation)
		var flash := Color(1.,.54,.20,hot)
		p(flash,[218,-14,382,-11,408,-13,411,-4,395,-7,285,-9])
		draw_set_transform(_optic.position, _optic.rotation)
		p(flash,[157,-13,184,-18,212,-21,218,-10,216,-6,192,-12])
		p(flash,[-44,14,-27,6,-14,5,-23,14])
		var muzzle := _stock()+TIP.rotated(_pitch())
		draw_set_transform(muzzle,_pitch(),Vector2.ONE*(.4+.6*hot))
		draw_texture_rect(_glow,Rect2(-87,-125,277,250),false,Color(1,1,1,hot))
		p(Color("ff8128"),[-4,6,3,1,-15,-48,31,-15,127,-47,66,-11,163,0,50,13,100,38,19,18,4,38])
		p(Color("fff39b"),[1,-7,19,-5,83,-27,52,-5,111,1,26,9,5,21])
		p(Color("fff8df"),[0,-5,52,1,0,6])
	var u := age/1.16
	var fade := smoothstep(.01,.18,u)*(1.-smoothstep(.22,1.,u))
	_curl(u,fade)
	var shift := Vector2(-126.*u*u, -115.*u)
	draw_set_transform(_smoke+shift, .34*sin(5.*u), Vector2.ONE*(.49+u*1.18))
	p(Color(.92,.72,.75,.235*fade),[-15,17,12,4,16,-14,51,-36,16,-4,21,6,2,17,-36,22])
	p(Color(.99,.78,.74,.206*fade),[23,-25,62,-38,84,-64,76,-43,54,-34])
	p(Color(1.,.76,.59,.11*fade),[-26,25,-8,-2,9,-3,30,-39,71,-66,40,-34,33,-4])
	if age > .01 and age < .35:
		var a := age/.35
		draw_set_transform(_smoke)
		for i in 5:
			var d := Vector2.from_angle(-1.417+.366*i)
			var tip := d*(67.+i*33.)*a + Vector2.DOWN*(55.*a*a)
			draw_line(tip,tip-d*13.*(1.-a),Color(1.,.68,.32,1.-a),1.9,true)

func _draw() -> void:
	if raise > 0.:
		if _wet: _beads()
		_blast()
