extends "res://src/batch/plane.gd"
## The sets share a chassis and use different cabinets. Only the little
## red level meter moves at runtime. The cabinet stays batched until hit.
enum Finish { INLAY, BLUE, BAKELITE }
const SHELL := [
	-28., -6., -28., -31., -23., -35., 20., -35.,
	28., -32., 28., -4., 23., -2., -25., -2.
]
const CENTRE := Vector2(0., -18.)
var alive := true
var finish := Finish.INLAY
var _hits := PackedVector2Array()
var _hand := Node2D.new()


func fit(at: Vector2, style: Finish, width: float) -> void:
	name = "Wireless"
	position = at
	finish = style
	scale = Vector2.ONE * (width / 56.)


func _ready() -> void:
	_hand.position = Vector2(11., -18.)
	add_child(_hand)
	_hand.draw.connect(_meter)


func _meter() -> void:
	_hand.draw_line(Vector2.ZERO, Vector2(0., -5.8), Color("ac1e22"), 1.3, true)
	_hand.draw_circle(Vector2.ZERO, 1.04, Color("39132a"))


func begin_round() -> void:
	alive = true
	_hits.clear()
	_hand.rotation = 0.
	queue_redraw()


func render_world(clock: float, _drift: Vector2) -> void:
	if alive:
		_hand.rotation = -.29 + .23 * sin(clock * 7.14) + .13 * sin(clock * 19.3)


func resolve_shot(at: Vector2) -> String:
	if not Geometry2D.is_point_in_polygon(at, pts(SHELL)):
		return ""
	var first := alive
	alive = false
	_hand.rotation = -.94
	_hits.append(at)
	queue_redraw()
	return "radio" if first else "metal"


func _paint_plane() -> void:
	var blue := finish == Finish.BLUE
	var shop := finish == Finish.BAKELITE
	var crown := "646fb3" if blue else ("d07a52" if shop else "c27752")
	var face := "252857" if blue else ("652030" if shop else "6f342e")
	var rim := "f0a664" if shop else ("afa3d9" if blue else "e7a756")
	if shop:
		# The display shelf is narrow. Keep its shadow behind the mullions.
		box("2e1227", -28., -2., 56., 2.)
	else:
		p("07082595", [-27,-3, 23,-3, 34,-1, 10,2, -33,1])
		glow(V(6., -.5), 41., "0c062ac9", .11)
	for x in [-22., 15.]:
		box("140d20", x, -5., 7., 5.)
		box("7e473c", x, -1.9, 4.3, .8)
	p("130d24", SHELL)
	g(crown, face, [-28,-31, -23,-35, 20,-35, 28,-32, 21,-30, -24,-30])
	g("341628" if not blue else "171432", "090d24", [22,-30, 28,-32, 28,-4, 22,-2])
	g(face, "24102b", [-27,-29, -24,-32, 19,-32, 22,-29, 22,-4, -27,-4])
	l(rim, [-27,-26, -27,-29, -24,-32, 19,-32], .79)
	l("756cb5", [21,-31, 27,-32, 27,-20], .68)
	box("130d25", -25., -29., 45., 22.)
	g("da965a" if not blue else "8886bb", "411c35", [-24,-28, 2,-28, 2,-8, -24,-8])
	# Dark silk, brass fretwork and a carved centre medallion.
	for i in 10:
		var x := -23. + i * 2.56
		box("24152b", x, -27.5, 1.45, 19.1)
	if shop:
		for i in 4:
			box("1b0e1e", -25., -26. + 4.8*i, 27., 2.7)
			box("c55836", -25., -26. + 4.8*i, 27., .68)
	else:
		for i in [-1., 1.]:
			l(face, [-23,-18, -11,-18+i*10, 1,-18, -11,-18+i*5, -23,-18], 1.85)
		dot("29132a", -11., -18., 5.6)
		star(rim, -11., -18., 4.8)
		dot("5d343e", -11., -18., 1.76)
	box("a4613a", 3., -28., 16., 11.)
	box("211023", 3.5, -27.6, 15., 10.1)
	g("ff8b30" if alive else "372441", "fff09b" if alive else "6f5778",
		[4,-26, 18,-26, 18,-19, 4,-19])
	for i in 9:
		box("632237", 4.8 + i*1.53, -26., .59, 3. if i%2 == 0 else 1.6)
	l("fff5c980", [5,-21, 8,-25, 10,-25], .74)
	for x in [6.7, 15.5]:
		dot("060a1a", x, -11.65, 3.9)
		dot(rim, x, -12.2, 3.07)
		dot("281632", x+.44, -11.8, 2.38)
		l("ffc579", [x,-14.9, x-.55,-12.8], .83)
	box("171024", -26., -5., 48., 2.1)
	box(rim, -26., -5.4, 47., .64)
	box("ffd796", -25., -31.6, 10., .54)
	if alive:
		glow(V(11.,-21.), 19., "ff782958", .65)
		glow(V(9.,-.5), 16., "fc8a343f", .13)
	if shop:
		p("ffd39a25", [-25,-30, -14,-31, 10,-3, -3,-3])
		l("f9da995c", [-7,-31, 14,-5], .7)
	for hit in _hits:
		_splinter(hit)


func _splinter(at: Vector2) -> void:
	# Break toward the inside of the cabinet, even on a grazing shot.
	var c := at.lerp(CENTRE, .33)
	l("10091d", [at.x,at.y, c.x,c.y], 1.7)
	var x := at.x
	var y := at.y
	dot("e77941", x, y+.51, 2.4)
	p("08091a", [x-3,y+.5, x-1.3,y-2.4, x+.5,y-2., x+2.8,y-.5, x+1.5,y+2., x-1,y+2.2])
	l("ffd884", [x-2.5,y+1, x-1,y+2.5, x+.35,y+2.6], .62)
