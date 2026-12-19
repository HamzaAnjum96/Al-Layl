extends "res://src/ink.gd"
## Light scattered by the air between the observer and the building.
## Draw only the footprint of each live source. The texture rim reaches
## zero before the quad ends, including when the scope passes over a light.
const AMBER := Color("ff953e")
const PEARL := Color("fff4bb")
const BLUE := Color("73cdff")
const CORAL := Color("ff4534")
var _street
var _time := 0.
var _calm := false


func _ready() -> void:
	_street = get_parent()
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light


func render_world(t: float, _drift: Vector2) -> void:
	_time = t
	_calm = _street.reduced
	queue_redraw()


func _haze(at: Vector2, tint: Color, r: float, intensity: float, slit := .0) -> void:
	if intensity <= 0.:
		return
	glow(at, r, Color(tint, intensity))
	if slit > 0.:
		glass_glint(at, r * slit, Color(tint, minf(.68, 1.7 * intensity)))


func _draw() -> void:
	var veil := 1. if _calm else .95 + .05 * sin(1.07 * _time)
	var inn = _street.district
	var lamps = _street.gallery
	for i in 4:
		var power: float = lamps._bulbs[i]
		if power < .01:
			continue
		var pos: Vector2 = lamps.INK.LAMPS[i]
		_haze(pos, AMBER, 76., .27 * veil, .54)
		glow(pos + V(0, 27), 23., "ff8e3920", 2.41)
	_haze(lamps.signboard.position, AMBER, 109., .17 if lamps.signboard.lit else 0.)
	var rail = _street.rail
	var along := float(rail.direction)
	var bulbs: Vector2 = rail.headlights()
	for i in 2:
		if bulbs[i] <= .0:
			continue
		var x: float = rail.train_x + along * (rail.COACH.HEADS[i].x - 223.)
		if x < -430.:
			continue
		var mask := (1. - smoothstep(413., 519., x)) * bulbs[i]
		_haze(V(x, 464), PEARL, 67., .19 * mask, 1.6)
		# Do not paint the far end of the beam across the stair wall.
		var end := minf(x + along * 127., 532.)
		g(
			Color(PEARL, .063 * mask if along > 0. else 0.),
			Color(PEARL, .063 * mask if along < 0. else 0.),
			[x, 461, x, 469, end, 492, end, 442],
			0
		)
	# The lights behind glass scatter horizontally along wet frames.
	for i in inn.LAMPS.size():
		var p: Vector2 = inn.LAMPS[i].get_center() + inn._room.position
		var light: float = inn._lamps[i]
		if i == 6 or i == 7:
			glow(p, 128., Color(BLUE, .25 * light), .41)
			glass_glint(p, 145., Color(BLUE, .2 * light))
		else:
			_haze(p, AMBER, 96., .20 * light, .44)
	var club := Vector2(1549., 303.)
	glow(club, 97., Color(CORAL, .18 * inn.blade), 2.1)
	var bar = _street.kitchen
	var practical: Vector4 = bar.fixtures()
	for i in 2:
		_haze(V(965 + 365 * i, 637), CORAL.lerp(AMBER, .54), 115., practical[i] * .31 * veil, .56)
		glow(V(1411 + 66 * i, 672), 73., Color(BLUE, practical[i + 2] * .21), 1.63)
	_haze(_street.pole._at, AMBER, 169., _street.pole.power * .19, .42)
	_eaves()


func _eaves() -> void:
	# Most droplets hang briefly below the tiles. A few release, accelerate
	# and stretch. Never scroll the whole facade or restart on a camera pan.
	for i in 52:
		var n := i % 4
		var x := 920. + fposmod(i * 157.45 + floorf(i * .25) * 277.38, 578.)
		var y: float = [73., 244., 418., 579.][n]
		if n == 0 and x < 1065.:
			continue
		var u := fposmod(_time * (.35 + .18 * sin(i * 27.)) + .3025 * i, 1.)
		var hang := smoothstep(.24, .86, u)
		var v := maxf(0., u - .86) * 2.6
		var end := V(x - v * 17., y + 2. * hang + v * v * 417.)
		# A bead on the lip sees the nearest tube. A broken bulb leaves
		# a cool pin of sky light on the wet tile, even during a blackout.
		var key := _rim_key(n, x)
		var hue := Color("7097e1").lerp(Color(key, 1.), key.a)
		var strength := (1. - smoothstep(.91, 1., u)) * hang
		var ink := Color(hue, strength * (.32 + .59 * key.a))
		draw_line(end, end + V(v * .89, -1.37 - 13. * v), ink, 1.07, true)
		if u > .57 and u < .86 and key.a > .1:
			var arc := sin(PI * (u - .57) / .29)
			glow(end, 9., Color(hue, .53 * arc * key.a), .24)


func _rim_key(row: int, x: float) -> Color:
	if row == 3:
		var shop = _street.kitchen
		var slot := clampi(roundi((x-1018.) / 120.), 0, 2)
		var d := absf(x - shop.DOWNLIGHTS[slot])
		return Color(PEARL, shop.counter[slot] * (1. - smoothstep(20., 89., d)))
	var inn = _street.district
	var nearest := INF
	var slot := 3 * row
	var local: float = x - inn._room.position.x
	for i in range(slot, slot + 3):
		var d := absf(local - inn.LAMPS[i].get_center().x)
		if d < nearest:
			slot = i
			nearest = d
	return Color(inn.PRACTICAL[slot], inn._lamps[slot] * (1. - smoothstep(26., 170., nearest)))
