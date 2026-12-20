extends "res://src/batch/plane.gd"
## Street level from the East River railing to the near traffic lane.
## Fixed world coordinates keep the flags and aggregate stable under zoom.
const P := preload("res://missions/new_york/projection.gd")
const Escape := preload("res://missions/new_york/fire_escape.gd")
const Hotel := preload("res://missions/new_york/hotel.gd")
const PIERS := preload("res://missions/new_york/viaduct.gd").PIERS
const DETAIL := preload("res://missions/new_york/street_detail.gdshader")
const PAVING := preload("res://missions/new_york/street_avenue.gdshader")
# Includes the extra view at 21:9 and an allowance for drift and recoil.
const WEST := -320.
const EAST := 1920.
const SOUTH := 930.
const BANK_END := P.RIVER.x - 1.
const POSTS := [-239., -146., -53., 41., 135., 228., 321., BANK_END - 11.]
const STEAM := Vector2(1000., 844.)
const IRON := [-27., -6., 34., -6., 28., 6., -35., 6.]
static var _grain: ImageTexture
var marquee := 1.
var wings := Vector2.ONE:
	set(value):
		if wings != value:
			wings = value
			_wet.set_shader_parameter("wings", value)
var blade := 1.
var dark_lamps := -1
var library := true
var _kitchen := Vector2.ZERO
var _panes := Vector3.ZERO
var _wet := ShaderMaterial.new()
var _detail := ShaderMaterial.new()
var _pavement := Node2D.new()
var _outline := PackedVector2Array()
var _lamp_x := Vector4.ZERO
var _entry_x := 0.
var _district := Vector4.ZERO
var _shops := 0
var _express := Vector4.ZERO

var _scuffs := PackedVector2Array()
var _chips := PackedVector2Array()
var _time := 0.
var impact := Vector3(0., 0., -2.)


func reset() -> void:
	_scuffs.clear()
	_chips.clear()
	impact = Vector3(0., 0., -2.)
	_wet.set_shader_parameter("impact", impact)
	queue_redraw()


static func aggregate() -> ImageTexture:
	if _grain:
		return _grain
	# A repeatable strip of random aggregate. Use bilinear sampling for
	# puddles, stone grain and displacement instead of rebuilding noise.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5128
	var grit := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			grit.set_pixel(x, y, Color(rng.randf(), rng.randf(), rng.randf()))
	_grain = ImageTexture.create_from_image(grit)
	return _grain


func _ready() -> void:
	_wet.shader = PAVING
	_wet.set_shader_parameter("grit", aggregate())
	_detail.shader = DETAIL
	set_notify_transform(true)
	P.bind(_wet)
	P.bind(_detail)
	material = _detail
	_pavement.material = _wet
	_place_reflections()
	_pavement.draw.connect(_paint_surface)
	_pavement.show_behind_parent = true
	add_child(_pavement)
	light(1., 1., 0)


func _place_reflections() -> void:
	# Projected sources at rest. Their mirror images follow the source
	# during lens motion while the ripples stay on the asphalt.
	_wet.set_shader_parameter("source_depth", Vector2(P.TRACK_DEPTH, P.SHOP_DEPTH))
	var bulb := Escape.BULB
	_kitchen = Vector2(P.wall(bulb.x, bulb.y, bulb.z).x, P.return_depth(bulb.x))
	_wet.set_shader_parameter("kitchen", _kitchen)
	for i in 4:
		_lamp_x[i] = P.p(Hotel.LAMPS[i], 547.).x
	for i in 3:
		_panes[i] = P.p(Hotel.SALONS[i], 551.).x
	_entry_x = P.point(Hotel.DRUM * V(450., 658.)).x
	var entry := Vector3(_entry_x, P.p(276., 666.).x, P.p(624., 666.).x)
	var uprights := Vector4.ZERO
	for i in 4:
		uprights[i] = P.point(Hotel.DRUM * V([381., 419., 492., 540.][i], 658.)).x
	_wet.set_shader_parameter("lamp_x", _lamp_x)
	_wet.set_shader_parameter("pane_x", _panes)
	_wet.set_shader_parameter("entry", entry)
	_wet.set_shader_parameter("uprights", uprights)
	_wet.set_shader_parameter("piers", Vector4(PIERS[0], PIERS[1], PIERS[2], PIERS[3]))
	var river := P.p(0., 670.)
	var corner := P.p(P.WIDTH, 670.)
	# The hotel alley climbs away from the curb toward the service yard.
	# Its mouth and the adjoining shop have independent vanishing points.
	var rear := P.p(P.WIDTH + P.RETURN, 670.) + Vector2.UP
	var shop := V(1490., 755.)
	var end := shop.lerp(V(1960., 742.), (EAST - shop.x) / (1960. - shop.x))
	_outline = PackedVector2Array(
		[
			V(WEST, 745.),
			river + Vector2.UP,
			corner + Vector2.UP,
			rear + Vector2.UP,
			V(1450., 734.),
			shop + Vector2.UP,
			end + Vector2.UP,
			V(EAST, SOUTH),
			V(WEST, SOUTH)
		]
	)


func _paint_surface() -> void:
	# Subdivide once at each change in slope of the camera depth function.
	# A single quad would slide the gutter off the grate across the diagonals.
	for i in _outline.size() - 3:
		var a := _outline[i]
		var b := _outline[i + 1]
		var line := P.BUILDING_LINE
		if (a.y - line) * (b.y - line) < 0.:
			var mid := V(remap(line, a.y, b.y, a.x, b.x), line)
			_slab(a, mid)
			_slab(mid, b)
		else:
			_slab(a, b)


func _slab(a: Vector2, b: Vector2) -> void:
	var c := V(a.x, maxf(a.y, P.BUILDING_LINE))
	var d := V(b.x, maxf(b.y, P.BUILDING_LINE))
	if a.y < c.y or b.y < d.y:
		# Carry the foot of each facade down the slab in UV. The gradient
		# of the contact shadow follows the same line that stops the shot.
		var edge := PackedVector2Array([a, b])
		var edge_uv := edge.duplicate()
		if b.y < d.y:
			edge.append(d)
			edge_uv.append(b)
		if a.y < c.y:
			edge.append(c)
			edge_uv.append(a)
		_pavement.draw_colored_polygon(edge, Color.WHITE, edge_uv)
	# Each strip is affine. Split along the exact diagonal where the wall
	# slope meets the flags, so the two triangles agree with shot picking.
	var lower_a := V(a.x, P.WALK_BACK)
	var lower_b := V(b.x, P.WALK_BACK)
	if a.x == P.CORNER.x and b.x == P.END.x:
		_pavement.draw_colored_polygon(
			PackedVector2Array([c, d, lower_a]), Color.WHITE, PackedVector2Array([a, b, a])
		)
		_pavement.draw_colored_polygon(
			PackedVector2Array([lower_a, d, lower_b]), Color.WHITE, PackedVector2Array([a, b, b])
		)
	else:
		_strip(a, b, c, d, P.WALK_BACK)
	for y in [P.WALK_EDGE, P.TYRE_LINE, SOUTH]:
		_strip(a, b, lower_a, lower_b, y)
		lower_a.y = y
		lower_b.y = y


func _strip(a: Vector2, b: Vector2, c: Vector2, d: Vector2, y: float) -> void:
	var slab := PackedVector2Array([c, d, V(b.x, y), V(a.x, y)])
	_pavement.draw_colored_polygon(slab, Color.WHITE, PackedVector2Array([a, b, b, a]))


func light(b: float, m: float, mask: int) -> void:
	blade = b
	marquee = m
	dark_lamps = mask
	var active := Vector4.ZERO
	for i in 4:
		active[i] = float(mask >= 0 and not mask & (1 << i)) if mask >= 0 else blade
	_wet.set_shader_parameter("lamps", active)
	_wet.set_shader_parameter("lobby", marquee)
	queue_redraw()


func set_library(lit: bool) -> void:
	if library != lit:
		library = lit
		_wet.set_shader_parameter("library", float(lit))


func district(
	train: Rect2,
	alley_lit: bool,
	sign_lit: bool,
	powered: bool,
	shops: int,
	head := true,
	tail := true,
	kitchen := true
) -> void:
	# Neighbours have their own service. Keep the wet street independent
	# of the hotel's mains so breaking a lamp leaves a local gap.
	var local := Vector4(float(alley_lit), float(sign_lit), float(powered), float(kitchen))
	if _district != local:
		_district = local
		_wet.set_shader_parameter("district", local)
	if _shops != shops:
		_shops = shops
		var glass := Vector4.ZERO
		for i in 4:
			glass[i] = float((shops & (1 << i)) != 0)
		_wet.set_shader_parameter("shops", glass)
	var express := Vector4(train.position.x, train.end.x, float(head), float(tail))
	if _express != express:
		_express = express
		_wet.set_shader_parameter("express", express)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		var view := global_transform
		_detail.set_shader_parameter("view", Vector3(view.origin.x, view.origin.y, 1. / view.x.x))


func present(t: float, flash: float, drift: Vector2) -> void:
	_time = t
	_detail.set_shader_parameter("drift", drift)
	_wet.set_shader_parameter("drift", drift)
	_wet.set_shader_parameter("clock", t)
	_wet.set_shader_parameter("lightning", flash)


func spill(x: float) -> float:
	var wing := wings.x if x < _entry_x else wings.y
	var strength := lerpf(1., wing, smoothstep(21., 99., absf(x - _entry_x)))
	var power := marquee * strength * (1. - smoothstep(16., 191., absf(x - _entry_x)))
	for i in 4:
		if dark_lamps < 0 or not dark_lamps & (1 << i):
			power = maxf(power, .8 * (1. - smoothstep(2., 37., absf(x - _lamp_x[i]))))
	return power


func strike(at: Vector2) -> String:
	if Geometry2D.is_point_in_polygon(at, _outline):
		_chips.append(at)
		if at.y > 792. + .004 * at.x:
			impact = Vector3(at.x, at.y, _time)
			_wet.set_shader_parameter("impact", impact)
		queue_redraw()
		return "stone"
	if at.x >= WEST and at.x < BANK_END:
		var y := at.y - at.x * .004
		if y >= 730. and y < 747.:
			return "stone"
		if _on_iron(at.x, y):
			_scuffs.append(at)
			queue_redraw()
			return "metal"
	return ""


func _on_iron(x: float, y: float) -> bool:
	if y < 680. or y > 730.:
		return false
	for post in POSTS:
		if absf(x - post) < (7. if y < 693. or y > 721. else 4.):
			return true
	return absf(y - 690.) < 2.5 or absf(y - 714.) < 1.9


func _embankment() -> void:
	# A cool strip of coping and an iron guard rail separate the avenue
	# from the river. Keep the openings clear between the actual bars.
	var end := BANK_END
	g("343558", "151027", [WEST, 730 + WEST * .004, end, 730 + end * .004, end, 747, WEST, 746])
	l("0a081e", [WEST, 732 + WEST * .004, end, 732 + end * .004], 2.2)
	l("7c88ab", [WEST, 730 + WEST * .004, end, 730 + end * .004], 1.37)
	for i in range(-4, 6):
		var x := 18. + 78. * i
		l("110d20", [x, 732 + x * .004, x, 746], 1.2)
		l("5c5473", [x + 1.2, 732 + x * .004, x + 1.2, 745], .67)
	for y in [690., 714.]:
		var w := 4.8 if y < 700. else 3.6
		l("080922", [WEST, y + WEST * .004, end, y + end * .004], w)
		l("616b99", [WEST, y - w * .39 + WEST * .004, end, y + end * .004 - w * .39], .85)
		for x in [86., 174., 309., 391.]:
			l("aaa7b0", [x - 8, y + x * .004 - w * .39, x + 8, y + x * .004 - w * .39], .68)
	for x in POSTS:
		var z: float = x * .004
		g("232448", "080a21", [x - 5, 686 + z, x + 5, 686 + z, x + 5, 730 + z, x - 5, 730 + z], 0)
		box("585886", x - 4.4, 692 + z, 1.1, 31.)
		box("0a0a1e", x - 7, 722 + z, 14., 8.)
		box("2e2e4c", x - 7, 722 + z, 14., 1.5)
		box("0c0b23", x - 7, 682 + z, 14., 10.)
		p("464773", [x - 8, 682 + z, x - 5, 679 + z, x + 5, 679 + z, x + 8, 682 + z])
		box("9893a1", x - 5, 679 + z, 9., .9)
		box("915c57", x - 7, 685 + z, 14., 1.25)
		box("f2c98e", x - 5, 685 + z, 4., .86)
	for hit in _scuffs:
		l("f4ba83", [hit.x - 2, hit.y + 1, hit.x + 2, hit.y - 1], 1.)
		box("080714", hit.x - 1.2, hit.y - .8, 2.3, 1.6)


func _paint_plane() -> void:
	_embankment()
	# A small number of low-contrast edge marks, concentrated in the
	# gutter. The light pools in the shader carry most of the reflection.
	for i in 135:
		var x := fposmod(i * 1301.293 + sin(i * 3.2) * 37., EAST - WEST) + WEST
		var y := (
			798.
			+ x * .004
			+ fposmod(i * 325.4 + cos(i * 3.7) * 77., 93.) * (.14 if i % 3 == 0 else 1.)
		)
		var w := 2. + 21. * absf(sin(i * 54.21))
		var warmth := spill(x)
		var tint := Color("6b85cc").lerp(Color("ffc878"), warmth)
		tint.a = .22 + .24 * absf(sin(i * 2.312)) + .16 * warmth
		p(tint, [x - w, y, x - w * .15, y - .57, x + w, y + .13, x + .14 * w, y + .41])
	_paint_grate()
	for at in _chips:
		# Rain puddles settle back over the hit, but the stone stays chipped.
		place(at)
		p("060719", [-5, 0, -1, -2, 3, -1, 5, .5, 1, 1.4, -4, 1.])
		var gleam := Color("8892be").lerp(Color("ffb469"), spill(at.x))
		l(gleam, [-5, .2, -1, 1.6, 2., 1.37], .73)
		p("08081d", [0, -.8, 8., -2.6, 4.4, -.7])
		l("373040", [-4, .3, -8, .6, -10., 1.3], .68)
		place(Vector2.ZERO)


func _paint_grate() -> void:
	# A flush casting. Tiny edges of worn metal catch the marquee.
	place(STEAM)
	var copper := Color("818ac5").lerp(Color("ff9750"), marquee)
	var rim := Color("bfd8ff").lerp(Color("fff4ae"), marquee)
	var steel := Color("323663").lerp(Color("904653"), marquee)
	var rust := Color("455078").lerp(Color("d65d3b"), marquee)
	glow(V(-1, 5), 60., Color("05041bdb"), .24)
	p("100f28", [-38, 7, -29, -8, 38, -8, 30, 8])
	p("030416", IRON)
	l(steel, [-37, 6, -28, -7, 36, -7, 29, 7], 2.)
	l(copper, [-36, 6, -28, -6, 15, -6], 1.16)
	l(rim, [-35, 3, -29, -6, -14, -6], .62)
	l(rust, [17, -6, 35, -6, 29, 6], 1.5)
	g("16132d", "06081a", [-34, 5, -27, -5, 33, -5, 28, 5])
	for j in 9:
		var x := -23. + j * 6.
		p("151123", [x - 6, 5, x, -5, x + 3, -5, x - 2, 5])
		g(steel, "281b31", [x - 6, 5, x, -5, x + 2, -5, x - 4, 5])
		l(rust, [x - 6, 4, x, -5], .94)
		l(copper, [x - 3., .1, x, -5], .53)
		if j % 3 == 1:
			l(rim, [x - 1, -3.4, x, -5], .44)
	l("100c2a", [-35., 6., 30., 6.], 2.3)
	l(steel, [-35., 5., 28., 5.], .86)
	l(rust, [-29., 5., 6., 5.], .73)
	l("555085", [-36., 8., 26., 8.], .83)
	l(copper, [-11., 8., -1., 8.], .78)
	for at in [V(-27., -6.), V(34., -6.), V(-34., 5.), V(28., 5.)]:
		box("070719", at.x - .81, at.y - .48, 1.62, .96)
		box(rim, at.x - .61, at.y - .46, .71, .32)
	place(Vector2.ZERO)
