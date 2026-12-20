extends "res://src/batch/plane.gd"
## A gimballed Fresnel lamp. Only the transform moves during a sweep.
const INK := "100d26"
const ENAMEL := "1b2541"
const SHADE := "502339"
const COPPER := "ae4c35"
const BRASS := "ec8a46"
const GOLD := "ffc067"
const LIGHT := "fff6b0"
var broken := false:
	set(value):
		if broken != value:
			broken = value
			queue_redraw()


const SHELL := [-49,-17,-30,-39,0,-48,30,-39,49,-17,49,17,28,40,0,53,-28,40,-49,17]


func covers(at: Vector2) -> bool:
	return (at.length_squared() <= 47.*47.
		or (absf(at.x) <= 54. and at.y >= -16. and at.y <= 15.)
		or Geometry2D.is_point_in_polygon(at, pts(SHELL)))


func _paint_plane() -> void:
	p(INK, SHELL)
	p(BRASS, [-48,-15,-30,-38,-7,-44,-33,-32])
	p(COPPER, [18,-42,31,-38,45,-20,30,-35])
	p(COPPER, [-42,23,-21,39,0,50,23,37,41,25,25,40,0,52,-28,40])
	dot(INK,0,0,47)
	dot(COPPER,0,0,45.5)
	dot(GOLD,-1,-1,44.3)
	dot(ENAMEL,0,0,43)
	dot(INK,0,2,41.8)
	# The dial has paired hour markers, thin bright cuts in the dark rim.
	for i in 24:
		var along := Vector2.from_angle(i*TAU/24.)
		var width := 1.7 if i%3 == 0 else .72
		var n := along.orthogonal()*width
		var outer := along*42.8
		var inner := along*(36.5 if i%3 == 0 else 39.6)
		fill_shape(PackedVector2Array([outer,inner+n,inner-n]),Color(GOLD if i%3 == 0 else BRASS))
	for sign_x in [-1.,1.]:
		var a: float = 46.*sign_x
		p(INK,[a-8,-16,a+8,-16,a+8,15,a-8,15])
		g(BRASS,SHADE,[a-7,-15,a+7,-15,a+7,12,a-7,12])
		box(INK,a-7,-10,14,16)
		box(GOLD,a-7,-15,14,2)
		box(COPPER,a-7,9,14,2)
		p(COPPER,[a-5,0,a,-6,a+5,0,a,5])
		p(LIGHT,[a-5,0,a,-6,a+3,-2])
		p(BRASS,[a-5,0,a+3,-2,a,3])
	for y in [-43.,43.]:
		p(INK,[-7,y,0,y-9,7,y,0,y+9])
		p(BRASS,[-5,y,0,y-6,5,y,0,y+6])
		p(LIGHT,[-5,y,0,y-6,3,y-2])
		p(COPPER,[0,y+5,0,y,5,y])
	dot(SHADE,0,0,37)
	dot(GOLD,0,-.6,35.7)
	dot(COPPER,0,-1.2,34.1)
	dot(INK,0,0,32)
	if broken:
		_shards()


func _shards() -> void:
	# Reflected sky remains on individual pieces of the silvered mirror.
	dot("251835",0,0,31)
	p(INK,[-14,-20,4,-15,16,-21,12,-5,28,4,18,9,12,20,-8,14,-15,22,-15,9,-26,-1,-11,-6])
	p("79414c",[-30,-3,-26,-15,-19,-23,-9,-27,-7,-13,-15,-8,-20,4])
	p("cf6845",[-28,-9,-20,-22,-12,-25,-19,-16])
	p("513052",[13,-25,23,-18,29,-7,20,-11,11,-8])
	p("904251",[19,4,30,1,26,13,17,23,5,27,14,16])
	p("db7453",[28,6,20,18,15,19,19,14])
	p("733348",[-26,12,-12,21,-4,29,-18,24])
	l("ffb05e",[-29,-8,-16,-2,-10,-6],1.25)
	l("dc8558",[10,10,20,10,29,5],1.1)
	l("b35f56",[4,-11,1,-17,6,-29],.96)
	l("9a5353",[-11,12,-14,23,-12,28],.8)
	# A few facets remain seated in the rim, bright only on their cut edges.
	p("6682b9",[-27,-11,-19,-22,-10,-26,-14,-12,-17,-15,-21,-9])
	p("ceecff",[-26,-12,-18,-21,-11,-25,-19,-17])
	p("758ac9",[9,26,21,17,27,7,29,10,23,19,17,24])
	p("daedff",[9,26,21,17,27,7,22,19])
	l("adbbeb",[14,-23,11,-15,15,-9],1.3)
