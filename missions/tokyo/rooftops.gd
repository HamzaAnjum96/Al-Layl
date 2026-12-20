extends Node2D
## Life on the near towers across the bay: steam from a rooftop cooling
## tower, leaning away on the wind and lit warm from the streets below,
## and the cold glare a lightning flash leaves on the glass towers. Both
## follow the stage clock and the storm, so a replay shows the same sky.
## The steam is a handful of soft puffs redrawn each frame; the glare is
## painted once and only changes opacity.
## Roof, height of the plume, its rate in rises a second and its seed.
const PLUMES := [
	[Vector2(505., 291.), 44., .085, 2.3],
]
const PUFFS := 8
const WARM := Color(1., .78, .86)
const COOL := Color(.76, .82, 1.)
var glare := Glare.new()
var _steam := Steam.new()


func _ready() -> void:
	add_child(_steam)
	add_child(glare)


func present(t: float, flash: float) -> void:
	_steam.t = t
	_steam.queue_redraw()
	glare.modulate.a = clampf(flash, 0., 1.)


class Steam:
	extends "res://src/ink.gd"
	var t := 0.

	## Where a puff is, how big and how bright, by plume and puff.
	static func puff(at_time: float, plume: int, i: int) -> Array:
		var spec: Array = PLUMES[plume]
		var base: Vector2 = spec[0]
		var height: float = spec[1]
		var p := fposmod(at_time * spec[2] + i / float(PUFFS) + spec[3], 1.)
		var rise := p * height
		# The wind shears the column more the higher it climbs.
		var lean := -rise * .22 - rise * rise * .006 + 1.6 * sin(p * 5.3 + i * 1.7 + spec[3])
		# The halo texture is dense only in its middle third.
		var radius := 7. + 27. * p
		var alpha := .42 * smoothstep(0., .14, p) * (1. - smoothstep(.5, 1., p))
		return [base + Vector2(lean, -rise), radius, alpha, p]

	func _draw() -> void:
		for j in PLUMES.size():
			for i in PUFFS:
				var each := puff(t, j, i)
				var tint := WARM.lerp(COOL, each[3])
				glow(each[0], each[1], Color(tint, each[2]), .82)


## Cold streaks down the glass towers, shown only by lightning.
class Glare:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		var cold := Color(.78, .86, 1., .55)
		# The curved glass spire catches it down its sunward third.
		for y: float in [262., 300., 334.]:
			glow(V(222. - _half(y) * .55, y), 3.2, cold, 7.)
		glow(V(222. + _half(240.) * .2, 252.), 2.2, Color(cold, .35), 6.)
		# Both prongs of the setback tower and the screen tower's edge.
		for x: float in [361., 385.]:
			glow(V(x, 290.), 2.6, cold, 9.)
		glow(V(439.5, 300.), 1.8, Color(cold, .45), 14.)

	# The spire's half-width at a height, as Blocks shapes its shell.
	func _half(y: float) -> float:
		return 20. * sqrt(1. - pow((y - 224. - 88.) / 99., 2.))
