extends RefCounted
## Vector cels, in the coordinates of their joints. A cel is triangulated once.
## Wet echoes and bullet picking both use the final posed triangles.
enum { COURIER, BUYER, HOSTESS, SINGER, TRADER, WORKER, FAN, GUEST, CLERK, PILOT, CHEF,
	LADY, STUDENT, COMMUTER, WALKER }
enum { BACK_LEG, BACK_CALF, BACK_BOOT, LEG, CALF, BOOT, BACK_ARM, BACK_SLEEVE,
	TAILS, SILK, COAT, PROFILE, ARM, SLEEVE, PROP, GLOVE, FINGERS, UTENSIL, SHIELD, COUNT }
const BLACK := "06091d"
const INK := "110e26"
const IVORY := "fff1c4"
const GOLD := "ffd078"
const ROSE := "ff5995"
const BLUE := "63d5ff"
# Leave space before the next integer bone id on mediump hardware.
const PANEL_MASK := .9375
const JACKETS := [
	"166479", "334165", "78406b", "501733", "482542", "1c8079", "42296b",
	"244258", "344065", "c8723a", "ffe9c3", "ffedbe", "782d50", "206c82", "6d5c72"
]
const SHADES := [
	"081430", "06081d", "190c2c", "2a0921", "130f28", "111a33", "170c37",
	"0e1531", "070e21", "502230", "a74735", "b16973", "230f2e", "0a1634", "271a33"
]

var source: Array[PackedVector2Array] = []
var indices := PackedInt32Array()
var paint := PackedColorArray()
var finish := PackedVector2Array()
var table_vertex := 0
var table_end := 0
var first_prop := 0
var last_prop := 0
var id: int
var _slot: int
var _coat: String
var _dark: String


func _init(who: int) -> void:
	id = who
	source.resize(COUNT)
	for n in COUNT:
		source[n] = PackedVector2Array()
	_coat = JACKETS[id]
	_dark = SHADES[id]
	var utensil_start := 0
	var shield_start := 0
	var glove_start := 0
	var far_start := 0
	var coat_start := 0
	var hat_start := 0
	var head_start := 0
	var arm_start := 0
	for i in COUNT:
		if i == BACK_ARM: far_start = indices.size()
		if i == COAT: coat_start = indices.size()
		if i == PROFILE: head_start = indices.size()
		if i == ARM: arm_start = indices.size()
		_slot = i
		match i:
			BACK_LEG, LEG: _thigh(i == LEG)
			BACK_CALF, CALF: _shin(i == CALF)
			BACK_BOOT, BOOT: _shoe(i == BOOT)
			BACK_ARM, ARM: _arm(i == ARM)
			BACK_SLEEVE, SLEEVE: _sleeve(i == SLEEVE)
			TAILS: _tails()
			SILK:
				if id == COURIER: _ribbon()
				elif id == PILOT:
					hat_start = indices.size()
					_work_cap()
				elif id == GUEST:
					# A short hanging end and a longer loose end. Keep the
					# folded hem readable beyond the elbow when she braces.
					_p("c72b35", [-11,-29, -20,-17, -24,-2, -33,7, -31,-10,
						-25,-22, -18,-31], "661030")
					_p("f53e32", [-29,-13, -26,-21, -17,-31, -22,-19, -30,2])
					_p("a80c2b", [-11,-31, -17,-23, -33,-12, -46,-14, -55,-20,
						-37,-20, -26,-26, -20,-31], "731129")
					_p("fa362e", [-14,-31, -26,-20, -39,-16, -51,-17, -60,-24,
						-44,-22, -34,-24, -22,-31], "b71829")
					_p("ff8357", [-59,-24, -43,-22, -34,-24, -44,-20, -51,-21])
					_p("ffb556", [-17,-32, -22,-29, -39,-21, -32,-26, -24,-31])
					# Two bars of woven gold on the flying end.
					_p("eab253", [-49,-17, -45,-22, -43,-22, -47,-17])
					_p("ffe184", [-44,-16, -40,-23, -39,-23, -42,-16])
				elif id == STUDENT:
					_p(BLACK, [2,-1, -8,-2, -12,7, -11,21, -14,27, -6,20, -4,5, 2,4])
					_p("764572", [-8,-2, -4,3, -11,19, -9,5])
					_p(ROSE, [-5,-2, -2,-3, -1,5, -4,5])
			COAT: _jacket()
			PROFILE: _head()
			PROP:
				first_prop = indices.size()
				if id == COURIER: _case()
				elif id >= LADY: _vinyl()
				last_prop = indices.size()
			GLOVE:
				glove_start = indices.size()
				_hand()
			FINGERS:
				if id in [GUEST, CLERK, PILOT]:
					# The free hand unfurls on the way up, silhouetted
					# against the scarf, hair or work cap. Fold it into
					# its own palm during service.
					var suede := id == PILOT
					_cut("ffe7ac" if suede else "49233a", [-3.8,0, -4,-6, -3,-6.6,
						-2.3,-4.2, -2.4,-8.4, -1.3,-9.1, -.7,-5, -.5,-9.9,
						.9,-10.2, 1.5,-5., 2.2,-8.2, 3.5,-7.9, 3.5,-3.,
						2,.7], .42, "50223a" if suede else BLACK)
					_p("ffdc8c" if suede else "e39263", [-3.7,0, -4,-6, -3,-6.6, -2.8,-3])
					_p("ffcca1", [-.5,-9.9, .9,-10.2, .2,-7])
					_p("ffb768" if suede else "9c554d", [-2.4,-8.4, -1.3,-9.1, -1.8,-6.])
				elif id == COURIER or id >= LADY:
					# Four tapered fingers and a short outside thumb.
					# Fold into the grip until the handle leaves the hand.
					_cut("2e1731", [-3,0, -4,-4, -4.6,-9, -3.4,-9.3, -2,-6, -2.4,-11,
						-1,-11.5, -.3,-6, .3,-12, 1.6,-11.8, 1.5,-6.4, 3,-10, 4,-9.6,
						3,-4, 5,-6, 6,-5, 4,-1, 2,0], .42, BLACK)
					_p("d7816c", [-4.6,-9, -3.4,-9.3, -3.6,-7, -3,-4])
					_p("f0a974", [.3,-12, 1.6,-11.8, .6,-9])
				elif id >= BUYER and id <= FAN:
					# Brass and lacquer, cut to echo the red case's clasp.
					_p(BLACK, [0,-5.6, 5.1,0, 0,5.6, -5.1,0])
					_p("ffefaa", [0,-4.4, 4.2,0, 0,4.4, -4.2,0], "db6a26")
					_p("fff9c3", [-4.2,0, 0,-4.4, 1,-3.3, -3,1.2])
					_p("9e1b28", [0,-2.2, 2.,0, 0,2.2, -2.,0])
					_p("ffc577", [-1.1,.6, 0,-1.2, 1,.6])
			UTENSIL:
				table_vertex = paint.size()
				utensil_start = indices.size()
				if id == SINGER:
					_microphone()
				else:
					_tableware()
			SHIELD:
				shield_start = indices.size()
				table_end = paint.size()
				if id == GUEST:
					_shield()
	var utensil := indices.slice(utensil_start, shield_start)
	if id == SINGER:
		# The hand covers the handle. A visible knuckle still counts as a person.
		indices = indices.slice(0, far_start) + utensil + indices.slice(far_start, utensil_start)
	if id == CHEF:
		indices = indices.slice(0, glove_start) + utensil + indices.slice(glove_start, utensil_start)
	if id in [GUEST, CLERK, PILOT]:
		# Never swap whole arms across the head mid-gesture. The far
		# hand wraps the utensil and the near sleeve crosses the chest.
		var legs := indices.slice(0, far_start)
		var far := indices.slice(far_start, coat_start)
		if id == GUEST:
			far.append_array(indices.slice(shield_start))
		var back := indices.slice(coat_start, head_start)
		var head := indices.slice(head_start, arm_start)
		var near := indices.slice(arm_start, utensil_start)
		if id == PILOT:
			far = indices.slice(far_start, hat_start)
			head.append_array(indices.slice(hat_start, coat_start))
		if id == CLERK:
			indices = legs + head + back + utensil + far + near
		else:
			indices = legs + utensil + far + head + back + near


func _p(hue: String, points: Array, shade: String = "") -> void:
	var polygon := PackedVector2Array()
	var lo := Vector2(INF, INF)
	var hi := -lo
	for i in range(0, points.size(), 2):
		var a := Vector2(points[i], points[i + 1])
		polygon.append(a)
		lo = lo.min(a)
		hi = hi.max(a)
	var tris := Geometry2D.triangulate_polygon(polygon)
	assert(not tris.is_empty(), "Bad cel " + str(points))
	for j in tris:
		indices.append(paint.size() + j)
	var top := Color(hue)
	var bottom := top if shade.is_empty() else Color(shade)
	# Use the fraction of the bone index for a constant rim-light mask.
	# Suppress fake bevels on the small facets of a larger surface.
	var panel := PANEL_MASK * smoothstep(5., 11., hi.x - lo.x) * smoothstep(4., 14., hi.y - lo.y)
	for point in polygon:
		var uv := (point - lo) / (hi - lo).max(Vector2(.01, .01))
		paint.append(top.lerp(bottom, uv.y))
		if _slot == PROP:
			finish.append(Vector2(point.x, PROP + (point.y + 100.) / 256.))
		else:
			finish.append(Vector2(uv.x * 2. - 1., float(_slot) + panel))
	source[_slot].append_array(polygon)


func _line(hue: String, a: Vector2, b: Vector2, w: float) -> void:
	var e := (b - a).orthogonal().normalized() * (.5 * w)
	_p(hue, [a.x-e.x, a.y-e.y, b.x-e.x, b.y-e.y, b.x+e.x, b.y+e.y, a.x+e.x, a.y+e.y])


# Quadratic segments are sampled once during construction. A short radius
# keeps the tips of a collar and the heel of a shoe sharp.
func _cut(hue: String, vertices: Array, radius: float, shade: String = "") -> void:
	var points: Array = []
	for i in range(0, vertices.size(), 2):
		var a := Vector2(vertices[i-2], vertices[i-1])
		var b := Vector2(vertices[i], vertices[i+1])
		var c := Vector2(vertices[(i+2)%vertices.size()], vertices[(i+3)%vertices.size()])
		var start := b.move_toward(a, minf(radius, .43 * b.distance_to(a)))
		var end := b.move_toward(c, minf(radius, .43 * b.distance_to(c)))
		points.append_array([start.x,start.y])
		if radius > 1.5:
			var p := (start + 2.*b + end) * .25
			points.append_array([p.x,p.y])
		points.append_array([end.x,end.y])
	_p(hue, points, shade)


func _thigh(front: bool) -> void:
	if id in [GUEST, CLERK, PILOT]:
		# The two knees overlap in projection. Darken the leg beneath
		# the bar, and keep a single uninterrupted fold over the near knee.
		var wool := "393657" if front else "211f3b"
		_cut(wool, [-10,-4, 8,-6, 9,14, 8,33, 5,41, -4,42, -8,33, -10,10], 5., BLACK)
		_p("12132d", [7,2, 8,18, 0,34, 2,22])
		if front:
			_p("885965", [-9,5, -7,15, -7,31, -3,40, -8,35])
			_p("26233e", [-9,6, 0,15, 4,27, -6,18])
		else:
			_p("ab6356", [-8,26, -7,34, -4,39, -8,36])
		return
	var elegant := id in [LADY, STUDENT, HOSTESS, SINGER]
	var w := 4.4 if elegant else 5.5
	_cut("272948" if front else INK, [-7,-2, 7,-3, 6,14, w,30, w+.5,35,
		1,39, -w,38, -w-.6,20], 1.4, BLACK)
	if front and not elegant:
		_p("183550", [-5,1, 4,4, 4,21, 1,35, -4,30], "11152c")
		_p("444c71", [-6,7, -4,15, -5,28, -6,18])
		_p("151332", [-5,26, 3,32, -4,30])
	_p("714158" if front else "364574", [w,27, w+.5,35, w-2,32])


func _shin(front: bool) -> void:
	if id in [GUEST, CLERK, PILOT]:
		var wool := "343050" if front else "201d36"
		_cut(wool, [-7,-2, -2,-5, 5,-4, 7,3, 5,16, 5.5,24, 4.5,29,
			-5,30, -6,27, -5,19], 3., "0e1126")
		_p("161329", [3,3, 6,2, 5,16, 0,24, -1,15])
		_p("584766", [-6,1, -3,4, -4,17, -6,23])
		_p("754959", [5,20, 5,22, -4,26])
		_p("be7055", [-7,0, -3,-5, 3,-4, -2,-3])
		_p("0c1127", [-4,4, 2,4, 6,2, 1,7])
		_p("493251", [-5,19, 3,22, -5,21])
		_p("423151", [-5,24, -3,26, 5,27, 5,29, -5,29])
		_p("161029", [-5,28, 5,28, 4,32, -4,32])
		return
	if id in [LADY, STUDENT, HOSTESS, SINGER]:
		_cut("281631" if front else INK, [-4,-2, 4,-2, 4.2,4, 2,27, 2.3,33, -2.8,34,
			-3,28, -5.4,12], 2.5, BLACK)
		_p("432745", [-5,8, -3,14, -3,27, -5,16])
		_p("be5b69", [4,5, 3.4,16, 3.1,12])
	else:
		_cut("20253f" if front else "13132f", [-5,-2, 1,0, 5,-3, 6,1, 4,14, 5,27,
			4,29, 5,32, -6,33, -6,30, -5,27, -6,11], .8, BLACK)
		if front:
			_p("34486b", [-5,2, -2,6, -4,23, -5,30, -6,14], "171736")
			_p("352b48", [4,9, 5,28, 3,26])
			_p("514064", [-5,28, 1,30, -5,30])
	_p("454064", [-4,1, 1,-1, -1,1])


func _shoe(front: bool) -> void:
	if id in [GUEST, CLERK, PILOT]:
		# Heel block, welt and the warm streak reflected by a wet toe.
		_cut("272039", [-5,-6, 4,-6, 7,-2, 15,1, 16,4, -5,4], 1.6, BLACK)
		_p("08091a", [-5,2, 16,2, 16,4, 8,5, 1,4, 0,5, -5,5])
		if id == PILOT:
			_p("633349", [-5,-9, 4,-10, 6,-2, -5,-4])
			_p("e89456", [-5,-9, 4,-10, 5,-8, -5,-8])
			_p("b5754d", [0,-6, 5,-7, 6,-5])
		elif id == CLERK:
			_p("bb7c62", [0,-5, 5,-4, 6,-3, 1,-3])
		_p("584059", [4,-4, 8,-2, 14,0, 6,-1])
		_p("eeb382", [10,-1, 14,0, 16,2, 13,1])
		_p("a75c47" if id == PILOT else "605374", [-5,2, 13,2, 16,3, 9,3])
		return
	if id in [LADY,SINGER,HOSTESS]:
		_cut(BLACK, [-3.6,-5, 2,-4, 3,0, 12,4, 10,5, 6,5, -1,1, -2.5,5, -4,5], .4)
		_p("7b364d", [2,-3, 5,0, 10,3, 4,2])
		_p("ffb69c", [7,2, 10,3, 11,4])
	else:
		_cut(BLACK, [-5,-4, 3,-4, 7,0, 14,2, 15,5, 5,5, 0,4, -1,5, -5,5], .8)
		_p("323961", [4,-2, 13,2, 9,2, 3,1])
		_p("dda073" if front else "613255", [8,0, 13,1.6, 14,2.6, 10,1.8])
		if id in [FAN, STUDENT, WORKER]:
			_p("dab0c5", [-5,3, 14,3, 15,5, -5,5])


func _arm(front: bool) -> void:
	if id == SINGER:
		_cut("4f1533" if front else INK, [-5,-4, 2,-5, 4,-1, 3,18, 4,32, -3,33,
			-5,12], 2., "100c22")
		_p("f88996", [-5,4, -5,-3, 1,-5, -3,-2])
		_p("9c4359", [3,3, 4,20, 2,14])
		return
	if id in [GUEST, CLERK, PILOT]:
		var key := "ffe2ad" if id == CLERK else _coat
		var shadow := "80435a" if id == CLERK else _dark
		_cut(key, [-7,-1, -3,-6, 3,-6, 7,-1, 6,14, 7,20, 5,30, 0,34,
			-6,32, -6,22, -8,18], 4., shadow)
		_p(shadow, [-7,0, 0,9, -1,15, 3,22, -7,18])
		_p("ffe8ae" if id == CLERK else "ed9755", [-7,3, -6,-4, -2,-6, 3,-6, -3,-4])
		_p(key, [-6,20, 4,17, -2,21, -6,22])
		if id == CLERK:
			_p("f6bd8c", [5,6, 6,15, -2,13])
			_p("6b3c51", [-6,18, 6,16, 6,18, -6,21])
			_p("fff2c6", [-6,22, 6,19, 7,24, -7,27])
			_p("ad6054", [-6,8, 4,14, -4,12])
			_p("fff6d2", [2,3, 7,0, 5,14])
			_p("b86d59", [5,13, -1,16, 6,15])
			_p("c0785c", [-7,26, 6,23, 3,26, -5,27])
			_p("9e5052", [-6,29, 5,25, 6,29, -4,31])
			_p("ffeabd", [-6,21, 5,19, -3,22])
		elif id == PILOT:
			_p("6b3032", [-7,8, 7,7, 7,14, -7,15])
			_p("ffc470", [-7,9, 7,8, 7,10, -7,11])
		return
	var key := "faf0c8" if id == LADY else "a6d3df"
	_cut(_coat if front else _dark, [-6,-3, 0,-5, 5,-3, 6,2, 5,25, 6,30, -1,33,
		-5,32, -6,21], 2.4, "d59388" if front and id == LADY else _dark)
	_p(_dark if front else BLACK, [-5,-1, -2,6, 1,26, -4,24, -5,26])
	_p("9c5e76" if id == LADY else "302542", [-5,22, 2,28, -5,26])
	_p(key if front else "65425d", [-4,-3, 0,-5, 5,-3, 6,0, 2,-3])
	_p(key if front else "65425d", [5,-2, 6,2, 5,22, 4,4], _coat)
	if id == LADY and front:
		_p(IVORY, [-6,-3, 0,-5, 5,-3, 6,0, 4,5, -6,2])
		_p("985157", [-6,2, 4,5, -6,4])
	if id == HOSTESS:
		_p("501538", [-5,12, -12,28, 4,33, 4,26])
		_p("ff957c", [-12,28, 4,33, 4,32, -11,27])
		if front:
			# Long folded silk with a vermilion lining and a stitched
			# spray of plum blossoms. Keep the wrist free of the hem.
			_cut("a84366", [-3,-3, -9,5, -11,17, -17,28, -10,32, -3,33,
				0,20, 3,1], 2., "371136")
			_p("ef806b", [-4,-3, 1,-3, -6,7, -11,19, -9,4])
			_p("f5b982", [-16,27, -7,31, -4,31, -4,32, -9,32, -17,29])
			_p("722044", [-5,4, 1,8, -4,27, -7,26])
			_line("bd6b62", Vector2(-14,27), Vector2(-6,11), .65)
			_flower(-10.,21.,3.8)
			_flower(-7.,15.,2.4)
			_p("ffe2a8", [-12,21, -10,19, -9,21, -10,22])
	elif id == COURIER and front:
		# A braided epaulette, with a tiny brass wing at the shoulder.
		_p("114563", [-5,-3, 5,-4, 6,2, -5,4])
		_p("ffe8a2", [-5,-3, 0,-5, 5,-4, 6,-2, -2,-2])
		_p("af8255", [-5,2, 6,0, 5,2, -4,4])
		_p("ffd77d", [-4,7, 0,8, 5,6, 0,11], "d28343")
		_p("11364b", [-3,7, 0,8, 3,7, 0,9])
		_p("59adae", [4,13, 5,10, 4,23, 1,27])
		_p("082039", [-5,17, 3,23, -4,21])


func _sleeve(front: bool) -> void:
	if id in [GUEST, CLERK, PILOT]:
		var linen := id == CLERK
		var key := "78617a" if linen else ("417180" if id == GUEST else "ed9549")
		var cuff := "2c2346" if linen else _dark
		_cut(key if front or linen else _coat, [-6,-1, 2,-5, 7,0, 6,6, 5,14,
			6,17, 4,26, -4,26, -5,21, -6,19], 2.5, cuff)
		_p(cuff, [-6,0, 1,6, -3,14, -2,21, -5,24])
		_p("fcac6b", [6,0, 6,8, 4,4])
		_p(cuff, [-5,16, 3,13, 0,17])
		_p(BLACK, [-3,24, 3,24, 3,31, -3,31])
		_p("2b2036" if linen else _dark, [-5,22, 5,21, 5,26, -5,27])
		if id == PILOT and front:
			# Keep the worker's forearm separate from his yellow coat.
			_p("72303c", [-5,0, -1,6, -1,14, 3,22, -5,23])
			_p("ffcc79", [3,-2, 7,1, 4,19, 3,14])
			_p("161530", [-6,21, 6,19, 5,26, -5,27])
			_p("ffd380", [-5,19, 5,17, 6,19, -5,21])
		if linen:
			_p("ecc399", [-5,0, 5,-2, 6,4, -6,7])
			_p("bc745e", [-6,7, 5,4, -3,9])
			_p("bd7351", [4,15, 5,22, 2,21])
		if not front:
			_cut(BLACK, [-3,28, 2,27, 4,30, 4,35, 1,36, -3,34, -4,31], 1.)
			_p("cc7853", [3,28, 4,30, 4,35, 2,33])
		return
	var singer := id == SINGER
	var w := 3.4 if singer else 5.
	var key := "db9393" if singer else ("a3d9e5" if id == COURIER else "d7b9aa")
	_cut(_coat if front else _dark, [-w,-1, 0,-3, w,-1, w+.4,6, w-1,23, w,27,
		-w,28, -w-.2,17], 1.6, "f3c799" if id == LADY and front else _dark)
	_p(_dark if front else BLACK, [-w,-1, 1,5, -w+3,12, -w,26])
	_p(key if front else "744662", [w,-1, w+.4,6, w-1,20, w-1.2,4])
	if id == LADY:
		_p("572137", [-5,20, 4,19, 5,22, -5,23])
		_p(GOLD, [0,20, 3,19, 3,22, 0,22])
	elif id in [BUYER, TRADER, COURIER]:
		_p("ead5b0" if id != COURIER else "cba972", [-4,27, 4,26, 4,29, -4,30])
		if front:
			_cut("ffc172", [-3,21, -1,21, -1,23, -3,23],.8,"a15738")
		elif id != COURIER:
			_p(GOLD, [-3,23, -1.5,23, -1.5,24.5, -3,24.5])
	elif singer:
		_p("ffc088", [-3,24, 3,23, 3,25, -3,26])
		_p("ffb291", [-3,20, 3,19, 3,20, -3,21])
		_p("fff0c4", [0,19, 2,20, 0,23, -2,21])
	elif id == HOSTESS:
		_p("fff2c5", [-5,24, 5,23, 5,27, -5,28], "c36a59")
		_p("e8574b", [-5,18, 5,19, 5,23, -5,25], "91203f")
		_p("ffcb89", [-5,18, 5,19, 5,20, -5,19])
	elif id in [WORKER, FAN] and front:
		_p("171434", [-5,22, 5,20, 5,25, -5,27])
		_p("f3ac65", [-5,21, 4,19, 5,21, -5,23])
		_p("fff6be", [1,22, 4,21, 4,24, 1,25])
	_p(BLACK, [-2.7,27, 2.7,27, 2.4,31, -2.6,31])
	if front:
		return
	if id == CLERK:
		_cut(BLACK, [-3,29, 3,29, 4,37, 2,41, 1,37, 0,42, -2,41, -4,37], 1.)
		_p("cb7958", [3,29, 4,36, 2,41, 3,36])
		return
	if singer:
		_cut("130c23", [-3,29, 1,28, 4,32, 6,37, 5,38, 3,36, 3,40, -2,41, -4,36], .7)
		_p("fba281", [1,28, 4,32, 6,37, 3,34])
		_p("b7666c", [-2,38, 3,37, 3,38, -2,39])
		_p("784766", [-3,30, -1,34, -2,40, -4,36])
	elif id == COURIER:
		# A palm seen edge-on. Group the two short fingers and leave
		# negative space between the thumb and the extended index.
		_cut(BLACK, [-2.6,29, 2.4,29, 2.8,31, 5.1,35.6, 4.2,36.2,
			2.1,34, 2.3,38, 3.1,41.6, 2.1,42, .7,39, 1.2,41.6, .2,42,
			-1.5,39, -1.3,40.3, -2.2,40.2, -3.7,35.7, -3.4,33], .65)
		_p("8f5665", [-2.6,29, -2.1,30, -3,35, -2.4,39, -3.7,35.7])
		_p("50465c", [1.,31, 2.4,30, 4.9,35.1, 2.1,32.7])
		_p("3a304d", [-2.4,36, .2,34.4, .9,37.4, -.5,36.])
	else:
		_cut(BLACK, [-2.3,29, 2.5,29, 4,33, 4,37, 3,37, 2,34, 2,40,
			.8,41, -2.5,39, -3.2,34], .9)
		_p("6b4455", [2.4,29, 4,33, 4,36, 3,33])


# The dark glove opens edge-on. Separate the tips with negative space
# and keep the thumb distinct even against the illuminated pass.
func _shield() -> void:
	_cut("442039", [-3,1, -4,-4, -4,-11, -3,-11.6, -2.2,-7, -2.4,-14,
		-1,-14.7, -.4,-8, .5,-15.6, 2,-15.5, 1.8,-8, 3.9,-13.6, 5,-13,
		3.4,-5, 6.4,-8.1, 7.2,-7.1, 5.6,-3, 2,1], .5, BLACK)
	_p("a14336", [3,0, 2,-4, 6.3,-8, 7.2,-7.1, 5,-2])
	_p("ffbb6a", [5,-13, 4,-13.5, 3.2,-10.2, 4,-10.4])
	_p("ffe29b", [.5,-15.6, 2,-15.5, 1.9,-11.2, 1.4,-14])
	_p("e07447", [-1,-14.7, -.6,-10, -2.4,-14])
	_p("ffd789", [7.2,-7.1, 6.4,-8.1, 4.6,-6.2, 6,-6.7])


func _hand() -> void:
	if id in [GUEST, CLERK, PILOT]:
		_cut("301b32", [-3,1, -4,-5, -3,-8, 0,-10, 2,-10, 4,-8, 4,-4,
			3,0, 1,1], 1.4, BLACK)
		_p("f8b378", [-4,-4, -4,-7, -1,-10, 2,-10, 0,-9, -3,-6])
		_p("b9644d", [-1,-7, 2,-10, 4,-8, 3,-8, 2,-9])
		_p("6f3c45", [0,-6, 3,-8, 4,-7, 3,-7])
		if id == CLERK:
			_p("ba7340", [-4,-2, 4,-2, 4,.7, -4,.7])
			_p("ffdc8c", [-2,-2, 1,-2, 1,0, -2,0])
		_p("281329", [2,-5, 5,-7, 5,-4, 2,-1])
		if id == GUEST:
			# Ivory cuff and a narrow brass clasp at the edge of the seat.
			_p("ffe3ae", [-4,-3, 4,-4, 4,1, -4,1])
			_p("ad5937", [1,-4, 4,-4, 4,1, 2,1])
			_p("ffcb58", [1,-1, 3,-1, 3,1, 1,1])
		if id == PILOT:
			# Pale suede catches the shop key as it slides onto the dark cap.
			_p("ffd290", [-3,0, -4,-5, -2,-8, 1,-10, 4,-8, 4,-5, 1,-1])
			_p("c87748", [4,-7, 5,-5, 4,-3, 1,-1, 0,-4])
			_p("ffc47a", [-4,-5, -2,-9, 0,-10, 3,-10, 1,-9, -1,-8])
			_p("f6a353", [-3,-1, 2,-2, 3,0, -3,1])
		return
	if id in [BUYER, HOSTESS, SINGER, TRADER, WORKER, FAN]:
		# A two-finger grip. During the greeting the brass seal sits in the gap.
		_cut(BLACK, [-2.6,2, -3.6,-2, -5,-4, -5.2,-7.4, -4,-7.2, -2,-5,
			.4,-7, 1.2,-11.2, 2.6,-11, 2.6,-6, 3.2,-9, 4.6,-8.8, 4.4,-4,
			4.4,-6.7, 5.5,-6.5, 5.6,-3, 2,1], .45)
		_p("c57577", [-5.2,-7.4, -4,-7.2, -2,-5, -4,-5])
		_p("eba67c", [1,-10, 1.2,-11.2, 2.6,-11, 2.4,-10])
		return
	if id == COURIER:
		# Fingers tucked over the brass handle. Preserve the shadow
		# underneath each knuckle when the case swings toward the lens.
		_cut("34203b", [-5.4,-.8, -4.3,-3.6, -1,-4.6, 3.5,-4, 5.1,-2,
			4,1.9, 3.2,2.4, 2.4,2.2, 1.4,3, -.7,2.9, -1.4,2.3, -3,2,
			-3.8,.5, -5.1,.4], .9, BLACK)
		_p("a85657", [-4.3,-3.6, -1,-4.6, 3.5,-4, 4.3,-3, -.7,-3.8])
		_p("603453", [-4.6,-2.2, -1,-2.7, 2.7,-2.1, -.5,-1.8, -3,-.7])
		for i in 3:
			var x := -2.9 + 2.25*i
			var y := -1.2 - .52*absf(i-1.)
			_cut("63415c", [x,y, x+1.4,y-.1, x+1.6,y+1.4,
				x+1.1,y+3.4, x+.48,y+3.4], .54, "1c112a")
		_line("7b4959", Vector2(3.2,-2.2), Vector2(4.6,-1.5), .68)
		return
	_cut("351535", [-4,1.4, -4,-2.5, -1,-3.7, 3,-3.2, 5,-1.5, 3.8,2.6, -.5,3, -3,2], .9, BLACK)
	_p("b36c69", [-4,-2.5, -1,-3.7, 3,-3.2, 3,-2.5, 0,-2.8])
	_p("804663", [2,-.5, 4,-1.3, 3.8,.2, -.1,.9])
	_p("5b3c5f", [3,1.2, 3.8,1.8, .2,2.1, -1.7,1.5])


func _microphone() -> void:
	# A tapered lacquer barrel, gold ferrule and silver wire basket.
	_cut("141124", [-3,-11, 3,-11, 1.8,14, -1.8,14], .72, BLACK)
	_p("97465a", [1,-9, 2.5,-9, 1.2,12, .4,12])
	_p("ffbc7b", [-3,-9, 3,-9, 2.8,-7, -2.8,-7])
	_p("dc6a5b", [-1.7,11, 1.7,11, 1.7,12, -1.7,12])
	_cut("302746", [-5,-16, -2,-19, 2,-19, 5,-16, 5,-13, 2,-10, -2,-10, -5,-13], 2., BLACK)
	_p("ac5d7a", [-4,-16, -1,-18.6, 2,-18.6, 4,-16, 2,-13, 2,-16])
	_p("ffe1ac", [-2.8,-17, -1,-19, 1.7,-19, 2.8,-17.8, 0,-18])
	_p("f28b92", [-5,-15, 5,-15, 4.8,-14, -4.8,-14])


func _tableware() -> void:
	if id in [GUEST, PILOT]:
		# The local origin follows the tips, from broth to mouth.
		for edge in [-1., 1.]:
			var top := Vector2(edge*2.1, -27.)
			var point := Vector2(edge*.54, 0.)
			_line("321324", top, point, 1.72)
			_line("ffdc92", top + Vector2(.25,0), point, .81)
			_line("b42b28", top, top.lerp(point,.2), 1.15)
		return
	if id == CLERK:
		# Deep indigo yunomi. Keep the light rolled lip and unglazed
		# foot separate from the shirt cuff at street scale.
		_cut("090920", [-10,-11, 10,-11, 9,-1, 6,5, -6,5, -9,0], 2.)
		_cut("2a3458", [-9,-9, 9,-9, 8,-1, 5,3, -5,3, -8,0], 1.4, "10102a")
		_p("fff1bb", [-9,-10, 9,-10, 9,-7, -9,-7])
		_p("df8458", [-8,-8, 8,-8, 7,-7, -8,-7])
		_p("7484ac", [-8,-7, -5,-7, -6,-2, -4,1, -7,0])
		_p("fdd092", [-3,-4, 0,-7, 3,-4, 0,-1])
		_p("d58154", [-5,3, 5,3, 4,4, -4,4])
	elif id == CHEF:
		# Steel ladle with a dark wooden grip. Local tip is at (0, 33).
		_cut("2a1129", [-2,-11, 2,-11, 1.4,31, -1.4,31], 1.)
		_p("fff2ad", [-1,-10, 0,-11, 0,30, -1,30])
		_p("ab4630", [-2,-9, 2,-9, 2,7, -2,7])
		_cut("241534", [-10,30, 10,30, 8,35, 3,38, -4,38, -8,35], 2.1)
		_p("a27b8b", [-9,31, 9,31, 7,33, -6,34], "4b365d")
		_p("ef864a", [-8,33, -2,36, 7,34, 1,37, -4,37])
		_line("ffefb4", Vector2(-10,30), Vector2(10,30), 1.5)
		_p("fff5e1", [-7,31, -5,31, -4,35, -6,34])


func _tails() -> void:
	# Origin at belt. The rear panel lags the stride in strong wind.
	if id in [GUEST, CLERK, PILOT]:
		return
	if id == CHEF:
		_p(_dark, [-15,-4, 16,-4, 19,15, -17,15])
	elif id == HOSTESS:
		_cut("793454", [-11,-5, 10,-4, 14,10, 13,34, 17,72, 7,77, -14,75, -18,66,
			-14,18], 3., "210c2b")
		_p("3e112f", [12,10, 13,34, 17,72, 8,76, 5,50])
		_p("ff947f", [-13,8, -14,40, -16,69, -18,66, -15,16], "6c1c42")
		_p("271131", [-10,7, -2,11, 7,62, -3,36])
		_p("b65465", [12,26, 16,71, 12,73, 9,50])
		_p("f99471", [-16,72, 8,75, 16,70, 16,72, 7,77, -14,75])
		_p("e09766", [-12,3, 0,14, 6,33, -1,15])
		for j in 5:
			_flower(-8. + 4.2*sin(j*3.7), 45. + j * 5., 2.6 - j * .29)
	elif id == SINGER:
		_cut("55102e", [-10,-6, 11,-4, 15,11, 13,26, 8,56, -16,56, -14,19], 3., "140b22")
		_p("270d25", [2,-1, 12,8, 12,16, 5,40, 9,23])
		_p("941945", [-11,3, -12,26, -22,61, -31,68, -15,65, -3,23, -5,7], "310a22")
		_p("fb678c", [-11,3, -12,27, -22,61, -29,66, -20,50, -14,21])
		_p("c4365c", [15,8, 12,27, 6,44, 12,15])
		_p("f88589", [0,9, -7,17, -9,17], "822a4b")
	elif id == LADY:
		_p("864962", [-13,-2, 10,0, 25,51, 4,61, -17,53, -39,57], "271135")
		_p("ffd5ac", [-11,-3, 8,1, 2,35, -11,51, -27,59, -48,53, -39,48, -28,35], "bf727b")
		_p("813e5c", [-9,5, -17,43, -39,54, -26,38])
		_p("ffa79b", [-11,7, -23,39, -47,53, -28,34])
		_p(IVORY, [-9,0, 8,-3, 2,28, -4,43, -16,57, -33,59, -23,46], "edaf96")
		_p("b96b74", [-10,10, -6,21, -25,52, -20,38])
		_p("a55b6d", [8,16, 2,28, -5,49, -16,57, -9,43])
		_p("ffb99b", [-33,59, -16,55, -4,43, -12,57])
		_p("ffe3af", [6,-2, 11,0, 19,23, 23,47, 14,50, 9,22], "d5817c")
		_p("fff7ce", [10,0, 18,17, 24,47, 21,40, 16,19])
		_p("863453", [7,0, 10,23, 12,48, 5,34])
		_p("9d4858", [-8,13, 1,7, -9,17])
		_p("feddac", [-8,11, 2,7, -8,14])
	elif id == COURIER:
		_p("0d253b", [-13,-1, 11,-2, 17,37, 12,42, -19,40, -16,13], "080b20")
		_p("12637a", [-13,1, 3,0, 0,23, -11,45, -27,40, -22,31], "0e2b41")
		_p("0b1d31", [-9,7, -12,31, -22,41, -15,23])
		_p("2e8f98", [-13,3, -17,25, -26,40, -23,29])
		_p("28516a", [11,2, 17,37, 13,39, 7,16], "102143")
		_p("388290", [10,5, 13,12, 16,35, 14,28])
		_p("0b172d", [-27,40, -12,42, -4,30, -11,45])
		_p("31687a", [-25,38, -12,42, -10,41, -11,43])
		_p("17475c", [-10,15, -13,30, -18,37], "23526c")
		_p("09172b", [4,11, 1,32, 2,39, -6,39])
		_line("24526b", Vector2(-9,11), Vector2(-13,25), .7)
		_p("346b78", [-18,21, -16,13, -7,18, -11,23, -16,23])
		_p("10233e", [-18,22, -14,24, -9,22, -15,31])
		_p("f2b565", [-24,36, -11,39, -12,41, -25,38], "99613a")
	elif id in [WORKER,FAN]:
		_cut(_dark, [-14,-4, 12,-3, 16,14, 11,16, -15,16],1.8)
		_p(_coat, [-12,0, 4,-5, 1,11, -14,14], _dark)
		_p("785575" if id == FAN else "63969f", [-15,12, 8,12, -12,14])
	else:
		var hem := 21.
		if id in [COMMUTER, TRADER, WALKER]:
			hem = 47. if id == TRADER else 39.
		_p(_dark, [-15,-1, 12,-3, 17,hem*.90, -2,hem, -22,hem-4], BLACK)
		_p(_coat, [-13,-3, 4,-6, 2,hem-3, -16,hem, -24,hem-3], _dark)
		_p(_dark, [-10,2, -11,hem-6, -22,hem-4])
		_p("5a6690", [-12,-3, -21,hem-5, -24,hem-4])
		_p("3f4d78", [9,4, 15,hem*.83, 8,hem*.57], _dark)
		_p("97b3cd", [11,4, 17,hem*.90, 15,hem*.80], "394870")
		if id == STUDENT:
			_p("c66977", [-18,hem-7, 15,hem-6, 12,hem-4, -22,hem-4])


func _flower(x: float, y: float, size: float) -> void:
	for j in 5:
		var p := Vector2.from_angle(TAU * j / 5.) * size
		var w := p.orthogonal() * .37
		_p("f79381", [x,y, x+p.x*.62+w.x,y+p.y*.62+w.y, x+p.x,y+p.y,
			x+p.x*.62-w.x,y+p.y*.62-w.y], "e5616a")


# Adjacent cloth panels share vertices. A crease is posed only once,
# keeping the hems sealed when the ribbon reverses across the scope.
func _ribbon() -> void:
	const STRIPS := 30
	for tail in 2:
		var tones := PackedColorArray([Color("c61036"), Color("8f092d"), Color("490f32")])
		if tail:
			tones = PackedColorArray([Color("ff8559"), Color("f92033"), Color("ad082d"), Color("790528")])
		var row := tones.size()
		for i in range(STRIPS + 1):
			var u := float(i) / STRIPS
			var v := u * (61. if tail == 0 else 77.)
			var y := 1.3 + (13.*u if tail == 0 else -4.*u) + 3.4*sin(u*6.4+tail)*u
			var width := (.24 + .76 * smoothstep(0., .32, u)) * (1. - .97*smoothstep(.73, 1., u))
			var top := Vector2(-v, y - 4.6*width)
			var bottom := Vector2(-v, y + 4.7*width)
			source[_slot].append(top)
			source[_slot].append(top.lerp(bottom, .16 + .10*cos(14. * u)))
			if tail:
				source[_slot].append(top.lerp(bottom, .84 + .10*sin(10. * u)))
			source[_slot].append(bottom)
			var start := paint.size()
			paint.append_array(tones)
			for j in row:
				finish.append(Vector2(v / 77., SILK + PANEL_MASK * float(j) / (row - 1)))
				if i and j < row - 1:
					var k := start + j - row
					indices.append_array(PackedInt32Array([k,k+1,k+1+row, k,k+1+row,k+row]))


func _seated_back() -> void:
	# A fitted suit, a short oilskin and a flared riding coat. Their
	# facing and shoulder lines should still read without the colour key.
	_cut("24203a", [-17,2, 16,1, 19,11, 13,17, -13,17, -18,13], 3., BLACK)
	if id == CLERK:
		_cut("304373", [-21,-26, -9,-34, 9,-35, 19,-31, 21,-25, 15,-7,
			16,4, 21,14, 4,15, 1,8, 0,15, -18,14, -15,1, -15,-10], 3., "0b112a")
		_p("121534", [-20,-27, -12,-19, -11,-7, -4,-3, -12,-4, -9,2, -15,8, -14,-11])
		_p("52608e", [17,-29, 20,-26, 15,-7, 17,5, 12,0, 9,-10])
		_p("15142d", [-17,-27, -10,-33, 10,-33, 17,-29, 4,-21])
		_p("fff0ca", [-10,-34, -9,-39, 8,-39, 9,-36, 4,-33, -5,-32], "c47861")
		_p("271e3e", [7,-39, 11,-38, 13,-33, 5,-32])
		_p("354573", [-13,-29, -10,-35, 11,-34, 15,-30, 2,-27], "192340")
		_p("96a3c4", [-13,-29, -2,-30, 11,-29, 2,-28])
		_line("15182f", Vector2(2,-27), Vector2(1,8),.8)
		# Narrow racerback waistcoat over rolled shirt sleeves. The
		# cinch is pinned to the waist even when he tilts into a sip.
		_p("f9ca92", [-20,-27, -14,-31, -15,-24, -15,-16, -18,-14])
		_p("f9ca92", [14,-31, 19,-28, 18,-17, 15,-21])
		_p("6577a3", [-14,-28, -8,-19, 1,-11, -9,-16])
		_p("1b2044", [-11,-21, 1,-18, 8,-21, 2,-14])
		_p("425589", [-14,1, 0,-2, 13,-1, 5,2, -4,3])
		_p("0b102a", [-16,2, 1,4, 16,2, 16,6, 2,7, -16,6])
		_p("bb794a", [-1,3, 4,3, 4,7, -1,7])
		_p("282038", [0,4, 3,4, 3,6, 0,6])
		_p("ffd98e", [-1,3, 4,3, 3,4, -1,4])
		_p("425684", [-14,8, -2,9, -9,10])
		_p("151732", [15,2, 19,12, 6,9])
		_p("e49c66", [12,-32, 19,-30, 21,-25, 18,-28])
		# Pinstripes follow the two cut panels into the back buckle.
		for x in [-10., -5., 7., 12.]:
			_line("495982", Vector2(x,-17), Vector2(x*.76,1.), .59)
		_p("242649", [-13,-11, 2,-7, 12,-12, 8,-6, -9,-8])
		# A tailored vent opens on the seated waistcoat. The cinch
		# stays bright where it crosses the blue-black lower pleats.
		_p("10122a", [-15,6, -1,8, -11,12, -17,13])
		_p("5777af", [-12,6, -1,7, -5,9])
		_p("11162b", [5,7, 16,6, 18,10])
		_p("9f694a", [4,4, 12,3, 13,4])
		_p("9db0c8", [14,-28, 19,-30, 20,-26, 17,-21])
		_p("151632", [12,-23, 15,-18, 12,-8, 10,-14])
		_p("50689b", [-13,-16, -9,-9, 0,-7, -12,-9])
		# A pinched seam at the back of the rolled shirt collar.
		_p("9da6c3", [-14,-30, -11,-34, 9,-34, -8,-33])
		_p("191835", [-12,-26, 0,-24, 12,-29, 5,-22, -2,-21])
		_p("596e99", [-12,-26, 0,-24, 9,-27, -2,-23])
		_p("a56c52", [-12,1, -6,3, -12,2])
	elif id == PILOT:
		_cut("e4a45c", [-24,-24, -19,-31, -9,-35, 11,-35, 20,-30,
			21,-16, 16,-4, 18,7, 14,12, -17,12, -23,8, -22,-1, -25,-12], 5., "87382c")
		_p("743034", [-24,-25, -16,-22, -13,-9, -16,-2, -11,1, -18,6, -6,10, -23,8, -21,-3])
		_p("ffc56b", [-24,-24, -20,-31, -9,-35, 11,-35, 19,-29, 10,-32, -9,-32, -19,-28])
		_p("622436", [-12,-31, -10,-40, 11,-38, 15,-32, 1,-26])
		_p("ffb851", [-11,-40, 10,-38, 10,-36, -11,-38])
		_p("6d2a31", [-22,-22, 16,-24, 9,-20, -19,-17])
		_p("fdb555", [-23,-23, 16,-25, 15,-23, -23,-21])
		_p("fac263", [12,-21, 19,-25, 15,-11, 13,-2, 9,-6])
		_p("753136", [13,-9, -9,4, 5,1])
		# Broad back yoke, piping on the gusset and a short ribbed hem.
		_p("ffca65", [-20,-19, -7,-20, -9,-18, -17,-17])
		_p("6a2a31", [14,-17, 17,-20, 13,-5, 16,3, 10,-4])
		_p("351d2d", [-20,8, -2,10, 18,8, 16,14, -12,15, -19,13])
		_p("cd7440", [-18,8, 11,6, 1,9])
		_p("ec9256", [-16,-16, 4,-18, -6,-13, -10,-10])
		_p("85393a", [-16,-6, -3,1, -19,-2])
		# Sun and wing insignia set into the work jacket's yoke.
		_p("612435", [-15,-16, 13,-18, 9,-14, 4,-13, 0,-8, -5,-12, -11,-13])
		_p("ffbe61", [-13,-15, -3,-15, -5,-13.6, -10,-14])
		_p("ffbe61", [3,-15.5, 11,-17, 9,-15, 5,-14])
		_cut("ffcb74", [-3,-15, 2,-16, 3,-13, 0,-10, -3,-12], 1.7, "ed7050")
		_p("fda75f", [-10,3, -2,1, 6,1, -5,5])
		# Accordion folds ride up over the knitted waist.
		_p("9e4430", [1,5, 15,-5, 17,6, 14,3, 7,7])
		_p("ffcb6d", [4,5, 15,-3, 10,3])
		_p("602338", [-19,5, -17,8, 9,8, -5,11, -18,9])
		_p("ffb64c", [18,-27, 21,-22, 20,-16, 17,-24])
		# Folds of the storm collar follow the shoulder instead of the cap.
		_p("441733", [-12,-39, 8,-36, 13,-32, -2,-30, -9,-33])
		_p("dd7142", [-10,-39, 4,-38, -2,-36, -11,-37])
		_p("6c2936", [16,-24, 20,-27, 20,-20, 17,-15])
		_p("f6c676", [8,-32, 15,-30, 17,-25, 13,-29])
	else:
		_cut("275466", [-18,-27, -8,-33, 12,-31, 18,-24, 15,-6, 17,8, 24,12,
			15,16, -5,15, -13,20, -25,14, -19,7, -17,-4, -21,-18], 3.8, "10162e")
		_p("12142a", [-20,-20, -12,-13, -9,1, -2,7, -11,6, -15,13, -12,18, -24,14, -19,6, -17,-5])
		_p("5b9290", [-20,-19, -19,-26, -13,-30, 3,-30, -13,-27])
		_p("38647a", [6,-24, 14,-23, 13,-3, 6,5, 9,-4])
		_p("70a1a2", [15,-20, 16,-9, 12,-1])
		_p("111229", [17,7, 24,12, -5,15, -12,13, 11,11])
		_p("47707a", [10,4, 6,8, -9,10])
		_p("172642", [-14,-23, -4,-14, 10,-19, 3,-13, -13,-7])
		_p("76a898", [-14,-23, -7,-17, 3,-18, -7,-14])
		_p("5e8a91", [14,4, 16,8, 20,11, 9,11, 15,9])
		_p("152034", [-15,-3, 16,-9, 16,-5, -15,1])
		_p("59888b", [-15,-4, 16,-10, 16,-9, -15,-3])
		_p("ffcb75", [6,-8, 11,-9, 11,-5, 6,-4], "ba6138")
		_p("38152a", [7,-7, 10,-8, 10,-6, 7,-5])
		_p("45162c", [-16,-27, 11,-34, 17,-28, 8,-19, -9,-20])
		_cut("fc4932", [-17,-35, -9,-40, 4,-37, 14,-39, 16,-31, 10,-24,
			-7,-26, -17,-31], 2., "8c122d")
		_p("ffb96b", [-16,-36, -9,-40, 0,-37, 13,-39, 6,-35, -9,-37])
		_p("fa4a2d", [16,-35, 12,-29, -3,-25, -16,-29, -7,-28], "97162a")
		# The pleats fan out around the far thigh.
		_p("16304a", [-10,2, -4,0, -13,16, -20,13])
		_p("588887", [-7,1, -3,0, -14,13])
		_p("3e7780", [2,-1, 4,-2, 9,10])
		_p("10243e", [7,0, 13,-2, 15,7])
		_p("f4a65b", [13,-31, 17,-27, 17,-23, 14,-27])
		# A narrow line of reflected sky catches the outside of the fold.
		_p("6ba7b7", [-19,-25, -14,-28, -16,-24, -17,-15])
		_p("c03331", [-13,-32, -5,-35, 6,-33, 15,-36, 10,-32, 1,-30])
		_p("ff9f4f", [-16,-32, -10,-35, 6,-34, -7,-33])
		_p("ffcc71", [10,-30, 12,-33, 14,-30, 12,-28])


func _jacket() -> void:
	# Neck at -34, pelvis at +14.
	if id in [GUEST, CLERK, PILOT]:
		_seated_back()
	elif id == HOSTESS:
		_cut(_coat, [-15,-28, -5,-35, 6,-34, 15,-28, 17,-21, 11,-3, 13,5,
			-13,7, -12,-8], 2., _dark)
		_p("ee9f89", [-6,-35, 5,-35, 12,-32, 7,-16, 2,-22])
		_p("541c42", [-15,-27, -7,-35, 7,-15, 3,-8, -3,-21])
		_p("d16a65", [13,-30, 16,-26, -3,0, -9,1])
		_p("f9c191", [14,-28, 16,-26, 4,-11, 0,-8])
		_p("bc473c", [-13,-7, 12,-9, 13,5, -14,7], "892438")
		_p("fea859", [-14,-4, 13,-6, 13,1, -14,3], "c76532")
		_p("ac2441", [-14,-1, 13,-2, 13,-1, -14,1])
		_cut("d76b5a", [-13,-10, -23,-12, -22,6, -13,4],2., "4b1234")
		_p("ffb574", [-13,-10, -23,-12, -20,-9, -14,-7])
		_p("f9c580", [-23,-12, -20,-10, -19,3, -22,6])
		_p("c64848", [-15,-9, -20,-1, -21,-10, -19,-6])
		_p("f9cf85", [-13,-3, -7,-7, -3,-4, -8,0], "c25c42")
		_p("ffdb9e", [-9,-4, -7,-5, -5,-4, -8,-2])
		_flower(8,-18,2.8)
	elif id == SINGER:
		_cut("561932", [-14,-28, -5,-34, 6,-34, 13,-28, 17,-19, 12,-11, 9,-3,
			12,5, -12,7, -10,-6], 3., "12091d")
		_p("190d26", [-12,-25, -6,-32, 8,-12, 0,-4, -4,-13])
		_p("9c2646", [13,-28, 17,-19, 12,-11, 6,-9, 12,-20])
		_p("fd9288", [13,-28, 17,-19, 13,-13, 15,-19])
		_p("ffbea5", [-8,-31, 5,-25, 11,-28, 5,-24])
		_p(GOLD, [5,-25, 6,-23, 5,-20, 4,-22])
		_p("ca3b4e", [-10,-3, 9,-5, 10,-3, -10,-1])
		_p("e86b79", [9,-3, 12,4, 4,12, 8,4])
	elif id == LADY:
		_p("28132c", [-12,-23, -6,-32, 6,-34, 13,-26, 18,-19, 10,2, -11,6])
		_p("ffedc4", [-15,-30, -7,-34, 11,-30, 17,-22, 16,-15, 11,2, -10,2], "d39989")
		_p("9b4962", [-13,-23, -4,-27, 8,-9, 10,0, -7,0])
		_p(IVORY, [-15,-30, -7,-35, 0,-31, 9,-9, -2,-19, -1,-24])
		_p("bd7580", [16,-25, 12,-17, 9,-10, 11,-27])
		_p("ffeabb", [8,-31, 14,-32, 18,-26, 15,-23, 9,-11])
		_p("57243c", [-12,-2, 11,-4, 12,2, -13,4])
		_p(GOLD, [4,-2, 10,-3, 10,1, 4,2])
		_p("732d41", [5,-1, 9,-2, 9,1, 5,1])
		_p("462341", [-12,-35, -3,-38, 11,-35, 12,-30, 7,-24, -6,-28], "251133")
		_p("ff734b", [-10,-35, -3,-38, 11,-35, 9,-32])
		_p("d91235", [-11,-35, 6,-29, 11,-29, 6,-26, -12,-32])
		_p("ffdaa7", [-7,-34, -1,-37, 9,-35])
		_p("ad2f34", [-10,-3, -6,2, -11,19, -11,6])
	else:
		_cut(_coat, [-17,-28, -6,-35, 6,-35, 15,-30, 16,-16, 12,-6, 15,12,
			3,10, -14,12, -12,0], 2., _dark)
		_p(_dark, [-16,-25, -3,-30, 8,2, 0,9, -13,12, -11,-6], BLACK)
		if id == COURIER:
			_p("157188", [-14,-29, -6,-33, 6,-31, 14,-26, 12,-6, -10,-2], "105065")
			_p("0b2840", [-13,-28, -6,-33, 7,-12, 2,-11, -8,-21, -6,-24])
			_p("59a8b7", [-15,-29, -7,-36, -8,-31, -11,-28])
			_p("d5092c", [-14,-33, -5,-38, 10,-35, 12,-31, 7,-24, -6,-28], "750526")
			_p("ff6932", [-13,-34, -5,-38, 10,-35, 9,-34, -2,-35])
			_p("f31c28", [-11,-35, 5,-31, 12,-31, 7,-27, -6,-30])
			_p("9fe3df", [13,-30, 16,-24, 13,-13, 14,-23])
			_p("101527", [-13,-3, 12,-5, 13,0, -13,2])
			_p("957455", [-12,-3, 12,-5, 12,-4, -12,-2])
			_p("173746", [-11,2, 4,1, 5,10, -13,11])
			for y in [-20, -14, -8]:
				_cut("ffdb8c", [8,y-.8, 10,y-1.3, 10,y+1, 8,y+1],.65,"a56a39")
			_p("d8a75d", [3,-4, 9,-5, 10,-1, 4,0])
			_p("611d21", [4,-3, 8,-4, 9,-2, 5,-1])
			# Bound breast pocket, leather strap and brushed brass insignia.
			_p("0b2942", [-3,-18.5, 4,-19.6, 4,-16.4, -3,-16])
			_p("87aeb3", [-3,-19, 4,-20, 4,-19, -3,-18.3])
			_p("c78f63", [0,-19.2, 2.7,-19.7, 1.3,-17.3])
			_line("0c344a", Vector2(6,-24), Vector2(5,-5), .82)
			_p("133148", [-11,4, 3,3, 1.5,5.7, -3,6.8, -9,6])
			_p("397184", [-11,3, 3,2, 3,3, -10,4])
			_p("703046", [-13,-33, -6,-31, 6,-26, 12,-31, 7,-24])
			_p("fa4b30", [-10,-34, -1,-32, 6,-29, 0,-30])
			_p("773043", [-8,-35, -4,-37, 3,-35, -2,-35])
		elif id in [BUYER, TRADER, COMMUTER]:
			_p("fff0d2", [-6,-35, 6,-35, 13,-31, 10,-10, 0,-22], "bd9192")
			var tie := "ffb003" if id == BUYER else "9f2753"
			var hem := "e86b1a" if id == BUYER else "360f2e"
			_p(tie, [4,-30, 10,-31, 9,-27, 12,-12, 9,-8, 6,-13, 7,-27], hem)
			_p("ffdf79" if id == BUYER else "f88686", [4,-29, 10,-31, 9,-29, 6,-28])
			_p("efbf81", [-6,-36, 4,-32, 5,-27, 1,-30])
			_p("1c2647", [-11,-35, -3,-33, 11,-7, -6,-22, -4,-25, -10,-26], "0d1129")
			_p("657698", [-11,-35, -3,-33, 8,-12, -4,-31])
			_p("121738", [12,-32, 16,-30, 15,-21, 10,-8])
			_p("77758a", [13,-32, 16,-30, 16,-29])
			_p("d6a669", [8,-5, 10,-5, 10,-3, 8,-3])
			_p("a4765a", [9,3, 11,3, 11,5, 9,5])
			_p("335073", [-9,-4, 1,-6, -8,-1])
			_p("415a7f", [-11,2, -1,0, -9,4], "191f43")
			_p("abbad2", [-3,-17, 3,-18, 3,-16, -3,-16])
		else:
			_p("e9a38a", [-7,-35, 10,-34, 10,-27, -4,-29])
			_p(_dark, [-11,-34, 7,-25, 13,-32, 10,-20])
			_p("5388a3", [-16,-28, -8,-34, -6,-30, -12,-30])
			if id == WORKER:
				_p("34988a", [-17,-24, 8,-27, 11,-16, 4,0, -14,3],_dark)
				_p("e0cf9c", [-15,-16, 4,-18, 7,-16, -15,-13])
				_p("a0e4cf", [-11,-20, -1,-21, 0,-18, -10,-17])
				_p("327468", [2,4, 13,3, 12,9, 4,10])
			if id == CHEF:
				_p("3a3259", [-13,-25, -7,-20, -3,-7, 10,-22, 9,-28, 12,-21, 16,-22,
					12,23, -12,22, -16,-5], "120e23")
				_p("494166", [-6,-12, 12,-16, 13,8, -5,11], "15132c")
				_p("fbcf8d", [0,-9, 11,-11, 8,-6, 5,-5, 3,-5])
				_p("fff2ca", [4,-12, 3,-15, 5,-17, 5,-14])
				_p("733236", [-14,-2, 14,-5, 14,-1, -14,2])
			if id in [STUDENT, FAN, WALKER]:
				_p("160d2b", [-19,-26, -26,-21, -25,6, -21,11, -13,10, -15,-23])
				_p("815778", [-26,-21, -19,-26, -13,-21, -22,-21, -25,2])


func _head() -> void:
	if id in [GUEST, CLERK, PILOT]:
		_cut("31162b", [-5,3, -6,-13, 4,-13, 4,-3, 0,3], 2., BLACK)
		_seated_head()
		return
	# One continuous blank profile, with small pool lights along the edge.
	_cut("120c20", [-5,1, -3,-12, 4,-11, 5,0, 3,4], 1.5, BLACK)
	_cut("060719", [-8,-12, -7,-18, -2,-22, 5,-21, 9,-17, 9,-12, 11,-9,
		9,-8, 8,-5, 7,-4, 2,-5, -5,-7], .9)
	_p("bd756b", [9,-14, 9,-12, 11,-9, 9,-8, 8,-5, 7,-4, 8,-8, 10,-9, 8.5,-12])
	_p("613855", [5,-4.4, 8,-5, 7,-4, 5,-4])
	if id in [LADY, STUDENT, SINGER, HOSTESS]:
		_coiffure()
	else:
		_hair()
		if id == COURIER:
			_cap()
		elif id == FAN:
			# Folded leather headphones with an enamel band.
			_cut(_coat, [-11,-13, -9,-21, -4,-25, 2,-26, 9,-23, 11,-18,
				18,-17, 10,-16], 2.5, _dark)
			_p("e788a3", [-11,-14, 7,-19, 18,-17, 10,-17])
			_cut("8cbad4", [-7,-24, -4,-26, 0,-24, 2,-14, -1,-11, -3,-21],1.5)
			_cut(BLACK, [-6,-13, 1,-16, 5,-12, 4,-7, -2,-4, -6,-7], 2.4)
			_cut("bda2be", [-5,-13, 0,-14, 3,-12, 3,-8, -2,-6, -5,-8], 2.4, _dark)
			_cut("311843", [-4,-12, 0,-13, 2,-11, 1,-9, -2,-8, -4,-9], 1.5)
		elif id == CHEF:
			_p("b66948", [-9,-15, -23,-13, -15,-12, -18,-5, -9,-10])
			_p(IVORY, [-11,-17, 11,-18, 10,-14, -10,-12], "c78e86")
			_p("dc433a", [5,-17, 7,-17, 8,-15, 6,-14])
		elif id in [COMMUTER, TRADER]:
			_cut("394a73", [-12,-16, -10,-26, -6,-27, 3,-25, 9,-26, 12,-16], 1.7, BLACK)
			_p("804661", [-11,-20, 11,-22, 12,-19, -12,-17])
			_p("d2a891", [-11,-20, -5,-21, 8,-22, -5,-20])
			_cut(BLACK, [-20,-17, 6,-20, 19,-19, 14,-16, -13,-14],1.4)
			_p("c2eaff", [-19,-17, -9,-18, 3,-19, -7,-17])


func _work_cap() -> void:
	# A tall, indigo work cap with a dark visor. Leave the back panel
	# unlit so the pale leather fingers can cross it when he ducks.
	_cut("162243", [-14,-12, -14,-21, -11,-26, -4,-30, 8,-30,
		13,-26, 15,-17, 13,-13], 2.2, "100e26")
	_p("243354", [-13,-21, -10,-26, -4,-30, 4,-30, -2,-27, -5,-20])
	_p("765068", [4,-30, 8,-30, 13,-26, 15,-18, 11,-18, 9,-26])
	_p("de8153", [3,-30, 9,-30, 14,-26, 15,-18, 12,-25, 8,-28])
	_p("150f24", [-14,-17, 14,-21, 16,-14, -13,-11])
	_p("ffbe6c", [-6,-18, 11,-22, 15,-21, 15,-17, 9,-18, -6,-14])
	# The bill must still project beyond the cheek as the crown dips.
	_cut("130f26", [-5,-15, 11,-19, 20,-19, 26,-15, 23,-12, 11,-14,
		1,-11], 1.1, "080b20")
	_p("ffca72", [7,-19, 18,-20, 26,-15, 21,-16, 16,-18, 9,-17])
	_p("6b3842", [14,-15, 22,-13, 26,-15, 23,-12, 20,-12])
	_p("ffd385", [-12,-25, -5,-30, 8,-30, 0,-29, -5,-28])
	_p("1a1328", [-4,-29, -1,-32, 3,-32, 4,-29])
	_p("f9aa63", [-3,-30, -1,-32, 3,-32, 1,-31])
	# Indigo crown, narrow piping and enamel snap.
	_p("674265", [-13,-22, -9,-26, -9,-19, -12,-17])
	_p("b66b54", [-10,-20, -9,-27, -5,-29, -8,-26])
	_p("ffcc6c", [-1,-26, 1,-28, 3,-26, 1,-24])
	_p("0e152e", [0,-26, 1,-27, 2,-26, 1,-25])


func _seated_head() -> void:
	if id == CLERK:
		_cut("211632", [-9,-13, -7,-21, -3,-24, 9,-23, 12,-18, 12,-13,
			15,-10, 12,-10, 11,-6, 7,-5, 6,-1, -5,-1, -5,-7],1.4, BLACK)
		_cut("181027", [-10,-11, -13,-19, -11,-23, -15,-22, -9,-27, 1,-30,
			12,-29, 15,-25, 14,-21, 10,-17, 9,-20, 6,-16, 5,-10, 2,-6, -7,-7],1.6, BLACK)
		_p("8f4d55", [-12,-23, -9,-27, 1,-30, 12,-29, 4,-28, -4,-26])
		_p("4f334f", [-12,-21, -5,-25, 7,-26, 11,-24, 1,-24])
		_p("c97459", [6,-28, 12,-29, 15,-25, 14,-21, 12,-26])
		_p("513249", [-11,-17, -5,-19, 0,-19, -6,-16])
		_p("cf8855", [7,-16, 13,-17, 13,-16, 8,-15])
		_p("efa760", [11,-16, 12,-14, 15,-10, 13,-10])
		_p("905557", [10,-6, 6,-5, 7,-6])
		_p("111021", [-11,-13, -2,-15, -7,-12, -6,-8])
		_p("f8ae6f", [-14,-22, -9,-27, -3,-29, -8,-26])
		_p("ef905c", [5,-29, 12,-29, 14,-26, 11,-28])
		return
	# A three-quarter profile, rimmed by the pass, with no facial marks.
	_cut("251734", [-9,-6, -12,-15, -8,-22, 0,-26, 10,-23, 12,-17,
		12,-14, 15,-10, 12,-10, 11,-5, 6,-5, 5,1, -6,2], 1.2, BLACK)
	_p("ffbd72", [11,-20, 12,-14, 15,-10, 13,-11, 11,-14])
	_p("925254", [9,-5, 6,-4, 5,-1, 5,-5])
	if id == PILOT:
		_p("652d30", [-9,-10, -5,-13, -2,-11, -4,-8, -6,-7])
	else:
		_cut("21142c", [-10,-9, -15,-17, -13,-23, -7,-28, 5,-29, 13,-25, 15,-21,
			10,-17, 9,-20, 3,-15, 3,-9, -1,-12, -7,-6], 1.7, BLACK)
		_p("1d142a", [-10,-22, -16,-17, -13,-17, -16,-11, -12,-12, -13,-5, -5,-12])
		_cut("21142b", [-11,-21, -18,-20, -22,-24, -21,-29, -16,-32, -10,-30, -8,-26],2.)
		_p("dc7456", [-21,-27, -20,-30, -16,-32, -12,-31, -17,-30])
		_p("ad5d4b", [-10,-26, -4,-29, 5,-29, 10,-27, 1,-27])
		_p("593248", [-13,-23, -3,-25, 7,-24, -1,-23, -9,-20])
		_p("f9a357", [7,-28, 13,-25, 15,-21, 13,-22])
		_p("ee3d36", [-13,-24, -11,-28, -10,-28, -10,-23])
		# A blossom tucked into the bun and a bent brass hairpin.
		_line("d6814d", Vector2(-8,-22), Vector2(-21,-32), .92)
		_p("ffc985", [-22,-33, -19,-32, -21,-30, -23,-31])
		_flower(-12., -23., 4.7)
		_p("ffdb7c", [-13,-23, -12,-24.4, -10.8,-23, -12,-21.8])
		_p("f6af73", [-22,-27, -19,-31, -16,-32, -12,-31, -17,-31])
		_p("442040", [-16,-29, -11,-28, -15,-25, -19,-24, -14,-27])
		_p("ffd28d", [-8,-27, -3,-29, 5,-29, -2,-28])


func _hair() -> void:
	if id in [BUYER, WORKER]:
		# Combed back, with a thin facet of window light over the parting.
		_cut("21162d", [-5,-4, -9,-10, -10,-15, -8,-22, -4,-23,
			6,-25, 10,-23, 12,-19, 11,-15, 9,-19, 5,-16, 3,-16,
			2,-10, 0,-13, -3,-12, -2,-9],1.6, BLACK)
		_p("925670", [-10,-16, -8,-22, -4,-23, 6,-25, 10,-23, 4,-24, -7,-21])
		_p("593656", [-7,-16, -4,-21, 7,-23, -3,-19])
		_p("52304b", [-8,-15, -2,-18, 7,-19, -4,-17])
		_p("714452", [-10,-14, -7,-10, -6,-6, -9,-10])
		if id == WORKER:
			_p("2e1736", [0,-20, 5,-22, 11,-18, 13,-12, 9,-15, 8,-11, 6,-16])
	else:
		_cut("121b39", [-7,-5, -9,-12, -10,-19, -7,-21, -3,-23,
			6,-23, 11,-20, 11,-15, 9,-17, 5,-16, 4,-10, 1,-13, -2,-10],
			1.5, BLACK)
		_p("3c4576", [-9,-20, -4,-21, 7,-23, -2,-18, -8,-17])
		_p("493467", [-9,-14, -7,-12, -7,-8])
	_p("614257", [0,-11, 1,-12, 2,-11, 1,-9])


func _cap() -> void:
	# The light band across the cap matches the passing train windows.
	_cut("142c48", [-10,-13, -14,-20, -11,-23, -4,-26, 8,-26,
		13,-22, 10,-15], 1.7, "06122c")
	_cut("cae8ef", [-14,-20, -10,-24, -4,-26, 7,-27, 13,-23, 11,-21, 2,-20,
		-8,-16], 1.6, "417a94")
	_p("618ea7", [-14,-20, -8,-22, 3,-21, -8,-16])
	_p("f6efde", [-10,-24, -4,-26, 7,-27, 12,-24, 6,-25, -4,-24])
	_p("1b3c58", [-11,-16, 4,-20, 11,-20, 11,-16, -9,-12])
	_p("131327", [-11,-16, 2,-19, 2,-16, -9,-13])
	_cut(BLACK, [-3,-15, 10,-17, 18,-15, 14,-13, 4,-13], .6)
	_p("f1b45d", [-10,-14, 10,-17, 17,-15, 9,-16, -9,-13])
	_p("ce9652", [5,-19, 7,-22, 10,-21, 9,-17, 7,-16])
	_p("fffad1", [6,-19, 7,-21, 9,-20, 8,-18])
	_p("948064", [-10,-17, 4,-20, 3,-19, -10,-16.5])
	_p("526787", [-12,-21, -7,-23, -2,-23, -6,-22.6])
	_p("21334d", [-1,-13.8, 9,-15.5, 16,-14.8, 10,-14.2])
	_line("8a5f55", Vector2(10,-13), Vector2(16,-13.8), .62)
	_cut("d8a55d", [-10,-16.5, -8,-16.8, -7.5,-15.3, -9.5,-15], .72)


func _coiffure() -> void:
	if id == HOSTESS:
		_cut("2e193c", [-7,-10, -17,-11, -20,-17, -18,-23, -13,-25, -9,-24, -5,-19], 2.5, BLACK)
		_p("ab5472", [-20,-16, -18,-23, -13,-25, -10,-24, -15,-23, -18,-20])
		_line("fbc476", Vector2(-19,-29), Vector2(-8,-12), 1.1)
		_line("fabc6d", Vector2(-21,-26), Vector2(-10,-12), .8)
		_flower(-19,-28,3.2)
		_flower(-15,-22,4.1)
		_p("ffefab", [-17,-22, -15,-24, -13,-22, -15,-20])
		_line("f9b365", Vector2(-20,-24), Vector2(-21,-12), .84)
		_p("fb9354", [-21,-14, -19,-11, -21,-9, -23,-11])
		_p(BLACK, [-10,-8, -3,-7, 1,-3, -9,-2, -13,-6])
	elif id == SINGER:
		_cut("351932", [-10,-7, -9,-16, -7,-21, -13,-19, -18,-9,
			-17,2, -23,13, -14,8, -8,1], 2.3, BLACK)
		_p("e84674", [-21,11, -17,1, -18,-9, -13,-19, -15,-9, -14,1])
		_p("4e2243", [-12,-15, -6,-9, -4,-1, -11,8, -15,8, -10,1])
	_cut("28203e", [-9,-4, -10,-14, -8,-20, -3,-23, 4,-23, 9,-20, 11,-15,
		9,-16, 8,-14, 6,-18, 3,-14, 2,-10, 0,-6, -6,-3, -9,-2, -12,0], 1.7, "06071b")
	_p("503052", [-10,-11, -8,-20, -2,-22, 4,-22, -3,-19, -7,-14, -9,-5])
	_p("9d4e76", [-10,-15, -8,-20, -3,-23, 4,-23, -4,-21, -7,-18])
	_p("ea8692", [3,-23, 8,-21, 10,-18, 11,-15, 7,-20])
	_p("664375", [-8,-14, -4,-17, -6,-14, -3,-15, -8,-12])
	_p("271333", [.5,-11, 3,-12, 2,-8, 2,-5])
	_p("f1bd76", [2,-8, 3,-6, 2,-3, 1,-6])
	if id == SINGER:
		_p("f2af6b", [1,-6, 4,-6, 4,-3, 2,0, 1,-3])
		_p("f2727d", [-17,-14, -14,-19, -8,-21, -14,-17])
		_p("371133", [-16,1, -19,11, -14,7, -12,-2, -13,9, -24,14])
		_p("b64961", [-17,-9, -13,-14, -16,-5])
		_p("fff4be", [1,-6, 3,-6, 2,-4])
	elif id == LADY:
		_cut(BLACK, [-10,-13, -7,-17, 2,-17, -3,-11, -5,-2, -14,1, -10,-5], 2.)
		_p("88425b", [-10,-11, -6,-14, -9,-6, -11,-3])


func _vinyl() -> void:
	var stripe := ["ff6275", "ff96aa", "aadfff", "ffcc9b"][id - LADY] as String
	var crown := Vector2(0, -84)
	# Slight off-axis view. The rear rim is visible through the clear PVC.
	_p("071332", [-1,-88, 1,-88, 1,9, -3,14, -7,12, -8,8, -6,8, -5,10, -2,10, -1,8])
	_p("b0d7ef", [-.8,-82, 0,-82, 0,-2, -.8,-2])
	_p("b5d6ff4d", [-59,-43, -33,-49, -14,-48, 9,-50, 23,-48, 39,-49, 59,-43, 37,-47,
		17,-46, -2,-48, -24,-46, -36,-47])
	if id == LADY:
		_p("f52330", [-59,-43, -55,-57, -44,-69, -29,-78, -17,-82, 0,-84,
		17,-82, 29,-78, 44,-69, 55,-57, 59,-43, 45,-43, 31,-38,
		14,-39, -4,-36, -19,-39, -34,-38, -47,-43], "6b0926")
		_p("b80635", [1,-84, 20,-80, 32,-63, 31,-38, 14,-39, -4,-36], "48031e")
		_p("f3433d", [-42,-70, -28,-79, -1,-84, -26,-66, -34,-38, -45,-43, -59,-43], "930827")
		_p("ffb780", [-57,-55, -43,-70, -28,-79, -2,-84, -30,-75, -42,-65])
	else:
		_clear(crown)
	_ribs(stripe,crown)


func _clear(crown: Vector2) -> void:
	for n in range(-2, 2):
		_line("ddeeff79", crown, Vector2(n * 26., -46), .7)
	_p("659be362", [-59,-43, -55,-57, -44,-69, -29,-78, -17,-82, 0,-84,
		17,-82, 29,-78, 44,-69, 55,-57, 59,-43, 45,-43, 31,-38,
		14,-39, -4,-36, -19,-39, -34,-38, -47,-43], "41468817")
	_p("ececff55", [-59,-43, -55,-57, -44,-69, -29,-78, -17,-82, 0,-84, -17,-79,
		-30,-71, -41,-58, -46,-44], "525e9020")
	_p("abcaff5c", [-32,-72, -25,-78, -6,-82, 16,-81, 31,-76, 10,-79, -11,-79])
	_p("cdf8ff6f", [20,-80, 31,-77, 45,-68, 56,-55, 57,-49, 43,-64, 30,-71])
	_p("72c8f88f", [-11,-81, -21,-76, -31,-63, -35,-50, -30,-69, -20,-79])
	_p("b6d8ff46", [4,-83, 18,-73, 28,-55, 31,-38, 23,-56, 10,-76])



func _ribs(stripe: String, crown: Vector2) -> void:
	_p(stripe + "ae", [-59,-43, -55,-57, -44,-69, -29,-78, -17,-82, 0,-84, 17,-82,
		29,-78, 44,-69, 55,-57, 59,-43, 52,-57, 42,-68, 28,-76, 15,-80,
		0,-82, -16,-80, -29,-76, -43,-67, -54,-55])
	# Front edge catches the moving shop signs. Each rib bows independently.
	for tip in [-59., -34., -4., 31., 59.]:
		var rib := Vector2(tip, -36 - pow(absf(tip) / 59., 2.) * 7.)
		var previous := crown
		# Outer stays run inside the stitched trim above.
		if absf(tip) == 59.:
			continue
		for j in range(1, 9):
			var u := float(j) / 8.
			var point := Vector2(rib.x * sin(u * PI * .5), lerpf(crown.y, rib.y, 1. - cos(u * PI * .5)))
			_line("ff9c658a" if id == LADY else "e2faffbe", previous, point, .69)
			previous = point
		_line(stripe, rib + Vector2(-.2, -1), rib + Vector2(.3, 1.9), 1.4)
	_p(stripe + "a9", [-59,-43, -47,-44, -34,-39, -19,-40, -4,-37, 14,-40,
		31,-39, 45,-44, 59,-43, 45,-42, 31,-38, 14,-38, -4,-36, -19,-38, -34,-38, -47,-42])
	_p("fcfbff", [-48,-64, -35,-75, -23,-79, -37,-72])
	_p("fdfeff", [23,-76, 40,-68, 47,-61, 39,-66])
	_p("eefcff", [-2,-83, 0,-90, 2,-83])
	for j in 22:
		var x := sin(float(j) * 77.07) * 49.
		var y := -49. - 19. * (1. + cos(j * 36.8)) * .5 * (1. - absf(x / 83.))
		_line("e3f5ff88", Vector2(x, y), Vector2(x - .6, y + 1.), .81)


func _case() -> void:
	# Enameled aluminium with brass over-centre latches and a recessed Mon.
	_p("140b22", [-11,-12, -11,-21, -8,-24, 8,-24, 11,-21, 11,-12,
		7,-12, 7,-20, -7,-20, -7,-12])
	_p("ffbe58", [-11,-14, -11,-21, -8,-24, 8,-24, 11,-22, 11,-14, 9,-15,
		9,-21, 7,-23, -8,-23, -10,-21, -10,-14])
	_p(INK, [-25,-11, -22,-15, 21,-15, 26,-12, 26,13, 22,16, -23,16, -25,13])
	_p("ffe78b", [-24,-12, -22,-14, 21,-14, 25,-12, 25,12, 21,15, -22,15, -24,12], "a8222b")
	_p("ec2a18", [-23,-11, -20,-13, 21,-13, 24,-11, 24,12, 20,14, -20,14, -23,12], "67081b")
	_p("59152b", [19,-11, 25,-11, 25,11, 21,14, 19,14])
	_p("ff5f25", [-23,-11, -20,-13, 21,-13, 24,-11, 21,-9, -23,-9])
	_p("fff0b4", [-22,-13, 21,-13, 18,-12, -23,-11])
	_p("4b0a25", [-23,-9, 24,-9, 23,-7, -23,-7])
	_p("ffbd56", [-22,-7, 19,-7, 12,-6, -13,-6])
	_cut("e42926", [-18,-5, 15,-5, 15,11, -18,11],1.4,"9f071d")
	_p("86081e", [-22,10, -18,11, 16,11, 18,9, 17,13, -17,13])
	_p("f84e31", [-17,11, 8,11, 2,11.6, -13,11.8])
	_p("591628", [20,-9, 25,-10, 25,-8, 20,-7])
	_p("ff88473f", [-16,-5, -6,-5, -15,10, -18,10, -18,-1])
	_p("ffad5e3c", [-5,-5, -3,-5, -12,10, -14,10])
	_p("ffa96720", [14,-5, 16,-5, 7,10, 5,10])
	_p("ffd176", [-2,-3, 4,3, -2,9, -8,3], "dc812e")
	_p("b0161c", [-2,-1, 2,3, -2,7, -6,3])
	_p("ffd077", [-2,1, 0,3, -2,5, -4,3])
	for x in [-15., 11.]:
		_cut("692423", [x-3,-12, x+3,-12, x+3,-3, x-3,-3],.9)
		_cut("fff8ba", [x-2,-13, x+2,-13, x+2,-4, x-2,-4],.8, "d67828")
		_p("fff9c3", [x-2,-8, x+2,-8, x+2,-6, x-2,-6])
		_p("6e1524", [x-1,-11, x+1,-11, x+1,-9, x-1,-9])
	for x in [-21., 17.]:
		_cut("fff2a7", [x-2,8, x+2,10, x+4,14, x-2,14], .9, "c26e36")
		_p("805034", [x-1,11, x,11, x,12, x-1,12])
		_p("fffad3", [x-2,-11, x+1,-12, x,-8, x-2,-8], "dc8132")
	_p("d58b55", [19,-8, 20,-7, 20,11, 19,12])
	_p("f17445", [24,-7, 24.6,-8, 24.6,7, 24,4])
