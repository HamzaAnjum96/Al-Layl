extends RefCounted
## Vector cels, in the coordinates of their joints. A cel is triangulated once.
## Wet echoes and bullet picking both use the final posed triangles.
enum { COURIER, BUYER, COMMUTER, STUDENT, FAN, CHEF, VALISE }
enum { BACK_LEG, BACK_CALF, BACK_BOOT, LEG, CALF, BOOT, BACK_ARM, BACK_SLEEVE,
	TAILS, SILK, COAT, PROFILE, ARM, SLEEVE, PROP, GLOVE, COUNT }
const BLACK := "06091d"
const INK := "110e26"
const IVORY := "fff1c4"
const GOLD := "ffd078"
const ROSE := "ff5995"
const BLUE := "63d5ff"
const JACKETS := ["ffedbe", "20365a", "206c82", "782d50", "644083", "b08052"]
const SHADES := ["b16973", "070b20", "0a1634", "230f2e", "161037", "402037"]

var source: Array[PackedVector2Array] = []
var indices := PackedInt32Array()
var paint := PackedColorArray()
var finish := PackedVector2Array()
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
	if id == VALISE:
		_slot = PROP
		_case()
		last_prop = indices.size()
		return
	_coat = JACKETS[id]
	_dark = SHADES[id]
	for i in COUNT:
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
			COAT: _jacket()
			PROFILE: _head()
			PROP:
				first_prop = indices.size()
				if id >= COMMUTER: _vinyl()
				last_prop = indices.size()
			GLOVE: _hand()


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
	for point in polygon:
		var uv := (point - lo) / (hi - lo).max(Vector2(.01, .01))
		paint.append(top.lerp(bottom, uv.y))
		finish.append(Vector2(uv.x * 2. - 1., float(_slot)))
	source[_slot].append_array(polygon)


func _line(hue: String, a: Vector2, b: Vector2, w: float) -> void:
	var e := (b - a).orthogonal().normalized() * (.5 * w)
	_p(hue, [a.x-e.x, a.y-e.y, b.x-e.x, b.y-e.y, b.x+e.x, b.y+e.y, a.x+e.x, a.y+e.y])


func _thigh(front: bool) -> void:
	var denim := id == BUYER or id == COMMUTER or id == CHEF
	_p("252144" if front else INK, [-7,-2, 7,-3, 6,15, 5,31, 6,36, 1,40, -5,37, -6,17], BLACK)
	if denim:
		_p("203557" if front else "131932", [-7,0, -3,2, 3,22, 6,35, -2,30, -4,34], "121637")
		_p("587199" if front else "483956", [-6,7, -4,18, -5,26])
		_p("090d23", [-3,11, 4,15, 5,27])
	else:
		_p("413756", [6,8, 5,31, 6,36, 3,31])
	_p("a03e6a" if front else "294b76", [-5,28, -2,32, -5,31])


func _shin(front: bool) -> void:
	if id == COURIER or id == STUDENT or id == FAN:
		_p("271938" if front else INK, [-5,-2, 5,-2, 5,8, 2,33, -3,34, -6,12], BLACK)
		_p("151333", [-5,5, 5,7, 3,28, -3,32, -6,10], BLACK)
		_p("753a67", [-5,5, 5,7, 1,7, -5,6])
		_p("415790", [-6,10, -3,13, -3,28], "161531")
		_p(ROSE, [4,12, 5,8, 4,18])
	else:
		_p("232d4a" if front else "171434", [-5,-2, 1,1, 6,-3, 7,1, 5,5, 6,28,
			4,30, 6,33, -5,33, -7,30, -5,27, -6,12], BLACK)
		_p("374368", [-5,2, -3,6, -4,23, -5,29, -6,14], "181939")
		_p("262344", [5,7, 6,28, 3,27])
		_p("47466a", [-6,28, 1,31, -6,30])


func _shoe(front: bool) -> void:
	if id == COURIER:
		_p(BLACK, [-4,-6, 2,-4, 4,0, 12,4, 10,5, 5,5, -1,2, -3,5, -4,5])
		_p("513651", [2,-3, 5,0, 10,3, 4,2])
		_p(ROSE, [7,2, 11,3, 12,4])
	else:
		_p(BLACK, [-5,-4, 4,-4, 8,0, 14,2, 15,5, 5,5, -1,4, -5,5])
		_p("394571", [5,-2, 13,2, 9,2, 3,1])
		_p("dda073" if front else "613255", [9,0, 13,1.6, 14,2.6, 10,1.8])
		if id == FAN or id == STUDENT:
			_p("dab0c5", [-5,3, 15,2, 15,5, -5,5])


func _arm(front: bool) -> void:
	_p(_coat if front else _dark, [-7,-3, 2,-5, 6,0, 5,24, 6,29, -1,34, -6,31, -5,28, -7,25],
		"ca8180" if front and id == COURIER else _dark)
	_p(_dark, [-7,-3, -3,2, 3,29, -3,25, -5,26], _dark if front else BLACK)
	_p("784368" if not front else "583755", [-5,20, 1,27, -5,25])
	_p(IVORY if id == COURIER and front else "5377a0", [2,-5, 6,0, 5,23, 4,3])
	if id == COURIER and front:
		_p(IVORY, [-7,-3, 2,-5, 6,0, 4,5, -7,2])
		_p("985157", [-7,2, 4,5, -7,4])


func _sleeve(front: bool) -> void:
	_p(_coat if front else _dark, [-5,-1, 0,-3, 5,-1, 6,6, 4,22, 6,27, -5,28, -6,17],
		"eec49d" if id == COURIER and front else _dark)
	_p(_dark if front else BLACK, [-5,-1, 0,3, -3,6, 2,7, -1,21, -5,26])
	_p("815275" if id == COURIER else "273654", [-6,4, 2,1, -4,7])
	_p(BLUE if id == BUYER else "dbc7b0", [5,-1, 6,6, 4,17, 4,4])
	if id == COURIER:
		_p("572137", [-6,20, 5,19, 6,22, -6,23])
		_p(GOLD, [0,20, 3,19, 3,22, 0,22])
	elif id == BUYER:
		_p("e5b85d", [-4,27, 4,26, 4,29, -4,30])
		_p(GOLD, [-3,22, -1,22, -1,24, -3,24])
	_p(BLACK, [-3,27, 3,27, 3,32, 1,35, -4,34])
	if not front and id == BUYER:
		# An open hand above the gold cuff reads as a signal against the cyan doors.
		_p(BLACK, [-3,28, 3,29, 4,33, 7,38, 5,38, 3,36, 3,42, 1,44,
			0,42, -2,44, -3,42, -4,43, -5,40, -5,35])
		_p("554674", [-3,30, -1,34, -2,42, -4,36])
		_p("b3d6fe", [-5,35, -5,40, -4,43, -4,37])


func _hand() -> void:
	_p("2d1531", [-5,-2, -1,-4, 4,-3, 6,-1, 3,3, -3,3, -5,1], BLACK)
	_p("ac6076", [-4,-2, -1,-4, 4,-3, 3,-2])
	_p("523357", [2,-1, 5,0, 5,1, 3,2, -1,1])


func _tails() -> void:
	# Origin at belt. The rear panel lags the stride in strong wind.
	if id == COURIER:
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
	else:
		var hem := 32. if id == BUYER else (48. if id == COMMUTER else 28.)
		_p(_dark, [-15,-1, 12,-3, 17,hem*.84, -2,hem, -26,hem-5], BLACK)
		_p(_coat, [-13,-3, 4,-6, 1,hem-6, -18,hem, -28,hem-4], _dark)
		_p(_dark, [-10,2, -11,hem-6, -25,hem-5])
		_p("5a6690", [-12,-3, -24,hem-5, -28,hem-4])
		_p("777598", [-15,7, -3,9, -15,10])
		if id == STUDENT:
			_p("c66977", [-18,hem-7, 15,hem-10, 12,hem-7, -22,hem-4])


func _ribbon() -> void:
	# Continuous folds; each vertex samples the same delayed wave on the wind.
	_p("ae083c", [0,0, -18,4, -41,13, -56,13, -70,20, -60,13, -48,8, -36,7, -2,-4])
	_p("ff2649", [-1,-4, -19,-7, -30,-1, -47,0, -61,-5, -82,3, -61,2,
		-44,9, -30,8, -18,1, -2,5], "bb033a")
	_p("ff7e57", [-1,-4, -19,-7, -30,-1, -45,1, -29,1, -17,-4])
	_p("ff4438", [-81,3, -61,-5, -45,1, -31,6, -48,5, -62,0])
	_p("770d36", [-45,1, -29,0, -17,-4, -31,7])
	_p("ffa966", [-60,-5, -47,0, -59,-3])


func _jacket() -> void:
	# Neck at -34, pelvis at +14.
	if id == COURIER:
		_p("28132c", [-12,-23, -6,-32, 6,-34, 13,-26, 18,-19, 10,2, -11,6])
		_p("ffedc4", [-15,-30, -7,-34, 11,-30, 17,-22, 16,-15, 11,2, -10,2], "d39989")
		_p("9b4962", [-13,-23, -4,-27, 8,-9, 10,0, -7,0])
		_p(IVORY, [-15,-30, -7,-35, 0,-31, 9,-9, -2,-19, -1,-24])
		_p("bd7580", [16,-25, 12,-17, 9,-10, 11,-27])
		_p("ffeabb", [8,-31, 14,-32, 18,-26, 15,-23, 9,-11])
		_p("57243c", [-12,-2, 11,-4, 12,2, -13,4])
		_p(GOLD, [4,-2, 10,-3, 10,1, 4,2])
		_p("732d41", [5,-1, 9,-2, 9,1, 5,1])
		_p("ff3448", [-12,-35, -3,-38, 11,-35, 12,-30, 7,-24, -6,-28], "840b2b")
		_p("ff734b", [-10,-35, -3,-38, 11,-35, 9,-32])
		_p("d91235", [-11,-35, 6,-29, 11,-29, 6,-26, -12,-32])
		_p("ffdaa7", [-7,-34, -1,-37, 9,-35])
		_p("ad2f34", [-10,-3, -6,2, -11,19, -11,6])
	else:
		_p(_coat, [-21,-29, -6,-35, 6,-35, 16,-31, 17,-16, 13,-6, 18,14,
			3,12, -16,15, -14,0], _dark)
		_p(_dark, [-20,-25, -3,-30, 10,2, 0,12, -15,16, -12,-6], BLACK)
		_p("2f4164" if id == BUYER else _coat, [-20,-29, -7,-33, -4,-29, 2,-8, -10,-22, -15,-23])
		if id == BUYER:
			_p("ef8116", [-8,-37, 4,-39, 12,-35, 10,-11, 0,-22], "ffca32")
			_p("ffce3c", [-8,-35, -6,-40, 11,-37, 12,-32, 2,-30])
			_p("fff171", [-5,-39, 10,-37, 11,-35])
			_p("cd5639", [1,-31, 11,-33, 11,-30, 7,-28])
			_p("293861", [-12,-40, -2,-36, 11,-8, -9,-24, -6,-27, -12,-28], "111431")
			_p(BLUE, [-12,-40, -2,-36, 8,-14, -4,-35])
			_p("131b36", [13,-35, 18,-31, 16,-20, 11,-7])
			_p("616b87", [13,-35, 18,-31, 16,-29])
			_p("e3b156", [10,-5, 12,-5, 12,-3, 10,-3])
			_p("a4765a", [10,3, 12,3, 12,5, 10,5])
		else:
			_p("e9a38a", [-7,-37, 11,-35, 10,-27, -4,-29])
			_p(_dark, [-11,-34, 7,-25, 13,-32, 10,-20])
			_p("5388a3", [-18,-28, -8,-34, -6,-30, -12,-30])
			if id == STUDENT or id == FAN:
				_p("160d2b", [-19,-26, -26,-21, -25,6, -21,11, -13,10, -15,-23])
				_p("815778", [-26,-21, -19,-26, -13,-21, -22,-21, -25,2])


func _head() -> void:
	# Entire profile is negative space, with light on hair and jaw only.
	_p(INK, [-6,2, -3,-10, 6,-9, 7,2, 3,5])
	_p(BLACK, [-9,-11, -7,-20, 4,-23, 9,-20, 10,-14, 10,-12, 12,-9,
		10,-9, 8,-3, 1,-5, -6,-5])
	_p("b56463", [10,-14, 10,-12, 12,-9, 10,-9, 8,-3, 7,-3, 10,-10])
	if id == COURIER or id == STUDENT:
		_p("28203f", [-12,-2, -11,-17, -8,-22, 0,-25, 7,-23, 11,-19, 13,-13, 9,-15,
			8,-12, 6,-16, 4,-5, 2,-1, 2,-7, -3,-1, -9,-3, -14,0], "060618")
		_p("403259", [-12,-7, -11,-17, -7,-22, 2,-24, -4,-18, -7,-8, -7,-15])
		_p("995578", [-11,-16, -8,-22, 0,-25, 7,-23, 0,-23, -6,-20])
		_p(ROSE, [0,-25, 7,-23, 11,-19, 12,-15, 7,-21])
		_p("656498", [-10,-15, -5,-18, -7,-15, -4,-16, -9,-13])
		_p("271333", [1,-11, 5,-12, 3,-8, 3,-5])
		_p(GOLD, [3,-8, 4,-5, 3,-3, 2,-5])
		if id == STUDENT:
			_p(BLACK, [-9,-20, -17,-21, -21,-12, -20,2, -23,8, -15,1, -13,-14])
	else:
		_p("172343", [-8,-4, -11,-12, -11,-20, -15,-23, -6,-22, -4,-25,
			-2,-23, 9,-25, 14,-20, 12,-14, 9,-17, 5,-16, 4,-10, 1,-13, -1,-10, -5,-5], BLACK)
		_p("3d5485", [-13,-22, -4,-20, 8,-24, -2,-18, -8,-17])
		_p("755378", [7,-25, 14,-20, 13,-17, 10,-21])
		_p("3b3559", [-11,-19, -7,-15, -8,-8, -10,-13])
		_p("9d7086", [0,-11, 2,-13, 3,-12, 1,-9])
		if id == FAN or id == CHEF:
			_p(_coat, [-13,-14, -8,-24, 0,-27, 8,-25, 12,-20, 19,-18], _dark)
			_p("ae5478", [-12,-14, 8,-20, 19,-18, 10,-17])


func _vinyl() -> void:
	var stripe := ["99ddff", "ff649a", "b7a0ff", "ffd490"][id - COMMUTER] as String
	var crown := Vector2(0, -84)
	# Slight off-axis view. The rear rim is visible through the clear PVC.
	_p("071332", [-1,-88, 1,-88, 1,9, -3,14, -7,12, -8,8, -6,8, -5,10, -2,10, -1,8])
	_p("b0d7ef", [-.8,-82, 0,-82, 0,-2, -.8,-2])
	_p("b5d6ff4d", [-59,-43, -33,-49, -14,-48, 9,-50, 23,-48, 39,-49, 59,-43, 37,-47,
		17,-46, -2,-48, -24,-46, -36,-47])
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
	_p(stripe + "ae", [-59,-43, -55,-57, -44,-69, -29,-78, -17,-82, 0,-84, 17,-82,
		29,-78, 44,-69, 55,-57, 59,-43, 52,-57, 42,-68, 28,-76, 15,-80,
		0,-82, -16,-80, -29,-76, -43,-67, -54,-55])
	# Front edge catches the moving shop signs. Each rib bows independently.
	for tip in [-59., -34., -4., 31., 59.]:
		var rib := Vector2(tip, -36 - pow(absf(tip) / 59., 2.) * 7.)
		var previous := crown
		for j in range(1, 9):
			var u := float(j) / 8.
			var point := Vector2(rib.x * sin(u * PI * .5), lerpf(crown.y, rib.y, 1. - cos(u * PI * .5)))
			_line("e2faffbe", previous, point, .69)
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
	_p("ff3a22", [-18,-5, 15,-5, 15,11, -18,11], "b3101e")
	_p("ff884757", [-16,-5, -6,-5, -15,10, -18,10, -18,-1])
	_p("ffb64d", [-2,-3, 4,3, -2,9, -8,3])
	_p("b0161c", [-2,-1, 2,3, -2,7, -6,3])
	_p("ffd077", [-2,1, 0,3, -2,5, -4,3])
	for x in [-15., 11.]:
		_p("692423", [x-3,-12, x+3,-12, x+3,-3, x-3,-3])
		_p("fff8ba", [x-2,-13, x+2,-13, x+2,-4, x-2,-4], "ea7026")
		_p("fff9c3", [x-2,-8, x+2,-8, x+2,-6, x-2,-6])
		_p("6e1524", [x-1,-11, x+1,-11, x+1,-9, x-1,-9])
	for x in [-21., 17.]:
		_p("fffcc7", [x-2,8, x+2,10, x+4,14, x-2,14], "c26e36")
		_p("fffad3", [x-2,-11, x+1,-12, x,-8, x-2,-8], "dc8132")
	_p(GOLD, [19,-8, 20,-7, 20,11, 19,12])
