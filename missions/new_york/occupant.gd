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
	BELLE,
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
const BRASS := Color("e8a258")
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
var _match := 0.
var _breath := 0.
var _puff := 0.
var _drag_cycle := 0.
var _switch := false
var _pickup := 0.
var _drag_at := -INF
var _last_pose := -INF
var _last_body := Transform2D.IDENTITY
var _last_angle := 0.
var _last_left := Vector2.ZERO
var _last_right := Vector2.ZERO


func configure(index: int, role: String) -> void:
	_look = SMOKER if role == "smoker" else GUARD if role == "guard" else posmod(index, 12)
	_study = role == "guest" and index == 0
	if _study:
		_look = CLERK
	if index == 16 and role == "guest":
		_look = EDITOR
	_dress = _look in [BELLE, STARLET, DIVA, DANCER, TROUPE]
	_offset = fposmod(index * 4.819, 13.741)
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
				_cut(
					INK,
					[-1.12, -1.04, 1., -.6, 1.59, 1.51, 1.1, 3.16, -1.05, 3.74, -1.48, 1.92],
					true
				)
				_cut(SEAM, [1, -.56, 1.59, 1.51, 1.09, 3.1, .41, 1.09])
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
	_cut(WHITE, [-2.94, -24.96, .72, -22.67, -1.95, -18.64, -4.23, -23.02])
	_cut(WHITE, [1.58, -22.78, 3.23, -24.57, 4.94, -22.91, 4.26, -19.33])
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
		BELLE, TROUPE:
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
	var palette: Array[Color] = [
		midnight,
		fabric,
		Color("0c0a20"),
		fabric.lerp(rim, .061),
		slate.lerp(rim, .15),
		slate.lerp(rim, .28),
		fabric.lerp(DYES[_look], .17),
		slate.lerp(rim, .25),
		slate.lerp(rim, .33),
		slate.lerp(rim, .18),
		midnight.lerp(rim, .11),
		rim,
	]
	# The pale rolled shirt is a clue on the dossier. Keep a little
	# reflected colour even when the rest of his wardrobe falls to ink.
	if _look == SMOKER:
		var fill := smoothstep(.26, .98, key.r)
		palette[LINEN] = Color("4e5788").lerp(Color("957976"), fill).lerp(Color("ffc777"), _match)
		palette[FOLD] = Color("242655").lerp(Color("543744"), fill).lerp(Color("b35032"), _match)
		palette[RIM] = Color("889dd3").lerp(Color("ffdd95"), fill)
		palette[WHITE] = Color("94a7df").lerp(Color("ffdca7"), fill)
		palette[JEWEL] = Color("952438")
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


func _arm(start: int, root: Vector2, wrist: Vector2) -> void:
	var bend := -1. if start == L_SLEEVE else 1.
	# Keep the elbow down as hands turn inwards. The apparent arm
	# length shortens at the turn instead of flipping the bend sign.
	var d := wrist - root
	var reach := d.orthogonal().normalized() * bend
	var up := 1. - smoothstep(-1., 12., d.y)
	var out := smoothstep(2., 8., d.x)
	if start == R_SLEEVE:
		var posed := _action in ["smoke", "match", "open", "phone", "sit"] or _switch
		if _action == "idle" and _look not in [GUARD, SMOKER, USHER]:
			posed = true
		reach = reach.lerp(V(.43, .91), 1. if posed else up * out)
	else:
		reach = reach.lerp(V(-.91, .66), up * (1. - out))
	var arc := sqrt(maxf(1.4, 10.7 * 10.7 - d.length_squared() * .25))
	var joint := root + d * .5 + reach * arc
	_bone(start, root, joint, 11.)
	_bone(start + 1, joint, wrist, 10.)
	var hand := (wrist - joint).normalized()
	_bone(start + 2, wrist, wrist + hand, 1.)


func _legs(pelvis: Vector2, stride: float, walk: bool, sink: float) -> void:
	for i in 2:
		var side := 1. if i == 0 else -1.
		var hip := pelvis + V(side * 3., 0.)
		var step_pos := side * sin(stride)
		var foot := V(side * 5., -1.)
		if walk:
			foot += V(step_pos * 9., -maxf(0., side * cos(stride)) * 5.)
		foot.y += 27. * sink
		var knee := _elbow(hip, foot, 1., 16.36)
		var idx := i * 2
		_bone(idx, hip, knee, 17.)
		_bone(idx + 1, knee, foot, 16.6)


func present(t: float, action: String, progress: float, light: Color, facing: float) -> void:
	if _cuts.is_empty():
		return
	# A short weight transfer between blocking marks. Use the scene clock
	# so stopping time also stops the turn. A seek samples the new pose.
	if action != _action:
		_last_pose = -INF
		if (
			_action != ""
			and t > _time
			and t - _time < .12
			and (action == "walk" or _action == "walk")
			and action not in ["shock", "duck", "die"]
			and _action not in ["shock", "duck", "die"]
		):
			_last_pose = _time
			_last_body = _joint[COAT]
			_last_angle = _joint[HEAD].get_rotation()
			_last_left = _joint[L_HAND].origin
			_last_right = _joint[R_HAND].origin
	var settling := t - _last_pose
	var turn := smoothstep(0., .18, settling) if settling >= 0. and settling < .18 else 1.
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
	_shade_wardrobe(light)
	# A long pause at either end of each small daily gesture. Offsets and
	# durations differ, so neighbouring residents never perform in unison.
	var phase := t + _offset
	_activity = smoothstep(-.14, .87, sin(phase * (.67 + _look * .023)))
	_switch = action == "idle" and not _study and _look in [CLERK, STARLET]
	var walk := action == "walk"
	var duck := action == "duck"
	var down := action == "die"
	var startle := action == "shock"
	var phone := action == "phone" or _switch
	var fall := smoothstep(.12, .92, u) if down else 0.
	var crouch := smoothstep(.07, .85, u) if duck else 0.
	var tense := sin(PI * u) if startle else 0.
	var recoil := (smoothstep(0., .13, u) * (1. - smoothstep(.15, .52, u))) if down else 0.
	var stride := phase * 7.6
	var rise := sin(phase * 2.31) * .36
	var lean := .044 * sin(phase * .97) + .032
	var nod := .052 * sin(phase * 1.5)
	var shoulder := .0
	var elapsed := t - _drag_at
	_puff = 0.
	if action == "smoke":
		_drag_cycle = fposmod(phase * .219, 1.)
		if elapsed >= 0. and is_finite(elapsed):
			_drag_cycle = fposmod(.53 + elapsed * .219, 1.)
		_puff = _draw_in(_drag_cycle)
		var release := smoothstep(.62, .83, _drag_cycle) * (1. - smoothstep(.88, 1., _drag_cycle))
		nod += .082 * _puff - .113 * release
		lean = .032 + .013 * sin(phase * .97) + .027 * _puff - .015 * release
		rise -= .34 * _puff
	if walk:
		lean = .145
		rise = -absf(cos(stride)) * 1.6
		shoulder = sin(stride) * 1.78
	elif action == "match":
		var incline := smoothstep(.04, .35, u) * (1. - smoothstep(.7, 1., u))
		lean = .033 + .038 * incline
		nod = .08 + .258 * incline
	elif action == "idle":
		if _look in [READER, EDITOR, USHER, TROUPE]:
			nod = .22 + .16 * _activity
			lean = .11
		elif _look == SMOKER:
			nod = -.072 * _activity
		elif _look == GUARD:
			lean = -.07
			rise += .96
			nod = -.145 + .2 * _activity
	elif phone:
		nod = -.04 + .18 * sin(t * 3.83)
	if (_look == SMOKER or _look == GUARD) and (action == "open" or phone):
		lean = .032 + .017 * sin(phase * .97)
	if down:
		lean = -.30 * recoil + 1.43 * smoothstep(.12, .76, u)
		nod = -.27 * recoil + .47 * fall
	elif duck:
		lean = 1.16 * smoothstep(0., .69, u)
		nod += .22
	elif startle:
		lean -= .23 * tense
		nod += .16 * tense
	var sink := fall + crouch
	var sway := .68 if _look in [SMOKER, GUARD] else 1.21
	# Transfer weight to the chair in a small forward arc. The cutout
	# remains at a fixed scale in the window, including during a startle.
	var seat := u if action == "sit" else .0
	if action == "sit":
		var fold := sin(seat * PI)
		lean += .43 * fold - .072 * seat
		nod += (.09 + .11 * _activity) * seat
		rise += 6.2 * seat
	if action == "reach":
		lean += .09 * u
		nod -= (.23 + .09 * _activity) * u
	var pelvis := V(
		sway * sin(phase * .72) - 4. * sink,
		-34.35 + 54. * fall + 64. * crouch + tense * 6. + rise * .25
	)
	_legs(pelvis, stride, walk, sink)
	var body := Transform2D(lean, pelvis + V(0., rise))
	var angle := lean + nod
	if turn < 1.:
		body = _last_body.interpolate_with(body, turn)
		angle = lerp_angle(_last_angle, angle, turn)
	_joint[COAT] = body
	var neck := body * V(1.43, -26.68)
	var head := Transform2D(angle, neck)
	_joint[HEAD] = head
	var mouth := head * V(4.1, -2.45)
	var elbow_l := body * V((-7.47 if _look == SMOKER else -6.8) + shoulder, -19.3)
	var elbow_r := body * V(6.36 - shoulder, -19.)
	var wrist_l := body * V(-6., -3.)
	var wrist_r := body * V(11., .3)
	var beat := _activity
	_breath = 0.
	if walk:
		wrist_l = elbow_l + V(-11.5 * sin(stride), 16.8 + 2.16 * cos(stride))
		wrist_r = elbow_r + V(11.5 * sin(stride), 16.8 - 2.16 * cos(stride))
	elif duck or down or startle:
		wrist_l = elbow_l + V(-9. - recoil * 4., 15. - 16. * tense)
		wrist_r = elbow_r + V(6. + recoil * 4., 14. - 22. * tense)
		if duck:
			wrist_l = elbow_l.lerp(neck + V(-8., -3.), smoothstep(0., .25, u))
			wrist_r = elbow_r.lerp(neck + V(8., -3.), smoothstep(0., .33, u))
	elif action == "sit":
		if _look == DANCER:
			wrist_r = body * V(15., -10.)
			wrist_r = wrist_r.lerp(mouth + V(5.6, 7.8), .71 + .29 * beat)
			wrist_l = body * V(6., -9.)
		else:
			wrist_r = body * V(19., -16. - 3. * beat)
			wrist_l = body * V(4., -13. - 3. * beat)
	elif action == "reach":
		wrist_r = body * V(16., -10.)
		wrist_r = wrist_r.lerp(body * V(22., -30. - 3. * beat), u)
		wrist_l = body * V(-2., -7.)
	elif action == "open":
		var push := smoothstep(.01, .72, u)
		var release := smoothstep(.72, 1., u)
		wrist_r = body * V(14., lerpf(-10., -38., push))
		wrist_l = body * V(8., lerpf(-9., -31., push))
		wrist_r = wrist_r.lerp(body * V(15., -16.), release)
		wrist_l = wrist_l.lerp(body * V(-7., -2.), release)
	elif phone:
		_pickup = 1. if _switch else smoothstep(0., .154, u) * (1. - smoothstep(.86, 1., u))
		var cradle := (
			transform.affine_inverse() * V(76., 58.) if _look == SMOKER else body * V(-9.1, -.83)
		)
		if _study:
			cradle = transform.affine_inverse() * V(37., 61.)
		wrist_l = cradle.lerp(head * V(-4., -2.), _pickup)
		wrist_r = body * V(13. + 5. * beat, -8. - _pickup * (3. + 10. * beat))
	elif action == "match":
		var lift := smoothstep(.25, .49, u) * (1. - smoothstep(.72, 1., u))
		var strike := smoothstep(.13, .22, u) * (1. - smoothstep(.22, .29, u))
		var start := body * V(11.1 + 5.8 * strike, -11.7 - 2.9 * strike)
		_tip = mouth + V(7.2, 1.35)
		_spark = start.lerp(_tip + V(.1, 1.29), lift)
		wrist_r = _spark + V(.96, 5.62)
		wrist_l = (body * V(2.69, -7.1)).lerp(_spark + V(-4.1, 3.2), lift)
		_breath = smoothstep(.46, .57, u)
		_puff = _breath
	elif action == "smoke":
		var rest := body * V(12.2, -16.86 + rise * 2.61)
		wrist_r = rest.lerp(mouth + V(2.26, 2.91), _puff)
		if elapsed >= 0. and elapsed < .39:
			var take := smoothstep(0., .39, elapsed)
			wrist_r = (body * V(12., -6.)).lerp(wrist_r, take)
			wrist_l = (body * V(2.69, -7.1)).lerp(wrist_l, take)
		_tip = (rest + V(8., -3.3)).lerp(mouth + V(7.2, 1.35), _puff)
		_breath = 1.
	elif action == "idle":
		match _look:
			BELLE, DANCER:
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
				wrist_r = body * V(18. + rise, -11.)
			HORN:
				wrist_r = mouth + V(9., 15.)
				wrist_l = mouth + V(1., 12.)
			DIVA:
				wrist_r = body * V(16., -11. - 7. * beat)
			GUARD:
				wrist_r = body * V(-4., -13.)
				wrist_l = body * V(6., -12.)
			SMOKER:
				wrist_r = body * V(13., -5.6 - beat * 7.)
	if turn < 1.:
		if not phone:
			wrist_l = _last_left.lerp(wrist_l, turn)
		if action not in ["match", "smoke"]:
			wrist_r = _last_right.lerp(wrist_r, turn)
	_arm(R_SLEEVE, elbow_r, wrist_r)
	_arm(L_SLEEVE, elbow_l, wrist_l)
	if action == "smoke":
		# Aim the last bone at the moving filter of the cigarette.
		var grip := _tip - V(6.7, -.95).lerp(V(4.79, 1.05), _puff)
		_bone(R_HAND, wrist_r, wrist_r + (grip - wrist_r).limit_length(2.84), 2.84)
	queue_redraw()


func shadow_anchor() -> Vector2:
	# A point near the jaw, in room coordinates, even when bending down.
	return transform * (_reflect * (_joint[HEAD] * V(.5, -4.)))


func ignition_point() -> Vector2:
	return transform * (_spark if _action == "match" else _tip)


func on_call() -> bool:
	return visible and (_action == "phone" or _switch)


func hit(local: Vector2) -> bool:
	if _cuts.is_empty() or not visible:
		return false
	var point := _reflect.affine_inverse() * local
	for i in JOINTS:
		var q := _joint[i].affine_inverse() * point
		for poly in _collision[i]:
			if Geometry2D.is_point_in_polygon(q, poly):
				return true
	return false


func _draw() -> void:
	if _cuts.is_empty():
		return
	var vertices := PackedVector2Array()
	for i in JOINTS:
		vertices.append_array((_reflect * _joint[i]) * _cuts[i])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, vertices, _shade)
	draw_set_transform_matrix(_reflect)
	if _action == "smoke" or _action == "match":
		_cigarette()
	elif _switch or _action == "phone":
		_telephone()
	elif _action in ["idle", "sit"]:
		_prop()
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_in(cycle: float) -> float:
	return smoothstep(.27, .47, cycle) * (1. - smoothstep(.65, .84, cycle))


func _cigarette() -> void:
	var t := _time
	var mouth := _joint[HEAD] * V(4.15, -2.37)
	var foot := mouth if _action == "match" else _tip - V(8., -.95).lerp(V(7.2, 1.35), _puff)
	var stem := (_tip - foot).normalized()
	draw_line(foot, _tip, DARK, 1.57, false)
	draw_line(foot + stem * .38, _tip, PALE, 1.03, false)
	draw_line(foot, foot + stem * 1.77, Color("c58543"), .97, false)
	if _action == "match":
		var wrist := _joint[R_HAND].origin
		draw_line(wrist, _spark, Color("9b4d23"), 1.02, true)
		draw_line(wrist, _spark, PALE, .43, true)
		if _match > .01:
			glow(_spark, 30., Color("ff471d9e") * _match)
			glow(_spark, 16., Color("ff8b22") * _match)
			glass_glint(_spark, 12., Color("ffda87a6") * _match)
			var size := _match * (.99 + .08 * sin(47. * t))
			var st := Transform2D(sin(t * 28.) * .096, _spark)
			st.x *= _match
			st.y *= size
			draw_set_transform_matrix(_reflect * st)
			p(
				"ff761a",
				[
					-.2,
					.83,
					-2.1,
					-.81,
					-2.7,
					-3.7,
					-1.27,
					-6.3,
					-1.38,
					-9.7,
					1.5,
					-6.4,
					1.74,
					-4.9,
					2.9,
					-5.7,
					2.4,
					-1.3,
					.46,
					.84
				]
			)
			p(
				"ffec76",
				[0, .82, -1.57, -1.04, -2.02, -3.18, .06, -7.4, .33, -4.44, 1.93, -3.61, 1.59, -.7]
			)
			p("fffde4", [0, .77, -1.34, -1.74, .2, -4.6, 1.29, -1.74])
			draw_set_transform_matrix(_reflect)
			var strike := smoothstep(.2, .3, _progress)
			if strike < 1.:
				for i in 5:
					var v := Vector2.from_angle(-.12 - .72 * i)
					draw_line(
						_spark + v * (6. + 7. * strike),
						_spark + v * (10. + 6. * strike),
						Color(PALE, 1. - strike),
						.8,
						true
					)
	if _breath < .01:
		return
	var pulse := _breath * (.65 + .26 * _puff + .073 * sin(10. * t))
	glow(_tip, 8. + 5. * _puff, Color(1., .16, .01, pulse))
	dot(Color(1., .17, .018, _breath), _tip.x, _tip.y, 1.35)
	dot(Color(1., .91, .53, pulse), _tip.x, _tip.y, .74)
	_plume()


func _plume() -> void:
	# Two translucent streams fold over one another. Sample the past
	# gesture for the high wisps so only the root is pinned to the ember.
	# Keep the curl between the face and cage as the hand comes down.
	var vertices := PackedVector2Array()
	var shades := PackedColorArray()
	var faces := PackedInt32Array()
	var lit := Color("e7f4ff").lerp(PALE, _match)
	var lit_match := _action == "match"
	for bank in 2:
		var opacity := .96 if bank == 0 else .59
		var start := _time * (2.57 + bank * .27) + bank * 2.19
		for i in 33:
			var u := i / 32.
			var past := 1. if lit_match else _draw_in(fposmod(_drag_cycle - u * .208, 1.))
			var curl := sin(start - 9.76 * u) + .24 * cos(start * 1.43 - 13. * u)
			var side := (4.66 + bank * 1.1) * curl + (-10.1 + bank * 2.4 + 11. * past)
			var trail := (_puff - past) * smoothstep(0., .66, u)
			# The open sash draws the smoke away from the birdcage.
			var draft := smoothstep(.03, .37, u) * (1. - smoothstep(.41, .89, u))
			var x := side * u + trail * 7.76 - 3.45 * (1. - past) * draft
			var y := -u * (31. + 4. * bank)
			var plume := _tip + V(x, y)
			var width := .79 + (u * 3.86 + bank * 1.22) * (1. + .48 * sin(start - 7. * u))
			var j := vertices.size()
			vertices.append(plume - V(width, 0))
			vertices.append(plume - V(width * .18, 0))
			vertices.append(plume + V(width * .35, 0))
			vertices.append(plume + V(width, 0))
			var alpha := (1. - u) * opacity * _breath
			shades.append(Color(lit, 0.))
			shades.append(Color(lit, alpha))
			shades.append(Color(lit, alpha * .5))
			shades.append(Color(lit, 0.))
			if i > 0:
				for k in range(j, j + 3):
					faces.append(k - 4)
					faces.append(k - 3)
					faces.append(k)
					faces.append(k)
					faces.append(k - 3)
					faces.append(k + 1)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), faces, vertices, shades)


func _telephone() -> void:
	var hand := _joint[L_HAND].origin
	var angle := lerpf(-.91, _joint[HEAD].get_rotation(), _pickup)
	var receiver := Transform2D(angle, hand + V(4., 2.).rotated(angle))
	draw_set_transform_matrix(_reflect * receiver)
	p(
		DARK,
		[-8, -7, -5, -9, -3, -8, -3, -5, -5, -4, -3, .4, -1, .4, 1, 3, -1, 4.5, -5, 3.1, -8, -2]
	)
	l("756179", [-7, -6.6, -6, -2.8, -3.5, 1], .74)
	draw_set_transform_matrix(_reflect)
	hand = receiver * V(-5., -1.)
	if _look == SMOKER or _study:
		# The plug stays on the desk when the receiver is lifted. Wrap
		# the coil around its tangent so each turn reads at 12×.
		var plug := transform.affine_inverse() * (V(28., 69.) if _study else V(85., 66.))
		var a := hand + V(-4., 11. + 23. * _pickup)
		var b := plug + V(-8., 11.)
		var coil := PackedVector2Array()
		for i in 145:
			var u := i / 144.
			var q := hand.bezier_interpolate(a, b, plug, u)
			var tangent := hand.bezier_derivative(a, b, plug, u).normalized()
			var angle_at := 16. * TAU * u
			coil.append(
				q + .56 * tangent.orthogonal() * sin(angle_at) + .28 * tangent * cos(angle_at)
			)
		draw_polyline(coil, DARK, .29, true)
		return
	for i in 10:
		var a := V(sin(float(i) * PI * .5) * 1.8, i * 2.17)
		var b := V(sin(float(i + 1) * PI * .5) * 1.8, 2.17 + i * 2.17)
		draw_line(hand + a, hand + b, DARK, .74, true)


func _prop() -> void:
	var hand := _joint[R_HAND].origin
	var now := _activity
	match _look:
		BELLE, DANCER:
			draw_set_transform_matrix(_reflect * Transform2D(-.29 * now, hand))
			p(DARK, [-5, -10, 5, -10, .5, -5, .52, .66, 3, 2, -3, 2, -.54, .65, -.55, -5])
			p("c74f45", [-2.82, -8.82, 3.5, -9.08, 0, -5.72])
			l(PALE, [-5, -10, 4.67, -10], .64)
		READER, EDITOR, TROUPE:
			draw_set_transform_matrix(_reflect * Transform2D(-.046 + now * .13, hand))
			p(DARK, [-16, -10, -8, -8, 1.7, -12, .91, .62, -7, 4.7, -15.7, 2.33])
			p(Color("926e60"), [-15, -9, -8, -7, -7.3, 3.84, -14.8, 1.8])
			p(Color("e8b569"), [-15.5, -10., -8., -8., 1.7, -12., -7.97, -7.09])
			p(Color("ac826b"), [-7.32, -7, .9, -10, -.12, -.1, -7, 3.3])
			l("564055", [-14, -7, -9, -5.9], 1.3)
			for i in 3:
				var y := -4. + i * 1.6
				l("64516a", [-13.71, y, -9.24, y + 1.22], .49)
				l("70596b", [-5.37, y, -1.93, y - 1.21], .53)
		CAMERA:
			draw_set_transform_matrix(_reflect * Transform2D(.04, hand))
			box("110d20", -10, -6, 12, 7)
			box(Color("675575"), -8, -7.5, 4, 2)
			box("453853", 1.65, -5.16, 3.4, 5.09)
			box(PALE, 4.86, -4.88, .73, 4.76)
			dot("b53443", -6, -4, 1)
		PORTER:
			draw_set_transform_matrix(_reflect * Transform2D(0., hand))
			p(DARK, [-12, -2, 12, -2, 9, .62, -9, .62])
			p(DARK, [-8, -2.2, -7, -5.88, -3.88, -9.33, 1.55, -10, 6, -8, 8, -2.2])
			p(Color("675575"), [1, -9.89, 6, -8, 8, -2.2, 6.2, -2.2, 4.7, -7.3])
			dot(BRASS, 0, -10.4, 1.04)
			l(BRASS, [-11, -2.3, 10, -2.3], .79)
		HORN:
			draw_set_transform_matrix(_reflect * _joint[HEAD])
			p(
				DARK,
				[
					4,
					-3,
					9,
					-2,
					13,
					9,
					17,
					19,
					21,
					12,
					25,
					14,
					21,
					25,
					16,
					28,
					11,
					27,
					6,
					17,
					8,
					11,
					7,
					.87,
					4,
					.6
				]
			)
			p(
				BRASS,
				[
					4,
					-2,
					8.65,
					-1.4,
					16,
					21,
					18,
					23,
					21,
					14,
					23.77,
					15.9,
					20.33,
					25,
					16.66,
					26.4,
					12.43,
					24.16,
					8.2,
					.11
				]
			)
			p("f6ca71", [17.2, 10, 26.6, 12, 24.35, 17, 21, 16.9])
			l(PALE, [20, 10.82, 26.16, 12.37], .78)
		DIVA:
			draw_set_transform_matrix(_reflect * Transform2D(now * .36, hand))
			for i in 7:
				var a := Vector2.from_angle(-2.83 + i * .36) * 12.
				var b := a.rotated(.4)
				draw_colored_polygon(
					PackedVector2Array([Vector2.ZERO, a, b]),
					Color("aa3347") if i % 2 else Color("67194a")
				)
				draw_line(a, b, BRASS, .71, true)
