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
var _focus := 0.
var _shot := -10.
var _smoke := Vector2.ZERO
var _breech := Vector2.ZERO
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
	piece.show_behind_parent = true
	add_child(piece)
	return piece

func _ready() -> void:
	_trunk = _cutout(_draw_trunk)
	_high = _cutout(_draw_high)
	_high.scale = Vector2(.81, .84)
	_middle = _cutout(_draw_middle)
	_middle.scale = Vector2(.846, 1.01)
	_low = _cutout(_draw_low)
	_barrel = _cutout(_draw_barrel)
	_optic = _cutout(_draw_optic)
	_glint = _cutout(_draw_glint)

func update_scene(time:float, drift:Vector2, kick:float, zoom:float) -> void:
	var scene := get_parent()
	var light := MOON
	if scene and "contract" in scene and scene.contract:
		_wet = scene.stage.rain
		match scene.contract.motif:
			"watch": light = ROOFS
			"city": light = CITY
	if light != _sky:
		_sky = light
		_high.visible = _sky != CITY
		_middle.visible = _sky != CITY
		_low.visible = _sky != CITY
		for piece in get_children():
			piece.queue_redraw()
	var previous := _clock - _shot
	if time < _clock:
		_shot = -10.
	# A heavy crate landing also shakes the view. Only a fresh shot
	# gets a muzzle flash and a spent casing.
	if kick>.95 and _kick<.95 and zoom < 1.29:
		_shot = time
		_smoke = _stock() + TIP.rotated(_pitch())
		_breech = _stock() + Vector2(86,-31).rotated(_pitch())
	_clock = time
	_aim = drift
	_kick = kick
	_focus = smoothstep(1.,1.3,zoom)
	visible = _focus < 1.
	modulate.a = 1. - _focus
	if (_wet and visible) or previous <= 1.16 or _clock - _shot <= 1.16:
		queue_redraw()
	if visible:
		_pose_frame()
		_pose_rifle()

func _pose_frame() -> void:
	var shift := Vector2(-13.*_aim.x,-7.*_aim.y) - Vector2(90,112)*_focus
	_trunk.position = shift
	if _sky == CITY: return
	var gust := sin(_clock*.91)*.66 + sin(_clock*2.32)*.21 + sin(_clock*.31)*.45
	var base := CROWN + shift
	_high.position = base
	_high.rotation = -.026*gust
	_middle.position = base
	_middle.rotation = .032*sin(_clock*1.28-.4) + .018*gust
	_low.position = base
	_low.rotation = .074 + .049*gust + .021*sin(_clock*1.76)

# The open casement, seen from just behind its sill. A strip of rain still
# runs over each fixed side pane when the player leans into the window.
func _draw_casement(a: Cutout) -> void:
	for side in 2:
		var x:=0. if side==0 else 1600.
		a.place(V(x,0),0.,V((1.-2.*side)*.82,1))
		a.box("06081bd9",-110,-45,175,960)
		a.g("100e22","050615",[49,-40,76,-40,74,864,49,880],0)
		a.box("2b2a42",69,-40,1.6,898)
		a.box("050512",76,-40,12,895)
		a.box("68637c",87,-40,1.2,892)
		a.g("4871aa20","20376466",[88,-20,159,-20,159,852,88,852],0)
		a.p("6f8fc022",[88,376,159,172,159,263,88,475])
		a.p("adbdff15",[88,610,159,437,159,463,88,636])
		a.box("050619",152,-40,22,904)
		a.box("111229",154,-40,3,881)
		a.g("413b4d","1a2134",[168,-18,175,-18,175,853,168,853],0)
		a.box("6e6884",175,14,1.3,797)
		a.g("72647a00","f5a951ad",[175,540,177,563,177,791,175,812])
		a.box("867876",151,620,1,180)
		# Hand-worn brass stays on the frame.
		var h:=586.-side*68.
		a.box("050512",149,h-69,31,119)
		a.p("242033",[152,h-64,163,h-73,175,h-64,175,h+36,164,h+46,152,h+36])
		a.g("785139","1f1524",[153,h-60,161,h-67,162,h+39,153,h+31],0)
		a.l("d9a052",[175,h+11,175,h+36,165,h+45],1.5)
		a.oval("070817",165,h-44,5,5)
		a.oval("997750",165,h-44,2,2)
		a.oval("050619",165,h-8,14,14)
		a.p("090718",[157,h-12,207,h-21,215,h-16,211,h-9,170,h+1,157,h-2])
		a.p("4a3942",[162,h-13,207,h-21,213,h-17,171,h-7])
		a.l("ac8054",[172,h,208,h-9,212,h-12],1.9)
		a.l("ffce79",[203,h-8,210,h-10],1.)
		# Folded fabric against the inside jamb.
		a.p("050515",[-51,-30,142,-30,123,136,108,278,45,534,67,702,101,902,-55,907])
		a.g("18172c","090718",[76,-35,109,-35,76,243,34,466,51,182],0)
		a.p("191731",[23,407,43,374,57,317,29,518,71,849,41,780])
		a.p("343251",[118,159,104,282,47,502,67,405])
		a.p("302838",[53,568,98,857,74,762])
		a.p("674549",[60,611,74,710,72,711])
		a.p("261d27",[-12,467,53,482,48,508,-10,493])
		a.l("734d39",[2,475,53,489],2.2)
		a.l("eeb062",[42,487,53,489,52,497],1.)
		a.l("4b3641",[53,489,76,523,91,586],2.2)
		a.oval("423149",91,586,6,10)
		a.p("141125",[86,593,96,593,115,648,83,649])
		a.l("846552",[96,593,109,636],1.2)
		a.oval("be8851",94,583,2,3)
	a.place(Vector2.ZERO)
	a.p("050519",[-50,826,138,826,281,865,1325,865,1464,826,1660,826,1650,1020,-51,1020])
	a.g("222136","060616",[-96,876,138,826,274,864,1328,864,1463,826,1690,890,1695,902,-90,902])
	a.l("514156",[137,827,280,864,1324,864,1463,827],1.9)
	a.l("8d5d40",[348,865,656,865,715,864,837,865,934,864,1022,865],1.5)
	a.l("f7af5e",[720,864,782,864,795,865],1.)
	a.p("b6824c25",[707,865,883,865,908,878,687,878])
	a.g("040415","21203d",[-55,888,1660,888,1660,899,-55,899])
	a.box("090716",421,873,672,5)


func _streaks() -> void:
	for side in 2:
		var offset:=Vector2(1600.*side,0)+_trunk.position
		for i in 22:
			var cycle:=_clock*(.12+i%4*.047)+i*.682
			var t:=fposmod(cycle,1.)
			var s:=smoothstep(.22,.91,t)
			var x:=90.+fposmod(i*21.417,59.)
			var pt:=offset+V((x+cos(i*1.4+s*7.)*1.1)*.82*(1.-2.*side),fposmod(i*79.7,657.)+32.+s*118.)
			var color:=Color("a9bde5",.38*smoothstep(0.,.21,t)*(1.-smoothstep(.83,1.,t)))
			var r:=1.1+(i%4)*.55
			draw_line(pt,pt-V(0,s*75.),Color(color,color.a*.42),.94,true)
			draw_arc(pt,r,.22,2.9,10,color,1.35,true)
			draw_circle(pt-V(.2,r*.6),r*.39,color,true,-1.,true)


func _draw_trunk(a: Cutout) -> void:
	if _sky == CITY:
		_draw_casement(a)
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
	return Vector2(286.+_aim.x*20.-_kick*29.,892.+_aim.y*5.+sin(_clock*1.62)*1.8+161.*_focus+207.*(1.-raise))

func _pitch() -> float:
	return -.137 + _aim.y*.045 - _kick*.109 + .003*sin(_clock*1.97) + _focus*.149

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
		244,8,220,18,87,31,31,85,-197,95])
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


# A single spinning case follows the same presentation clock as the
# weapon. Its launch point remains fixed when the view tracks a target.
func _eject(age: float) -> void:
	var t := age-.062
	if t<=0. or t>.52: return
	var drift := Vector2(-381.*t,-910.*t+2010.*t*t)
	var roll := .57+15.6*t
	var glint := .5+.5*sin(roll*2.32)
	var size := 1.-.24*t
	draw_set_transform(_breech+drift,-roll,Vector2(size,size*(.81+.21*glint)))
	p("100d2a",[-20,-7,10,-6,14,-4,20,-4,20,4,14,4,10,6,-20,7])
	g("ffd388","a15532",[-18,-6,9,-5,14,-3,19,-3,19,3,14,3,9,5,-18,6])
	p("592438",[-16,2,7,2,12,1,16,2,9,5,-16,6])
	p("8a4241",[-19,-6,-15,-6,-15,6,-19,6])
	var y := -4.+glint*4.
	p("ffedbf",[-14,y,-10,y-1.5,10,y-1.,11,y,-14,y+1.])
	l("ffda84",[-19,-5,-19,4],1.45)
	l("8e5337",[-13,-4,-13,4],1.3)
	l("f6ba69",[18,-2,18,2],1.25)
	if glint>.68:
		var gleam := (glint-.68)/.32
		draw_texture_rect(_glow,Rect2(-38,-24,48,48),false,Color(1,1,1,gleam*.74))
		star(Color("fff1bd",gleam),-14,y,6.)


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
	_eject(age)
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
	if _sky==CITY: _streaks()
	if raise > 0.:
		if _wet: _beads()
		_blast()
