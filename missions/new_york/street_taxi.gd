extends "res://src/batch/plane.gd"
## A parked streamliner, looking slightly towards the player. The body and
## damage rotate about the sound tyre if the other wheel loses pressure.
const TEXT = preload("res://art/Text.ttf")
const INK := "090a22"
const PEARL := "ffe4a9"
const WHEELS := [47., 184.]
const DROP := 4.1
const LENSES := [Vector2(210., -42.), Vector2(235., -44.)]
const PLATE := Rect2(101., -94., 29., 12.)
const SHELL := [
	1,
	-13,
	6,
	-31,
	15,
	-41,
	28,
	-48,
	44,
	-68,
	58,
	-77,
	79,
	-81,
	141,
	-80,
	154,
	-75,
	174,
	-57,
	211,
	-55,
	233,
	-47,
	243,
	-33,
	251,
	-18,
	247,
	-12,
	206,
	-12,
	30,
	-8
]
# The base of the car stays horizontal when a tyre deflates. Paint the
# light on the ground in that frame so it can't tip up with the bonnet.
# One small, car-local mesh replaces a separate pass over the street.
const WET := """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 lenses;
uniform float tick;
uniform float fall;
varying vec2 xy;
void vertex() { xy=VERTEX; }

float soften(float x, float radius) {
	float t=x/radius;
	float a=max(0.,1.-t*t);
	return a*a;
}

float random(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float broken(vec2 p) {
	vec2 cell=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(random(cell),random(cell+vec2(1.,0.)),f.x),
		mix(random(cell+vec2(0.,1.)),random(cell+vec2(1.)),f.x),f.y);
}

void fragment() {
	float x=xy.x, y=xy.y;
	float w=min(abs(x-47.),abs(x-184.));
	// The far tyres meet the road behind the near ones. A tight shadow
	// under rubber and a longer, softer one along the running board.
	float far_tyre=min(abs(x-80.),abs(x-217.));
	float chassis=soften(max(0.,abs(x-124.)-96.),57.)*soften(y+2.,13.);
	float feet=soften(y-.4,3.6)*soften(w,28.)+soften(y+3.,5.)*soften(far_tyre,24.);
	float shadow=min(.94,.84*chassis+.74*feet);
	float dist=max(0.,y);
	float rip=broken(vec2(x*.067,y*.62+.16*sin(tick*1.3+x*.015)));
	float pool_pattern=broken(vec2(x*.028+1.7,y*.20));
	float ink=smoothstep(.31,.81,rip*.64+pool_pattern*.36);
	float j=x+(.84+dist*.22)*(rip+pool_pattern-1.);
	float envelope=smoothstep(1.,11.,y)*(1.-smoothstep(22.,66.,y));
	float body=soften(max(0.,abs(j-113.)-82.),26.)*envelope;
	float doors=soften(max(0.,abs(j-110.)-23.),23.)*smoothstep(8.,26.,y);
	float side=1.-smoothstep(37.,53.,y);
	float chrome=soften(y-12.-rip*3.,2.2)*soften(j-110.,66.);
	vec3 tint=vec3(.033,.033,.106)*body;
	tint+=mix(vec3(.09,.14,.32),vec3(.69,.30,.096),doors)*side*ink*body;
	tint+=vec3(.25,.30,.46)*chrome;
	float tyre=soften(w,25.)*smoothstep(2.,13.,y)*(1.-smoothstep(16.,36.,y));
	float mask=body*(.34+.23*ink)+tyre*.23;
	// A reflected light runs down the road under each working lens.
	// Headlight beams graze the asphalt further ahead in separate pools.
	float b1=soften(j-211.-dist*.15,10.+dist*.16)*lenses.x;
	float b2=soften(j-236.-dist*.09,8.+dist*.14)*lenses.y;
	float gleam=(b1+b2)*smoothstep(-2.,13.,y)*soften(y-24.,57.)*(.24+1.16*ink*ink);
	float tail=soften(j-3.,13.)*soften(y-28.,27.)*ink;
	float f=x-245.;
	float a=soften(f-105.+fall*14.,141.)*soften(y-14.-f*.065-fall*2.,12.+max(f,0.)*.068);
	float b=soften(f-82.+fall*14.,115.)*soften(y-3.-f*.038-fall*2.,9.+max(f,0.)*.032);
	float pool=dot(vec2(a,b),lenses)*(.28+.56*ink+.21*pool_pattern);
	float bright=min(1.,pool*.64+gleam*.74);
	float alpha=clamp(mask+shadow+bright+tail*.52,0.,1.);
	vec3 rgb=vec3(.021,.023,.066)*shadow+tint*mask*(1.-shadow);
	rgb+=vec3(.65,.045,.02)*tail*.59;
	rgb+=vec3(.92,.36,.064)*bright+vec3(.15,.38,.16)*bright*bright;
	COLOR=vec4(rgb/max(alpha,.001),alpha);
}
"""

var lamp := true
var topper := true
var _dark := 0
var _wheel := -1
var _struck := 0.
var _holes: Array[Vector2] = []
var _glint := Node2D.new()
var _mirror := Polygon2D.new()
var _pool := ShaderMaterial.new()
var _compression := 0.
var _emitter := Node2D.new()
var _clock := 0.


func _ready() -> void:
	_glint.draw.connect(_paint_glint)
	add_child(_glint)
	var wet := Shader.new()
	wet.code = WET
	_pool.shader = wet
	_mirror.polygon = pts([-40, -20, 510, -20, 510, 90, -40, 90])
	_mirror.material = _pool
	_update_lenses()
	_mirror.show_behind_parent = true
	add_child(_mirror)
	_emitter.draw.connect(_exhaust)
	add_child(_emitter)


func reset() -> void:
	_dark = 0
	lamp = true
	topper = true
	_wheel = -1
	_compression = 0.
	_holes.clear()
	_struck = -1.
	queue_redraw()
	_update_lenses()


func tick(t: float, drift: Vector2, light: float) -> void:
	_clock = t
	var puncture := smoothstep(.035, .64, t - _struck) if _wheel >= 0 else 0.
	# A puncture compresses the tyre at pavement height while the body
	# pivots around the other wheel. Rebuild only during the short sag.
	if not is_equal_approx(_compression, puncture):
		_compression = puncture
		queue_redraw()
	_pool.set_shader_parameter("tick", t)
	_pool.set_shader_parameter("fall", puncture if _wheel == 1 else 0.)
	var sag := (DROP / (WHEELS[1] - WHEELS[0])) * puncture * (1. if _wheel == 1 else -1.)
	var axis: float = WHEELS[1 - _wheel] if _wheel >= 0 else 0.
	var base := V(173 + drift.x * 1.2, 813 + drift.y * .55)
	rotation = sag
	position = base + V(axis, .0) - V(axis, .0).rotated(sag)
	_mirror.transform = transform.affine_inverse() * Transform2D(0., base)
	_glint.modulate.a = .32 + .52 * light + .13 * sin(t * 1.1)
	_emitter.queue_redraw()


func strike(at: Vector2, t: float) -> String:
	var q := transform.affine_inverse() * at
	for i in WHEELS.size():
		if i == _wheel and q.y > .5 - DROP * _compression:
			continue
		if q.distance_to(V(WHEELS[i], -20)) < 20.8:
			if _wheel < 0:
				_wheel = i
				_struck = t
				queue_redraw()
			return "wheel"
	if topper and PLATE.has_point(q):
		topper = false
		queue_redraw()
		return "glass"
	for i in LENSES.size():
		if q.distance_to(LENSES[i]) < 9.:
			if _dark & (1 << i):
				return "metal"
			_dark |= (1 << i)
			lamp = _dark < 3
			queue_redraw()
			_update_lenses()
			return "headlight"
	if Geometry2D.is_point_in_polygon(q, pts(SHELL)):
		_holes.append(q)
		queue_redraw()
		return "glass" if q.y < -57. else "metal"
	return ""


# Quadratic segments in outline order give the long bonnet and pressed
# fenders an uninterrupted, smoothly swept line at full magnification.
func _curve(a: Array) -> PackedVector2Array:
	var line := PackedVector2Array([V(a[0], a[1])])
	for j in range(2, a.size(), 4):
		var o := line[-1]
		var c := V(a[j], a[j + 1])
		var e := V(a[j + 2], a[j + 3])
		for n in range(1, 11):
			var t := n * .1
			line.append((1. - t) * (1. - t) * o + 2. * t * (1. - t) * c + t * t * e)
	return line


func _press(top: String, low: String, shape: Array) -> void:
	var values := PackedColorArray()
	var line := _curve(shape)
	var sky := 0.
	var pavement := -200.
	for v in line:
		sky = minf(sky, v.y)
		pavement = maxf(pavement, v.y)
	for v in line:
		values.append(Color(top).lerp(Color(low), inverse_lerp(sky, pavement, v.y)))
	shade_shape(line, values)


func _edge(c: String, a: Array, weight := 1.) -> void:
	stroke(_curve(a), Color(c), weight)


func _oval(col: String, x: float, y: float, a: float, b: float) -> void:
	var path := PackedVector2Array()
	for i in 42:
		path.append(Vector2.from_angle(i * TAU / 42.) * V(a, b) + V(x, y))
	fill_shape(path, Color(col))


func _paint_plane() -> void:
	# Underbody and far wheels tuck behind the front-quarter view.
	for x in [80., 217.]:
		var y: float = -21. - (x - WHEELS[1 - _wheel]) * rotation if _wheel >= 0 else -21.
		_oval("0a0a19", x, y, 18, 18)
		_oval("392337", x + 1., y - 1., 12., 11.)
		_oval("0b0b20", x + 1., y - 1., 10., 10.)
	p("0d0c1c", [18, -26, 215, -31, 244, -16, 222, -10, 29, -8])
	_body()
	_windows()
	_hood()
	_fenders()
	for i in 2:
		_wheel_art(i)
	_bumpers()
	_lights()
	_damage()


func _body() -> void:
	_press(
		"dd9f2b",
		"863226",
		[
			6,
			-15,
			1,
			-37,
			30,
			-49,
			44,
			-65,
			55,
			-74,
			65,
			-83,
			101,
			-82,
			133,
			-82,
			146,
			-79,
			155,
			-77,
			173,
			-58,
			223,
			-58,
			233,
			-47,
			241,
			-37,
			240,
			-20,
			175,
			-12,
			132,
			-11,
			73,
			-9,
			6,
			-15
		]
	)
	# Cold shoulder over hot paint. The receding belt converges on the hood.
	_press(
		"e6b852",
		"c77924",
		[
			28,
			-47,
			50,
			-52,
			86,
			-51,
			149,
			-53,
			188,
			-52,
			168,
			-32,
			156,
			-25,
			123,
			-13,
			68,
			-17,
			57,
			-39,
			28,
			-47
		]
	)
	_press(
		"da9324",
		"a1461c",
		[50, -44, 142, -38, 155, -44, 147, -34, 144, -18, 107, -13, 79, -15, 74, -32, 50, -44]
	)
	p("bc5424", [68, -34, 80, -30, 141, -31, 144, -25, 76, -23])
	g("9443284d", "b7612488", [75, -42, 102, -44, 96, -18, 78, -18])
	g("f7c35e40", "ecd35537", [125, -43, 146, -43, 138, -21, 111, -20])
	p("f8d05e36", [58, -47, 68, -47, 87, -18, 75, -18])
	_edge("f4b664", [14, -35, 21, -45, 29, -48, 44, -67, 58, -75, 71, -84, 109, -82], 1.7)
	_edge("fff7db", [45, -66, 58, -81, 79, -81], 1.21)
	_edge("eec476", [95, -82, 128, -83, 144, -79, 154, -77, 172, -58], 1.27)
	_edge("7a402d", [16, -42, 30, -53, 91, -52, 130, -53, 181, -54], 2.)
	_edge("fff4ce", [26, -46, 48, -51, 95, -51, 127, -52, 166, -53], 1.1)
	# Narrow enamel checker strip, hand-painted along both passenger doors.
	p("30203b", [51, -49, 157, -52, 156, -45, 54, -43])
	for j in 35:
		var x := 51. + j * 3.
		var y := -48.78 - j * .085 + (j % 2) * 3.09
		p("dfbf8d", [x, y, x + 3., y - .092, x + 3., y + 2.81, x, y + 2.9])
	for x in [73., 110., 151.]:
		var dx := -3. if x > 130 else 3.
		_edge("673334", [x, -43, x + dx, -33, x + dx * .6, -15], .91)
		_edge("d2964d", [x + .78, -42, x + dx + .81, -32, x + dx * .6 + .8, -15], .6)
	for x in [80., 116.]:
		box("7d391e", x, -39, 8.5, 2.2)
		box("fff5ca", x, -39.8, 8., 1.25)
		box("394054", x, -38.6, 4., .68)
	# The lower door curves under the sill before meeting the running board.
	g("76352700", "511c29a1", [74, -26, 149, -27, 145, -16, 77, -15])
	l("ffb36b", [71, -18, 149, -20], .88)
	l("482632", [73, -15, 147, -16], 2.)
	p("211e32", [63, -14, 153, -16, 162, -13, 158, -8, 66, -8])
	p("7a8bad", [65, -14, 154, -15, 162, -13, 67, -11])
	l("c3bdcd", [71, -13, 126, -14], .84)
	l("574b67", [74, -9, 154, -10], .96)


func _windows() -> void:
	# A sliver of the rear pane and four different angles of reflected sky.
	_press("2c3c77", "14122c", [37, -53, 48, -73, 64, -76, 58, -65, 56, -54])
	_press("2a4475", "0e1026", [61, -54, 63, -70, 70, -75, 78, -78, 87, -77, 85, -69, 84, -54])
	_press("2a3f71", "0b1023", [88, -55, 89, -72, 92, -77, 99, -78, 108, -77, 108, -69, 108, -55])
	_press(
		"3a4a80", "0b0f26", [113, -55, 112, -73, 113, -77, 121, -78, 132, -76, 140, -71, 145, -56]
	)
	_press("313e71", "161932", [149, -56, 145, -67, 139, -75, 149, -76, 168, -57])
	# Empty passenger seats, rear window reflection, deep glass and rubber.
	p("0b1029", [61, -54, 65, -61, 77, -61, 82, -54])
	p("0c1127", [114, -55, 115, -60, 127, -61, 133, -56])
	p("80acf138", [45, -55, 52, -66, 59, -70, 52, -55])
	p("84a7e440", [68, -55, 78, -76, 83, -76, 72, -55])
	p("a3b3f93b", [91, -56, 101, -77, 106, -77, 94, -56])
	p("839ff545", [116, -57, 126, -76, 131, -75, 120, -57])
	p("e4b6795d", [151, -60, 144, -74, 149, -73, 158, -60])
	_edge("f9d893", [59, -54, 62, -74, 71, -76, 81, -78, 86, -78], .95)
	_edge("51262d", [59, -54, 61, -72, 70, -75, 79, -77, 85, -77], 1.14)
	l("733022", [109, -78, 110, -53], 1.14)
	l("fff6c6", [111, -78, 112, -53], .86)
	_edge("db9853", [135, -77, 144, -69, 147, -56], 2.4)
	_edge("dea052", [147, -80, 156, -78, 174, -58], .96)
	l("211837", [150, -58, 165, -62], .83)
	_edge("dba857", [104, -82, 137, -82, 146, -79], 1.25)
	if topper:
		p("422939", [98, -81, 101, -93, 123, -94, 131, -90, 134, -82])
		p("e7bb6b", [100, -82, 102, -92, 122, -92, 126, -82])
		p("f79427", [124, -92, 130, -89, 132, -82, 127, -82])
		glow(V(114, -87), 31., "ffae435f", .44)
		place(V(113, -83), 0., V(.21, .21))
		draw_string(TEXT, V(-62, 0), "TAXI", HORIZONTAL_ALIGNMENT_CENTER, 124, 37, Color("0d0b19"))
		place(Vector2.ZERO)
	else:
		p("432633", [98, -81, 101, -85, 108, -84, 116, -82, 126, -86, 132, -80])
		l("ffc572", [116, -82, 126, -86], .8)


func _hood() -> void:
	_press(
		"eabb5c", "ce9132", [148, -53, 153, -59, 187, -58, 219, -58, 229, -51, 189, -51, 148, -53]
	)
	_press(
		"da9b46",
		"782534",
		[153, -52, 194, -54, 215, -51, 225, -51, 227, -42, 218, -27, 190, -25, 162, -27, 153, -52]
	)
	_edge("ffdc8e", [156, -53, 194, -54, 210, -52, 219, -51, 221, -49], 1.73)
	_edge("ffdc8e", [162, -58, 211, -60, 228, -52], 1.12)
	p("743131", [155, -49, 196, -50, 215, -48, 218, -47, 156, -48])
	for i in 9:
		var x := 160. + i * 3.3
		l("973e29", [x, -47, x - 1, -41], 1.35)
		l("ffd589", [x + 1., -47, x + .4, -40], .92)
	# Winged cap and a narrow forward plane of chrome radiator bars.
	p(INK, [221, -49, 229, -51, 238, -35, 240, -19, 218, -20])
	for j in 5:
		var x := 222. + j * 2.5
		l("a69eb6", [x, -46 + j * 2, x + 2.2, -22], 1.34)
		l(PEARL, [x, -46 + j * 2, x + 1.3, -37], .83)
	_edge("d79556", [218, -48, 223, -53, 229, -48, 237, -41, 239, -25], 1.42)
	p("eee5bf", [211, -60, 218, -58, 225, -61, 220, -55, 218, -55])
	_oval("ede2ad", 219, -60, 1.08, 1.25)
	l("ba7844", [147, -52, 152, -61], 1.48)
	_oval(INK, 153, -62, 4.3, 2.5)
	_oval("a7b6da", 153, -62.8, 3.8, 1.6)


func _fenders() -> void:
	_press(
		"26356d",
		"0b0e25",
		[
			4,
			-15,
			1,
			-39,
			31,
			-44,
			56,
			-51,
			72,
			-26,
			79,
			-19,
			87,
			-13,
			64,
			-10,
			47,
			-12,
			35,
			-16,
			4,
			-15
		]
	)
	_press(
		"243069",
		"0b0c27",
		[
			136,
			-13,
			146,
			-19,
			155,
			-35,
			164,
			-49,
			187,
			-47,
			211,
			-48,
			218,
			-29,
			220,
			-22,
			224,
			-18,
			205,
			-12,
			176,
			-11,
			155,
			-9,
			136,
			-13
		]
	)
	_edge("556fa8", [3, -26, 9, -43, 31, -44, 54, -49, 69, -30, 77, -20, 84, -15], 3.2)
	_edge("ffcc84", [6, -31, 17, -43, 32, -44, 60, -49, 74, -23], 1.17)
	_edge("faf1da", [8, -32, 15, -41, 31, -43], 1.)
	_edge("5066a7", [140, -14, 151, -20, 158, -35, 163, -47, 185, -46, 215, -46, 218, -24], 3.9)
	_edge("ffdc86", [142, -15, 151, -23, 156, -34, 163, -47, 188, -47, 211, -48, 217, -31], 1.16)
	_edge("f8ead7", [169, -44, 176, -48, 192, -47], 1.52)
	_edge("5263a0", [143, -12, 156, -19, 162, -31, 170, -42, 182, -42], .95)
	_press("5f79bc", "192049", [5, -27, 16, -39, 33, -40, 20, -36, 17, -25])
	_press("526fb1", "262959", [187, -45, 208, -46, 215, -28, 205, -43, 187, -45])
	_edge("ffce91", [147, -14, 160, -24, 163, -31], .99)
	_edge("413b60", [8, -17, 13, -29, 24, -30], 2.)
	for x in WHEELS:
		_oval("080917", x, -21.4, 22., 16.9)


func _wheel_art(i: int) -> void:
	var x: float = WHEELS[i]
	var flat := i == _wheel
	var y := -20.37
	var squeeze := 1. - (DROP / 20.37) * _compression if flat else 1.
	place(V(x, y), 0., V(.924, squeeze))
	_oval("06091a", 2, 0, 23., 20.7)
	_oval("222f54", 0, 0, 20.4, 20.3)
	_oval("0e0e25", 0, 1., 19.2, 19.)
	if flat:
		# Rubber spreads across the road while the steel hub retains its shape.
		place(V(x, y), 0., V(.924, 1.))
		var base := 20.37 - DROP * _compression
		var w := 4. + 11. * _compression
		p("070916", [-w, base, -w - 1, base - 4., w + 1, base - 4., w, base])
		l("3c3150", [-w, base - 1., -w + 2., base - 3.], .66)
	_oval("cd9064", 0, 0, 15.4, 15.6)
	_oval("686f92", 0., -.6, 15.1, 15.1)
	_oval("0a0e24", 0., 0, 13.2, 13.4)
	_oval("372f51", 0., 0., 10.88, 10.9)
	for j in 10:
		var vent := Vector2.from_angle(j * TAU / 10.) * 10.67
		_oval("070c22", vent.x, vent.y, 1.54, 1.34)
		_oval("795d65", vent.x - .28, vent.y - .77, 1.24, .32)
	_oval("9f8792", 0., 0., 7.94, 7.97)
	_oval("4e4861", 0., .61, 7.6, 6.93)
	_oval("1c1c3d", 0., -.95, 7., 4.2)
	_edge("edb567", [-6.5, -3., .0, -9., 6., -3.4], 1.62)
	_edge("d7b194", [-13., 6., -.0, 22., 13., 5.], 1.28)
	_edge("ffdaa2", [-11., -13., -1., -21., 10., -13.], .68)
	_edge("a8b8dc", [-15., -12., -3., -22., 11., -15.], .42)
	_edge("e8a960", [-6.3, 3., -.5, 6.8, 6., 2.7], .85)
	l("d3def4", [-4., -1., 1., -2.], .57)
	_edge("393654", [-14., 12., -3., 22., 16., 11.], .53)
	_oval("ded4c8", 2., -4., 1.42, .79)
	place(Vector2.ZERO)


func _bumpers() -> void:
	p("838cb6", [-4, -21, 12, -20, 27, -17, 27, -12, -4, -16])
	l("fcdb92", [-3, -20, 23, -17], 1.41)
	p("1e233f", [-3, -16, 24, -13, 23, -11, -2, -13])
	p("222144", [204, -21, 225, -21, 249, -25, 252, -19, 230, -12, 204, -15])
	p("9a93b1", [205, -20, 226, -19, 248, -24, 249, -20, 228, -15, 204, -17])
	p("423447", [229, -18, 248, -23, 245, -18, 229, -16])
	l("ffde9f", [206, -20, 226, -19, 248, -24], 1.15)
	l("ded3ce", [206, -16, 226, -14, 248, -19], 1.)
	for x in [210., 242.]:
		p("15132a", [x - 3, -26, x + 3, -27, x + 5, -12, x - 2, -12])
		l("dccac0", [x, -26, x + 1, -13], 1.72)
	p("122240", [222, -24, 237, -26, 237, -18, 222, -16])
	for i in 5:
		l("ffde8c", [224 + i * 2.5, -22, 224 + i * 2.5, -19], .68)


func _lights() -> void:
	_oval("c9231e", 5, -30, 4.8, 3.4)
	_oval("ffc68e", 4, -31, 2.84, 1.21)
	glow(V(1, -30), 27., "ff433b95")
	for i in LENSES.size():
		var h: Vector2 = LENSES[i]
		_oval("262841", h.x - .9, h.y, 9.54, 8.69)
		_oval("f2bb80", h.x + .7, h.y - .5, 7.48, 8.21)
		_oval("20172e", h.x + 1., h.y, 6.34, 7.33)
		if _dark & (1 << i):
			_oval("3b3141", h.x + 1., h.y, 5.54, 6.71)
			_oval("0a0b21", h.x + 1., h.y, 3.6, 4.15)
			for j in 5:
				var axis := Vector2.from_angle(j * 1.2566 + i * 2.)
				var p1 := h + V(1., 0.) + V(2.8, 3.) * axis
				var p2 := h + V(1., 0.) + V(5.8, 6.7) * axis.rotated(.24)
				l("957779", [p1.x, p1.y, p2.x, p2.y], .54)
			continue
		_oval("fff0a3", h.x + 1., h.y, 5.54, 6.71)
		glow(h, 42., "ff711fc8")
		glow(h, 16., "ffd04fcd")
		glass_glint(h, 56., "ffd37991")
		_oval("fffee4", h.x + 1.2, h.y, 4.4, 5.42)
		g(
			"ffce7925",
			"ffe8af00",
			[h.x, h.y - 3, h.x + 188, h.y + 2, h.x + 154, 16, h.x, h.y + 5],
			0
		)
		glow(h + V(33., 12.), 62., "ff8b2132", .38)


func _damage() -> void:
	_flush()
	for at in _holes:
		if at.y < -57.:
			for i in 7:
				var dir := Vector2.from_angle(i * .9)
				draw_line(at, at + dir * (3. + sin(i * 4.)), Color("c6d6ff"), .52, true)
		_oval("e1aa77", at.x, at.y + .51, 2.25, 2.23)
		_oval("100e21", at.x, at.y, 2.03, 1.97)
		_flush()


func _paint_glint() -> void:
	_glint.draw_colored_polygon(pts([69, -54, 79, -76, 83, -76, 74, -54]), Color("acd6ffa1"))
	_glint.draw_colored_polygon(pts([116, -57, 124, -76, 129, -76, 122, -57]), Color("ecd1a79a"))
	_glint.draw_line(V(36, -49), V(169, -53), Color("f4cf94"), 1.1, true)
	_glint.draw_line(V(76, -82), V(128, -82), Color("f2d490"), .92, true)


func _update_lenses() -> void:
	_pool.set_shader_parameter("lenses", V(float((_dark & 1) == 0), float((_dark & 2) == 0)))


func _exhaust() -> void:
	for i in 4:
		var t := fposmod(_clock * .8 + i * .25, 1.)
		var x := -10. - t * 66.
		var y := -8. - 13. * t * t + sin(_clock * 3. - t * 4.) * 4.
		var w := 13. + 43. * t
		_emitter.draw_texture_rect(
			AURA,
			Rect2(x - w, y - .47 * w, 2. * w, w * .95),
			false,
			Color(.49, .57, .77, .17 * (1. - t))
		)
