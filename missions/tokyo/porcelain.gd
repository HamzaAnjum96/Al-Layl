extends "res://src/batch/plane.gd"
## Broken ramen setting. The serving board is its own landing plane.
## Draw in stage coordinates to keep the lacquer and glaze in the lamp shader.
const LEDGE := 703.
const GRAVITY := 558.
const SETTLED := 2.2
const PIECES := [
	# Relative position across the bowl, sideways velocity, lift and spin.
	Vector4(-7., -31., 100., -8.), Vector4(6., 38., 122., 12.),
	Vector4(2., 18., 79., 7.), Vector4(-2., -13., 137., -15.),
	Vector4(0., 7., 61., 11.), Vector4(-5., -22., 68., 9.)
]
var started := INF
var age := 0.
var centre := 0.
var impulse := 0.
var band := Color.WHITE


func crack(x: float, blue: bool, hit_x: float, time: float) -> void:
	centre = x
	started = time
	impulse = clampf(x - hit_x, -9., 9.)
	band = Color("214269") if blue else Color("9b2431")
	age = 0.
	show()
	queue_redraw()


func present(t: float) -> void:
	if started == INF:
		return
	var elapsed := clampf(t - started, 0., SETTLED)
	if age != elapsed:
		age = elapsed
		queue_redraw()


# Solve the first contact with the bar exactly, then one short rebound.
# Rotation and horizontal motion die out over the same interval at any rate.
func flight(i: int, t: float) -> Vector3:
	var part: Vector4 = PIECES[i]
	var contact := (part.z + sqrt(part.z * part.z + 14. * GRAVITY)) / GRAVITY
	var bounce := contact * .26
	var since := clampf(t - contact, 0., bounce)
	var travel := minf(t, contact) + .64 * since * (1. - .5 * since / bounce)
	var x := centre + part.x + (part.y + impulse) * travel
	var y := LEDGE - 1.3 - .5 * GRAVITY * since * (bounce - since)
	if t < contact:
		y += .5 * GRAVITY * t * t - part.z * t - 7.
	var stop := smoothstep(.0, bounce, since)
	var angle := part.w * travel
	angle += wrapf(-angle, -PI / 2., PI / 2.) * stop
	return Vector3(x, y, angle)


func _paint_plane() -> void:
	if started == INF:
		return
	_lacquer()
	for i in PIECES.size():
		var at := flight(i, age)
		var size := 1. if i < 2 else .64
		var contact := 1. - smoothstep(2., 20., LEDGE - at.y)
		var stretch := size * (1. - .57 * contact)
		var x := at.x + .21 * (at.y - LEDGE)
		var edge := LEDGE + 1.
		p(Color(.16,.03,.11,.1+.62*contact), [x-6,edge, x,edge-1.5, x+6,edge, x+1,edge+.8])
		var turn := Transform2D(at.z, Vector2(at.x,at.y)).scaled_local(Vector2(size, stretch))
		var shell := turn * pts([-5,-2, 3,-2.2, 5,-1, 3,2, -1,3])
		fill_shape(shell, Color("431932"))
		fill_shape(turn * pts([-5,-2, 3,-2.2, 5,-1, 0,2, -3,1]), Color("ffd293"))
		fill_shape(turn * pts([-4,-1.4, 4,-1.5, 3,-.1, -2,.3]), band)
		fill_shape(turn * pts([-5,-2, 3,-2.2, 4,-1.6, -4,-1.2]), Color("fffadc"))
		if contact > .25:
			p(Color("f7c677", contact*.35), [at.x-4,704, at.x+4,704, at.x+1,705.9, at.x-3,705.1])
	if age < .65:
		_spray()


func _lacquer() -> void:
	var x := centre + impulse * .25
	var w := 7. + smoothstep(0., .39, age) * 15.
	g("722332", "c14522", [x-w,703, x-7,701, x+w,702, x+7,705, x-4,704])
	p("ffba50", [x-w+2,703, x+3,702, x+w-3,702, x+3,703])
	# Thicker drops hang below the brass lip and thin into dark tracks.
	for j in 3:
		var progress := smoothstep(0., 1., (age - .08 - .16*j) / (1.12 + .19*j))
		if progress <= .001:
			continue
		var trail: float = x + [-6.,4.,12.][j]
		var h: float = 704. + progress * [31.,43.,21.][j]
		var r := (1.4-.26*j)*(1.-.55*progress)
		g("e06432", "73202d", [trail-r,703, trail+r,703, trail+.6*r,h, trail-r,h+1])
		box("ff9a439a", trail-r, 704, .45, h-704.)
		p("ffc779", [trail-r,h, trail,h-1.1, trail+r,h, trail,h+1.1])


func _spray() -> void:
	for i in 12:
		var speed := 54. + fposmod(i * 35.3, 98.)
		var side := -1. if i % 2 else 1.
		var x := centre + side * (5. + age * (31. + fposmod(i * 23.7, 55.))) + impulse * age
		var y := 694. - speed * age + GRAVITY * age * age * .5
		if y > LEDGE:
			continue
		var r := .7 + .25 * (i % 3)
		var tail := (speed - GRAVITY * age) * .026
		p("c84b25", [x-r,y, x+r,y+.2, x-1.6*side,y+tail+1.8])
		p("fff4a4", [x-r,y, x+r,y-.5, x,y+1.])
