extends "res://src/ink.gd"
## Fragments belong to the distant watchtower, behind the courier. A grazing
## strike throws hot filings off the bezel. Glass falls onto the parapet.
const Tower = preload("res://missions/crossing/art/watchtower.gd")
const LEDGE := Tower.LEDGE
const GRAVITY := 850.
const PIVOT := Vector2(-22., 5.)
const LIFE := 1.12
enum { LEVER, RIM, GLASS, BASE }

class Strike:
	var part: int
	var at: Vector2
	var local: Vector2
	var arc: Vector2
	var age := 0.

var marks: Array[Strike] = []
var reduced := false:
	set(value):
		if reduced != value:
			reduced = value
			queue_redraw()


func reset() -> void:
	marks.clear()
	queue_redraw()


func strike(at: Vector2, part: int) -> void:
	var lamp = get_parent()
	var hit := Strike.new()
	hit.part = part
	hit.at = at
	hit.local = lamp._housing.transform.affine_inverse() * at
	if part == LEVER:
		# Store the nick as a fraction along the moving lever. The spray
		# leaves at the angle of impact and doesn't track the next sweep.
		var rod: Vector2 = lamp._handle() - PIVOT
		var offset: Vector2 = lamp._guard.scale * at - PIVOT
		hit.local.x = clampf(rod.dot(offset) / rod.length_squared(), .13, .96)
		hit.arc = V(lamp.side * .8, .53).normalized()
	elif part == RIM:
		var radial := at.normalized()
		var tangent := radial.orthogonal()
		if tangent.y > 0.:
			tangent = -tangent
		hit.arc = (radial * .65 + tangent).normalized()
	else:
		hit.arc = V(-lamp.side, -.68).normalized()
	marks.append(hit)
	queue_redraw()


func advance(dt: float) -> void:
	if marks.is_empty():
		return
	for hit in marks:
		hit.age = minf(LIFE, hit.age + dt)
	queue_redraw()


func _draw() -> void:
	var lamp = get_parent()
	for hit in marks:
		draw_set_transform(Vector2.ZERO)
		# Hold a chip in the enamel, independent of the airborne filings.
		if hit.part == LEVER:
			var scar: Vector2 = PIVOT.lerp(lamp._handle(), hit.local.x) * lamp._guard.scale
			dot("140f29", scar.x, scar.y, 2.2)
			l("ffdb98", [scar.x-1.,scar.y,scar.x+1.4,scar.y-1.6], 1.2)
		elif hit.part == RIM:
			var scar: Vector2 = lamp._housing.transform * hit.local
			draw_set_transform(scar, scar.angle())
			p("150e27", [-2,-5, 2,-2, 1,3, -1,5, -2,0])
			p("ffc686", [2,-2, 3,1, 1,3, -1,5])
			draw_set_transform(Vector2.ZERO)
		if hit.age >= LIFE:
			continue
		if hit.part == GLASS:
			_glass(hit)
		elif hit.age < .51:
			_filings(hit)


func _filings(hit: Strike) -> void:
	var t := hit.age
	var lever := hit.part == LEVER
	var count := 9 if lever else 13
	var fade := .75 if reduced else 1.
	if not reduced and t < .12:
		glow(hit.at, 36., Color("ff8b30", .6 * (1. - t / .12)))
	for i in count:
		var u := i / float(count - 1)
		var speed := (171. if lever else 321.) * (1. + .43 * sin(i * 4.26))
		var v := hit.arc.rotated((u - .5) * (1.68 if lever else 1.26)) * speed
		var power := (1. - smoothstep(.04, .34 + .15 * sin(i * 8.2), t)) * fade
		var tip := hit.at + v * (t + .013) + V(0, 321. * t * t)
		if power < .01 or tip.y >= LEDGE:
			continue
		var dir := (v + V(0, 642. * t)).normalized()
		var n := dir.orthogonal() * (1.65 if i % 3 else 2.2) * power
		var tail := tip - dir * minf(t + .013, .078) * speed
		var mid := tip.lerp(tail, .35)
		draw_colored_polygon(PackedVector2Array([tail, mid + n, tip, mid - n]), Color("ff8137", power))
		draw_line(mid, tip, Color("fff8b4", power), 1.7, true)
		if i % 3 == 0 and not reduced:
			glow(tip, 13., Color("ff6c15", .78 * power))


# Solve the landing once in elapsed-time coordinates. A chip takes a short
# first bounce. At rest it catches a thin blue edge on the coping stone.
func _glass(hit: Strike) -> void:
	var t := hit.age
	var fading := 1. - smoothstep(.72, LIFE, t)
	var mono := .77 if reduced else 1.
	if not reduced and t < .14:
		glow(hit.at, 33., Color("9bbfff", .46 * (1. - t / .14)))
	for i in 14:
		var u := i / 13.
		var v := Vector2.UP.rotated((u - .5) * 4.39) * (147. + 72. * sin(i * 8.47))
		# Orient the spray towards the long side of each parapet.
		var mirror: int = -get_parent().side
		v.x = (v.x - 38.) * mirror
		var speed := sqrt(v.y * v.y + 2. * GRAVITY * (LEDGE - hit.at.y - 2.))
		var fall := (speed - v.y) / GRAVITY
		var bounce := .31 * speed / GRAVITY
		# Stay on the coping between the two raised corner stones.
		var end_x := hit.at.x * mirror + v.x * mirror * (fall + .46 * bounce)
		if end_x > 27.:
			end_x = 26. - .4 * (end_x - 27.)
		v.x = (maxf(end_x, -120.) * mirror - hit.at.x) / (fall + .46 * bounce)
		var rise := clampf(t - fall, 0., bounce)
		var age := minf(t, fall)
		var at := hit.at + V(v.x * (age + .46 * rise), age * (v.y + .5 * GRAVITY * age))
		at.y -= .5 * GRAVITY * rise * (bounce - rise)
		var settle := smoothstep(0., .09, t - fall - bounce)
		var spin := i * 4.53 + (12. if i % 2 else -9.) * (age + rise)
		var size := 1. + .45 * sin(i * 12.9)
		var scale_y := 1. - .69 * settle
		draw_set_transform(at, lerp_angle(spin, 0., settle), V(size, size * scale_y))
		p(Color("181c49",fading), [-7,-3, 2,-4, 7,3, -1,4])
		p(Color("7eaeed",fading), [-6,-3, 2,-3, 6,2, -1,3])
		p(Color("e4faff",fading * mono), [-6,-3, 2,-3, 6,2, 1,-1])
		p(Color("3c5394",fading), [-6,-3, 0,0, -1,3])
		draw_set_transform(Vector2.ZERO)
