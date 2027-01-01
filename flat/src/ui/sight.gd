extends "res://src/ui/drawing.gd"
## The aim: four pale ticks to the naked eye, hairs across the glass through
## the scope. Also the streak of a round and the spark where it lands.
const INK := Color(.012, .012, .04)
const TICK := 65.

var game
var at := Vector2.ZERO      # where the aim is on the canvas
var radius := 617.          # of the scope's circle
var near := 0.              # 0 with the naked eye, 1 at the scope
var strength := 1.

var _age := 9.
var _from := Vector2.ZERO
var _hit := Vector2.ZERO    # on the stage
var _kind := ""


func fire(from: Vector2, hit: Vector2, kind: String) -> void:
	_age = 0.
	_from = from
	_hit = hit
	_kind = kind


func reset() -> void:
	_age = 9.


func advance(dt: float) -> void:
	_age += dt
	queue_redraw()


func _draw() -> void:
	_round_trip()
	if strength <= 0.:
		return
	var kick := exp(-_age * 9.) * minf(1., _age * 40.)
	if near < 1.:
		for i in 4:
			var d := Vector2.UP.rotated(i * PI * .5)
			var a := at + d * (9.5 + 12. * kick)
			var b := at + d * (23. + 12. * kick)
			draw_line(a, b, Color(.03, .04, .16, .28 * strength * (1. - near)), 3.6, true)
			draw_line(a, b, Color(1., .96, .92, strength * (1. - near)), 1.7, true)
	if near > 0.:
		var ink := Color(INK, near * strength)
		var gap := 13. + 26. * kick
		for i in 4:
			var d := Vector2.UP.rotated(i * PI * .5)
			var n := d.orthogonal()
			draw_line(at + d * (gap + 30.), at + d * radius, ink, 2.4, true)
			draw_line(at + d * gap, at + d * (gap + 8.), ink, 2.2, true)
			draw_line(at + d * (gap + 15.), at + d * (gap + 22.), ink, 2.2, true)
			for k in [115., 115. + TICK]:
				var m: Vector2 = at + d * (k + 9. * kick)
				draw_line(m - n * 11., m + n * 11., ink, 2.3, true)
		disc(at, 5.2, Color(.96, .11, .08, near * strength))


func _round_trip() -> void:
	var hit: Vector2 = game.screen(_hit)
	# The streak: a long needle, gone before the eye settles on it.
	if _age < .085:
		var u := _age / .085
		var along := hit - _from
		var tail := _from + along * lerpf(0., .82, u)
		var n := along.normalized().orthogonal() * lerpf(3.4, 1.2, u) * (1. + near)
		fill(PackedVector2Array([tail, hit - along * .02 + n, hit, hit - along * .02 - n]), Color(1., .95, .80, .85 * (1. - u * u)))
	if _age < .26 and _kind != "air":
		var u := _age / .26
		var big := (22. if near < .5 else 34.) * (1.35 if _kind in ["letter", "rope", "lamp", "body"] else 1.)
		var r := big * ease_out(minf(1., u * 2.4)) * (1. - smoothstep(.45, 1., u))
		if r > 1.:
			fill(star(hit, r, r * .20, .35 + u * .5), Color(1., .96, .84))
			fill(star(hit, r * .62, r * .14, .35 + PI * .25 + u * .5), Color(1., .72, .40))
