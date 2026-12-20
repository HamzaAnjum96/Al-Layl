extends "res://src/ink.gd"
## Fragments belong to the distant watchtower, behind the courier. A grazing
## strike throws hot filings off the bezel. Glass falls onto the parapet.
const Tower = preload("res://missions/crossing/art/watchtower.gd")
const LEDGE := Tower.LEDGE
const GRAVITY := 850.
const PIVOT := Vector2(-22., 5.)
const LIFE := 1.12
enum { LEVER, RIM, GLASS, BASE }

# Solve flight times in the watchtower's frame, once at fracture. A
# later hit can slew the lamp but can never recall a flying piece.
class Facet:
	var shape: PackedVector2Array
	var centre: Vector2
	var velocity: Vector2
	var fall: float
	var bounce: float
	var phase: float
	var spin: float

	func point(t: float) -> Vector2:
		var flying := minf(t, fall)
		var rise := clampf(t - fall, 0., bounce)
		var p := centre + velocity * flying
		p.y += .5 * GRAVITY * (flying * flying - rise * (bounce - rise))
		p.x += .42 * velocity.x * rise
		return p

	func pose(t: float) -> Transform2D:
		var end := fall + bounce
		var settle := smoothstep(fall, end, t)
		var turn := spin * minf(t, end)
		var pitch := absf(cos(turn * 1.32 + phase * smoothstep(0., .24, t)))
		var edge := lerpf(.16 + .84 * pitch, .23, settle)
		# Choose the landing angle once. Crossing half a turn mid-bounce
		# must not make the chip reverse its spin.
		var landing := roundf(spin * end / TAU) * TAU
		var motion := Transform2D(lerpf(turn, landing, settle), Vector2(1.,edge), 0., point(t))
		var contact := smoothstep(fall - .08, fall, t)
		if contact > 0.:
			var bottom := 0.
			for vertex in shape:
				bottom = maxf(bottom, motion.basis_xform(vertex).y)
			motion.origin.y += (1.7 - bottom) * contact
		return motion

class Strike:
	var part: int
	var at: Vector2
	var local: Vector2
	var arc: Vector2
	var age := 0.
	var facets: Array[Facet] = []

var marks: Array[Strike] = []
var reduced := false:
	set(value):
		if reduced != value:
			reduced = value
			queue_redraw()


func reset() -> void:
	marks.clear()
	get_parent().post_light.set_shader_parameter("coil", 0.)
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
	elif part == GLASS:
		_split(hit, lamp._housing.transform, -lamp.side)
		lamp.post_light.set_shader_parameter("coil", 1.)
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
	var moving := false
	for hit in marks:
		if hit.age >= LIFE:
			continue
		hit.age = minf(LIFE, hit.age + dt)
		if hit.part == GLASS:
			get_parent().post_light.set_shader_parameter("coil", _heat(hit.age))
		moving = true
	if moving:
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


# Use a point just inside the mouth even for a glancing shot. The broad
# pieces split across the middle. Their outer faces keep the lens curvature.
func _split(hit: Strike, pose: Transform2D, mirror: int) -> void:
	var centre := pose * hit.local.limit_length(25.)
	var start := hit.local.angle() + .16
	var a := start
	for i in 11:
		var b := start + (i + 1) * TAU / 11.
		if i < 10:
			b += .108 * sin(i * 2.52)
		var left := pose * (Vector2.from_angle(a) * 31.)
		var mid := pose * (Vector2.from_angle((a + b) * .5) * 31.7)
		var right := pose * (Vector2.from_angle(b) * 31.)
		var outer := (left + right) * .5
		if outer.distance_to(centre) > 15.:
			var cut := .32 + .17 * sin(3.72 * i)
			var x := centre.lerp(left, cut)
			var y := centre.lerp(right, cut)
			_launch(hit, [centre, x, y], mirror)
			_launch(hit, [x, left, mid, right, y], mirror)
		else:
			_launch(hit, [centre, left, mid, right], mirror)
		a = b


func _launch(hit: Strike, points: PackedVector2Array, mirror: int) -> void:
	var chip := Facet.new()
	var i := hit.facets.size()
	for v in points:
		chip.centre += v
	chip.centre /= points.size()
	for v in points:
		chip.shape.append(v - chip.centre)
	chip.phase = i * 4.51
	chip.spin = (11. if i % 2 else -9.) + 3. * cos(i * 7.2)
	var v := (chip.centre - hit.at).normalized() * (108. + 55. * sin(i * 8.47))
	v.x -= mirror * (65. + 49. * sin(chip.phase))
	v.y -= 72.
	var speed := sqrt(v.y * v.y + 2. * GRAVITY * (LEDGE - chip.centre.y - 1.))
	chip.fall = (speed - v.y) / GRAVITY
	chip.bounce = .38 * speed / GRAVITY
	# Land between the raised corner stones on either mirrored tower.
	var duration := chip.fall + .42 * chip.bounce
	var end_x := (chip.centre.x + v.x * duration) * mirror
	if end_x > 23.:
		end_x = 23. - .48 * (end_x - 23.)
	v.x = (maxf(end_x, -120.) * mirror - chip.centre.x) / duration
	chip.velocity = v
	hit.facets.append(chip)


func _heat(t: float) -> float:
	return pow(1. - smoothstep(0., .82, t), 2.6)


func _filament(t: float, heat: float) -> void:
	var lens = get_parent()._housing
	draw_set_transform(Vector2.ZERO, lens.rotation, lens.scale)
	if heat > .001:
		glow(V(0, 2), 111., Color("ff5620", heat * .86))
		glow(V(0, 2), 53., Color("ff912e", heat * .9))
		var tint := Color("fa4721").lerp(Color("ffed91"), heat)
		var arc := PackedVector2Array([V(-14,11), V(-10,2), V(-6,-5), V(-2,1),
				V(1,-6), V(6,1), V(9,-4), V(14,9)])
		draw_polyline(arc, Color(tint, sqrt(heat)), 2.2, true)
		glass_glint(V(1,-2), 102., Color(tint, heat * .57))
	draw_set_transform(Vector2.ZERO)
	# A short thread of steam rises as the rain reaches the hot wire.
	var vapour := smoothstep(.09, .38, t) * (1. - smoothstep(.58, LIFE, t))
	if vapour > 0.:
		var previous := Vector2.ZERO
		var start := Vector2.ZERO
		var old := Color.TRANSPARENT
		for i in 22:
			var u := float(i) / 21.
			var y := -u * (26. + 58. * t)
			var x := u * (-19. * u + 7. * sin(.167 * y + t * 8.))
			var tint := Color("b8c7ff").lerp(Color("ffbf65"), heat * (1. - u))
			var bright := Color(tint, vapour * (1. - u) * .59)
			var end := V(x,y)
			var width := Vector2(1.3 + 3.5 * u, 0.)
			var right := end + width
			var left := end - width
			if i:
				var edge := Color(tint, 0.)
				var segment := PackedColorArray([old, bright, edge, edge])
				shade_shape(PackedVector2Array([previous,end,right,start]), segment)
				shade_shape(PackedVector2Array([previous,end,left,previous * 2. - start]), segment)
			start = right
			previous = end
			old = bright


func _glass(hit: Strike) -> void:
	var t := hit.age
	var heat := _heat(t)
	_filament(t, heat)
	for chip in hit.facets:
		var motion := chip.pose(t)
		var at := motion.origin
		var height := LEDGE - at.y
		if height < 20.:
			var shadow := .88 * (1. - smoothstep(0., 20., height))
			draw_set_transform(V(at.x + height * .22, LEDGE + .75), 0., V(.95, .19))
			fill_shape(chip.shape, Color("090d31", shadow))
		# During the last bounce the silvered face turns edge-on. Leave the
		# shards on the coping until the round ends.
		draw_set_transform_matrix(motion)
		var glint := smoothstep(.68, 1., motion.y.length())
		var reflected := heat * (1. - smoothstep(4., 56., at.length()))
		var blue := Color("415590").lerp(Color("a3c4f9"), glint)
		var cut := Color("abd4ff").lerp(Color("f1fbff"), glint)
		fill_shape(chip.shape, blue.lerp(Color("ffaa4a"), reflected))
		var a := chip.shape[1]
		var b := chip.shape[2]
		var c := chip.shape[0]
		var shine := cut.lerp(Color("fff6b9"), reflected)
		fill_shape(PackedVector2Array([a,b,b.lerp(c,.48)]), shine)
		var dark := Color("161d51").lerp(Color("b54821"), reflected)
		fill_shape(PackedVector2Array([c,a,c.lerp(b,.22)]), dark)
		draw_line(a, b, shine, .52, true)
		if chip.shape.size() > 3:
			var band := PackedVector2Array()
			for i in range(1,4):
				band.append(c.lerp(chip.shape[i],.68))
			draw_polyline(band, Color(shine,.63), .39, true)
		draw_set_transform(Vector2.ZERO)
		if not reduced and glint > .92 and t < .49:
			glass_glint(at, 15., Color(shine, .73 * glint))
	if not reduced and t < .14:
		glow(hit.at, 43., Color("ffe393", .82 * (1. - t / .14)))
