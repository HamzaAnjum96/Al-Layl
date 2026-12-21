extends "res://src/ink.gd"
## A cut-paper resident, anchored at the shoe line. The outer cuts form
## both the stencil and the picking surface, even in a moving window.
## All motions are sampled from the scene clock, with no process timer.
enum {
	R_THIGH,
	R_SHIN,
	L_THIGH,
	L_SHIN,
	R_SLEEVE,
	R_CUFF,
	R_HAND,
	COAT,
	HEAD,
	L_SLEEVE,
	L_CUFF,
	L_HAND,
	JOINTS
}
enum { INK, NEAR, FAR, SILK, SEAM, LIGHT, JEWEL, METAL, WHITE, LINEN, FOLD, RIM }
enum {
	VIOLINIST,
	READER,
	CAMERA,
	STARLET,
	PORTER,
	HORN,
	DIVA,
	CLERK,
	EDITOR,
	DANCER,
	USHER,
	TROUPE,
	SMOKER,
	GUARD
}
const DARK := Color("08081a")
const PALE := Color("ffebba")
const Prop := preload("res://missions/new_york/hand_props.gd")
const CUTS := [0.94, 0.99, 0.96, 1., 0.93, 1., 0.98, 0.99, 1., .94, .97, .95, 1., 1.]
const DYES := [
	Color("972244"),
	Color("355590"),
	Color("278f97"),
	Color("b8464a"),
	Color("99364b"),
	Color("5364b3"),
	Color("6e4bb1"),
	Color("427495"),
	Color("7a6462"),
	Color("23818a"),
	Color("405279"),
	Color("456d79"),
	Color("354883"),
	Color("4b4864")
]

var _look := SMOKER
var _study := false
var _dress := false
var _offset := 0.
var _group := 0
var _count := 0
var _paint := -1
var _cuts: Array[PackedVector2Array] = []
var _collision: Array[Array] = []
var _indices := PackedInt32Array()
# One palette colour index per vertex. Joints retain their original outlines
# for inverse picking, independent of highlight and fill colours.
var _palette := PackedByteArray()
var _shade := PackedColorArray()
var _joint: Array[Transform2D] = []
var _reflect := Transform2D.IDENTITY
var _time := 0.
var _action := ""
var _progress := 0.
var _activity := 0.
var _tip := Vector2.ZERO
var _spark := Vector2.ZERO
# Indices of the silk in the coat stencil. The knot stays at the throat,
# the pin holds the middle and only the end swings against the shirt.
var _silk_start := 0
var _silk_end := 0
var _swing := 0.
var _match := 0.
# Four tapered fingers unfolding from the near hand. Use the same
# polygon for contact, even while the lit hand covers the cigarette.
const PALM := [-1.05, .1, -1.85, 3.6, -1.62, 5.92, -1.22, 6.1,
		-.89, 4.7, -.8, 7.07, -.23, 7.34, .06, 5.52, .41, 7.9,
		1.03, 7.46, .99, 5.01, 1.7, 6.95, 2.15, 6.48, 1.46, 3.65,
		2.34, 4.02, 2.76, 3.69, 1.54, 1.64, .9, .13]
var _shield := 0.
var _last_shield := 0.
var _breath := 0.
var draft := 0.
var _puff := 0.
var _drag_cycle := 0.
var sash_height := 0.
var sash_offset := Vector2.ZERO
var answering := false
const KNUCKLES := [-3.65, .8, -2.2, -1.35, -.6, -1.94, 1.4, -1.53, 1.69, 1.4, -.2, 2.7, -2.8, 2.47]
const Phone := preload("res://missions/new_york/desk_phone.gd")
const GRIP := Vector2(2.6, -.4)
const DOCK := .21
const RELEASE := .41
var _fallen_at := -INF
var _struck_end := 0.
var _fallen_from := Transform2D.IDENTITY
var _return_at := -INF
var _return_lift := 0.
var _return_grip := Vector2.ZERO
var _pickup := 0.
var telephone_offset := Vector2.ZERO
var telephone_power := true
var _drag_at := -INF
var _last_pose := -INF
var _blend_time := .19
var _uncurl_time := .12
var _guard_weight := 0.
var _last_guard := 0.
var _last_shoulder := 0.
var _last_body := Transform2D.IDENTITY
var _last_angle := 0.
var _last_left := Transform2D.IDENTITY
var _last_right := Transform2D.IDENTITY
var _fiddle := Transform2D.IDENTITY
var _fingerboard := Vector2.ZERO
var _bow := Transform2D.IDENTITY
var _accent := 0.
var _cover := 0.
var _lid := Transform2D.IDENTITY
var _inspect := 0.
var _grasp := 0.
var _rouge := 0.
var _hat := false
var _instrument := false
var _prop := Prop.new()
var _camera_lift := 0.
var _cigarette_angle := .0
var _ember_trail := .0
var _rim := Color.WHITE
var _wash := PackedVector2Array()
var _wash_colors := PackedColorArray()
var _wash_indices := PackedInt32Array()


func configure(index: int, role: String) -> void:
	_look = SMOKER if role == "smoker" else GUARD if role == "guard" else posmod(index, 12)
	_study = role == "guest" and index == 0
	if _study:
		_look = CLERK
	if index == 16 and role == "guest":
		_look = CAMERA
	_hat = index == 9 and role == "guest"
	_dress = _look in [VIOLINIST, STARLET, DIVA, DANCER, TROUPE]
	_offset = fposmod(index * 4.819, 13.741)
	if not _prop.get_parent():
		_prop.use_parent_material = true
		_prop.hide()
		add_child(_prop)
	_count = 0
	_cuts.clear()
	_collision.clear()
	_cuts.resize(JOINTS)
	_collision.resize(JOINTS)
	_joint.resize(JOINTS)
	for i in JOINTS:
		_cuts[i] = PackedVector2Array()
		_collision[i] = []
	_indices.clear()
	_palette.clear()
	_paint = -1
	_tailor()
	_shade.resize(_palette.size())
	_action = ""
	present(0., "idle", 0., Color.WHITE, 1.)


func _cut(slot: int, coords: Array, solid := false) -> void:
	var outline := pts(coords)
	var triangles := Geometry2D.triangulate_polygon(outline)
	assert(not triangles.is_empty(), "Invalid occupant cut %s, %s: %s" % [_look, _group, coords])
	for tri in triangles:
		_indices.append(_count + tri)
	for v in outline.size():
		_palette.append(slot)
	_count += outline.size()
	_cuts[_group].append_array(outline)
	# Every cut of clothing and trim participates in picking, including
	# outer hair and hat details outside the original base silhouette.
	if solid:
		_collision[_group].push_front(outline)
	else:
		_collision[_group].append(outline)


func _tailor() -> void:
	# The cut order is also the overpainting order.
	for part in JOINTS:
		_group = part
		if _look == SMOKER and part in [R_THIGH, L_THIGH]:
			_cut(
				FAR if part == R_THIGH else NEAR,
				[-3.3, -1.6, 3.5, -2, 3.36, 5.8, 2.55, 17.9, -2.44, 17.8, -3.68, 5.2],
				true
			)
			_cut(SILK, [3.39, 1., 3.36, 5.8, 2.55, 17.72, 1.11, 12.54, 1.88, 13.36])
			_cut(INK if part == R_THIGH else FAR, [-1.3, -.4, .13, 16.82, -1.8, 13.61])
			continue
		if _look == SMOKER and part in [R_SLEEVE, L_SLEEVE, R_CUFF, L_CUFF]:
			_rolled_sleeve(part)
			continue
		match part:
			R_THIGH, L_THIGH:
				var w := 2. if _dress else 3.3
				_cut(
					FAR if part == R_THIGH else NEAR,
					[-w, -1, w, -2, w * .61, 17.8, -w * .66, 17.7],
					true
				)
				_cut(SILK, [w, -1, w * .61, 16, .2, 12.5])
			R_SHIN, L_SHIN:
				var w := 1.44 if _dress else 2.4
				_cut(
					INK if part == R_SHIN else NEAR,
					[-w, -1, w, -1, w * .66, 15.95, 4.6, 16.7, 5.4, 17.8, -w, 17.8],
					true
				)
				_cut(SEAM, [w, -1, w * .66, 14, 0, 11.8])
			R_SLEEVE, L_SLEEVE:
				var w := 1.65 if _dress else 2.75
				_cut(
					FAR if part == R_SLEEVE else NEAR,
					[-w, -1.4, w * .72, -1, w * .8, 10.6, .4, 12.3, -w * .66, 11.7],
					true
				)
				_cut(SILK, [-w, -1.4, w * .72, -1, -w * .61, 7.1])
				_cut(SEAM, [-w, -1.4, w * .72, -1, -w * .89, .1, -w * .70, 5.4])
			R_CUFF, L_CUFF:
				var w := 1.3 if _dress else 2.2
				_cut(
					FAR if part == R_CUFF else NEAR,
					[-w, -.85, w, -.55, w * .73, 10.6, -w * .84, 10.55],
					true
				)
				_cut(SILK, [w, .1, w * .72, 10.3, w * .15, 10.25])
				_cut(
					METAL if _dress else LIGHT,
					[-w * .82, 9.12, w * .71, 9.45, w * .73, 10.36, -w * .85, 10.54]
				)
			R_HAND, L_HAND:
				# Taper the wrist to the knuckle and leave an index finger
				# free for the shutter, bow or cigarette.
				_cut(
					INK,
					[
						-1.03,
						-.7,
						.91,
						-.86,
						1.5,
						1.25,
						1.32,
						2.71,
						.36,
						3.37,
						-.79,
						3.64,
						-1.59,
						2.45,
						-1.39,
						.87
					],
					true
				)
				_cut(NEAR, [-1.34, 1.65, -.68, 1.32, 1.43, 1.48, .65, 2.19, -.31, 2.27])
				_cut(
					INK,
					[
						-1.37,
						2.53,
						-.09,
						2.19,
						-.21,
						3.22,
						-.92,
						4.41,
						-1.45,
						4.65,
						-1.28,
						3.66,
						-1.65,
						3.24
					]
				)
				_cut(LIGHT, [-1.64, 3.24, -1.38, 2.54, -1.15, 3.51, -1.45, 4.65])
				_cut(SEAM, [1.41, 1.12, 1.46, 2.65, .26, 3.32, -.35, 3.36, .98, 2.34])
				_cut(SILK, [-1.4, 1.7, -.71, 1.3, .94, 1.32, -.42, 1.71])
			COAT:
				_jacket()
			HEAD:
				_profile()


func _rolled_sleeve(part: int) -> void:
	if part == R_SLEEVE or part == L_SLEEVE:
		_cut(
			LINEN,
			[
				-2.85,
				-1.3,
				.3,
				-2,
				2.89,
				-.31,
				2.3,
				4.4,
				2.83,
				5.4,
				2.29,
				9.78,
				-2.67,
				9.65,
				-3.19,
				6.87,
				-2.57,
				5.83,
				-3.24,
				1.2
			],
			true
		)
		_cut(
			FOLD,
			[
				2.47,
				-.53,
				2.3,
				4.4,
				2.83,
				5.4,
				2.26,
				9.49,
				-2.4,
				8.65,
				.88,
				7.33,
				-.05,
				6.87,
				1.91,
				5.27
			]
		)
		_cut(RIM, [-3.24, 1.2, -2.85, -1.3, .3, -2, 2.89, -.31, .04, -1.09, -2.22, -.58, -2.97, 4.])
		_cut(INK, [-2.3, 9.26, 2.23, 9.25, 2.06, 11.42, .7, 12.79, -1.86, 11.86], true)
		_cut(WHITE, [-3.37, 7.45, 3.09, 7.97, 2.55, 10.02, -3.06, 9.73], true)
		_cut(FOLD, [-3.1, 8.27, 2.94, 9.25, 2.55, 10.02, -.94, 9.81])
		return
	_cut(
		INK,
		[-1.85, -.85, 1.71, -.94, 1.95, 2.3, 1.23, 8.84, 1.29, 10.6, -1.03, 10.6, -2.1, 2.95],
		true
	)
	_cut(LIGHT, [1.71, -.85, 1.95, 2.3, 1.24, 8.84, 1.24, 2.42, .8, 1.58])
	_cut(SEAM, [-1.86, -.78, -1.44, 2.99, -1.17, 9.6, -2.1, 2.95])
	_cut(NEAR, [1.71, -.72, 1.95, 2.3, 1.25, 8.3, .42, 7.21])
	if part == L_CUFF:
		_cut(METAL, [-1.79, 7.7, 1.5, 7.31, 1.44, 8.94, -1.49, 9.22])
		_cut(NEAR, [-2.17, 8.1, -.78, 6.74, .54, 6.84, 1.74, 8.08, .8, 9.66, -.77, 9.81])
		_cut(WHITE, [-1.6, 8.14, -.65, 7.23, .28, 7.28, 1.26, 8.17, .42, 9.26, -.5, 9.27])
		_cut(METAL, [-.33, 7.51, .07, 8.19, .94, 8.46, -.39, 8.54])


func _braces() -> void:
	# Soft white cotton is broken into lit and folded shapes. Leather
	# braces aim at the waistband and leave room for the knotted silk.
	_cut(
		LINEN,
		[
			-9.95,
			-20.92,
			-2.8,
			-23.67,
			3.53,
			-23.84,
			10.58,
			-20.36,
			7.17,
			-7.5,
			7.81,
			-5.04,
			6.48,
			-3.13,
			-6.44,
			-3.62,
			-7.16,
			-6.12,
			-6.45,
			-8.04
		],
		true
	)
	_cut(
		FOLD,
		[
			-9.95,
			-20.92,
			-4.32,
			-17.1,
			-3.36,
			-10.67,
			2.54,
			-5.72,
			-3.24,
			-7.83,
			-1.76,
			-5.74,
			-6.57,
			-3.86,
			-7.16,
			-6.12,
			-6.45,
			-8.04
		]
	)
	_cut(WHITE, [10.58, -20.36, 7.17, -7.5, 7.81, -5.04, 4.08, -4.5, 5.44, -8.93, 4.47, -12.78])
	_cut(
		RIM,
		[
			-9.95,
			-20.92,
			-2.8,
			-23.67,
			3.53,
			-23.84,
			10.58,
			-20.36,
			10.11,
			-18.63,
			3.28,
			-22.18,
			-3.45,
			-22.31
		]
	)
	_cut(NEAR, [-7.27, -22, -4.98, -22.82, -3.74, -4.1, -5.68, -4.23])
	_cut(INK, [6.49, -22.39, 8.41, -21.47, 6.94, -4.16, 5.27, -4.13])
	_cut(SILK, [-7.27, -22, -6.62, -22.22, -5.39, -7.2, -5.79, -7.7])
	_cut(METAL, [-6.37, -12.14, -4.1, -12.49, -4.07, -11.73, -6.31, -11.36])
	_cut(METAL, [5.79, -12.55, 7.64, -12.19, 7.53, -11.55, 5.73, -11.87])
	_cut(FOLD, [-3.93, -23.61, .64, -22.3, 4.77, -23.62, 4.66, -18.16, 1.3, -20.35, -2.29, -17.13])
	_silk_start = _cuts[COAT].size()
	_cut(
		INK,
		[
			-.78,
			-21.32,
			1.1,
			-22.74,
			3.01,
			-21.2,
			2.08,
			-19.05,
			2.54,
			-8.13,
			1.02,
			-5.64,
			-.91,
			-8.46,
			.34,
			-18.83
		]
	)
	_cut(SILK, [1.29, -18.83, 2.08, -19.05, 2.54, -8.13, 1.02, -5.64])
	_cut(SEAM, [.46, -18.85, .85, -18.76, .01, -8.68, 1.02, -5.64, -.91, -8.46])
	_silk_end = _cuts[COAT].size()
	_cut(WHITE, [-2.94, -24.96, .72, -22.67, -1.95, -18.64, -4.23, -23.02])
	_cut(WHITE, [1.58, -22.78, 3.23, -24.57, 4.94, -22.91, 4.26, -19.33])
	# Cinch the fabric on the dark side of each brace. The three narrow
	# triangles break up the white flash when the match is cupped.
	_cut(FOLD, [-5.03, -16.2, -1.32, -14.92, -4.55, -15.1])
	_cut(FOLD, [5.71, -10.57, 2.72, -8.17, 5.52, -9.25])
	_cut(WHITE, [-3.83, -5.57, -1.84, -8.6, -2.69, -5.1])
	_cut(JEWEL, [-1.34, -13.49, 3.08, -14.69, 3.11, -13.58, -1.32, -12.57])
	_cut(RIM, [.51, -13.97, 3.08, -14.69, 3.11, -14.26])
	# A high waist and two diagonal pocket welts.
	_cut(
		NEAR,
		[
			-6.79,
			-5.,
			6.92,
			-4.64,
			7.01,
			.09,
			6.22,
			2.1,
			1.86,
			.33,
			.71,
			3.56,
			-.51,
			2.21,
			-6.39,
			2.62,
			-7.12,
			.11
		],
		true
	)
	_cut(INK, [-6.79, -5., 6.92, -4.64, 7.13, -2.48, -7.17, -2.68])
	_cut(METAL, [-.58, -4.91, 2.98, -4.81, 3.01, -2.45, -.77, -2.56])
	_cut(FAR, [-.12, -4.42, 2.56, -4.38, 2.51, -2.93, -.19, -2.98])
	_cut(SILK, [4.11, -1.86, 7.18, -.61, 7.09, .07])
	_cut(FAR, [-5.89, -1.92, -2.79, -1.98, -4.7, 1.42, -6.39, 2.62, -7.12, .11])


func _jacket() -> void:
	var width := 7.5 if _dress else 10.3
	var narrow := 4.1 if _dress else 6.4
	var v := 5. if _dress else 8.5
	if _look in [EDITOR, HORN, GUARD]:
		width += 1.5
		narrow += 1.25
	_cut(INK, [-1.82, -31.6, 2.1, -31.61, 3.5, -21, -3.5, -20], true)
	if _look == SMOKER:
		_braces()
		return
	if _dress:
		var sweep := 24. if _look in [DIVA, STARLET] else 13.
		_cut(
			NEAR,
			[
				-width,
				-21,
				-3,
				-23,
				2,
				-23,
				width,
				-20,
				width + 1,
				-16,
				narrow,
				-6,
				7,
				.5,
				6,
				sweep,
				-4,
				sweep - 1,
				-13,
				sweep + 2,
				-7,
				-.4,
				-narrow,
				-6
			],
			true
		)
		_cut(RIM, [-width, -21, -3, -23, -3.6, -22.45, -width + .5, -20.8])
		_cut(FAR, [-7, -18, -1, -6, -4, 1, -5, sweep - 2, -13, sweep + 2, -7, -.4, -narrow, -6])
		_cut(SILK, [narrow, -5.2, 7, .5, 6, sweep, 2.1, 2.5])
		_cut(JEWEL, [-5, -6, 5, -5.5, 5.3, -3.5, -6, -4])
		_cut(INK, [-6, -21, 1, -15, 5, -21, 3, -24, -3, -23])
		_cut(METAL, [-4, -21, 1, -17.2, 5, -21, 1, -15.9])
		_cut(LIGHT, [1, -17.5, 2, -16.4, 1, -14.1, 0, -16.4])
		if _look == STARLET:
			# Piped satin and a garnet cabochon at the sweetheart neckline.
			_cut(JEWEL, [-6,-20, -1,-17, 1,-13, 5,-18, 6,-13, 4,-7, -4,-6, -5,-11])
			_cut(SILK, [-3.55,-15.3, 1,-12.6, 5.6,-16, 4.1,-11, -2.7,-7, .32,-11.8])
			_cut(LIGHT, [-5.8,-19.8, .8,-13.1, 5.3,-18, .7,-11.9])
			_cut(RIM, [-4.3,-22.2, -1,-20.1, 1,-17.5, -1.3,-19.49])
			_cut(METAL, [-5,-5.59, 5.16,-5.43, 5,-4.79, -5.2,-4.75])
		if _look in [DANCER, TROUPE]:
			_cut(JEWEL, [-4, -24, 5, -22, 4, -19, -6, -21, -8, -16, -13, -12, -10, -18])
		return
	var flap := 8 if _look in [CAMERA, CLERK, PORTER] else 14
	_cut(
		NEAR,
		[
			-width,
			-21,
			-3.5,
			-23.4,
			2.8,
			-23.46,
			width,
			-20,
			narrow,
			-4,
			v,
			flap,
			1,
			flap - 1,
			-1,
			4,
			-2,
			flap - 1,
			-v - 3,
			flap + 1,
			-narrow,
			-5
		],
		true
	)
	_cut(RIM, [width, -20, 2.8, -23.46, 3.6, -22.7, width - .64, -19.7])
	_cut(FAR, [-width, -21, -3, -14, -2, flap - 1, -v - 3, flap + 1, -narrow, -5])
	_cut(SILK, [width, -20, narrow, -4, v, flap, 4, flap - 1, 3, -5])
	_cut(LIGHT, [width, -20, narrow, -5, narrow - .5, -9])
	if _look in [PORTER, USHER]:
		_cut(JEWEL, [-4, -24, 4, -24, 4, -20, -4, -21])
		_cut(METAL, [-width, -21, -4, -23, -6, -20, -width + 1, -19])
		if _look == PORTER:
			# Braided piping, twin rows of buttons and a folded napkin.
			_cut(JEWEL, [-7,-19, 3,-20, 2,-5, -4,-5])
			_cut(FAR, [-6,-18, 1.7,-18.9, 1.25,-5, -3.3,-5.1])
			_cut(METAL, [-7.7,-20, 2,-20.9, 2,-20.3, -7,-19.5])
			_cut(LINEN, [-6,-19, -3.4,-20.3, -2.6,-19.2, -1.3,-20, -.86,-18.7, -5.4,-17.8])
			for y in [-16., -11., -6.]:
				_cut(LIGHT, [-4.7,y, -3.8,y-.84, -2.93,y, -3.8,y+.88])
		_cut(SEAM, [3, -21, 3.3, 5, 2.6, 5, 2, -20])
		for j in 3:
			var y := -17 + 5 * j
			_cut(METAL, [.2, y - 1, 1.22, y, .3, y + .9, -.65, y])
		return
	_cut(SILK, [-4, -24, -8, -18, -5, -18.2, -6, -16.3, 1, -6])
	_cut(SEAM, [2, -23, 6, -21, 7, -18, 5, -18, 6, -16, 1, -6])
	_cut(INK, [-3, -23, 4, -23, 1, -6])
	if _look == GUARD:
		# Storm flap, high collar and a second row of horn buttons.
		_cut(NEAR, [-5, -19, -9, -27, -5, -26, 1, -7], true)
		_cut(SILK, [-9, -27, -5, -26, .1, -11])
		_cut(RIM, [-9, -27, -5, -26, -4, -22.9, -5.6, -25.4])
		_cut(LIGHT, [-2.6, -22.6, 3.5, -22.5, 1, -14.8])
		_cut(
			INK,
			[-1.4, -21.6, 1, -22.5, 2.7, -21.7, 1.68, -19.8, 2, -15.1, 1, -12, .27, -16, .31, -19.8]
		)
		_cut(FAR, [-6.8, -6.52, 7.45, -6.14, 7.9, -4.6, -7.12, -4.9])
		_cut(METAL, [-.9, -6.4, 2.6, -6.36, 2.6, -4.58, -.92, -4.71])
		_cut(FAR, [-.41, -6.1, 2.1, -6.02, 2.1, -4.92, -.41, -5])
		for side in [-2.2, 3.65]:
			for y in [-2., 2.8]:
				_cut(SILK, [side - .64, y, side, y - .7, side + .66, y, side, y + .7])
				_cut(METAL, [side - .6, y, side, y - .7, side + .56, y - .12, side, y - .29])
		return
	else:
		_cut(LIGHT, [-3, -23, 4, -23, 1, -11.5])
		_cut(JEWEL, [-2.4, -22, .56, -21.07, 3.5, -22, 3.54, -19.24, .55, -20.14, -2.3, -19.33])
	_cut(SEAM, [-width, -21, -3, -23.4, -4, -22, -width + 1, -20])
	_cut(METAL, [.72, -4, 1.55, -3.2, .72, -2.5, .06, -3.2])
	_cut(INK, [-6, -1, -2.7, -.4, -3.4, .65, -7, .12])


func _profile() -> void:
	# Profiles deliberately have no eyes, mouths, or drawn features.
	_cut(
		INK,
		[
			-4.9,
			-8.4,
			-3.45,
			-11,
			1.84,
			-11.1,
			4.34,
			-9.46,
			4.77,
			-5,
			4.2,
			-4.1,
			4.52,
			-1.31,
			3.89,
			.2,
			-.5,
			-.13,
			-3.53,
			-2.4
		],
		true
	)
	_cut(SEAM, [4.26, -8.66, 4.77, -5, 4.2, -4.1, 4.47, -1.41, 3.74, -4.3])
	if _hat:
		# Asymmetric picture hat seen in silhouette against the curtains.
		_cut(NEAR, [-7, -7, -6, -14, -1, -16, 4, -14.8, 6, -9, 5, -6], true)
		_cut(JEWEL, [-6.9, -12, 5.24, -10.8, 6, -8.52, -7, -9.2])
		_cut(INK, [-16, -11, -4, -10.4, 10, -9.4, 15.4, -6.6, 8, -7.1, -6, -8.2, -13, -9.3])
		_cut(RIM, [-15.9, -11, -3, -10.55, 10, -9.4, 15.4, -6.6, 9.7, -8.73, -4, -9.86])
		_cut(
			FAR,
			[
				-6,
				-10,
				-10,
				-13,
				-15,
				-14,
				-12,
				-14,
				-16,
				-16.25,
				-17,
				-20.7,
				-12.6,
				-18.9,
				-11,
				-16.8,
				-11.1,
				-18.6,
				-7.4,
				-14.5
			]
		)
		_cut(SEAM, [-16.4, -19.96, -10.2, -14.5, -6, -10, -10.53, -13.33])
		_cut(METAL, [-8.6, -11.9, -7, -13.38, -5.6, -11.76, -7.5, -10.32])
		_cut(NEAR, [-6, -11, -4, -6, -2, -3, -3, 1, -6, .59, -8, -3])
		_cut(METAL, [-1.73, -4, -.9, -.83, -1.7, 1.36, -2.39, -.99])
		return
	match _look:
		SMOKER:
			# Two pomade highlights run parallel to the swept silhouette.
			_cut(
				INK,
				[
					-4.21,
					-1.28,
					-5.54,
					-5.57,
					-8.9,
					-9.93,
					-5.8,
					-9.46,
					-8.27,
					-12.32,
					-4.83,
					-11.62,
					.58,
					-14.12,
					4.16,
					-13.82,
					6.47,
					-11.3,
					5.98,
					-8.8,
					3.99,
					-8.39,
					.61,
					-9.19,
					-2.44,
					-6.04,
					-2.59,
					-2.31
				],
				true
			)
			_cut(
				NEAR,
				[
					-4.21,
					-1.3,
					-5.54,
					-5.57,
					-8.9,
					-9.93,
					-5.32,
					-9.27,
					.09,
					-11.53,
					4.85,
					-10.26,
					.56,
					-10.24,
					-3.37,
					-7.13
				]
			)
			_cut(
				SILK,
				[
					-6.81,
					-11.65,
					-4.81,
					-11.62,
					.58,
					-14.12,
					4.16,
					-13.82,
					6.47,
					-11.3,
					5.96,
					-8.88,
					3.46,
					-11.88,
					.18,
					-12.12,
					-4.35,
					-10.33
				]
			)
			_cut(
				RIM,
				[
					-8.27,
					-12.32,
					-4.83,
					-11.62,
					.58,
					-14.12,
					4.16,
					-13.82,
					6.47,
					-11.3,
					5.98,
					-8.8,
					5.67,
					-11.06,
					3.81,
					-12.87,
					.27,
					-13.37,
					-4.73,
					-11.24
				]
			)
			_cut(
				SEAM,
				[-6.76, -9.95, -3.38, -9.91, 1.57, -11.65, 3.68, -10.57, 1.27, -10.81, -3.17, -9.41]
			)
			# The nape and underside of the jaw catch opposite edges of
			# the opening. Leave the profile in one uninterrupted dark cut.
			_cut(LIGHT, [-5.54,-5.57, -4.21,-1.28, -2.77,-1.14, -3.99,-2.31])
			_cut(METAL, [4.52,-1.31, 3.89,.2, -.5,-.13, 3.38,-.55])
			_cut(SILK, [-1.75, -2.08, 2.6, -.22, 3.89, .2, -.5, -.13])
		CLERK:
			_cut(
				NEAR,
				[
					-3.8,
					-2.5,
					-6.1,
					-7.45,
					-8.8,
					-9.61,
					-5.14,
					-9.85,
					-8.15,
					-12.15,
					-4.77,
					-11,
					1,
					-13.78,
					5.4,
					-12.08,
					6.1,
					-9.82,
					4.74,
					-8.59,
					1.8,
					-9.3,
					-1.8,
					-6.21
				],
				true
			)
			_cut(
				SILK,
				[-7.59, -11.9, -2.4, -11.41, 1, -13.78, 5.4, -12.08, 6.1, -9.82, 1, -11, -4, -8.5]
			)
			_cut(LIGHT, [-5, -10.8, .86, -13.8, 5.4, -12.08, 1, -12.81])
		GUARD, HORN, READER:
			_cut(
				INK,
				[
					-7,
					-10,
					-6.4,
					-15,
					-2.8,
					-16.21,
					1.3,
					-15.08,
					5,
					-15.55,
					6.1,
					-9.38,
					10.,
					-8,
					12.2,
					-6.34,
					1,
					-7.8,
					-7,
					-8.4,
					-13,
					-10.1
				],
				true
			)
			_cut(FAR, [-6.3, -14.8, -2.7, -16.1, 5, -15.4, 5.5, -12.1, -5.9, -11.6])
			_cut(SEAM, [-6.7, -12.42, 5.54, -11.2, 6.05, -9.4, -6.9, -10.55])
			_cut(LIGHT, [-6.97, -10.34, 6.23, -9.54, 10.53, -7.69, 5.29, -8.78])
			if _look == GUARD:
				_cut(
					NEAR,
					[
						-6.47,
						-14.82,
						-2.8,
						-16.21,
						-.5,
						-15.49,
						-3.34,
						-15.34,
						-5.19,
						-12.5,
						-6.63,
						-12.5
					]
				)
				_cut(SILK, [2.41, -15.22, 5, -15.55, 5.68, -11.2, 3.76, -11.49])
				_cut(
					RIM,
					[
						-6.4,
						-15,
						-2.8,
						-16.21,
						1.3,
						-15.08,
						5,
						-15.55,
						5.58,
						-12.1,
						4.65,
						-14.91,
						1.19,
						-14.57,
						-2.8,
						-15.86
					]
				)
				_cut(INK, [-4.5, -12.31, -1.7, -11.89, -2.13, -9.52, -4.56, -10.18])
				_cut(METAL, [-4.5, -12.31, -1.7, -11.89, -3.67, -11.69, -4.56, -10.18])
		VIOLINIST, TROUPE:
			_cut(
				NEAR,
				[
					-3.84,
					-1.47,
					-7,
					-5,
					-6,
					-9.4,
					-10.1,
					-10.6,
					-12,
					-14,
					-8.6,
					-17.6,
					-4.25,
					-16.7,
					-2.4,
					-13,
					2.25,
					-14.08,
					5.53,
					-11,
					5.07,
					-8.7,
					2.4,
					-9.52
				],
				true
			)
			_cut(SEAM, [-10.2, -15.3, -8.6, -17.6, -4.25, -16.7, -2.4, -13, -5.36, -15.48])
			_cut(JEWEL, [-5, -11.83, -2, -14.92, -.64, -13, -4, -9])
			_cut(METAL, [-2.3, -5, -1.43, -1, -2.32, .2, -3.07, -1])
		STARLET, DIVA:
			_cut(
				NEAR,
				[
					-8.94,
					7,
					-11.3,
					3.1,
					-8.9,
					-4,
					-8.31,
					-10.21,
					-4.4,
					-13,
					1.87,
					-14.08,
					5.98,
					-11.2,
					6.31,
					-8.6,
					2.87,
					-9.4,
					.67,
					-11,
					-1.34,
					-6.78,
					-2.87,
					-4.3,
					-1.92,
					4.22,
					-5.1,
					6.1,
					-4.8,
					2
				],
				true
			)
			_cut(
				SILK, [-10, 3, -8.94, -4, -8.31, -10.21, -4.4, -13, 1, -14, -4.71, -10, -7.4, -2.9]
			)
			_cut(LIGHT, [-8, -10.22, -4.4, -13, 1.87, -14.08, 5.98, -11.2, .36, -12.5])
			_cut(METAL, [-1.73, -4, -.9, -.83, -1.7, 1.36, -2.39, -.99])
			if _look == STARLET:
				_cut(JEWEL, [-9.6,-6.8, -7.8,-10.7, -.4,-12.49, 5,-11, -.2,-11, -6.5,-9.6])
				_cut(RIM, [-8,-9.5, -3.7,-11.4, 1.3,-11.97, -3.4,-11.01])
				# A single fan-shaped comb breaks the profile.
				_cut(INK, [-7.1,-8.2, -14.5,-12.7, -13.5,-15.71, -10.3,-13.3, -10.3,-16.6, -7.9,-15.5, -6.34,-10.1])
				_cut(SEAM, [-7,-9, -13.5,-15.5, -10.7,-13.3])
				_cut(METAL, [-9.22,-8.78, -7.91,-10.29, -6.47,-8.69, -7.89,-7.1])
			if _look == DIVA:
				_cut(JEWEL, [-9, -8, -6.2, -11, 4.7, -11.43, 6, -9.52, -5, -9.15])
				_cut(
					NEAR,
					[
						-7,
						-9,
						-12,
						-12,
						-13,
						-15,
						-17,
						-18,
						-18,
						-22,
						-13,
						-20,
						-10,
						-16,
						-10,
						-17.7,
						-8,
						-15,
						-8.2,
						-12
					]
				)
				_cut(RIM, [-18, -22, -13, -20, -10, -16, -14, -19])
				_cut(METAL, [-9, -10, -7.1, -12, -5.4, -10.1, -7.2, -8.72])
		CAMERA:
			_cut(
				INK,
				[
					-6,
					-4,
					-8,
					-10,
					-7,
					-12,
					-5,
					-13.2,
					-7,
					-13.6,
					-3.5,
					-16.5,
					3,
					-15.1,
					6.1,
					-11.4,
					4.1,
					-9.58,
					-.5,
					-9,
					-2.34,
					-3.88
				],
				true
			)
			_cut(
				SILK,
				[-5, -13.2, -7, -13.6, -3.5, -16.5, 3, -15.1, 6.1, -11.4, 2.9, -13.3, -2, -14.1]
			)
			_cut(RIM, [-7, -13.6, -3.5, -16.5, 3, -15.1, -3.35, -15.72])
			_cut(SEAM, [-7.68, -10, -3, -12.4, 4.9, -11.22, -2.4, -11.71])
		EDITOR, DANCER:
			_cut(
				FAR,
				[-7, -3, -8, -9, -6, -13, -1, -15, 4, -12, 6, -10, 9, -8, 6.3, -7, -1, -9, -5, -3],
				true
			)
			_cut(JEWEL, [-8, -10, -4, -12, 5, -11.8, 7, -9.39, 3, -9.2, -6, -8])
			_cut(SEAM, [-8, -10, -4, -12, 5, -11.8, -5, -10.71])
		PORTER, USHER:
			_cut(
				INK,
				[-6, -7, -6, -14, 0, -15.54, 5, -14.2, 6, -8, 9, -7.25, 5, -6.82, 1, -8.47],
				true
			)
			_cut(JEWEL, [-6, -14, 0, -15.54, 5, -14.2, 6, -9, -6, -10])
			_cut(METAL, [-6, -11.5, 6, -10.5, 6, -9, -6, -10])
			if _look == PORTER:
				_cut(RIM, [-6,-14, 0,-15.54, 5,-14.2, .1,-14.71])
				_cut(LIGHT, [-2,-12.7, -.55,-14.33, .87,-12.7, -.56,-11.55])
				_cut(SEAM, [1,-8.47, 6,-8.12, 9,-7.25, 4,-7.32])
		_:
			_cut(
				INK,
				[
					-5,
					-4,
					-6.45,
					-10.3,
					-4.25,
					-13,
					1.8,
					-13.3,
					4.6,
					-11.3,
					5.26,
					-9,
					4.53,
					-7.7,
					1.22,
					-10,
					-4,
					-5.62
				],
				true
			)
			_cut(SEAM, [-6.45, -10.3, -4.25, -13, 1.8, -13.3, 4.6, -11.3, 0, -12, -4.1, -11.87])


static func match_light(progress: float) -> float:
	var flare := smoothstep(.20, .24, progress) * (1. - smoothstep(.73, .91, progress))
	return flare * (.923 + .055 * cos(progress * 117.) + .022 * sin(progress * 273.))


func _shade_wardrobe(light: Color) -> void:
	var key := light.lerp(Color("ffac44"), _match)
	var value := maxf(maxf(key.r, key.b), key.g)
	var key_bin := (
		Color(roundf(key.r * 18.) / 18., roundf(key.g * 18.) / 18., roundf(key.b * 18.) / 18.)
		. to_rgba32()
	)
	if key_bin == _paint:
		return
	_paint = key_bin
	# A backlit figure reads first as one dark cutout. Let light skim
	# a shoulder, hat brim or collar, never the front of a face.
	var midnight := Color("06051a")
	var slate := Color("100d27")
	var fabric := slate.lerp(DYES[_look], .065)
	var glaze := smoothstep(.32, .95, value)
	var rim := Color("7392ce").lerp(key, .78 * glaze)
	_rim = rim
	var palette: Array[Color] = [
		midnight,
		fabric,
		Color("0c0a20"),
		fabric.lerp(rim, .082),
		slate.lerp(rim, .185),
		slate.lerp(rim, .37),
		fabric.lerp(DYES[_look], .47),
		slate.lerp(rim, .55),
		slate.lerp(rim, .33),
		slate.lerp(rim, .18),
		midnight.lerp(rim, .11),
		rim,
	]
	# The pale rolled shirt is a clue on the dossier. Keep a little
	# reflected colour even when the rest of his wardrobe falls to ink.
	if _look == SMOKER:
		var fill := smoothstep(.26, .98, key.r) * (1. - _match)
		palette[LINEN] = Color("4e5788").lerp(Color("957976"), fill)
		palette[FOLD] = Color("242655").lerp(Color("543744"), fill)
		palette[RIM] = Color("889dd3").lerp(Color("ffdd95"), fill)
		palette[WHITE] = Color("94a7df").lerp(Color("ffdca7"), fill)
		palette[JEWEL] = Color("952438")
		palette[SEAM] = midnight.lerp(Color("ff8e45"), .19)
		palette[LIGHT] = midnight.lerp(Color("ffd191"), .35)
	for i in palette.size():
		palette[i].a = 1.
	for i in _palette.size():
		_shade[i] = palette[_palette[i]]


func _bone(i: int, a: Vector2, b: Vector2, length_px: float) -> void:
	var d := b - a
	var n := d.orthogonal().normalized()
	if n == Vector2.ZERO:
		n = Vector2.RIGHT
		d = Vector2.DOWN * .01
	_joint[i] = Transform2D(n, d / length_px, a)


func _elbow(a: Vector2, b: Vector2, bend: float, length_px: float) -> Vector2:
	var d := b - a
	var arc := sqrt(maxf(1.4, length_px * length_px - d.length_squared() * .25))
	return (a + b) * .5 + d.orthogonal().normalized() * bend * arc


func _arm(start: int, root: Vector2, wrist: Vector2, guard: float) -> void:
	var bend := -1. if start == L_SLEEVE else 1.
	# Keep the elbow down as hands turn inwards. The apparent arm
	# length shortens at the turn instead of flipping the bend sign.
	var d := wrist - root
	# The arm can pass close to the shoulder when the fingers reach
	# the temple. Ease into an elbow pole before the reach collapses.
	var near := 1. - smoothstep(2., 9., d.length())
	var up := 1. - smoothstep(0., 15., d.y)
	var pole := V(.43, .91) if start == R_SLEEVE else V(-.91, .66)
	var reach := d.orthogonal().normalized() * bend
	reach = reach.lerp(pole, maxf(near, up))
	# Shield with the near elbow forward, the far one outside the cheek.
	var shield := V(.95, .32) if start == R_SLEEVE else V(-.88, .49)
	reach = reach.lerp(shield.rotated(_joint[COAT].get_rotation()), guard)
	# Keep the elbow below the tray handle so the sleeve clears the chin.
	if start == L_SLEEVE and _look == PORTER:
		reach = reach.lerp(V(.14, .99), _grasp)
	var arc := sqrt(maxf(1.4, 10.7 * 10.7 - d.length_squared() * .25))
	var joint := root + d * .5 + reach * arc
	_bone(start, root, joint, 11.)
	_bone(start + 1, joint, wrist, 10.)
	var hand := (wrist - joint).normalized()
	_bone(start + 2, wrist, wrist + hand, 1.)


func _legs(pelvis: Vector2, stride: float, walk: bool) -> void:
	for i in 2:
		var side := 1. if i == 0 else -1.
		var hip := pelvis + V(side * 3., 0.)
		var step_pos := side * sin(stride)
		var foot := V(side * 5., -1.)
		if walk:
			foot += V(step_pos * 9., -maxf(0., side * cos(stride)) * 5.)
		var knee := _elbow(hip, foot, 1., 16.36)
		var idx := i * 2
		_bone(idx, hip, knee, 17.)
		_bone(idx + 1, knee, foot, 16.6)


func present(
	t: float, action: String, progress: float, light: Color, facing: float, seat := 0.
) -> void:
	if _cuts.is_empty():
		return
	# Keep the chair while releasing the prop. During a reaction the
	# room supplies the interrupted routine's seat weight separately.
	if action == "sit":
		seat = progress
	if _prop.dropped and action in ["idle", "sit", "reach"]:
		action = "watchful"
	if action == "phone" and is_finite(_fallen_at):
		action = "watchful"
	# A short weight transfer between blocking marks. Use the scene clock
	# so stopping time also stops the turn. A seek samples the new pose.
	if action != _action:
		# If startled mid-call, carry the receiver back from the last
		# visible grip. Keep the trajectory in room space during an exit.
		if _pickup > 0. and t >= _time and t - _time < .12:
			if action == "die":
				drop_receiver()
			elif _action == "phone":
				_return_at = _time
				_return_lift = _pickup
				_return_grip = transform * _reflect * _joint[L_HAND].origin
		# Carry the trunk and wrists through an interruption. Solve the
		# linked joints afterwards, so sleeves stay on the shoulders.
		_last_pose = -INF
		var continuous := (
			(_action == "shock" and action == "duck")
			or (_action == "match" and action == "smoke")
		)
		if _action != "" and not continuous and t >= _time and t - _time < .12:
			_last_pose = _time
			_last_body = _joint[COAT]
			_last_guard = _guard_weight
			_last_shield = _shield
			_last_shoulder = 6.36 - (_last_body.affine_inverse() * _joint[R_SLEEVE].origin).x
			_last_angle = _joint[HEAD].get_rotation()
			_last_left = _joint[L_HAND]
			_last_right = _joint[R_HAND]
			_blend_time = .19
			_uncurl_time = .24 if _action == "phone" or action == "phone" else .12
			if _action == "phone" and action in ["die", "smoke"]:
				_blend_time = .29
			elif action == "phone":
				_blend_time = .26
			elif action == "shock":
				_blend_time = .12
			if _action == "duck":
				_blend_time = .32
	var settling := t - _last_pose
	var turn := smoothstep(0., _blend_time, settling) if settling >= 0. else 1.
	if action == "smoke" and _action != "smoke":
		# After a match he transfers the cigarette from his lips to his
		# fingers. Skips and direct seeks sample a normal smoking loop.
		_drag_at = t if _action == "match" and absf(t - _time) < .2 else -INF
	_time = t
	_progress = clampf(progress, 0., 1.)
	var mirror := -1. if facing < 0. else 1.
	_reflect = Transform2D(V(mirror, 0.), V(0., CUTS[_look]), Vector2.ZERO)
	_action = action
	var u := _progress
	_match = match_light(u) if action == "match" else 0.
	_shield = 0.
	_shade_wardrobe(light)
	# A long pause at either end of each small daily gesture. Offsets and
	# durations differ, so neighbouring residents never perform in unison.
	var phase := t + _offset
	_activity = smoothstep(-.14, .87, sin(phase * (.67 + _look * .023)))
	# Each action has a held silhouette and a second, quicker beat.
	# The quick beat travels from the wrist into the neck and shoulders.
	_accent = sin(phase * 3.95) * .79 + sin(phase * 7.9) * .21
	_instrument = action in ["idle", "walk"] and _look == VIOLINIST and not _prop.dropped
	_camera_lift = smoothstep(-.45, .45, sin(phase * 1.36))
	_cover = smoothstep(0., .86, fposmod(phase, 4.01))
	var walk := action == "walk"
	var duck := action == "duck"
	var down := action == "die"
	var startle := action == "shock"
	var phone := action == "phone"
	var desk := (V(33., 60.) if _study else V(77., 58.)) + telephone_offset
	var returning := t - _return_at
	var hanging_up := returning >= 0. and returning < RELEASE and not phone
	_pickup = 0.
	if phone:
		_pickup = smoothstep(.08, .23, u) * (1. - smoothstep(.8, .97, u))
		# When a guest resurfaces mid-call, reach the cradle again first.
		_pickup *= smoothstep(_blend_time, _blend_time + .45, settling) if _last_guard > 0. else 1.
	elif hanging_up:
		_pickup = _return_lift * (1. - smoothstep(0., DOCK, returning))
	# Alternate uneven pairs of keystrokes, sweep the carriage across
	# and steal a look at the page in the pause between lines.
	var line := fposmod(progress, 4.7) if action == "type" else 0.
	var typing := smoothstep(0., .41, line) * (1. - smoothstep(2.83, 3.14, line))
	var slide := smoothstep(3.14, 3.48, line) * (1. - smoothstep(3.76, 4.4, line))
	var fall := smoothstep(.12, .92, u) if down else 0.
	# The room already eases height, including reversing mid-recovery.
	var crouch := u if duck else 0.
	var flinch := sin(PI * u) if startle else 0.
	var guard := smoothstep(.12, .96, u) if startle else float(duck)
	var brace := smoothstep(.36, 1., u) if startle else float(duck)
	var recoil := (smoothstep(0., .13, u) * (1. - smoothstep(.15, .52, u))) if down else 0.
	var stride := phase * 7.6
	var rise := sin(phase * 2.31) * .36
	var lean := .044 * sin(phase * .97) + .032
	var nod := .052 * sin(phase * 1.5)
	var shoulder := .0
	var elapsed := t - _drag_at
	var take := smoothstep(0., .39, elapsed) if elapsed >= 0. and elapsed < .39 else 1.
	_puff = 0.
	if action == "smoke":
		_drag_cycle = fposmod(phase * .219, 1.)
		if elapsed >= 0. and is_finite(elapsed):
			_drag_cycle = fposmod(.53 + elapsed * .219, 1.)
		_puff = _draw_in(_drag_cycle)
		var release := smoothstep(.62, .83, _drag_cycle) * (1. - smoothstep(.88, 1., _drag_cycle))
		# Follow the hand through the transfer from match to cigarette.
		nod = lerpf(.08, nod + .112 * _puff - .184 * release, take)
		lean = lerpf(.033, .032 + .013 * sin(phase * .97) + .027 * _puff - .015 * release, take)
		rise = (rise - .61 * _puff + .33 * release) * take
	# A wrist and an elbow support the cloche. The other hand takes
	# the knob first, then lifts the lid clear and turns it to one side.
	_grasp = 0.
	_inspect = 0.
	_rouge = 0.
	if action == "idle" and _look == PORTER:
		var cue := fposmod(progress - 3.94, 4.8)
		_grasp = smoothstep(0., .46, cue) * (1. - smoothstep(1.91, 2.38, cue))
		_inspect = smoothstep(.52, 1.04, cue) * (1. - smoothstep(1.38, 1.86, cue))
		var glance := smoothstep(.08, .54, cue) * (1. - smoothstep(1.55, 2.21, cue))
		lean = .032 + .088 * _inspect - .085 * glance
		nod = .43 * glance - .082 * _inspect + .023 * _accent
		rise += 1.25 * _inspect - .97 * glance
		shoulder = 1.24 * _grasp
	_lid = Transform2D(.38 * _inspect, V(-.71, -9.4) * _inspect)
	var scrape := 0.
	var cup := 0.
	if walk:
		lean = .145
		rise = -.725 * (1. + cos(2. * stride))
		nod -= .038 * sin(2. * stride - .55)
		shoulder = sin(stride) * 1.78
	elif action == "watchful":
		# After cover, check the street over one shoulder.
		lean = -.12 + .13 * _activity
		nod = -.22 + .43 * _activity + .029 * _accent
		rise += 1.3 - .7 * _activity
	elif action == "match":
		# The match first scrapes outward. The head recoils a beat later,
		# then folds over the flame to shelter it from the open sash.
		scrape = smoothstep(.115, .217, u) * (1. - smoothstep(.22, .345, u))
		cup = smoothstep(.275, .52, u) * (1. - smoothstep(.695, .96, u))
		var blink := smoothstep(.197, .251, u) * (1. - smoothstep(.251, .367, u))
		var study := 1. - smoothstep(.11, .28, u)
		# The shoulder leads the strike. He folds around the light,
		# draws a breath, then straightens to shake the match out.
		var drag := smoothstep(.48,.63,u) * (1. - smoothstep(.68,.81,u))
		var back := smoothstep(.69,.84,u) * (1. - smoothstep(.84,1.,u))
		lean = .033 + .092 * study - .145 * blink + .093 * cup - .08 * back
		nod = .08 + .24 * study - .21 * blink + .17 * cup - .17 * back - .053 * drag
		rise = .85 * study - 1.45 * blink + 1.27 * cup - 1.1 * drag
		shoulder = 1.56 * cup - 1.82 * scrape + .45 * drag
	elif action == "idle":
		if _look in [READER, EDITOR, USHER, TROUPE]:
			nod = .22 + .16 * _activity
			lean = .11
		elif _look == SMOKER:
			nod = -.072 * _activity
		elif _look == GUARD:
			lean = -.07 + .10 * _activity
			rise += .96 - .89 * _activity
			nod = -.145 + .48 * _activity
		elif _instrument:
			nod = .19 + .1 * cos(phase * 3.95)
			lean = -.12 + .088 * cos(phase * 1.975)
			rise += .55 * _accent
		elif _look == HORN:
			lean = -.08 + .12 * sin(phase * 1.81)
			nod = -.02 + .13 * _accent
			rise += .75 * absf(_accent)
		elif _look == DIVA:
			nod = .13 * _accent
			lean = -.11 + .058 * _activity
	elif action == "type":
		lean = .19 + .08 * typing + .13 * slide
		nod += .13 + .085 * typing - .29 * slide
		rise -= .85 * slide
	elif phone:
		# Listen, give a pair of uneven nods, then lean back to hang up.
		var answer := sin(PI * smoothstep(.35, .47, u))
		answer += .64 * sin(PI * smoothstep(.5, .58, u))
		nod = lerpf(.13, -.09 + .17 * answer + .022 * _accent, _pickup)
		lean += lerpf(-.21 if _study else .2, -.064 + .038 * answer, _pickup)
		if _look == SMOKER:
			# A stiffening shoulder and a longer listening pause before
			# he looks back through the rain. The ear drives the receiver.
			var listen := smoothstep(.53,.65,u) * (1. - smoothstep(.71,.82,u))
			nod -= .17 * listen
			lean -= .085 * listen
			shoulder = 1.31 * listen
			rise -= 1.05 * listen
	if (_look == SMOKER or _look == GUARD) and action == "open":
		var weight := 1. - smoothstep(.16, .78, u)
		lean = .022 + .085 * weight + .017 * sin(phase * .97)
		nod += .15 * weight
		rise += 1.58 * weight - .6 * sin(PI * u)
	if down:
		# Collapse from the struck pose, even if already under the sill.
		var tilt := _last_body.get_rotation() if is_finite(_last_pose) else 0.
		var jolt := recoil * (1. - smoothstep(.17, 1.12, tilt))
		lean = lerpf(tilt, 1.43, smoothstep(.12, .76, u)) - .26 * jolt
		nod = -.23 * jolt + .47 * fall
	elif duck or startle:
		# Recoil runs from the chin to the shoulders. Stay coiled at
		# the end of the flinch and fold into the next beat from there.
		lean = -.14 * flinch + .21 * brace + 1.06 * crouch
		nod = .22 * flinch + .34 * guard - .12 * crouch
		rise *= .34
	var sway := .68 if _look in [SMOKER, GUARD] else 1.21
	# The hips settle back while the chest counterbalances over the
	# knees. A held camera follows the gaze a fraction of a beat later.
	if action == "sit" or (seat > 0. and action == "watchful"):
		lean += .24 * sin(seat * PI) - .038 * seat
		if action == "sit":
			if _look == CAMERA:
				nod += .24 - .39 * smoothstep(-.66, .31, sin(phase * 1.36 + .16))
				lean += .13 * _camera_lift
			elif _look == DANCER:
				nod += (.056 - .19 * smoothstep(.36, 1., _activity)) * seat
				lean += .075 * _activity
	if action == "reach":
		# Raise the glass, lean close for two dabs, pull back to judge
		# the result. The silhouette holds on either side of the stroke.
		var cue := fposmod(t - 3.86, 3.85)
		_rouge = smoothstep(.04,.72,cue) * (1. - smoothstep(1.77,2.35,cue)) * u
		var admire := smoothstep(1.89,2.58,cue) * (1. - smoothstep(2.95,3.69,cue)) * u
		lean += .164 * _rouge - .146 * admire
		nod += .19 * (1. - u) - .307 * _rouge - .08 * admire
		rise -= 1.41 * _rouge - .57 * admire
		shoulder -= .93 * _rouge
	var hips := -34.35 + 5.1 * seat + 1.74 * flinch + 3.3 * brace
	var pelvis := V(
		sway * sin(phase * .72) - 3.1 * seat - 5.8 * crouch,
		lerpf(hips, -3., crouch) + rise * .25
	)
	if down:
		if is_finite(_last_pose):
			pelvis = _last_body.origin
		pelvis = pelvis.lerp(V(pelvis.x - 4., -2.), fall)
		rise = 0.
	var body := Transform2D(lean, pelvis + V(0., rise))
	var angle := lean + nod
	if turn < 1.:
		body = _last_body.interpolate_with(body, turn)
		angle = lerp_angle(_last_angle, angle, turn)
		shoulder = lerpf(_last_shoulder, shoulder, turn)
	if _look == SMOKER:
		var breeze := draft * (.95 + .35 * sin(4.8 * phase))
		var lag := .21 * sin(phase * 3.3)
		if action == "match":
			lag += 1.18 * sin(26. * (u - .22)) * scrape - .62 * cup
		_swing = clampf(lag - breeze + 2.3 * body.get_rotation(), -1.9, 1.9)
	_legs(body.origin, stride, walk)
	_joint[COAT] = body
	var neck := body * V(1.43, -26.68)
	var head := Transform2D(angle, neck)
	_joint[HEAD] = head
	var mouth := head * V(4.1, -2.45)
	var shoulder_l := body * V((-7.47 if _look == SMOKER else -6.8) + shoulder, -19.3)
	var shoulder_r := body * V(6.36 - shoulder, -19.)
	var wrist_l := body * V(-6., -3.)
	var wrist_r := body * V(11., .3)
	var beat := _activity
	_breath = 0.
	if walk and (_prop.dropped or _look not in [VIOLINIST, HORN, READER, PORTER]):
		wrist_l = shoulder_l + V(-11.5 * sin(stride), 16.8 + 2.16 * cos(stride))
		wrist_r = shoulder_r + V(11.5 * sin(stride), 16.8 - 2.16 * cos(stride))
	elif down:
		wrist_l = shoulder_l + V(-9. - recoil * 4., 15.)
		wrist_r = shoulder_r + V(6. + recoil * 4., 14.)
	elif duck or startle:
		# One hand cups the nape first. The other sweeps outward on
		# its way to the brow. Both ride the head below the sill.
		var shield := smoothstep(.0, .82, u) if startle else 1.
		var release_l := _last_left.origin if is_finite(_last_pose) else shoulder_l + V(-5., 9.)
		var release_r := _last_right.origin if is_finite(_last_pose) else shoulder_r + V(8., 6.)
		wrist_l = release_l.lerp(head * V(-5.1, -2.), shield)
		wrist_r = release_r.lerp(head * V(6., -4.), guard)
		wrist_l.x -= 4. * sin(PI * shield)
		wrist_r.x += 5. * sin(PI * guard)
	elif action == "watchful":
		# Draw back from the glass, arms raised protectively.
		wrist_l = body * V(3.42, -14. - beat * 4.)
		wrist_r = body * V(13. + beat * 2., -8. - beat * 5.)
	elif action == "sit":
		if _look == DANCER:
			# Anchor the tilted lip of the glass, not its stem, to the mouth.
			var rim := V(-5., -10.).rotated(-.31 * beat)
			wrist_r = (body * V(17., -13.)).lerp(mouth - rim, beat)
			wrist_r.x += 1.6 * sin(PI * beat)
			wrist_l = body * V(4., -7.5)
		elif _look == CAMERA:
			wrist_r = (body * V(17., -14.)).lerp(head * V(15., .6), _camera_lift)
			wrist_r.x += 1.8 * sin(PI * _camera_lift)
			wrist_l = wrist_r + V(-9., 1.75).rotated(.12 - .22 * _camera_lift)
		else:
			wrist_r = body * V(19., -16. - 3. * beat)
			wrist_l = body * V(4., -13. - 3. * beat)
	elif action == "reach":
		var cue := fposmod(t - 3.86, 3.85)
		var dab := smoothstep(.61, .86, cue) * (1. - smoothstep(.94, 1.23, cue))
		var second := smoothstep(1.22, 1.39, cue) * (1. - smoothstep(1.58, 1.82, cue))
		var look := head * V(17.7 - 3.32 * _rouge, 2.1 + .41 * _accent)
		wrist_r = (body * V(17., -14.)).lerp(look, u)
		var tip := mouth + V(.26 + 2.6 * (1. - dab - second), .57 * dab - .13 * second)
		wrist_l = (body * V(-2., -10.)).lerp(tip - Prop.ROUGE_TIP.rotated(_rouge_angle()), _rouge)
		wrist_l += V(3.3,-.56) * sin(PI * _rouge)
	elif action == "type":
		var keys := (transform * _reflect).affine_inverse()
		var tap := line * 17.7 + .63 * sin(line * 6.)
		var key_r := keys * V(88. + 3.2 * sin(8.24 * line) * typing, 63. + 2.1 * typing * sin(tap))
		var key_l := keys * V(77. + 2.1 * cos(6.15 * line) * typing, 64. - 1.8 * typing * sin(tap + .34))
		wrist_r = key_r.lerp(keys * V(91. - 12. * smoothstep(3.46, 3.84, line), 56.), slide)
		wrist_l = key_l - V(1.5, .7) * slide
	elif action == "open":
		# Follow the bottom rail until the counterweight takes over.
		# The rail is in opening coordinates, independent of facing.
		var frame := (transform * _reflect).affine_inverse()
		var reach := 1. - smoothstep(39., 71., sash_height)
		var rail := 88. - minf(sash_height, 49.)
		wrist_r = (body * V(15., -16.)).lerp(frame * V(56. + mirror * 11. - sash_offset.x, rail), reach)
		# Carry the near hand towards the desk as it clears the latch.
		var loose := frame * V(56., 66.) if answering else body * V(-7., -2.)
		wrist_l = loose.lerp(frame * V(56. - mirror * 11. - sash_offset.x, rail), reach)
	elif phone:
		var cradle := (transform * _reflect).affine_inverse() * desk - GRIP
		# Rotate around the ear so the speaking cup stays clear of the
		# chin. Delay the final inward sweep until it clears the collar.
		var ear := head * V(2.84, -5.56) + V(1.18, 0.) - GRIP
		# Lift the cups vertically over the prongs before turning in to
		# listen. The free hand comes back to the lapel, clear of the cord.
		var arc := sin(PI * _pickup)
		var away := -2.7 if _study else 3.65
		wrist_l = cradle.lerp(ear, _pickup) + V(away, -5.7) * arc
		var tuck := smoothstep(0., .84, _pickup)
		var ready := body * V(12. + 3. * beat, -7.3)
		var lapel := body * V(3.25 + 2.8 * beat, -9. - 5. * beat)
		wrist_r = ready.lerp(lapel, tuck)
		if _look == SMOKER:
			# One open-palm protest during the call. Turn the wrist before
			# raising the hand, tuck it in before replacing the receiver.
			var lift_hand := smoothstep(.305,.436,u) * (1. - smoothstep(.535,.721,u))
			wrist_r = wrist_r.lerp(body * V(21., -16.6 - 3.3 * _accent), lift_hand)
			wrist_r.y -= 3.1 * sin(PI * lift_hand)
	elif action == "match":
		var lift := smoothstep(.25, .49, u) * (1. - smoothstep(.72, 1., u))
		var prepare := smoothstep(.0, .107, u) * (1. - smoothstep(.117, .213, u))
		var start := body * V(11.1 + 8.6 * scrape - 4.8 * prepare, -11.7 - 4.8 * scrape)
		_tip = mouth + V(7.2, 1.35)
		_spark = start.lerp(_tip + V(.1, 1.29), lift)
		_spark.x += 3.6 * sin(PI * lift)
		var shake := smoothstep(.741,.84,u) - smoothstep(.84,.965,u)
		_spark += V(6., 3.1) * shake
		wrist_r = _spark + V(.96 + 1.23 * lift, 5.62)
		var shield := smoothstep(.24, .455, u) * (1. - smoothstep(.754, 1., u))
		_shield = smoothstep(.18, .81, shield)
		var palm := body * V(2.69 + 2.5 * prepare, -7.1 - 2.4 * prepare)
		wrist_l = palm.lerp(_spark + V(-5., 4.75), shield)
		wrist_l += V(-2.9, -2.) * sin(PI * shield)
		_breath = smoothstep(.46, .57, u)
		_puff = _breath
	elif action == "smoke":
		var flick := sin(PI * smoothstep(.051, .15, _drag_cycle))
		var rest := (
			body * V(13.14 + .56 * _accent - 1.16 * flick, -15.8 + rise * 2.61 + 2.12 * flick)
		)
		# Arc out from the collar on the way to his lips.
		var arc := V(1.28, -.71) * sin(PI * _puff)
		wrist_r = rest.lerp(mouth + V(2.58, 3.93), _puff) + arc
		_cigarette_angle = lerp_angle(-.37 + .21 * _accent + .53 * flick, .18, _puff)
		if take < 1.:
			wrist_r = (body * V(11.1, -11.7) + V(.96, 5.62)).lerp(wrist_r, take)
			wrist_l = (body * V(2.69, -7.1)).lerp(wrist_l, take)
		var resting_tip := rest + V(1.63, -3.68) + Vector2.from_angle(_cigarette_angle) * 5.93
		_tip = resting_tip.lerp(mouth + V(7.2, 1.35), _puff) + arc
		_ember_trail = smoothstep(.1, .24, _drag_cycle)
		_breath = 1.
	elif action in ["walk", "idle"]:
		match _look:
			VIOLINIST:
				# A slow rocking violin under the chin. Both wrists derive
				# from its pose so the bow never slips off the bridge.
				_fiddle = Transform2D(-.08 + .065 * _accent, body * V(3., -22.))
				_fingerboard = _fiddle * V(13.9 + 1.31 * _accent, .25)
				wrist_r = _fingerboard + V(-.14, 3.21)
				var theta := -1.11 + .11 * _accent + .09 * cos(phase * 3.95)
				var cross_at := _fiddle * V(3., -1.3)
				_bow = Transform2D(
					theta, cross_at - Vector2.from_angle(theta) * (12. + 7.74 * _accent)
				)
				wrist_l = _bow * V(-1., 1.8)
			DANCER:
				wrist_r = (body * V(16., -11.)).lerp(mouth + V(5., 8.), beat)
			READER, EDITOR, TROUPE:
				# The lower corner and spine track the reader's hands.
				wrist_r = body * V(19., -12. - 3. * beat)
				wrist_l = body * V(4., -10. - 3. * beat)
			USHER:
				wrist_r = body * V(1., -13. - 3. * beat)
				wrist_l = body * V(5., -13. - 3. * beat)
			CAMERA:
				wrist_l = (body * V(-2., -6.)).lerp(mouth + V(-1.6, 3.), beat)
				wrist_r = (body * V(8., -7.)).lerp(mouth + V(7., 2.), beat)
			PORTER:
				wrist_r = body * V(18. - 4.4 * _grasp, -12.3 - .35 * _grasp)
				var knob := wrist_r + _lid * Prop.KNOB
				var hook := knob + V(-2.32, -1.36)
				wrist_l = (body * V(-6., -3.)).lerp(hook, _grasp)
				wrist_l.y -= 5.9 * sin(PI * _grasp)
			HORN:
				wrist_r = head * V(11.41, 13.92 + .58 * _accent)
				wrist_l = head * V(9.3, 7.84 + .51 * _accent)
			DIVA:
				wrist_r = body * V(16., -11. - 7. * beat)
			GUARD:
				# Check a wristwatch, then fold both arms again.
				wrist_l = (body * V(6., -12.)).lerp(body * V(9., -19.), beat)
				wrist_r = (body * V(-4., -13.)).lerp(wrist_l + V(-3., 2.), beat)
			SMOKER:
				wrist_r = body * V(13., -5.6 - beat * 7.)
	if turn < 1. and not _instrument and not startle:
		wrist_l = _last_left.origin.lerp(wrist_l, turn)
		var previous := wrist_r
		wrist_r = _last_right.origin.lerp(wrist_r, turn)
		if action == "match":
			_spark += wrist_r - previous
		elif action == "smoke":
			_tip += wrist_r - previous
	if hanging_up:
		var dock := smoothstep(0., DOCK, returning)
		var frame := transform * _reflect
		var goal := desk - frame.basis_xform(GRIP)
		var hand := _return_grip.lerp(goal, dock) - V(0., 3.6 * sin(PI * dock))
		wrist_l = (frame.affine_inverse() * hand).lerp(wrist_l, smoothstep(DOCK, RELEASE, returning))
	# Hold the open palm through an interrupted strike. Fold the fingers
	# into the hand as the shoulders recoil or he turns for the door.
	_shield = lerpf(_last_shield, _shield, turn)
	_guard_weight = lerpf(_last_guard, guard, turn)
	_arm(R_SLEEVE, shoulder_r, wrist_r, _guard_weight)
	_arm(L_SLEEVE, shoulder_l, wrist_l, _guard_weight)
	if action == "smoke":
		# Index finger and thumb straddle the burning shaft. The ember
		# stays at his lips until the hand has reached the cigarette.
		var grip := _tip - Vector2.from_angle(_cigarette_angle) * lerpf(5.93, 4.96, _puff)
		_bone(R_HAND, wrist_r, wrist_r + (grip - wrist_r).limit_length(4.27), 3.21)
		if take < 1.:
			# Carry the final match grips through the handoff. The wrist
			# positions already ease out, but both palms must turn too.
			var free := _joint[L_HAND]
			var holding := _joint[R_HAND]
			_bone(L_HAND, wrist_l, wrist_l + V(1.53, -2.86), 3.1)
			_bone(R_HAND, wrist_r, wrist_r + V(-.96, -3.86), 3.29)
			_joint[L_HAND] = _joint[L_HAND].interpolate_with(free, take)
			_joint[R_HAND] = _joint[R_HAND].interpolate_with(holding, take)
	elif action == "match":
		_bone(R_HAND, wrist_r, _spark + V(0., 1.76), 3.29)
		var fingers := V(1.53, -2.86).rotated(-.29 * _shield)
		_bone(L_HAND, wrist_l, wrist_l + fingers, 3.1)
	elif phone and _look == SMOKER:
		var unfold := smoothstep(.286,.427,u) * (1. - smoothstep(.52,.729,u))
		_bone(R_HAND, wrist_r, wrist_r + V(1.95, -.8).rotated(-1.04 + 1.13 * unfold), 2.1)
	elif action == "type":
		_bone(R_HAND, wrist_r, wrist_r + V(1., 2.8), 2.74)
		_bone(L_HAND, wrist_l, wrist_l + V(1.6, 2.6), 2.9)
	elif _instrument:
		_bone(R_HAND, wrist_r, _fingerboard, 2.76)
		_bone(L_HAND, wrist_l, _bow.origin, 2.23)
	elif action == "reach":
		_bone(R_HAND, wrist_r, wrist_r + V(1., -2.), 2.4)
		_bone(L_HAND, wrist_l, wrist_l + V(0.,-2.34).rotated(_rouge_angle()), 2.4)
	elif _look == PORTER and action in ["idle", "walk"]:
		_bone(R_HAND, wrist_r, wrist_r + V(3.1, .23), 3.2)
		if _grasp > 0.:
			var grip := V(2.32, 1.36)
			var free := _joint[L_HAND]
			_bone(L_HAND, wrist_l, wrist_l + grip, 2.64)
			_joint[L_HAND] = free.interpolate_with(_joint[L_HAND], _grasp)
	if phone or hanging_up:
		var free := _joint[L_HAND]
		_bone(L_HAND, wrist_l, wrist_l + GRIP, 2.47)
		if hanging_up:
			_joint[L_HAND] = _joint[L_HAND].interpolate_with(free, smoothstep(DOCK, RELEASE, returning))
	# The hand turns independently of the cuff when striking a match
	# or pressing the keys. Uncurl that grip from the last drawn angle
	# while keeping each wrist attached to the newly solved arm.
	if settling >= 0. and settling < _uncurl_time:
		var uncurl := smoothstep(0., _uncurl_time, settling)
		_joint[L_HAND] = _last_left.interpolate_with(_joint[L_HAND], uncurl)
		_joint[R_HAND] = _last_right.interpolate_with(_joint[R_HAND], uncurl)
		_joint[L_HAND].origin = wrist_l
		_joint[R_HAND].origin = wrist_r
	_accessory(light)
	queue_redraw()


func _rouge_angle() -> float:
	return -.16 + .05 * _accent - .44 * _rouge


func _accessory(light: Color) -> void:
	if _prop.dropped or (_action in ["shock", "duck", "die"] and _look != GUARD):
		_prop.release(_time, true)
		return
	var at := Transform2D(0., _joint[R_HAND].origin)
	var piece := Prop.EMPTY
	if _look == GUARD:
		piece = Prop.WATCH
		at = _joint[L_CUFF]
	elif _action == "reach":
		piece = Prop.MIRROR
		at = at.rotated_local(.17 + .13 * _accent + .23 * _rouge)
		var rouge := Transform2D(_rouge_angle(), _joint[L_HAND].origin)
		_prop.secondary = at.affine_inverse() * rouge
	elif _instrument:
		piece = Prop.VIOLIN
		at = _fiddle
		_prop.secondary = at.affine_inverse() * Transform2D(0., _fingerboard)
		_prop.bow = at.affine_inverse() * _bow
	elif _action in ["idle", "sit", "walk"]:
		match _look:
			DANCER:
				piece = Prop.GLASS
				at = at.rotated_local(-.31 * _activity)
			READER, EDITOR, TROUPE:
				piece = Prop.NEWSPAPER
				at = at.rotated_local(-.046 + _activity * .13)
			CAMERA:
				piece = Prop.CAMERA
				at = at.rotated_local(.12 - .22 * _camera_lift)
			PORTER:
				piece = Prop.TRAY
				_prop.secondary = _lid
			HORN:
				piece = Prop.HORN
				at = _joint[HEAD]
			DIVA:
				piece = Prop.FAN
				at = at.rotated_local(_activity * .32 + .14 * _accent)
	if piece == Prop.EMPTY:
		_prop.release(_time, false)
		return
	_prop.page = _cover
	_prop.lift = _camera_lift
	_prop.accent = _accent
	_prop.activity = _activity
	_prop.rim = _rim
	_prop.hold(_reflect * at, piece, _time, light)


# A soft penumbra follows the part of each object that breaks the
# silhouette. Accessory transforms already contain the facing mirror.
func prop_shadow(offset: Vector2) -> Vector4:
	if not visible or not _prop.visible:
		return Vector4.ZERO
	var center: Vector2
	var size: Vector2
	match _prop.kind:
		Prop.MIRROR:
			center = V(0., -9.8)
			size = V(8., 7.)
		Prop.TRAY:
			center = _prop.secondary * V(0., -5.)
			size = V(14., 7.)
		Prop.NEWSPAPER:
			center = V(-7., -4.)
			size = V(13., 9.)
		Prop.VIOLIN:
			center = V(5., 0.)
			size = V(16., 6.)
		Prop.CAMERA:
			center = V(-3., -5.)
			size = V(12., 8.)
		Prop.HORN:
			center = V(16., 19.)
			size = V(11., 10.)
		_:
			return Vector4.ZERO
	center = offset + transform * (_prop.transform * center)
	return Vector4(center.x, center.y, size.x, size.y)


func shadow_anchor() -> Vector2:
	# A point near the jaw, in room coordinates, even when bending down.
	return transform * (_reflect * (_joint[HEAD] * V(.5, -4.)))


# Register the cast silhouette to the nape, with both nonuniform room
# scales in the basis. The flame and the actor are on separate planes.
func profile_pose(offset: Vector2) -> Vector4:
	var head := transform * _reflect * _joint[HEAD]
	var origin := head.origin + offset
	return Vector4(origin.x, origin.y, head.x.x, head.x.y)


func ignition_point() -> Vector2:
	return transform * (_spark if _action == "match" else _tip)


func on_call() -> bool:
	return visible and _pickup > 0.


func off_hook() -> bool:
	# Walking out of the window must not put a dropped receiver back.
	return on_call() or is_finite(_fallen_at)


func drop_receiver(point := Vector2.INF) -> void:
	if is_finite(_fallen_at):
		return
	_fallen_from = transform * _reflect * _receiver_pose()
	if point.is_finite():
		_struck_end = clampf((_fallen_from.affine_inverse() * point).x / 8., -1., 1.)
	_fallen_at = _time
	_return_at = -INF
	_pickup = 0.
	queue_redraw()


func hit(local: Vector2) -> bool:
	return contact(local) == "body"


func strike_accessory(material_name: String) -> void:
	_prop.struck(_time, material_name)


func contact(local: Vector2) -> String:
	if _cuts.is_empty() or not visible:
		return ""
	var point := _reflect.affine_inverse() * local
	for i in JOINTS:
		var q := _joint[i].affine_inverse() * point
		for poly in _collision[i]:
			if Geometry2D.is_point_in_polygon(q, poly):
				return "body"
	if _shield > 0. and Geometry2D.is_point_in_polygon(
		_screen_hand().affine_inverse() * point, pts(PALM)
	):
		return "body"
	# Match and cigarette are only exposed after all the finger cuts have
	# been ruled out. The surrounding smoke and halo are never solid.
	if _action in ["match", "smoke"]:
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, filter_end(), _tip)) < .72:
			return "ash"
		if _action == "match" and point.distance_to(_spark) < .65:
			return "ash"
	if off_hook():
		var handset := _receiver_pose().affine_inverse() * point
		if on_call() and Geometry2D.is_point_in_polygon(handset, pts(KNUCKLES)):
			return "body"
		if Phone.on_handle(self, handset):
			return "receiver"
	# The fingers in front of the bow, paper and horn belong to the
	# guest too. Only the exposed portion of a prop can spare them.
	return _prop.surface(local)


func _draw() -> void:
	if _cuts.is_empty():
		return
	var vertices := PackedVector2Array()
	for i in JOINTS:
		var posed := _reflect * _joint[i]
		if i == COAT and _look == SMOKER:
			var cloth := _cuts[i].duplicate()
			for k in range(_silk_start, _silk_end):
				cloth[k].x += _swing * smoothstep(-13., -5., cloth[k].y)
			vertices.append_array(posed * cloth)
		else:
			vertices.append_array(posed * _cuts[i])
	var smoking := _action == "smoke" or _action == "match"
	var colors := _firelight(vertices) if smoking else _shade
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, vertices, colors)
	draw_set_transform_matrix(_reflect)
	if smoking:
		_cigarette()
	if _shield > 0.:
		_cup_light()
	if off_hook():
		_telephone()
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_in(cycle: float) -> float:
	return smoothstep(.27, .47, cycle) * (1. - smoothstep(.65, .84, cycle))


func _heat() -> float:
	# Hold the brightest coal back until the smoker draws on it.
	return _breath * (.47 + .46 * _puff + .038 * sin(9.8 * _time) + .028 * cos(19. * _time))


func _firelight(vertices: PackedVector2Array) -> PackedColorArray:
	# Light the posed wardrobe from the match and ember. Keep the ink dark,
	# skim the seams and turn the near cuff gold as the match moves up.
	if _match <= 0. and _breath <= 0.:
		return _shade
	var shades := _shade.duplicate()
	var flame := _reflect * (_spark + V(0., -2.8))
	var ember := _reflect * _tip
	var heat := _heat()
	for i in vertices.size():
		var near := vertices[i].distance_squared_to(ember)
		var hot := vertices[i].distance_squared_to(flame)
		var key := _match * maxf(0., 1. - hot / 920.)
		var coal := heat * maxf(0., 1. - near / 165.)
		if key + coal < .01:
			continue
		var bias := .18
		var tone := Color("c74c31")
		match _palette[i]:
			RIM, WHITE, LIGHT, METAL:
				bias = 1.22
				tone = Color("fff6b4")
			LINEN, SEAM:
				bias = 1.08
				tone = Color("ffb152")
			FOLD, SILK:
				bias = .91
				tone = Color("d56538")
		var reflected := shades[i].lerp(Color("ff481b"), .55 * bias * coal * coal)
		# The palm intercepts the match light. Cast its moving shadow
		# back onto the shirt, leaving the knuckles and collar bright.
		if key > .0 and _palette[i] in [LINEN, FOLD, WHITE]:
			var shadow := _reflect * (_joint[L_HAND] * V(.0, 1.6)) - flame
			var ray := vertices[i] - flame
			var along := ray.dot(shadow) / maxf(1., shadow.length_squared())
			var fringe := absf(ray.cross(shadow)) / maxf(1., shadow.length())
			key *= 1. - .73 * smoothstep(1.03,1.6,along) * (1. - smoothstep(2.,7.,fringe))
		shades[i] = reflected.lerp(tone, minf(1., bias * key * key))
	return shades


func filter_end() -> Vector2:
	if _action == "match":
		return _joint[HEAD] * V(4.1, -2.45)
	return _tip - Vector2.from_angle(_cigarette_angle) * lerpf(8., 7.32, _puff)


func _screen_hand() -> Transform2D:
	return _joint[L_HAND].scaled_local(V(1.,.33 + .67 * _shield))


func _cup_light() -> void:
	draw_set_transform_matrix(_reflect * _screen_hand())
	var amber := Color("25142b").lerp(Color("b14429"), _match)
	var trim := Color("5c4e66").lerp(Color("ffce68"), _match)
	g(amber, DARK, PALM, 0)
	p(trim, [-1.85,3.6, -1.62,5.92, -1.22,6.1, -1.32,4.24])
	p(trim, [-.8,7.07, -.23,7.34, -.31,6.01])
	p(trim, [.41,7.9, 1.03,7.46, .54,6.36])
	p(amber, [1.7,6.95, 2.15,6.48, 1.42,4.47])
	l(amber, [.13,1.4, -.44,3.1, -.31,4.86], .33)
	draw_set_transform_matrix(_reflect)


func _cigarette() -> void:
	var mouth := _joint[HEAD] * V(4.1, -2.45)
	var foot := filter_end()
	var stem := (_tip - foot).normalized()
	var shaft := Transform2D(stem.angle(), foot)
	shaft.x *= foot.distance_to(_tip) / 8.
	draw_set_transform_matrix(_reflect * shaft)
	g("fff6cb", "c58a63", [0, -.65, 7.7, -.65, 8, .53, 0, .64])
	p("ae5629", [0, -.65, 1.74, -.65, 1.74, .64, 0, .64])
	p("ffd77c", [1.41, -.62, 1.64, -.62, 1.64, .6, 1.41, .6])
	l("331326", [0, .63, 7.82, .63], .16)
	draw_set_transform_matrix(_reflect)
	if _action == "smoke":
		# Finger shading is painted over the shaft at the actual joint.
		draw_set_transform_matrix(_reflect * _joint[R_HAND])
		p(DARK, [-1.24, 1.53, -.11, 1.84, .44, 3.38, .08, 4.12, -.64, 4., -.92, 2.97])
		l("df7954", [-.69, 4., -.03, 4.12, .44, 3.38], .22)
		draw_set_transform_matrix(_reflect)
	else:
		_light_match()
	if _breath < .01:
		return
	_plume()
	_spent_wick()
	if _action == "smoke":
		_exhale(mouth)
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(), _wash_indices, _wash, _wash_colors
	)
	var pulse := _heat() * (1. - .66 * _match)
	glow(_tip, 10. + 5. * pulse, Color(1., .16, .01, pulse * .71))
	glow(_tip, 3.42 + 1.48 * pulse, Color(1., .23, .02, .88 * _breath))
	glass_glint(_tip, 7.4, Color(1., .47, .11, pulse * .64))
	draw_set_transform_matrix(_reflect * shaft)
	p(Color("bb281c", _breath), [6.48, -.68, 7.83, -.94, 8.37, -.24, 8.12, .65, 6.92, .87])
	p(
		Color("ffbb44", _breath),
		[6.84, -.56, 7.83, -.84, 8.15, -.14, 7.81, .56, 7.22, .63, 7.49, .12]
	)
	dot(Color("ffffcf", pulse), 7.86, -.14, .46 + .21 * _puff)
	draw_set_transform_matrix(_reflect)


func _light_match() -> void:
	var wrist := _joint[R_HAND] * V(0., 2.55)
	draw_line(wrist, _spark, Color("873718"), .88, true)
	draw_line(wrist, _spark, PALE, .41, true)
	dot(Color("6f2732"), _spark.x, _spark.y, .65)
	if _match < .01:
		return
	var catch := 1. - smoothstep(.235, .315, _progress)
	var t := _time
	var base := _spark - V(0., 2.4 * _match)
	glow(base, 29. + 6. * catch, Color("ff491c", .38 * _match))
	glow(base, 13. + 4. * catch, Color("ff7220", .57 * _match))
	glass_glint(_spark, 11. + 5. * catch, Color("ffb742", .7 * _match))
	# A blue root stays on the head of the match. The hotter inner
	# tongue moves less than the tip pulling in the window draught.
	var gust := sin(t * 10.) + .46 * cos(t * 17.6)
	var bend := 1.09 * gust + .68 - 1.8 * draft
	var st := Transform2D(.1 + .096 * gust, _spark)
	st.x *= sqrt(_match) * (1. + .42 * catch)
	st.y *= _match * (1. + .35 * catch + .09 * sin(t * 27.)) * (1. - .27 * _shield)
	draw_set_transform_matrix(_reflect * st)
	g(
		"f84111a1",
		"ffac26",
		[
			0,
			.61,
			-1.99,
			-.35,
			-2.82,
			-2.94,
			-2.28,
			-4.81,
			-2.41,
			-6.76,
			-1.72,
			-6.02,
			-1.43 + bend * .5,
			-7.76,
			bend,
			-11.29,
			bend * .69 + .54,
			-8.65,
			1.77,
			-6.13,
			2.11,
			-4.49,
			2.91,
			-5.46,
			2.79,
			-2.43,
			1.99,
			-.5,
			.65,
			.61
		]
	)
	g(
		"ff9519",
		"ffff95",
		[
			-.15,
			.43,
			-1.66,
			-.79,
			-2.13,
			-2.59,
			-1.03,
			-5.69,
			-.52 + bend * .43,
			-8.84,
			.43 + bend * .38,
			-6.51,
			1.83,
			-4.04,
			2.03,
			-2.41,
			1.34,
			-.53
		]
	)
	g(
		"ffee7a",
		"fffef3",
		[-1.36, -1.65, -1.14, -3.55, .31 * gust, -6.48, 1.34, -2.7, .88, -.65, 0, .29]
	)
	p("a887ff", [0, .63, -1.15, -.66, -1.37, -1.8, -.59, -.83, .65, -.71, 1.22, -1.71, 1.01, -.36])
	dot("ffffe4", 0., -.09, .53)
	draw_set_transform_matrix(_reflect)
	if catch > 0.:
		var strike := clampf((_progress - .20) * 8.7, 0., 1.)
		for i in 6:
			var v := Vector2.from_angle(.26 - .71 * i)
			var reach := (10. + (i * 7 % 9)) * strike + 1.
			var end := _spark + v * reach + V(0., 5.4 * strike * strike)
			draw_line(end - v * 2.64 * catch, end, Color(PALE, catch * _match), .37, true)


# The dense inner edge of an ink wash, one pale ridge and a wide, soft
# falloff. All sections share one mesh so crossing strands cost one draw.
func _ribbon(start: bool, center: Vector2, width: Vector2, tint: Color) -> void:
	var j := _wash.size()
	_wash.append(center - width)
	_wash.append(center - width * .34)
	_wash.append(center - width * .13)
	_wash.append(center)
	_wash.append(center + width * .43)
	_wash.append(center + width)
	_wash_colors.append(Color(tint, 0.))
	_wash_colors.append(Color(tint, tint.a * .25))
	_wash_colors.append(tint)
	_wash_colors.append(Color(tint, tint.a * .87))
	_wash_colors.append(Color(tint, tint.a * .38))
	_wash_colors.append(Color(tint, 0.))
	if not start:
		for k in range(j, j + 5):
			_wash_indices.append(k - 6)
			_wash_indices.append(k - 5)
			_wash_indices.append(k)
			_wash_indices.append(k)
			_wash_indices.append(k - 5)
			_wash_indices.append(k + 1)


# The ember stays at the mouth. The thinner, cooler trail from the
# extinguished match peels away in the draught as the hand goes down.
func _spent_wick() -> void:
	var age := (_progress - .866) * 3. if _action == "match" else _time - _drag_at + .402
	if age <= 0. or age >= .95:
		return
	var strength := smoothstep(0.,.12,age) * (1. - smoothstep(.29,.95,age))
	var lift := smoothstep(.22,.92,age)
	# At the transfer the hand releases the spent stick. Leave the wisp
	# in the air at the height of the belt instead of dragging it back up.
	var source := _spark if _action == "match" else _joint[COAT] * V(11.1,-11.7)
	for i in 22:
		var u := i / 21.
		var f := age * lerpf(lift,1.,u)
		var curl := 2.85 * sin(f * 13. - 1.4 * age) * smoothstep(0.,.3,f)
		var trace := V(curl + (7. - 8. * draft) * f, -22. * f)
		var wide := (.36 + 2.95 * f) * sin(PI * (.09 + .9 * u))
		var tint := Color("bedaff", .56 * strength * (1. - u * u))
		_ribbon(i == 0, source + trace, V(wide, .08 * wide), tint)


func _exhale(mouth: Vector2) -> void:
	# The short jet unrolls into a hollow curl. Its tail slips free
	# of his lips as his shoulders settle after a breath.
	var phase := fposmod(_drag_cycle + .31, 1.) / .36
	if phase > 0. and phase < 1.:
		var power := sin(PI * phase)
		for bank in 2:
			var side := 1. if bank == 0 else -1.
			for i in 39:
				var u := i / 38.
				var f := lerpf(smoothstep(.42, .95, phase), 1., u) * phase
				var turn := smoothstep(.14, .74, f)
				var curl := sin(turn * 5.34)
				var x := 20. * f + 4.25 * curl - 9. * draft * f * f
				var y := -24. * f * f - 1.11 * sin(9. * f) + side * turn * (2.4 + 1.17 * curl)
				var axis := V(.71 * turn, 1. - .82 * turn)
				var w := (.57 + 10. * f) * (1. + .33 * sin(13. * f + side))
				var alpha := power * (1. - smoothstep(.41, 1., u)) * smoothstep(0., .1, u)
				var tint := (
					Color("d4e6ff", .56 * alpha) if bank == 0 else Color("f2f9fe", .42 * alpha)
				)
				_ribbon(i == 0, mouth + V(x, y), axis * w * side, tint)
	if _ember_trail > 0. and _ember_trail < 1.:
		var ash := _tip + V(1.2 + 1.64 * _ember_trail, 18. * _ember_trail * _ember_trail)
		draw_line(ash - V(.22, 1.3), ash, Color("fd944f", 1. - _ember_trail), .48, true)


func _plume() -> void:
	_wash.clear()
	_wash_colors.clear()
	_wash_indices.clear()
	# Move the upper stream with the past gesture so the hand leaves a
	# trail as he lowers it. The breeze curls that trail away from the cage.
	for bank in 2:
		var phase := _time * (2.67 + bank * .26) + bank * 1.83
		var tint := Color("f0f9ff") if bank == 0 else Color("bddbff")
		for i in 45:
			var u := i / 44.
			var past := 1.
			if _action == "smoke" and _time - _drag_at > u * 1.07:
				past = _draw_in(fposmod(_drag_cycle - u * .235, 1.))
			var angle := phase - 13.6 * u
			var eddy := sin(angle) + .24 * sin(angle * 2. + phase * .41)
			var curl := smoothstep(.02, .46, u) * (3.26 + bank * .83)
			var trail := (_puff - past) * smoothstep(0., .56, u)
			var x := eddy * curl + trail * 6.4 - (1. - past) * smoothstep(0., .7, u) * 8.24
			x += past * 1.34 * sin(PI * u) - draft * 10. * u * u
			var y := -u * (32. + 3.6 * bank) + 8.6 * trail + curl * .39 * cos(angle)
			var width := (.63 + 5.4 * u + bank * .57) * (1. + .37 * sin(angle + 1.2))
			var alpha := (1. - u * u) * _breath * (.76 if bank == 0 else .48)
			alpha *= smoothstep(.0, .1, u + .03)
			if _action == "match":
				alpha *= smoothstep(.0, .33, (_progress - .44) * 2.7 - .62 * u)

			var lit := Color("ffcc8f").lerp(tint, smoothstep(.0, .28 + .13 * _match, u))
			_ribbon(i == 0, _tip + V(x, y), V(width, .13 * width * cos(angle)), Color(lit, alpha))


func _receiver_pose() -> Transform2D:
	# The lacquered handset retains the cradle's width and thickness.
	var local := (transform * _reflect).affine_inverse()
	if is_finite(_fallen_at):
		# Follow the original room-space release, independent of the
		# retreating caller. A struck bell kicks up and twists on the cord.
		var dt := clampf(_time - _fallen_at, 0., .6)
		var at := _fallen_from.origin
		at.y = minf(103., at.y + 288. * dt * dt - 42. * absf(_struck_end) * dt)
		at.x += (8. if _study else -8.) * dt + _struck_end * 13. * sin(dt * PI / .6)
		var spin := 4.1 - 11. * _struck_end
		return local * Transform2D(_fallen_from.get_rotation() + spin * dt, at)
	var angle := _pickup * (.57 + _joint[HEAD].get_rotation())
	# Tilt the lower cup back under the jaw as the listener lifts his chin.
	angle += _pickup * .075 * smoothstep(-.13, -.32, _joint[HEAD].get_rotation())
	# Lead with the earpiece. Both seated and fully held angles stay
	# registered to the heel of the palm.
	angle += .24 * sin(PI * _pickup)
	var grip := _joint[L_HAND].origin + GRIP
	local.origin = grip
	return local.rotated_local(angle)


func _lead(handset: Transform2D) -> PackedVector2Array:
	var frame := transform * _reflect
	var socket := (V(42., 64.) if _study else V(86., 62.)) + telephone_offset
	var plug := frame.affine_inverse() * socket
	var hand := handset * V(9., 4.)
	var fallen := is_finite(_fallen_at)
	var slack := 1. if fallen else smoothstep(0., .4, _pickup)
	var sign_x := -1. if _study else 1.
	# The bight lags the initial lift and then settles under gravity. Use
	# the same phase on a paused call, with a separate tug after a knock.
	var age := maxf(0., (_progress - .08) * (10. if _study else 3.65))
	if fallen:
		age = maxf(0., _time - _fallen_at)
	var sway := sin(age * 9.) * exp(-2.4 * age)
	var drag := (6.8 * sway + .85 * sin(_time * 3.1)) * sign_x
	var a := hand + V(4.6 * sign_x + drag, 10. + 17. * _pickup) * slack
	var b := plug + V(8.8 * sign_x + .45 * drag, 14. - 2. * sway) * slack
	var lead := PackedVector2Array()
	for i in 81:
		var u := i / 80.
		var q := hand.bezier_interpolate(a, b, plug, u)
		var tangent := hand.bezier_derivative(a, b, plug, u).normalized()
		var wind := TAU * u * 11.
		var knot := smoothstep(0., .09, u) * (1. - smoothstep(.9, 1., u))
		lead.append(q + knot * (.44 * tangent.orthogonal() * sin(wind) + .22 * tangent * cos(wind)))
	return lead


func _telephone() -> void:
	var handset := _receiver_pose()
	var coil := _lead(handset)
	var slack := 1. if is_finite(_fallen_at) else smoothstep(0., .4, _pickup)
	var warm := float(telephone_power)
	var metal := Color("6b82ac").lerp(Color("df913d"), warm)
	var shine := Color("9dbce9").lerp(Color("fff2ba"), warm)
	# A trace of copper under the black binding separates the wire from
	# his sleeve. It has no solid silhouette or interaction of its own.
	var braid := PackedColorArray()
	braid.resize(coil.size())
	for i in coil.size():
		var u := float(i) / (coil.size() - 1)
		var ridge := .5 + .5 * cos(11. * TAU * u)
		var glint := maxf(0., sin(TAU * u + .74 * _time))
		var light := .28 + ridge * .18 + glint * .16
		braid[i] = Color(DARK.lerp(metal, light), slack)
	draw_polyline(coil, Color(DARK, slack), 1.08, true)
	draw_polyline_colors(coil, braid, .54, true)
	draw_set_transform_matrix(_reflect * handset)
	Phone.paint(self, metal, shine)
	if not is_finite(_fallen_at):
		draw_set_transform_matrix(_reflect * handset)
		p("14132b", KNUCKLES)
		l(shine, [-2.96, -.3, -2.21, -1.33, -.61, -1.92, 1., -1.56], .43)
		l(metal.darkened(.34), [-1.29, -1.59, -1.64, -.28, -1.29, .51], .37)
		l(metal.darkened(.39), [.24, -1.69, -.03, -.33], .35)
	draw_set_transform_matrix(_reflect)
