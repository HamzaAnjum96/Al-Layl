extends RefCounted
## Each piece is cut once, in its own bone coordinates. Picking uses
## these identical triangles in the final animated pose.
enum { LADY, PORTER, READER }
enum {
	FAR_LEG,
	FAR_SHIN,
	FAR_SHOE,
	LEG,
	SHIN,
	SHOE,
	FAR_HEEL,
	HEEL,
	FAR_ARM,
	FAR_CUFF,
	HEM,
	SCARF,
	TORSO,
	CHIGNON,
	HEAD,
	PROFILE,
	CROWN,
	BRIM,
	ARM,
	CUFF,
	OBJECT,
	HAND,
	FINGERS,
	COUNT
}
const NAVY := "07081c"
const PURPLE := "28172d"
const GOLD := "ffd28b"
const RIM := "ffae68"
const SLATE := "526496"
var person: int
var vertices: Array[PackedVector2Array] = []
var tint := PackedColorArray()
var edges := PackedVector2Array()
var index := PackedInt32Array()
var prop_first: int
var prop_limit: int
var _slot: int
var _total := 0


func _init(who: int, leaf := -1) -> void:
	person = who
	vertices.resize(COUNT)
	for i in COUNT:
		vertices[i] = PackedVector2Array()
	if leaf >= 0:
		_slot = OBJECT
		_insert(leaf)
		return
	# Every piece is emitted in painter's order.
	for piece in COUNT:
		_slot = piece
		match piece:
			FAR_LEG, LEG:
				_leg(piece == LEG)
			FAR_SHIN, SHIN:
				_shin(piece == SHIN)
			FAR_SHOE, SHOE:
				_shoe(piece == SHOE)
			FAR_HEEL, HEEL:
				_p(NAVY, [-2.3, -2, 1.6, -2, 2.4, .5, 2.4, 2.6, -2.5, 2.6])
			FAR_ARM, ARM:
				_sleeve(piece == ARM)
			FAR_CUFF, CUFF:
				_cuff(piece == CUFF)
			HEM:
				_hem()
			TORSO:
				_coat()
			CHIGNON:
				if who == LADY:
					_chignon()
			HEAD:
				# A complete skull behind the moving cheek keeps the silhouette
				# solid when the head faces straight towards the street.
				_p(NAVY, [-7, -11, 0, -15, 6, -12, 6, -6, 4, 0, 0, 3, -5, 1, -6, -4])
				_p("15132e", [-7, -10, 3, -13, 1, -9, -2, -6, -1, -2, -5, -1])
			PROFILE:
				_profile()
			CROWN:
				_crown()
			BRIM:
				if who == PORTER:
					_p("15102c", [-9, -10, 13, -13, 10, -10, 1, -8, -8, -8])
					_p("e88d42", [4, -12, 13, -13, 10, -12])
			SCARF:
				if who == LADY:
					_ribbon()
			OBJECT:
				prop_first = index.size()
				if who == LADY:
					_umbrella()
				elif who == PORTER:
					_trunk()
				else:
					_gazette()
				prop_limit = index.size()
			HAND:
				_glove()
			FINGERS:
				# Two tapered gloved fingers sharing the palm pivot.
				_p(NAVY, [-2., 1., 2., 1., 1.7, 6., .65, 6.6, .14, 3., -.6, 7., -1.6, 6.5])
				_p("ec9a69", [1.36, 1.6, 2., 1., 1.7, 6., 1.25, 5.7])


func _p(hue: String, points: Array, low: String = "") -> void:
	var poly := PackedVector2Array()
	var left := INF
	var right := -INF
	var top := INF
	var bottom := -INF
	for i in range(0, points.size(), 2):
		var pt := Vector2(points[i], points[i + 1])
		poly.append(pt)
		left = minf(left, pt.x)
		right = maxf(right, pt.x)
		top = minf(top, pt.y)
		bottom = maxf(bottom, pt.y)
	var local := Geometry2D.triangulate_polygon(poly)
	assert(not local.is_empty(), "Invalid cut " + str(points))
	for i in local:
		index.append(i + _total)
	var first := Color(hue)
	var last := first if low.is_empty() else Color(low)
	# The vertex UV carries the finish with the brush gradient. Both
	# the figure and its reflection can use one draw call each.
	var finish := 0
	if _slot == OBJECT:
		finish = 1 + person
	elif _slot >= CHIGNON and _slot <= BRIM:
		finish = 4
	elif _slot == SCARF:
		finish = 5
	elif _slot == TORSO or _slot == HEM:
		finish = 6
	elif _slot == CUFF or _slot == ARM:
		finish = 7
	for pt in poly:
		var height := (pt.y - top) / maxf(.01, bottom - top)
		var side := 2. * (pt.x - left) / maxf(.01, right - left) - 1.
		if _slot == SCARF:
			# Ribbon strips are joined. Only the tapered tip catches an edge light.
			side = smoothstep(56., 82., -pt.x)
		edges.append(Vector2(side, height + 2. * finish))
		tint.append(first.lerp(last, height))
	vertices[_slot].append_array(poly)
	_total += poly.size()


func _glove() -> void:
	# Separate the fingertips from the dark sleeve on the folded paper
	# and the valise. The umbrella grip is wrapped around the shaft.
	if person == READER:
		_p(
			NAVY,
			[-5., -1., -2., -2., -4., -3., -1., -3.8, 2., -2., 4., -2., 3.8, 2.2, 0., 3., -4., 2.]
		)
		_p("51425b", [-5., -1., -2., -2., .5, 0., -4., 0.])
		_p("ca8d6b", [-4., -3., -1., -3.8, 1., -2., -2., -3.])
		_p("725464", [-4., 1., -1., 1., -4., 1.6])
	elif person == PORTER:
		_p("100b20", [-4, -2, 1, -3, 4, -1, 4, 2.3, 1, 3.2, -3, 2, -4, .6])
		_p("69304c", [-3, -2, 1, -3, 4, -1, 0, -1, -3, 1])
		_p("ffc777", [-2, -2.6, 1, -3, 4, -1.1, 1, -2.2])
		for x in [-1., 1., 3.]:
			_p("b66a54", [x, -.2, x + .43, 2.4, x - .31, 2.4])
	else:
		_p(NAVY, [-3, -2, -.3, -3, 3, -2.6, 4, -.9, 3, 2, 0, 3, -3, 2])
		_p("82506a", [-2, -2, .3, -3, 3, -2, 3, -1.2, .4, -1.5, -1, 0])
		_p(GOLD, [3, -2.4, 4, -1.1, 3.5, .6, 3, -.1])
		_p("bc6d62", [.6, 1, 3., .3, 2.5, 1.2])


func _pin(hue: String, x: float, y: float, r: float) -> void:
	_p(
		hue,
		[
			x - r,
			y,
			x - .65 * r,
			y - r,
			x + .65 * r,
			y - r,
			x + r,
			y,
			x + .65 * r,
			y + r,
			x - .65 * r,
			y + r
		]
	)


func _leg(near: bool) -> void:
	if person == LADY:
		_p(NAVY, [-5, -3, 6, -3, 2.8, 27, -3, 28])
		_p("593352" if near else "302547", [-4, -2, 4, -1, 1, 26, -2, 24])
		_p(RIM, [5, -2, 6, -2, 2.8, 26, 2.1, 26])
	else:
		_p("181732" if near else NAVY, [-6, -3, 7, -2, 4, 27, -5, 28])
		_p("34345a" if near else "14122d", [-2, 4, 3, 3, 0, 21, 3, 26, -3, 24])
		_p("a65c50" if person == PORTER else "8c5a53", [6, -1, 7, -1, 4, 26, 3, 25])


func _shin(near: bool) -> void:
	if person == LADY:
		_p(NAVY, [-3, -2, 3, -2, 1, 24, -1.6, 24, -4, 11])
		_p("392044" if near else "231c38", [-2.8, 0, 1.7, 1, -1.6, 20, -3.3, 11])
		_p(RIM, [2, 1, 3, -2, 1, 23, .6, 20])
	else:
		_p("22203b" if near else NAVY, [-4.8, -1, 4, -2, 3, 19, 4, 23, -4, 24, -5.7, 22])
		_p(NAVY, [-4, -1, 1, 1, -1, 16, 3, 20, -4, 22])
		_p("86574e", [3, -1, 4, -2, 3, 19, 2.1, 19])
		_p("484065", [-5.7, 22, 0, 19, -2, 21, 4, 23, -4, 24])


func _shoe(near: bool) -> void:
	if person == LADY:
		_p(NAVY, [-2, -3, 1.5, -2, 4, 1, 8.5, 2, 9, 3, -.5, 3, -1.5, 1, -2.1, 3, -3, 3, -3, -1])
		_p(RIM, [2, 0, 4, 1, 8.5, 2, 5, 2])
	else:
		_p(NAVY, [-4, -2, 3, -3, 5, 0, 10, 1, 11, 3, -4, 3])
		_p("7d4d49" if near else "323756", [3, -1, 5, 0, 10, 1, 6, 1.4])
		_p(RIM, [-4, 2.5, 11, 2.4, 11, 3, -4, 3])


func _sleeve(near: bool) -> void:
	var hue: String = ["ffe7cc", "a11731", "304169"][person]
	var dark: String = ["986374", "471025", "11172e"][person]
	_p(hue if near else dark, [-4, -3, 2, -4, 5, 1, 3.8, 19, -3.7, 18, -5, 10], dark)
	_p(["c18786", "721730", "1d2848"][person], [-3.9, 0, -1.6, 1, .7, 12, 2, 16, -3, 17, -5, 10])
	_p("fff8dc" if person == LADY else "f59b59", [1, -3, 2, -4, 5, 1, 4.5, 7, 3, 2])
	_p(["fff3cd", "cc3140", "526790"][person], [2, 9, 4, 6, 3.7, 14, 1.5, 12, -2, 15])
	_p(["ac6d7c", "43102b", "181930"][person], [-4, 16, 3.8, 13, -2, 16, 3, 16, -3, 18])


func _cuff(near: bool) -> void:
	var hue: String = ["fff2d4", "b52533", "334675"][person]
	var low: String = ["af7480", "630e29", "151b39"][person]
	_p(hue if near else low, [-3.6, -2, 3.7, -2, 3, 14, -3, 14], low)
	_p(low, [-3.6, -2, -.5, 0, -2, 3, 1, 4, -.6, 13, -3, 14])
	_p(RIM, [3, 1, 3.6, -2, 3, 14, 2, 12])
	_p("ffd08a" if person == PORTER else "ffe9c6", [-3, 12, 3, 11.8, 3, 14, -3, 14])
	if person == READER and near:
		# Deco tank watch, leather strap, stepped bezel and two hands.
		_p("29132a", [-3.4, 8., 3.5, 8., 3.35, 12., -3.1, 12.])
		_p("bd7250", [-3.3, 8.1, 3.5, 8., 3.5, 8.7, -3., 8.55])
		_p("98573a", [-2.8, 7.2, 2.8, 7.2, 2.8, 12.8, -2.8, 12.8])
		_p("ffda86", [-2.4, 7., 2.5, 7., 2.5, 12.4, -2.4, 12.4], "d69151")
		_p("382742", [-1.85, 7.7, 1.85, 7.7, 1.85, 11.85, -1.85, 11.85])
		_p("ffedba", [.1, 8., .6, 10., -1.5, 10.9, -.15, 9.8])
		_p("ffface", [2., 7., 2.6, 7., 2.5, 11.8, 1.92, 9.45])
	if person == LADY and near:
		# A short storm tab fastened with a dark horn button.
		_p("864354", [-3.2, 8, 2.9, 7.9, 3., 10.3, -3., 10.8])
		_p("ffbf84", [-3., 8., 3., 7.8, 1., 9., -2.8, 10.])
		_pin("52192e", .4, 9.25, .86)
	if person == PORTER:
		_p(RIM, [-3, 9, 3, 8.8, 3, 10, -3, 10])
	if not near:
		_p(NAVY, [-2, 14, 2, 14, 3, 18, -2, 19, -3, 16])


func _hem() -> void:
	match person:
		LADY:
			# Asymmetric flared skirt and the windward lining.
			_p("71334a", [-9, -11, 7, -8, 16, 25, -14, 26, -28, 17])
			_p(
				"e2a385",
				[-6, -11, 7, -9, 14, 9, 18, 22, 5, 25, 1, 10, -7, 22, -23, 28, -31, 18],
				"ffdfb1"
			)
			_p("b5626c", [-8, -9, 0, -7, -10, 14, -23, 28, -30, 18])
			_p("69415e", [-21, 23, -4, -8, -8, 10])
			_p("fff0d3", [-6, -8, 2, -7, 0, 12, -8, 23, -26, 29, -22, 23, -29, 20, -14, 11])
			_p("d99388", [-7, -3, -4, 12, -20, 23, -13, 16])
			_p("fff6d6", [4, -8, 7, -8, 11, 3, 18, 22, 13, 20])
			_p("ffd391", [-29, 20, -20, 13, -7, -1, -23, 19])
			_p("a84f4e", [1, -3, 5, 23, 2, 17])
			_p("ffeecc", [-11, 13, -17, 25, -30, 28, -20, 23])
			_p("84404f", [-7, 23, -9, 26, -24, 28])
			# Overlap the lining with the pleated front. The trailing
			# belt has a dark underside that reads against the silk.
			_p("c55149", [3, -6, 7, 23, 4, 24, 1, 11], "8e2345")
			_p("ffe2af", [1, -6, 4, 8, 8, 21, 13, 20, 6, 25, 2, 15])
			_p("e39770", [-4,-6,-6,6,-17,18,-9,6])
			_p("6c2040", [-7,-10,-13,-6,-25,-4,-26,-1,-12,-3,-5,-8])
			_p("ba523a", [-7,-9,-12,-7,-25,-4,-19,-4,-10,-6])
		PORTER:
			_p("831427", [-10, -12, 9, -12, 12, 11, -13, 14], "4b112e")
			_p("b42637", [-7, -10, 0, -9, -2, 12, -13, 14])
			_p("c97b41", [-13, 13, 12, 10, 12, 11, -13, 14])
			_p(NAVY, [2, -1, 6, 12, 4, 12])
			_p("f37357", [-11, 2, -2, -1, -3, .4, -12, 3.3])
			_p("56132a", [-11, 3, -2, .2, -4, 3, -10, 5])
		READER:
			_p("131631", [-10, -15, 10, -14, 21, 28, -13, 26])
			_p("233658", [-9, -7, 6, -14, 8, 25, -17, 27], "19203f")
			_p("3b4b73", [-3, -7, 6, -13, 6, 16, 9, 26, -9, 27])
			_p("46587d", [9, -10, 16, 11, 20, 27, 13, 25])
			_p("e99865", [-9, -7, -16.8, 27, -18, 28, -13, 6])
			_p("070c26", [-9, 9, -5, 8, -11, 26, -15, 27])
			_p("172441", [0, 14, 4, -7, 3, 17, 8, 26, 4, 24])
			_p("b57660", [-17, 26, 6, 25, -6, 26.8, -17, 27])
			_p("536d90", [3, -4, 12, 6, 12, 8, 4, 1])
			_p("15213b", [3, -2, 12, 7, 11, 10, 4, 2])
			_p("bd7e64", [-9., -8., -5., -1., -7., -1.])
			_p("131831", [-4., -8., -2., 22., -1., -7.])
			for y in [8., 15.]:
				_pin("df9b64", -6., y, .72)


func _coat() -> void:
	_p(NAVY, [-4, -39, 4, -40, 4, -31, 1, -24, -6, -29])
	match person:
		LADY:
			_p(
				"f5b48e",
				[-10, -31, -4, -34, 3, -33, 12, -28, 8, -10, 3, -5, -7, -9, -13, -26],
				"fff0d6"
			)
			_p("914458", [-12, -28, -7, -23, -5, -19, 3, -12, 7, -10, -6, -9])
			_p("fffade", [-4, -32, 4, -34, 12, -28, 9, -17, 8, -9, 6, -10, 1, -25])
			_p("ca7267", [1, -28, 10, -19, 6, -18, 9, -9])
			_p("4f1b37", [-8, -11, 8, -13, 8, -10, -8, -7])
			_p(GOLD, [3, -13, 7, -13, 7, -10, 3, -10])
			_p(PURPLE, [4, -12, 6, -12, 6, -11, 4, -11])
			_p("fff6dc", [-12, -25, -6, -33, 3, -26, 1, -26, 6, -18, -4, -23])
			_p("ad5560", [-6, -33, 0, -35, 5, -34, 8, -31, 2, -26, -4, -27])
			_p("df1b39", [-11, -32, -2, -35, 6, -34, 8, -32, -5, -28])
			_p("ff754b", [-3, -34, 6, -34, 8, -32, 0, -32])
			_p("fcceb5", [-3, -8, -8, 1, -21, -4, -16, -5, -8, -10])
			_p("b96f6b", [-4, -9, -9, -4, -21, -4, -8, -7])
		PORTER:
			_p("b62732", [-12, -30, -4, -35, 5, -34, 12, -29, 10, -6, -11, -5], "76112a")
			_p("63112c", [-12, -30, -6, -27, -1, -6, -10, -5])
			_p("ed5640", [3, -34, 12, -29, 10, -6, 7, -12])
			_p(GOLD, [1, -35, 6, -35, 10, -31, 6, -30, -4, -32])
			_p("921d32", [-4, -36, 4, -37, 6, -33, -3, -33])
			_p(GOLD, [-4, -37, 4, -38, 5, -37, -4, -36])
			_p("54102b", [-10, -8, 10, -10, 10, -6, -10, -4])
			_p(GOLD, [-10, -8, 10, -10, 10, -9, -10, -7])
			_p("ffb055", [-10, -5, 10, -7, 10, -6, -10, -4])
			_p("eaa963", [1, -10, 7, -10, 7, -6, 1, -6])
			_p("67244a", [2, -9, 6, -9, 6, -7, 2, -7])
			for i in 4:
				for x in [1., 7.]:
					_pin(GOLD, x, -27. + i * 4.8, .83)
			_p(GOLD, [-12, -30, -5, -35, -2, -33, -6, -30, -12, -28])
			_p("5c152a", [3., -32., 4.4, -31., 4.2, -11., 3.6, -12.])
			_p("f8ae66", [3., -32., 3.7, -31., 3.9, -11., 3.4, -12.])
			_p("77132c", [-6., -19., -1., -31., -4., -11.])
			_p("fe9460", [-4., -29., 2., -31., 1.5, -29., -4., -28.])
			for y in [-27., -22.2, -17.4, -12.6]:
				_p("f5a85a", [1., y, 7., y - .46, 7., y + .23, 1., y + .44])
			_pin("fff3b5", 9.7, -31., 1.06)
			# Braided shoulder cord against the dark side of the tunic.
			_p("4c1130", [-11,-26,-8,-22,-5,-22,-2,-29,-3,-22,-8,-20])
			_p(GOLD, [-11,-28,-8,-24,-5,-24,-2,-30,-4,-23,-8,-23])
			_p("ee7945", [-11,-26,-8,-22,-5,-22,-2,-28,-4,-21,-8,-21])
		READER:
			_p("2b4161", [-13, -28, -3, -34, 5, -34, 13, -29, 9, -9, -9, -6], "18243e")
			_p("45618a", [-8, -29, -3, -34, 7, -34, 9, -30, 2, -15, -2, -8, -6, -14])
			_p("ffe3c5", [-9, -29, -5, -34, 3, -32, -5, -21])
			_p(NAVY, [-5, -32, -2, -29, -6, -21, -7, -25])
			_p(
				"192849",
				[
					-11,
					-26,
					-4,
					-33,
					-9,
					-26,
					-4,
					-20,
					-3,
					-24,
					-3,
					-30,
					4,
					-33,
					2,
					-24,
					-2,
					-12,
					-8,
					-11
				]
			)
			_p("7790a8", [4, -33, 8, -31, 4, -22, 2, -23, -3, -14])
			_p("ffb275", [-13, -29, -3, -35, 4, -35, 8, -31, 2, -33, -6, -32, -12, -26])
			_p("f5aa6f", [-13, -27, -10, -31, -12, -25, -10, -19])
			_p("273654", [-12, -11, 10, -10, 10, -6, -12, -7])
			_p("bd845b", [-6, -11, 0, -11, 0, -8, -6, -8])
			for y in [-16., -6., 1.]:
				_pin("d79767", -7., y, .83)
			_p("687798", [2, -7, 13, -6, 14, -4, 4, -5])
			_p("151e3a", [1, -7, 5, -7, 5, -4, 1, -4])
			_p("d38f59", [1, -7, 5, -7, 5, -6.2, 1, -6.2])
			_pin("ffb960", 9., -5.2, .78)
			_p("ebc085", [6, -34, 10, -31, 5, -25, 8, -31])


func _chignon() -> void:
	_p("44132b", [-15, -4, -9, -14, -6, -9, -6, -2, -14, 1, -19, -1])
	_p("a9373e", [-16, -3, -13, -9, -8, -11, -14, -4])
	_p("340d2d", [-16., -3., -19., -5., -18., -9., -15., -10., -11., -7.])
	_p("cd3a41", [-19., -5., -18., -9., -15., -10., -17., -8.])
	_p("ac4350", [-12., -5., -10., -10., -4., -13., -8., -9., -9., -4.])


func _profile() -> void:
	# Only the projecting cheek, nose and chin travel across the face.
	_p(NAVY, [-2, -11, 6, -12, 7, -7, 9, -4, 7, -3, 6, 1, 1, 1, -1, 4])
	_p("cc6b52", [6, -12, 7, -7, 9, -4, 7, -3, 8, -4, 6, -7])
	_p(RIM, [7, -3, 6, 1, 2, 1, 5, .2])


func _crown() -> void:
	match person:
		LADY:
			_p(
				"261026",
				[
					-9,
					-12,
					-5,
					-16,
					1,
					-17,
					7,
					-13,
					7,
					-10,
					2,
					-9,
					0,
					-6,
					-2,
					-7,
					-5,
					-1,
					-11,
					-2,
					-14,
					-9
				]
			)
			_p("6d233d", [-13, -9, -6, -16, 1, -17, 6, -14, -5, -13, -8, -9])
			_p("941730", [-10, -10, -6, -16, -1, -17, -6, -13, -9, -5])
			_p("ec5738", [-6, -15, 1, -17, 6, -14, 1, -15])
			_p("fe895f", [-4., -15., 2., -16., 6., -13., 2., -14.7])
			_pin("ffdb8a", -1., -3., 1.2)
			_pin("fff3bd", -1.3, -3.4, .52)
		PORTER:
			_p("321127", [-10, -16, 6, -18, 7, -10, -8, -8])
			_p("cd2335", [-10, -16, 6, -18, 7, -13, -8, -10])
			_p(GOLD, [-9, -16, 6, -18, 6, -17, -9, -15])
			_p(GOLD, [-8, -11, 7, -14, 7, -13, -8, -10])
			_p("7d1331", [-9., -15., -4., -16., -6., -13., -9., -12.])
			_p("ff8b55", [-1., -16., 5., -17., 6., -15., 3., -16.])
			_p("ffd074", [-9, -16, 0, -17, -4, -17.75, -10, -16.2])
			_pin("602338", 1.5, -15., 1.68)
			_pin(GOLD, 1.5, -15., 1.29)
			_pin("9f4b42", 1.5, -15., .64)
			_pin("ffe19d", 1., -15.25, .44)
		READER:
			_p("14243c", [-11, -10, -8, -20, 0, -22, 7, -20, 8, -10])
			_p("334769", [-9, -17, -8, -20, -2, -19, 4, -20, 7, -17, 7, -12, -1, -12])
			_p("eeac65", [-9, -20, 0, -22, 7, -20, 8, -14, 5, -19, 0, -20])
			_p("6c4452", [-10, -14, 7, -15, 8, -12, -10, -11])
			_p("030918", [-17, -10, -8, -12, 8, -13, 17, -11, 19, -9, 9, -9, -5, -8, -15, -8])
			_p("657495", [-17, -10, -8, -12, 9, -13, 16, -11, 8, -12, -6, -10])
			_p("ffd298", [5, -13, 12, -13, 19, -10, 13, -11])
			_p("875754", [-9.5, -14., 7., -15., 4., -14.3, -6., -13.4])
			_p("647694", [-8., -19., -2., -19., 4., -20., 0., -18., -6., -18.])
			_p("090e26", [-8., -17., -2., -19., 4., -19., 0., -17.7, -4., -17.])
			_p("b67b47", [-7., -14., -6., -14., -6., -12., -7., -12.])
			# Split crimson feather slipped under the band.
			_p("a02635", [-5,-14,-8,-16,-14,-23,-8,-21,-7,-18,-5,-18], "6a172d")
			_p("f98342", [-14,-23,-9,-22,-6,-19,-11,-21,-8,-17])
	if person == READER:
		vertices[CROWN] = Transform2D.FLIP_X * vertices[CROWN]


func _ribbon() -> void:
	# A pair of bias-cut silk streamers. Shared seam points at regular
	# intervals let the travelling wave bend the hem without tearing.
	for leaf in 2:
		var dark := ["52112f", "8b1134"][leaf] as String
		var red := ["931334", "e21e36"][leaf] as String
		var rim := ["e12b40", "ff7153"][leaf] as String
		var tip := 63. if leaf == 0 else 82.
		for i in 12:
			var a := i / 12.
			var b := (i + 1) / 12.
			var x0 := -tip * a
			var x1 := -tip * b
			var y0 := -1. - a * 2. if leaf == 0 else .5 + 2.6 * a
			var y1 := -1. - b * 2. if leaf == 0 else .5 + 2.6 * b
			var w0 := (5. if leaf == 0 else 8.) * (1. - .32 * a - .65 * smoothstep(.72, 1., a))
			var w1 := (5. if leaf == 0 else 8.) * (1. - .32 * b - .65 * smoothstep(.72, 1., b))
			if leaf == 0:
				w0 = -w0
				w1 = -w1
			var d0 := y0 + w0 * .21
			var d1 := y1 + w1 * .21
			var f0 := y0 + w0 * .72
			var f1 := y1 + w1 * .72
			_p(rim, [x0, y0, x1, y1, x1, d1, x0, d0])
			_p(red, [x0, d0, x1, d1, x1, f1, x0, f0])
			_p(dark, [x0, f0, x1, f1, x1, y1 + w1, x0, y0 + w0])


func _umbrella() -> void:
	# Varnished shaft, low crown, silk panels and moonlit rain-beading.
	_p("201227", [-1, -66, 1, -66, 1, 8, -1, 8])
	_p("fbc477", [.28, -54, .94, -54, .94, 9, .28, 9])
	_p("63203a", [-1.1, 5, 1, 5, .7, 10, -2, 13, -6, 12, -7, 9, -5, 9, -4, 11, -2, 11, -1, 9])
	_p(GOLD, [-1, 5, 1, 5, 1, 10, -2, 13, 0, 9])
	_p("fee186", [-.7, -58, .7, -65, 1, -59])
	_p(
		"431136",
		[
			-51,
			-34,
			-41,
			-47,
			-24,
			-56,
			-2,
			-60,
			20,
			-58,
			39,
			-50,
			51,
			-34,
			26,
			-37,
			10,
			-36,
			0,
			-33,
			-12,
			-36,
			-32,
			-37
		]
	)
	_p(
		"71082e",
		[
			-51,
			-35,
			-42,
			-47,
			-25,
			-56,
			-7,
			-60,
			12,
			-60,
			28,
			-55,
			42,
			-47,
			51,
			-35,
			35,
			-38,
			7,
			-42,
			-15,
			-42,
			-39,
			-38
		]
	)
	_p(
		"fa353b",
		[-29, -39, -23, -51, -12, -58, 0, -60, 8, -59, 16, -53, 23, -41, 14, -42, -7, -42],
		"9e0e36"
	)
	_p("870d34", [-50, -35, -42, -46, -25, -56, 0, -60, -22, -53, -34, -43, -38, -38], "cad1f9")
	_p("b3153a", [-36, -38, -32, -46, -20, -54, -5, -59, -20, -51, -28, -39])
	_p(
		"ee2535",
		[2, -60, 14, -59, 27, -55, 38, -49, 44, -41, 48, -36, 41, -37, 27, -41, 21, -48, 15, -55]
	)
	_p("ff6843", [11, -59, 27, -55, 39, -49, 50, -36, 45, -37, 35, -47])
	_p(
		"441136",
		[
			-50,
			-35,
			-39,
			-39,
			-25,
			-41,
			-9,
			-43,
			10,
			-43,
			30,
			-41,
			46,
			-37,
			51,
			-34,
			40,
			-36,
			14,
			-40,
			-7,
			-41,
			-23,
			-39
		]
	)
	_p(
		"ffc974",
		[
			-51,
			-35,
			-41,
			-47,
			-25,
			-56,
			-6,
			-60,
			12,
			-60,
			28,
			-55,
			40,
			-48,
			50,
			-36,
			39,
			-46,
			27,
			-54,
			11,
			-59,
			-6,
			-59,
			-24,
			-55,
			-40,
			-46
		]
	)
	_p("afa6ff", [-51, -35, -42, -47, -27, -55, -8, -59, -25, -54, -41, -45])
	_p("ffd397", [-51, -34, -29, -40, -12, -42, -28, -39, -50, -33])
	_p("fff7cf", [-10, -60, 10, -60, 18, -57, 4, -59, -8, -59])
	_p("fcac80", [4, -60, 13, -57, 20, -50, 24, -40, 21, -46, 17, -52])
	_p("fb7866", [-16, -53, -6, -59, -13, -53, -22, -43])
	for x in [-50., -29., 0., 26., 50.]:
		_pin("ffd99b", x, -33.6 if absf(x) > 47 or x == 0. else -36.6, .84)


func _trunk() -> void:
	_p("2e1629", [-5, 1, -4, -6, -2, -8, 6, -8, 7, -6, 8, 1, 5, 1, 5, -5, -2, -5, -3, 1])
	_p("fac379", [-6, 0, -5, -6, -3, -8, 5, -8, 6, -7, -3, -7, -4, -6, -4, 0])
	_p("1a1124", [-13, 0, 6, -1, 15, 2, 15, 35, 9, 37, -13, 35])
	_p("98402b", [-12, 0, 7, 0, 7, 35, -12, 34], "441631")
	_p("682433", [8, 1, 14, 3, 14, 34, 8, 35], "231327")
	_p("ed9950", [-12, 1, 6, -1, 15, 2, 8, 3])
	_p("ca693d", [-11, 4, 5, 4, 5, 5, -11, 5])
	_p("42132c", [-7, 2, -5, 1, -5, 34, -7, 34])
	_p("ffb458", [-7, 1, -6, 1, -6, 35, -7, 34])
	_p("f6954e", [4, 1, 5, 1, 5, 35, 4, 35])
	for y in [2., 32.]:
		for x in [-10., 5.]:
			_p("dda255", [x - 2, y - 1, x + 2, y - 1, x + 2, y + 2, x - 2, y + 2])
			_pin("80452b", x, y, .56)
	_p("eba156", [-11, 34, 7, 35, 14, 34, 8, 36, -12, 35])
	_p("ffe598", [-13, 0, -12, 1, -12, 33, -13, 34])
	_p("e6c399", [-1, 9, 4, 12, 1, 18, -3, 15])
	_p("9a4447", [0, 11, 3, 12, 1, 16, -1, 15])
	# Deep handle shadow, two catches, worn rounded corner and a
	# recessed strap all pick up the same moving entrance lights.
	_p("41142b", [-4, 2, 5, 2, 5, 3, -2, 4])
	_p("ac4838", [-4, 6, 2, 5, 2, 7, -4, 9])
	_p("64182f", [9, 5, 13, 5, 13, 29, 9, 32], "33162b")
	for x in [-6., 5.]:
		_p("361429", [x-1.8,4, x+1.7,4, x+1.7,8, x-1.8,8])
		_p("ffbd6e", [x-1.4,4, x+1.4,4, x+1.4,7, x-1.4,7])
		_p("7e3930", [x-.65,5, x+.7,5, x+.7,6.4, x-.65,6.4])
	_p("d77944", [-11,28,-4,32,-8,32,-11,31])
	_p("f8a04c", [9,31,14,29,14,34,10,35])


func _gazette() -> void:
	_p("ab7555", [-43, -24, -17, -21, -8, -23, 0, -2, -3, 9, -21, 6, -37, 4])
	_p("ffe7bf", [-41, -25, -24, -21, -17, 6, -33, 2], "c38873")
	_p("d6935a", [-25, -21, -7, -26, 0, -1, -2, 8, -18, 6], "ffd69e")
	# Folded broadsheet. Both leaves have their own perspective so the
	# sightline catches an ivory ridge with a thin dark return.
	_p("3b2530", [-40, -23, -25, -19.8, -24, -15.5, -39, -19.])
	_p("793c38", [-23, -20, -7, -25, -6, -20, -22, -15.])
	for k in 6:
		var x := -38.6 + 2.15 * k
		var y := -22. + .46 * k
		_p("f8d8a1", [x, y, x + 1.69, y + .3, x + 2., y + 2.6, x + .7, y + 2.4])
	# The evening edition carries the same small diamond as the hotel.
	_p("fbd298", [-20., -18.8, -15., -20.3, -14.6, -18.8, -19.6, -17.3])
	_p("fbd298", [-14., -20.7, -12.8, -22.3, -11., -21.3, -12.3, -19.6])
	_p("e8be86", [-11., -21.9, -8., -23., -7.7, -21.5, -10.7, -20.5])
	# Silhouette of a distant tower over a dark river.
	_p("402439", [-21, -13.5, -7, -17.7, -5.9, -8., -18.7, -4.6])
	_p(
		"db966d",
		[
			-20,
			-13.,
			-7.6,
			-17.,
			-7.5,
			-13.,
			-9.,
			-11.,
			-10.,
			-14.,
			-11.5,
			-14.,
			-13.,
			-9.,
			-17.,
			-11.,
			-19.,
			-8.
		]
	)
	_p("eeb489", [-15., -11., -14.5, -16., -13.4, -12.])
	_p("d7a279", [-17., -6.7, -7.6, -10., -9.1, -8.9, -14.7, -7.4])
	for k in 8:
		var x := k * .66
		var y := k * 2.12
		_p("7e4a47", [x - 38., y - 17., x - 32., y - 15.4, x - 32., y - 14.7, x - 38., y - 16.22])
		_p(
			"994d43",
			[x - 30.6, y - 15.3, x - 25.8, y - 14.1, x - 25.7, y - 13.3, x - 30.5, y - 14.6]
		)
	for k in 4:
		var x := k * .54
		var y := k * 2.05
		_p("754043", [x - 18., y - 3.3, x - 5., y - 6.6, x - 5., y - 5.6, x - 18., y - 2.4])
	_p("925743", [-25, -21, -23, -21, -16., 6., -18.5, 6.])
	_p("fff3cc", [-25, -21, -7, -26, -8, -25, -23, -20, -17, 6])
	_p("fff6ca", [-41, -25, -40, -25, -33, 2, -35, 2])
	_p("6e3c3e", [-42, -25, -41, -25, -34.8, 2.1, -35.7, 1.6])
	_p("fff0bd", [-8., -26., -6., -26., 0., -4., -1., -5.])
	_p("fae5b3", [-15., 5., -3., 4., -2., 8., -8., 7.])
	_p("99574a", [-7., 4., -3., 3.6, -3., 5.5])


# Loose newspaper inserts. Separate strips along the long axis let the
# type follow the curl. Use a deckled return edge and a turned-down ear.
func _insert(leaf: int) -> void:
	for n in 5:
		var x := -15. + 6. * n
		var top := -10. + .68 * absf(n - 2)
		var edge := -10. + .68 * absf(n - 1)
		if n == 4:
			edge += 2.3
		var y := 9. - .5 * (n % 2)
		_p("ffefcb", [x, top, x + 6., edge, x + 6., 17.5 - y, x, y], "c18469")
		_p("fff5db", [x, top, x + 6., edge, x + 6., edge + .74, x, top + .74])
		if n == 4:
			_p("955449", [9, top, 15, edge, 10, edge + 1.])
			_p("eeb979", [9, top, 15, edge, 10, edge])
		var left := x + 1.
		var right := x + 5.6
		if n == 4:
			right -= .85
		var first := -3. if n < 4 else -4.
		if n < 4:
			_p("6a3237", [x + .7, -7., x + 6., -7., x + 6., -4.3, x + .7, -4.3])
		if (leaf == 0 and n in [1, 2]) or (leaf == 1 and n == 3):
			_p("502d36", [left, -3., right, -3., right, 3., left, 3.])
			_p("d99564", [left, 3., right - 2., -2.5, right, 2., right, 3.])
			first = 4.
		while first < 7.:
			_p("8f5145", [left, first, right, first, right, first + .74, left, first + .74])
			first += 2.05
