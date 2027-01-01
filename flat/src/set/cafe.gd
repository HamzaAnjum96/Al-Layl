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
	p.shape(Paper.join([out_l, [340, 399, 300, 410, 187, 560, 187, 746]]), Paper.ramp(_t("#fb9a48"), _t("#ffb550"), 0., 400., 0., 740.))
	p.shape([474, 560, 500, 600, 500, 746, 474, 746], Paper.ramp(_t("#fc9b45"), _t("#ffb24e"), 0., 560., 0., 740.))
	_interior(p)
	_shelves(p)
	return p


static func _interior(p: Paper) -> void:
	var left := Paper.curve([187, 746, 187, 556, 195, 515, 212, 480, 240, 446, 276, 418, 326, 399], 5)
	var right := Paper.curve([355, 402, 396, 434, 425, 471, 447, 512, 462, 560, 478, 610, 478, 746], 5)
	# Rose and shade under the crown, glowing low. The side wall catches more of
	# the lamp.
	var back := func(at: Vector2) -> Paper.Tone:
		var hot := Color("#8a3437").lerp(Color("#b9493f"), smoothstep(400., 500., at.y)).lerp(Color("#ee7a52"), smoothstep(490., 625., at.y))
		hot = hot.lerp(Color("#fb9149"), .75 * (1. - smoothstep(30., 150., (at - Vector2(392., 628.)).length())))
		return _t(hot.lerp(Color("#f68a4c"), smoothstep(660., 745., at.y) * .6))
	p.spread(Paper.join([left, right]), 26., back)
	var side := func(at: Vector2) -> Paper.Tone:
		var hot := Color("#a8423a").lerp(Color("#dd6a3c"), smoothstep(395., 455., at.y)).lerp(Color("#fb8b42"), smoothstep(470., 590., at.y))
		return _t(hot.lerp(Color("#ff9f55"), .6 * (1. - smoothstep(20., 120., (at - Vector2(405., 625.)).length()))))
	p.spread(Paper.join([[383, 500], Paper.curve([383, 420, 396, 434, 425, 471, 447, 512, 462, 560, 478, 610, 478, 746], 4), [383, 746]]), 26., side)
	# A floor strip lit from above.
	p.shape([167, 733, 519, 733, 519, 747, 167, 747], Paper.ramp(_t("#ffbf5a"), _t("#ffa64e"), 167., 0., 519., 0.))


static func _shelves(p: Paper) -> void:
	# Three pointed niches with slim columns between.
	var night := Paper.ramp(_t("#392449", .3), _t("#562b50", .3), 0., 430., 0., 545.)
	p.shape(Paper.join([[187, 556], Paper.curve([188, 545, 195, 515, 212, 480, 240, 453], 4), Paper.curve([240, 453, 246, 462, 248, 475], 2), [248, 531, 383, 531, 383, 556]]), night)
	var mid := Paper.join([
		[257, 531], Paper.curve([258, 474, 261, 459, 270, 444, 283, 433, 290.5, 424], 3), Paper.curve([290.5, 424, 299, 434, 312, 446, 322, 460, 327, 476], 3), [328, 531]
	])
	p.shape(mid, night)
	var last := Paper.join([
		[338, 531], Paper.curve([338, 484, 341, 470, 349, 459, 356, 449], 3), Paper.curve([356, 449, 365, 461, 375, 477, 383, 503], 3), [383, 531]
	])
	p.shape(last, night)
	for x in [252.5, 333.]:
		var c := Paper.ramp(_t("#c9563a"), _t("#e27343"), 0., 470., 0., 531.)
		p.shape([x - 4, 485, x + 4, 485, x + 3.6, 531, x - 3.6, 531], c)
		p.shape([x - 5.6, 479, x + 5.6, 479, x + 4.6, 485, x - 4.6, 485], _t("#e8794a"))
	# The shelf and its shade.
	p.shape([187, 536, 383, 536, 383, 556, 187, 556], Paper.ramp(_t("#62304e", .25), _t("#7a374e", .25), 0., 536., 0., 556.))
	p.shape([205, 530, 375, 532, 375, 537, 205, 535.5], _t("#f27a40"))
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
			var brass := Paper.ramp(_t("#ffb45a"), _t("#f98d3e"), 262., 470., 305., 531.)
			var c := 286.
			var body := Paper.join([
				Paper.curve([c - 7, 487, c - 6, 497, c - 12, 507, c - 13, 517, c - 7, 525], 3), [c - 10, 531, c + 12, 531],
				Paper.curve([c + 8, 525, c + 14, 516, c + 13, 506, c + 7, 497, c + 8, 487], 3)
			])
			p.shape(body, brass)
			p.shape(Paper.join([Paper.curve([c - 7.5, 485.5, c - 5, 479, c + .5, 477, c + 6, 479, c + 8.5, 485.5], 3)]), brass)
			p.shape([c - 1.6, 478, c - 2.6, 473, c, 468.5, c + 2.8, 473, c + 1.8, 478], brass)
			p.line(Paper.curve([c + 8, 490, c + 18, 484, c + 24, 489, c + 24, 498, c + 17, 509, c + 13, 515], 4), 3., brass)
			p.shape(Paper.join([Paper.curve([c - 12, 516, c - 18, 506, c - 20, 499, c - 25, 495], 3), Paper.curve([c - 25, 493.4, c - 18, 494.5, c - 14, 501, c - 10, 508], 3)]), brass)
		"dish":
			p.shape([218, 522, 225, 519, 238, 519, 245, 524, 239, 530.5, 222, 530.5], clay)
			p.shape([224, 518, 231, 512, 238, 518], clay)
			p.shape([229.6, 512, 231, 508, 232.6, 512], clay)
		"jar":
			p.shape(Paper.join([[347, 512, 349, 508, 361, 508, 364, 512], Paper.curve([359, 513, 365, 520, 364, 528, 360, 532], 3), Paper.curve([350, 532, 346, 527, 346, 519, 351, 513], 3)]), clay)
			p.shape([353, 508, 355, 502.5, 357, 508], clay)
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
	var wood := Paper.ramp(Paper.tone("#5a2a4c", "#74333f", Vector4(.2, .8, 0., 0.)), Paper.tone("#43204a", "#6a2f3e", Vector4(.3, .8, 0., 0.)), 0., 270., 0., 400.)
	var dark := Paper.tone("#1c1337", "#2c1732", Vector4(.7, .3, 0., 0.))
	var post := Paper.ramp(Paper.tone("#1f1539", "#2a1734", IN), Paper.tone("#1d1438", "#3a1b34", IN), 0., 400., 0., 525.)
	# Braces and posts that hold the front beam.
	p.shape([143, 303, 215, 382, 215, 418, 224, 427, 283, 389, 283, 380], Paper.tone("#1a1236", "#22142f", IN))
	p.shape([143, 303, 192, 374, 150, 387, 143, 380], dark)
	p.shape([160, 428, 194, 373, 213, 379, 178, 431, 216, 416, 221, 424, 183, 446, 183, 522, 160, 522], post)
	p.shape([404, 402, 645, 404, 640, 412, 440, 409, 446, 426], Paper.tone("#1a1236", "#22142f", IN))
	p.shape([493, 409, 518, 409, 518, 527, 493, 527], post)
	p.shape([516, 471, 558, 408, 580, 408, 518, 485], post)
	p.shape([613, 408, 635, 408, 634, 485, 612, 484], Paper.tone("#1d1438", "#281736", Vector4(.5, 0., 0., 0.)))
	p.shape([560, 470, 598, 407, 614, 409, 614, 420, 560, 483], Paper.tone("#1d1438", "#281736", Vector4(.6, 0., 0., 0.)))
	return p


## The cloth is its own sheet, since its tie can be shot away.
static func cloth() -> Paper:
	var p := Paper.new()
	p.shift(X)
	var hem := Paper.curve([143, 304, 168, 305, 235, 327, 325, 349, 440, 377, 560, 394, 645, 406, 706, 414], 6)
	var top := Paper.join([[143, 303, 208, 290, 604, 300], Paper.curve([604, 300, 648, 346, 696, 388, 706, 414], 4)])
	p.shape(Paper.join([top, Paper.flip(hem)]), Paper.ramp(Paper.tone("#2a1f7a"), Paper.tone("#211766"), 0., 290., 0., 410.))
	var belly := Paper.curve([143, 304, 160, 326, 184, 352, 215, 383], 5)
	belly.append_array(Paper.pts([283, 389, 325, 397, 365, 402, 560, 404, 645, 407]))
	var under := Paper.join([Paper.curve([143, 304, 168, 305, 235, 327, 325, 349, 440, 377, 560, 394, 645, 406], 6), Paper.flip(belly)])
	p.shape(
		under, Paper.ramp(Paper.tone("#3c2a8a", "#5a31a6", Vector4(.9, .1, 0., 0.)), Paper.tone("#3a2888", "#7040b0", Vector4(1., 0., 0., 0.)), 150., 300., 560., 410.)
	)
	p.line(Paper.curve([143, 304, 168, 305, 235, 327, 325, 349, 440, 377, 560, 394, 645, 406], 6), 1.4, Paper.tone("#4a3aa8", "#8a58c8", IN))
	return p


## The beam ends that stand proud of the cloth.
static func beams() -> Paper:
	var p := Paper.new()
	p.shift(X)
	var warm := Vector4(0., .9, 0., 0.)
	p.shape([100, 267, 167, 269, 167, 295, 100, 297], Paper.ramp(Paper.tone("#5d2850", "#8a3a45", warm), Paper.tone("#4a2150", "#9a4344", warm), 0., 267., 0., 297.))
	p.shape([167, 269, 208, 272, 208, 304, 143, 304, 143, 296, 167, 295], Paper.tone("#1d1338", "#2a1734", warm))
	p.shape([128, 284, 167, 285, 167, 295, 128, 296], Paper.tone("#6a3050", "#a04845", warm))
	# The bracket the lantern hangs from.
	p.shape([76, 308, 89, 307, 89, 390, 76, 403], Paper.ramp(Paper.tone("#5a2a52", "#7d3444", warm), Paper.tone("#4a2250", "#b0503f", warm), 0., 307., 0., 400.))
	p.shape([89, 307, 103, 312, 103, 381, 89, 391], Paper.tone("#1d1338", "#46202f", warm))
	p.shape([89, 343, 122, 306, 131, 310, 131, 322, 103, 345, 103, 352, 89, 362], Paper.tone("#4a2248", "#7a3440", warm))
	p.shape([122, 292, 131, 292, 131, 326, 122, 322], Paper.tone("#4e2450", "#8c3c42", warm))
	p.shape([600, 285, 631, 285, 631, 307, 604, 309, 600, 304], Paper.tone("#5a2650"))
	p.shape([631, 285, 651, 288, 651, 312, 637, 313, 637, 344, 604, 309, 631, 307], Paper.tone("#1d1338"))
	return p


static func _pot(p: Paper, x: float, foot: float, w: float, h: float, lit_from := .54) -> void:
	# Faceted clay: a lit plane, a dark plane, a flared mouth.
	var t := foot - h
	var neck := w * .33
	var mouth := w * .52
	var warm := Vector4(.55, .5, 0., 0.)
	var dark := Paper.ramp(Paper.tone("#262058", "#3b2356", warm, 1.), Paper.tone("#201b50", "#2e1c4c", warm, 1.), 0., t, 0., foot)
	var lit := Paper.ramp(Paper.tone("#41357e", "#7c4a86", warm, 1.), Paper.tone("#322a70", "#56305f", warm, 1.), 0., t, 0., foot)
	var a := x - w * .5
	var m := a + w * lit_from
	p.shape([a + w * .07, t + h * .24, x - neck * .9, t + h * .11, x - mouth * .5, t + h * .02, x + mouth * .5, t + h * .02, x + neck * .9, t + h * .11, a + w * .98, t + h * .25, a + w, t + h * .28, a + w * .76, foot, a + w * .3, foot, a, t + h * .42], dark)
	p.shape([m, t + h * .23, a + w * .66, t + h * .125, x + neck * .9, t + h * .11, a + w * .98, t + h * .25, a + w, t + h * .28, a + w * .76, foot, m - w * .06, foot], lit)
	p.shape([a + w * .43, t + h * .235, a + w * .66, t + h * .125, a + w * .99, t + h * .245], Paper.tone("#6a5a9a", "#9a5a90", warm, 1.))
	p.shape([x - mouth, t + h * .015, x - mouth * .8, t, x + mouth * .8, t, x + mouth, t + h * .015, x + neck, t + h * .115, x - neck, t + h * .115], Paper.tone("#2c2560", "#462a5c", warm, 1.))
	p.shape([x - mouth, t + h * .015, x - mouth * .8, t, x + mouth * .8, t, x + mouth, t + h * .015, x + mouth * .7, t + h * .03, x - mouth * .7, t + h * .03], Paper.tone("#443a7c", "#6b4174", warm, 1.))


static func pot(w: float, h: float, lit_from := .54) -> Paper:
	var p := Paper.new()
	_pot(p, 0., 0., w, h, lit_from)
	return p
