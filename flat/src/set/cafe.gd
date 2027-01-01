extends RefCounted
## The coffee house: an arch cut deep in the wall, its shelves, the awning
## and the timber that carries it. Traced 50 units right of where it stands.
const Paper := preload("res://src/paint/paper.gd")
const IN := Paper.CAFE
const X := -50.


static func _t(warm, night := .13) -> Paper.Tone:
	return Paper.room(warm, IN, night)


static func room() -> Paper:
	var p := Paper.new()
	p.shift(X)
	# The plastered face round the arch, lit from inside and by the lantern.
	var face_low := Paper.tone("#5a62c4", "#ffa25a", Vector4(1., .35, 0., 0.), 1.)
	var face_high := Paper.tone("#5661c6", "#f88748", Vector4(.94, .4, 0., 0.), 1.)
	var brow := Paper.curve([183, 445, 215, 426, 250, 405, 285, 389, 330, 380], 4)
	var fall := Paper.curve([405, 392, 440, 416, 468, 458, 487, 498, 493, 526], 5)
	p.shape(
		Paper.join([[143, 746, 143, 566, 160, 523], brow, fall, [519, 527, 519, 746]]),
		Paper.ramp(face_high, face_low, 0., 390., 0., 740.)
	)
	# The arch's thickness, brightest on the left where it faces the lamp.
	var out_l := Paper.curve([167, 746, 167, 577, 177, 530, 195, 488, 222, 451, 256, 424, 291, 406, 327, 397], 5)
	p.shape(Paper.join([out_l, [340, 399, 300, 410, 187, 560, 187, 746]]), Paper.ramp(_t("#fb9040"), _t("#ffb24e"), 0., 420., 0., 740.))
	p.shape([474, 560, 500, 600, 500, 746, 474, 746], Paper.ramp(_t("#fc9b45"), _t("#ffb24e"), 0., 560., 0., 740.))
	_interior(p)
	_shelves(p)
	return p


static func _interior(p: Paper) -> void:
	var left := Paper.curve([187, 746, 187, 556, 195, 515, 212, 480, 240, 446, 276, 418, 326, 399], 5)
	var right := Paper.curve([355, 402, 396, 434, 425, 471, 447, 512, 462, 560, 478, 610, 478, 746], 5)
	# Dark rose under the crown, glowing low. Some of the lamp's light finds its
	# way up between the niches.
	var back := func(at: Vector2) -> Paper.Tone:
		var hot := Color("#8a3735").lerp(Color("#b94b3a"), smoothstep(410., 505., at.y)).lerp(Color("#ee7a52"), smoothstep(500., 625., at.y))
		hot = hot.lerp(Color("#bd5039"), .8 * (1. - smoothstep(6., 62., ((at - Vector2(313., 428.)) * Vector2(1., 1.3)).length())))
		hot = hot.lerp(Color("#fb9149"), .75 * (1. - smoothstep(30., 150., (at - Vector2(392., 628.)).length())))
		return _t(hot.lerp(Color("#f68a4c"), smoothstep(660., 745., at.y) * .6))
	p.spread(Paper.join([left, right]), 26., back)
	# The side wall turns out of the back one. Up under the crown there's no
	# telling where.
	var side := func(at: Vector2) -> Paper.Tone:
		var hot := Color("#8a3735").lerp(Color("#b94b3a"), smoothstep(410., 505., at.y))
		hot = hot.lerp(Color("#e2622f"), smoothstep(428., 530., at.y + (at.x - 383.) * .25)).lerp(Color("#fb8b42"), smoothstep(515., 610., at.y))
		return _t(hot.lerp(Color("#ff9f55"), .6 * (1. - smoothstep(20., 120., (at - Vector2(405., 625.)).length()))))
	p.spread(Geometry2D.intersect_polygons(Paper.join([left, right]), Paper.pts([383, 300, 500, 300, 500, 800, 383, 800]))[0], 20., side)
	# A floor strip lit from above.
	p.shape([167, 733, 519, 733, 519, 747, 167, 747], Paper.ramp(_t("#ffbf5a"), _t("#ffa64e"), 167., 0., 519., 0.))


static func _shelves(p: Paper) -> void:
	# Three pointed niches with slim columns between. Night collects in them from
	# the top.
	var night := Paper.ramp(_t("#37295f", .34), _t("#5a2a50", .3), 0., 428., 0., 548.)
	p.shape(Paper.join([[187, 556], Paper.curve([187, 548, 192, 524, 205, 498, 217, 480, 229, 466, 241, 454.5], 3), Paper.curve([241, 454.5, 246, 462, 248, 471, 248.5, 482], 3), [248.6, 531, 383, 531, 383, 556]]), night)
	p.shape(Paper.join([
		[258.6, 531], Paper.curve([258, 476, 259.4, 464, 264.4, 454, 273, 445, 282, 437, 287.6, 431], 3), [290.8, 423],
		Paper.curve([293.8, 431, 301, 437, 313, 445.6, 322.6, 456, 327.4, 467, 329.4, 482], 3), [330, 531]
	]), night)
	p.shape(Paper.join([
		[337, 532], Paper.curve([337.4, 482, 339, 471, 343, 463.4, 348.6, 458, 353.6, 453.6], 3), [356.2, 447],
		Paper.curve([359, 453.6, 364.6, 460, 372, 468, 378, 478, 382, 490, 383.6, 503], 3), [383.6, 532]
	]), night)
	for x in [252.6, 333.4]:
		p.shape([x - 3.6, 485, x + 3.6, 485, x + 3.4, 532, x - 3.4, 532], Paper.ramp(_t("#b74c35"), _t("#dd6a3c"), 0., 480., 0., 532.))
		p.shape([x - 3.8, 484.4, x + 3.8, 484.4, x + 3.7, 487.2, x - 3.7, 487.2], _t("#7d3436"))
		p.shape([x - 5.8, 480.4, x + 5.8, 480.4, x + 4.8, 485, x - 4.8, 485], _t("#d9653b"))
		p.shape([x - 5.4, 479.2, x + 5.4, 479.2, x + 5.8, 480.6, x - 5.8, 480.6], _t("#7d3436"))
	# The shelf and its shade.
	p.shape([187, 536, 383, 536, 383, 556, 187, 556], Paper.ramp(_t("#62304e", .25), _t("#7a374e", .25), 0., 536., 0., 556.))
	p.shape([206, 530.4, 376, 532.8, 376, 537.8, 206, 535.8], _t("#dc6437"))
	p.shape([206, 530.4, 376, 532.8, 376, 534.8, 206, 532.6], _t("#f58a48"))
	# A deep niche lower down.
	p.shape([289, 555, 383, 555, 383, 588, 289, 588], Paper.ramp(_t("#98424a"), _t("#c9604a"), 0., 555., 0., 588.))
	p.shape([289, 583.5, 363, 584, 363, 587.5, 289, 587], _t("#ec7443"))
	p.shape([359, 558, 363, 558, 363, 584, 359, 584], _t("#a84c4a"))
	# A low stool in the shade of the far wall.
	p.shape([439, 700, 476, 700, 476, 734, 452, 734, 452, 713, 444, 713, 444, 734, 439, 734], _t("#b0505a"))


## What stands on the shelf and in the niche under it: where its foot is, and
## how wide and high it is.
const WARE := {
	"dish": [Vector2(181.5, 530.6), Vector2(27., 23.)],
	"pot": [Vector2(236., 531.), Vector2(28., 63.)],
	"jar": [Vector2(305.5, 532.), Vector2(19., 30.)],
	"vase": [Vector2(263.5, 583.6), Vector2(22., 40.)],
	"flask": [Vector2(285.5, 583.6), Vector2(12., 15.)],
	"horn": [Vector2(298.4, 583.6), Vector2(7., 22.)],
}


static func ware(which: String) -> Paper:
	var p := Paper.new()
	var foot: Vector2 = WARE[which][0]
	p.shift(-50. - foot.x, -foot.y)
	var clay := _t("#e87342")
	var dim := _t("#c25a4c")
	match which:
		"pot":
			# The great coffee pot, the shelf's pride.
			var brass := Paper.ramp(_t("#ffb053"), _t("#fa9440"), 262., 470., 305., 531.)
			p.shape(Paper.join([
				Paper.curve([280.4, 488, 281.2, 498, 276.4, 508, 271, 517, 273.6, 522, 280.4, 526.6], 3), [276.4, 531, 298.2, 531],
				Paper.curve([294, 526.6, 299.6, 521.6, 301, 515.6, 297.8, 507, 293.4, 498, 293.6, 488], 3)
			]), brass)
			p.shape(Paper.join([Paper.curve([277.8, 486.4, 279.4, 482, 282.8, 479.2, 286.6, 478, 290.6, 479.4, 293.8, 482.2, 295.6, 486.4], 2)]), brass)
			p.shape([285, 479, 285.4, 474.4, 283.6, 472, 286.4, 468.6, 289.2, 472, 287.6, 474.4, 288, 479], brass)
			p.line(Paper.curve([292, 490.6, 298, 490, 300.8, 486, 306, 483.6, 311, 485.8, 313, 491, 311, 499, 306, 506, 302, 513, 303, 516.4, 304.6, 517.6], 3), 2.7, brass)
			p.shape(Paper.join([Paper.curve([260, 495.4, 263, 493.6, 268, 495.8, 270.8, 502, 273.4, 510, 277.6, 512], 3), Paper.curve([277, 520, 271.6, 516.8, 269, 510, 267.4, 503, 264.6, 497, 260, 496.6], 3)]), brass)
		"dish":
			p.shape(Paper.join([[218.4, 530.4], Paper.curve([215, 525.6, 218, 521.4, 223.6, 523.4, 228.4, 519.8], 2), [229.8, 517.8, 228.6, 514.9, 231, 512.3, 233.4, 514.9, 232.2, 517.8], Paper.curve([233.6, 519.8, 238.4, 523.4, 244, 521.4, 247, 525.6, 243.6, 530.4], 2)]), clay)
		"jar":
			p.shape(Paper.join([
				[355.4, 508, 354.5, 504.5, 356.5, 502.5, 358.5, 504.5, 357.6, 508, 362, 508.8, 365.8, 510.2], Paper.curve([361.2, 514.4, 362, 517.4, 366.2, 523, 366.4, 528, 363, 532.6], 3),
				Paper.curve([349.6, 532.6, 345.8, 528, 345.8, 523, 350.8, 517.4, 351.6, 514.4], 3), [346.4, 510.4, 350.8, 508.8]
			]), clay)
		"vase":
			p.shape(Paper.join([[309, 549, 319, 549], Paper.curve([317, 551, 324, 560, 324, 570, 318, 580], 3), [319, 583.6, 308, 583.6], Paper.curve([309, 580, 302, 570, 302, 560, 310, 551], 3)]), dim)
			p.shape([312.6, 549, 313.4, 544, 315, 549], dim)
		"flask":
			p.shape(Paper.join([Paper.curve([334, 572, 341, 576, 340, 583.6], 3), [331, 583.6], Paper.curve([330, 576, 334, 572], 3)]), dim)
			p.shape([334.6, 572, 335.6, 568.5, 337, 572], dim)
		"horn":
			p.shape([345, 562, 352, 562, 350, 567, 349.4, 583.6, 347, 583.6, 347, 567], dim)
	return p


## The awning's outline on the stage, for what goes through it.
const CLOTH := [93, 303, 158, 290, 554, 300, 606, 360, 656, 414, 595, 407, 510, 404, 315, 402, 233, 389, 165, 383, 134, 352, 110, 326]


## Timber and cloth over the door, nearer than the people.
static func awning() -> Paper:
	var p := Paper.new()
	p.shift(X)
	# The lantern hangs close by on the left. It reddens that end of the timber,
	# and the rest stands dark against the coffee house.
	var near := Paper.tone("#241640", "#80402c", Vector4(0., .95, 0., 0.))
	var board := Paper.tone("#1a1138", "#33192f", Vector4(0., .9, 0., 0.))
	var back := Paper.tone("#1b1238", "#211333", IN)
	# Boards that close its end, in under the cloth.
	p.shape([143, 303, 154, 303, 172, 324, 196, 348, 226, 380, 213, 381, 193, 373.4, 149, 387, 143, 382], board)
	p.shape([214, 378, 240, 372, 292, 374, 283, 389, 250, 409, 223, 429, 217, 419], back)
	# A post with two arms.
	var post := [193, 373.4, 214, 381, 179, 432, 217, 417.4, 217, 426.4, 183, 445, 182, 521.6, 160, 521.6, 160.4, 427.4]
	p.shape(post, near)
	p.grain([182, 440, 182, 520, 161, 520, 161, 430], near, 4, 7, .5, 3.)
	p.shape([201.4, 389, 202, 398.4, 178.6, 432.4, 177.4, 430.4], Paper.tone("#2c1a44", "#c9562f", Vector4(.7, .5, 0., 0.)))
	# The beam's underside, a post with one arm, and the far post.
	p.shape([365, 400, 560, 401, 645, 405, 645, 408.6, 592, 410, 446, 411.4, 445, 428, 434, 418, 408, 403], back)
	var far := Paper.ramp(Paper.tone("#1d1439", "#231640", IN), Paper.tone("#1d1439", "#451d42", IN), 0., 430., 0., 527.)
	p.shape(Paper.join([[493.3, 408, 508.3, 408, 506.8, 472.5], Paper.curve([506.8, 472.5, 536, 443, 549, 427.5, 559, 408], 3), [593, 408], Paper.curve([593, 408, 570, 429, 546, 455, 518.8, 483], 3), [518.8, 526.8, 493.3, 526.8]]), far)
	p.grain([518, 484, 518, 526, 494, 526, 494, 420], far, 4, 3, .45, 3.)
	p.shape([613.3, 407, 635.6, 407, 634.4, 484.6, 612.8, 484], Paper.tone("#1c143a", "#1f143c", Vector4(.5, 0., 0., 0.)))
	return p


## The cloth is its own sheet, since its tie can be shot away.
static func cloth() -> Paper:
	var p := Paper.new()
	p.shift(X)
	var hem := Paper.curve([143, 304, 168, 305, 235, 327, 325, 349, 440, 377, 560, 394, 645, 406, 706, 414], 6)
	var top := Paper.join([[143, 303, 208, 290, 600, 298], Paper.curve([600, 298, 618, 323, 637, 341.4, 666, 364, 695, 387.4], 3)])
	p.shape(Paper.join([top, Paper.flip(hem)]), Paper.ramp(Paper.tone("#281c76"), Paper.tone("#20165f"), 0., 290., 0., 410.))
	var belly := Paper.curve([143, 304, 160, 326, 184, 352, 215, 383], 5)
	belly.append_array(Paper.pts([283, 389, 325, 397, 365, 402, 560, 404, 645, 407]))
	var under := Paper.join([Paper.curve([143, 304, 168, 305, 235, 327, 325, 349, 440, 377, 560, 394, 645, 406], 6), Paper.flip(belly)])
	p.shape(
		under, Paper.ramp(Paper.tone("#33257c", "#5630a2", Vector4(.9, .1, 0., 0.)), Paper.tone("#332580", "#6a3ab2", Vector4(1., 0., 0., 0.)), 150., 300., 560., 410.)
	)
	p.line(Paper.curve([143, 304, 168, 305, 235, 327, 325, 349, 440, 377, 560, 394, 645, 406], 6), 1.1, Paper.tone("#3a2c92", "#6c40b6", IN))
	return p


## The beam ends that stand proud of the cloth.
static func beams() -> Paper:
	var p := Paper.new()
	p.shift(X)
	var warm := Vector4(0., .95, 0., 0.)
	# The near beam, its end grain in the lantern's light from below.
	var end := Paper.ramp(Paper.tone("#4d2350", "#5c2850", warm), Paper.tone("#472050", "#8a4048", warm), 0., 267., 0., 297.)
	p.shape([107, 290, 168, 290, 168, 303.8, 143.6, 304, 142.6, 307.6, 130, 303, 107, 297], Paper.tone("#1b1238", "#2c1634", warm))
	p.shape([99.6, 267.4, 167.6, 268.2, 167.6, 293.6, 99.6, 297], end)
	p.grain([101, 268, 167, 269, 167, 292, 101, 295], end, 7, 2, .5, 2.6)
	p.shape([129.6, 285, 167.6, 284.6, 167.6, 293.6, 129.6, 295.4], Paper.tone("#542a56", "#8a444c", warm))
	p.shape([167.6, 268.2, 208, 272, 208, 303.6, 167.6, 303.6], Paper.tone("#1c1339", "#221436", warm))
	p.shape([99.6, 267.4, 167.6, 268.2, 208, 272, 208, 273.2, 167.6, 269.6, 99.6, 268.8], Paper.tone("#6a4a86", "#7a4668", warm))
	# The bracket on the wall, and the arm that runs from it to the hook.
	p.shape([90, 307.4, 116, 313, 104, 325, 104, 345.6, 103, 383, 89.6, 394], Paper.ramp(Paper.tone("#1b1238", "#241437", warm), Paper.tone("#1e1339", "#8a3a2c", warm), 0., 330., 0., 392.))
	var face := Paper.ramp(Paper.tone("#4a2250", "#54264e", warm), Paper.tone("#462050", "#8a4038", warm), 0., 320., 0., 402.)
	p.shape([75.6, 308, 90, 307.4, 90, 390, 75.6, 403], face)
	p.grain([89, 309, 89, 390, 76.6, 400, 76.6, 309], face, 4, 9, .5, 2.6)
	p.shape([90.4, 344.6, 124, 325, 131.6, 324, 130, 327, 103.8, 344.4, 103.4, 349, 90.4, 357], Paper.tone("#1d1339", "#3a1b36", warm))
	p.shape([90.4, 338, 104, 320.6, 123, 307.6, 124.2, 321.4, 90.4, 344.6], Paper.tone("#4a2450", "#6c343f", warm))
	p.shape([128.6, 294, 132.4, 294, 132.6, 321, 129, 326.4, 128.6, 324], Paper.tone("#1d1339", "#331832", warm))
	p.shape([123.6, 294, 128.8, 294, 128.8, 325, 123.6, 323], Paper.tone("#4a2450", "#73363f", warm))
	p.disc(Vector2(125.6, 325.2), 3.2, Paper.tone("#5a3458", "#b4603c", warm), 1., 12)
	p.disc(Vector2(126., 325.6), 1.5, Paper.tone("#140e30", "#1a1030", warm), 1., 10)
	# The far beam end.
	var far := Paper.ramp(Paper.tone("#5a2650"), Paper.tone("#6a3150"), 0., 286., 0., 307.)
	p.shape([630.6, 285.4, 651, 287.2, 651, 312, 637.4, 312.6, 637.4, 342, 603, 306.6, 630.6, 305], Paper.ramp(Paper.tone("#291843"), Paper.tone("#1a1237"), 0., 288., 0., 330.))
	p.shape([599.6, 285.4, 630.8, 285.4, 630.8, 306, 605, 308, 599.6, 302.6], far)
	p.grain([600, 287, 630, 287, 630, 305, 601, 305], far, 5, 11, .5, 2.4)
	p.shape([599.6, 285.4, 630.8, 285.4, 651, 287.2, 651, 288.4, 630.8, 286.8, 599.6, 286.8], Paper.tone("#74507e"))
	return p


## A clay pot, cut in flat planes: a dark side, a side that catches some light,
## a bright shoulder. Places are given across its width and down its height.
static func pot(w: float, h: float, tall := false, lamp := Vector4(.7, .5, 0., 0.)) -> Paper:
	var p := Paper.new()
	var cut := func(q: Array) -> PackedVector2Array:
		var out := Paper.pts(q)
		for i in out.size():
			out[i] = Vector2(out[i].x * w, (out[i].y - 1.) * h)
		return out
	var t := func(cool: String, warm: String) -> Paper.Tone: return Paper.tone(cool, warm, lamp, 1.)
	if tall:
		p.shape(cut.call([
			-.141, .108, -.239, .186, -.413, .238, -.5, .40, -.228, 1., .239, 1., .489, .29, .5, .244, .283, .166, .2, .108
		]), Paper.ramp(t.call("#1b1b54", "#281f5a"), t.call("#1c1950", "#2b1f57"), 0., -h, 0., 0.))
		p.shape(cut.call([-.043, .224, .5, .244, .489, .29, .239, 1., -.076, 1.]), Paper.ramp(t.call("#30286c", "#593064"), t.call("#2c2566", "#61346f"), 0., -h * .8, 0., 0.))
		p.shape(cut.call([-.076, .224, .022, .16, .2, .108, .283, .166, .5, .244]), t.call("#4b4290", "#8f5187"))
		p.shape(cut.call([-.246, .010, .309, .012, .2, .11, -.141, .11]), Paper.ramp(t.call("#1a1949", "#241b46"), t.call("#1d1a4c", "#3b244f"), -w * .2, 0., w * .25, 0.))
		p.shape(cut.call([-.246, .010, -.152, -.002, .26, -.002, .309, .012, .228, .022, -.152, .022]), Paper.ramp(t.call("#403c8a", "#574a92"), t.call("#332c70", "#653a6c"), -w * .2, 0., w * .28, 0.))
		return p
	p.shape(cut.call([
		-.206, .155, -.47, .28, -.5, .425, -.288, 1., .258, 1., .498, .36, .506, .285, .197, .15
	]), Paper.ramp(t.call("#201c58", "#382560"), t.call("#211b54", "#4a2c66"), 0., -h * .8, 0., 0.))
	p.shape(cut.call([-.10, .28, .506, .285, .498, .36, .258, 1., -.12, 1.]), Paper.ramp(t.call("#28215e", "#442762"), t.call("#272059", "#4f2c68"), 0., -h * .8, 0., 0.))
	p.shape(cut.call([-.47, .284, -.206, .155, .197, .15, .506, .288]), Paper.ramp(t.call("#37307a", "#553a76"), t.call("#4b4290", "#a0557f"), -w * .42, 0., w * .05, 0.))
	p.shape(cut.call([-.30, .036, .31, .036, .197, .156, -.206, .16]), Paper.ramp(t.call("#1a1949", "#2c1f4c"), t.call("#1d1a4c", "#3f2650"), -w * .25, 0., w * .25, 0.))
	p.shape(cut.call([-.30, .036, -.197, 0., .212, 0., .31, .036, .22, .054, -.2, .054]), t.call("#3a3480", "#8a4c80"))
	return p
