@tool
extends "res://src/batch/plane.gd"
## Wind shears the edge of a storm front into pencil-thin trailing wisps.
## Cel contours are cached after the scene loads. Only their planes drift.
enum Layer {FRONT, RAYS}
@export var layer := Layer.FRONT
const Breeze := preload("res://src/air/breeze.gd")
const INTERVAL := 1460.
var squall := .0:
	set(value):
		if squall == value: return
		squall = value
		queue_redraw()


func update_scene(clock: float, drift: Vector2) -> void:
	if layer == Layer.FRONT:
		var speed := (9.4 + squall * 7.) * -Breeze.drift(clock) / .75
		position = drift * V(23, 8) - V(fposmod(speed, INTERVAL), 0.)
	else:
		var u := clock * .36
		position = drift * V(13, 5) + V(16.*sin(u*.8), 0.)
		modulate.a = .53 + .25*cos(u-.7) + .12*sin(u*2.7)


func _paint_plane() -> void:
	match layer:
		Layer.FRONT:
			for i in range(-1,3):
				place(V(i * INTERVAL, 0.))
				_scud()
			place(Vector2.ZERO)
		Layer.RAYS:
			_breaks()


func _scud() -> void:
	var shade := Color("0b1239").lerp(Color("061532"), squall)
	var belly := Color("2f47a2").lerp(Color("0f415f"), squall)
	var pen := Color("9bacff").lerp(Color("629bc6"), squall)
	var lit := Color("d6e8ff").lerp(Color("abebef"), squall)
	var strength := .53 + squall*.31
	# The high shelf pulls away from the moon. Broken planes leave
	# long clean gaps between the underlit edges of the cloud.
	g(Color(shade,.58),Color(belly,strength),[-143,137,-98,69,-19,33,104,-36,448,-105,751,-79,610,-2,
		528,17,469,33,368,49,330,43,230,67,114,122,179,84,80,112])
	p(Color(shade,.60),[-98,19,164,-90,604,-82,497,-4,428,6,372,32,389,18,214,61,
		259,39,110,99,168,57,-42,135])
	g(Color(shade,.27),Color(pen,.26),[-28,184,63,134,128,119,245,70,210,97,284,76,
		167,123,120,128,97,148],0)
	p(Color(lit,.33),[108,135,150,124,242,88,181,116,169,124])
	p(Color(pen,.29),[224,64,334,41,369,47,507,21,372,54,322,47])
	p(Color(pen,.27),[439,45,549,12,599,8,553,20])
	# A separate tongue of vapour cuts across the cusps as the front travels.
	g(Color(pen,.0),Color(shade,strength*.72),[313,154,405,130,468,129,529,108,587,109,725,51,
		794,50,887,30,840,61,717,80,653,107,566,117,600,111,
		533,125,467,134,432,135],0)
	p(Color(lit,.39),[434,134,465,128,491,128,547,114,478,135])
	g(Color(lit,.31),Color(lit,.0),[518,143,625,106,683,104,827,55,743,91,691,111,
		675,111,619,115],0)
	g(Color(belly,.19),Color(shade,strength),[563,89,691,54,896,-26,1209,-112,1237,-36,
		1136,-5,998,53,929,59,869,82,892,67,818,68,722,75,798,47],0)
	# Lower charcoal storm bank. A thin blue cut on the underside
	# keeps the large silhouettes legible against a dark background.
	g(Color(shade,strength*.58),Color(belly,strength),[707,217,766,184,860,157,823,156,998,86,
		1103,57,1055,62,1274,-9,1461,-32,1418,59,1335,72,1240,96,1153,96,
		1015,152,959,161,1000,145,908,179,846,182])
	g(Color(pen,.48),Color(pen,.03),[749,206,843,180,909,177,1013,139,943,168,
		888,184,814,190],0)
	p(Color(lit,.37),[906,200,961,184,1002,179,953,193])
	g(Color(pen,.13),Color(belly,.6),[1040,182,1114,140,1226,123,1272,95,1371,74,
		1334,109,1292,120,1258,117,1232,137],0)
	g(Color(pen,0.),Color(lit,.34),[1156,196,1215,178,1319,149,1372,137,1281,172],0)


func _breaks() -> void:
	# Moonlight spills through the moving breaks above the district.
	# The deck and port in front of this plane naturally mask the rays.
	var pale := Color("b5ceff").lerp(Color("80d8fa"), squall)
	var rim := Color("f3ecff").lerp(Color("c8efff"), squall)
	_rake(339.,156., 54., 178., .21, pale)
	_rake(363.,178., 7., 17., .28, rim)
	_rake(430.,225., 24., 75., .17, pale)
	_rake(503.,214., 9., 20., .23, rim)
	_rake(542.,228., 65., 130., .20, pale)
	_rake(794.,131., 32., 73., .15, pale)
	_rake(827.,128., 5., 10., .17, rim)
	# Ground mist presses along the far houses, lit by the moon at
	# the river's bend and dimmed where the palm canopy passes over it.
	glow(V(428,377),323.,Color(pale,.19),.172)
	glow(V(571,369),262.,Color(pale,.17),.078)
	p(Color(pale,.08),[128,416,473,375,556,381,691,365,616,381,548,385,593,385,264,414])


func _rake(x: float, y: float, width: float, fan: float, strength: float, tint: Color) -> void:
	var d := (490. - y)*.56
	var shape := pts([x,y,x+width,y-width*.23,x+fan-d,490.,x-d,490.])
	var soft := Color(tint,0.)
	var hot := Color(tint,strength)
	shade_shape(shape,PackedColorArray([soft, soft, hot, Color(tint,strength*.21)]))
