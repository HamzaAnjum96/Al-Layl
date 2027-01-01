extends RefCounted
## Everything that can be picked up, cut down or broken, drawn round its own
## origin so it can swing, fall or be carried.
const Paper := preload("res://src/paint/paper.gd")
const IN := Paper.CAFE


static func _t(warm, night := .13) -> Paper.Tone:
	return Paper.room(warm, IN, night)


## A six-sided lantern hung from its origin, seen a little from below. `lamp` is
## the light it carries.
static func lantern(lamp: Vector4, warm: Vector4) -> Array:
	var p := Paper.new()
	# Iron in three values: the face that's turned to us, the one that catches
	# something, and the one that turns away.
	var iron := Paper.ramp(Paper.tone("#2f1d4c", "#5c2c3e", warm), Paper.tone("#1f1541", "#3d1d37", warm), 0., 24., 0., 140.)
	var lit := Paper.ramp(Paper.tone("#3b2557", "#7d4044", warm), Paper.tone("#281a49", "#552a3d", warm), 0., 24., 0., 140.)
	var dark := Paper.ramp(Paper.tone("#1a123a", "#35182f", warm), Paper.tone("#140f33", "#27132e", warm), 0., 24., 0., 140.)
	# A cap drawn up to a point, on a collar.
	p.shape(Paper.join([[0, 23, -1.5, 24], Paper.curve([-1.5, 24, -2.1, 30, -4.8, 36, -10.8, 41.6], 4), [-8.2, 48, 0, 49]]), iron)
	p.shape(Paper.join([[0, 23, 1.5, 24], Paper.curve([1.5, 24, 2.1, 30, 5.2, 36, 11.2, 41.2], 4), [8.6, 47.6, 0, 49]]), dark)
	p.shape([-3.6, 43.4, 6.2, 43.2, 4.8, 48.8, -2.8, 49], lit)
	# Ribs run down to the rim with the light showing between them.
	p.shape([-8.2, 47, 8.6, 46.6, 31, 64.8, -31, 64.4], iron)
	var sky := Paper.ramp(Paper.tone("#2a1b48", "#d9702f", lamp), Paper.tone("#30204e", "#f79a44", lamp), 0., 50., 0., 63.)
	p.shape([-9.2, 50.8, -5.4, 51.2, -13.2, 60.4, -25, 62.4], sky)
	p.shape([-2.4, 51.6, 4.2, 51.5, 12, 60.8, -9.2, 60.5], sky)
	p.shape([7.4, 50.8, 9.4, 50.6, 25.6, 62.8, 15.8, 61], sky)
	p.shape([-31.5, 64.2, -12.6, 59.8, -11.6, 66.4, -29.2, 69], iron)
	p.shape([-12.6, 59.8, 14.2, 60.6, 13.4, 66.8, -11.6, 66.4], lit)
	p.shape([14.2, 60.6, 31.5, 64.8, 29.4, 69.4, 13.4, 66.8], dark)
	var glass := Paper.new()
	# Three panes, hottest round the flame, the last one turned away from us.
	var wide := Paper.ramp(Paper.tone("#231b48", "#ee8232", lamp), Paper.tone("#201843", "#ffb85a", lamp), 0., 66., 0., 108.)
	var mid := Paper.ramp(Paper.tone("#2a2150", "#f58f38", lamp), Paper.tone("#241c4a", "#ffc868", lamp), 0., 66., 0., 106.)
	var slim := Paper.ramp(Paper.tone("#1d163f", "#d6622a", lamp), Paper.tone("#1b143c", "#f2913c", lamp), 0., 66., 0., 110.)
	glass.shape([-27, 68, -10.8, 66, -6.8, 108.4, -18, 110], wide)
	glass.shape([-10.8, 66, 13, 66.4, 9.2, 108.4, -6.8, 108.4], mid)
	glass.shape([13, 66.4, 27, 68.8, 18.2, 110, 9.2, 108.4], slim)
	glass.glow(Vector2(1.5, 92.), 16., Paper.tone("#2a2150", "#ffdf90", lamp), 1.4, .8)
	# Its flame, and the same flame again in the glass beside it.
	glass.shape(Paper.join([Paper.curve([-15.4, 84, -11.4, 90, -9.6, 97, -10.2, 104, -12.6, 107], 4), Paper.curve([-12.6, 107, -16.4, 105, -18.2, 99, -17.4, 91, -15.4, 84], 4)]), Paper.tone("#2a2150", "#ffd486", lamp))
	glass.shape(Paper.join([Paper.curve([2.2, 76, 6.6, 84, 8.4, 92.6, 6.6, 101, 2.2, 105], 4), Paper.curve([2.2, 105, -3, 102, -5, 93.6, -2.4, 84.6, 2.2, 76], 4)]), Paper.tone("#2a2150", "#ffe9b4", lamp))
	var bars := Paper.new()
	bars.shape([-29.2, 68.4, -25.6, 68, -16.6, 109.6, -19.8, 110.2], iron)
	bars.shape([-12.8, 66, -9.2, 66, -5.4, 108.4, -8.6, 108.4], iron)
	bars.shape([11.2, 66.4, 14.8, 66.6, 10.8, 108.6, 7.6, 108.4], iron)
	bars.shape([25.8, 68.4, 28.8, 68.8, 19.8, 110.4, 17, 110], dark)
	# The base: a band, a bowl under it, and the drop it ends in.
	bars.shape([-20.2, 113.2, -8.6, 112.4, -2.4, 125.2, -4.8, 125], iron)
	bars.shape([-8.6, 112.4, 10.2, 112.6, 3.2, 125.2, -2.4, 125.2], lit)
	bars.shape([10.2, 112.6, 20.4, 113.6, 5, 125, 3.2, 125.2], dark)
	bars.shape([-21.6, 109.4, -9.6, 107, -8.6, 112.8, -20.2, 113.8], iron)
	bars.shape([-9.6, 107, 11, 107.2, 10.2, 113, -8.6, 112.8], lit)
	bars.shape([11, 107.2, 21.8, 109.8, 20.4, 114.2, 10.2, 113], dark)
	bars.shape([-4.8, 124.6, .6, 124.8, .4, 145, -2.6, 136.6, -6.6, 130.6], lit)
	bars.shape([.6, 124.8, 5, 124.6, 6.8, 130.6, 3, 136.6, .4, 145], dark)
	# Broken, it keeps a few teeth along the frame and the wick's little cup.
	var teeth := Paper.new()
	for q in [
		[-26.4, 68.2, -11, 66.6, -13, 72, -17, 69.5, -20, 77, -23, 72.5, -24.6, 80], [-18, 109.6, -20.2, 97, -16, 102, -13, 99, -10.4, 106, -6.8, 108],
		[-10.6, 66.4, 3, 66.5, -2, 71.6, -5.4, 69.4, -9, 81], [9.2, 108, 10.6, 92, 6, 100, 2, 104, -2.4, 108], [13, 66.8, 26.6, 68.8, 24.6, 80, 20, 72, 16.6, 76, 14.4, 71],
		[18.2, 109.6, 20.4, 96, 15.6, 103, 12.4, 104, 9.4, 108]
	]:
		teeth.shape(q, Paper.tone("#3a2f68", "#c98a4a", warm))
	teeth.shape([-5, 108.4, -4, 102.5, 6, 102.5, 7, 108.4], iron)
	teeth.shape([.6, 102.5, .6, 98.5, 2.2, 98.5, 2.2, 102.5], Paper.tone("#120d2c"))
	return [p, glass, bars, teeth]


## Links of chain hanging from the origin: one face on, the next on its edge.
const LINK := 10.4

static func links(count: int, warm: Vector4) -> Paper:
	var p := Paper.new()
	var lit := Paper.tone("#33204f", "#6d3542", warm)
	var dark := Paper.tone("#1d143c", "#3a1a32", warm)
	for i in range(1, count, 2):
		var y := i * LINK
		p.shape([-1.5, y + .6, 1.5, y + .6, 1.7, y + 6.5, 1.5, y + 12.4, -1.5, y + 12.4, -1.7, y + 6.5], dark)
	for i in range(0, count, 2):
		var y := i * LINK
		var out := PackedVector2Array()
		var inner := PackedVector2Array()
		for k in 13:
			# Long and square in the shoulders, like a link that's been hammered.
			var u := Vector2.RIGHT.rotated(TAU * k / 12.)
			var w := Vector2(signf(u.x) * pow(absf(u.x), .62), signf(u.y) * pow(absf(u.y), .8))
			out.append(Vector2(0., y + 6.5) + w * Vector2(4.3, 6.9))
			inner.append(Vector2(0., y + 6.5) + w * Vector2(1.8, 4.1))
		p.band(out, inner, lit)
		p.shape([0., y - .4, 2.6, y + .2, 4.3, y + 3.4, 4.3, y + 9.6, 2.6, y + 12.8, 0., y + 13.4, 0., y + 10.6, 1.4, y + 10, 1.8, y + 8.6, 1.8, y + 4.4, 1.4, y + 3, 0., y + 2.4], dark)
	return p


## The pedestal table, standing on its origin. The top is its own piece.
static func table() -> Paper:
	var p := Paper.new()
	p.shift(-395., -748.)
	var wood := Paper.ramp(_t("#5a2a3a", .3), _t("#3a1a33", .3), 370., 0., 415., 0.)
	p.shape(Paper.join([[376, 663, 414, 663], Paper.curve([414, 663, 411, 676, 405, 690, 402, 692], 3), [409, 694, 409, 697, 404, 702], Paper.curve([403, 712, 403, 726, 407, 740], 3), [423, 742, 424, 748, 383, 748, 384, 742], Paper.curve([391, 738, 395, 724, 394, 712], 3), [390, 703, 385, 698, 385, 694, 391, 692], Paper.curve([389, 686, 384, 676, 376, 663], 3)]), wood)
	p.shape(Paper.join([[405, 663, 414, 663], Paper.curve([414, 663, 411, 676, 405, 690, 402, 692], 3), [409, 694, 409, 697, 404, 702], Paper.curve([403, 712, 403, 726, 407, 740], 3), [423, 742, 424, 748, 404, 748], Paper.curve([400, 736, 399, 716, 400, 702], 3), [397, 692]]), _t("#2c1530", .3))
	p.shape(Paper.join([[335, 656, 453, 656, 453, 661, 432, 666, 356, 668], Paper.curve([356, 668, 344, 664, 336, 659], 3)]), Paper.ramp(_t("#6a2f3c", .3), _t("#3a1a33", .3), 340., 0., 450., 0.))
	p.shape([335, 655, 453, 655, 453, 657.4, 335, 657.4], _t("#ffc06a"))
	return p


## The coffee cup on the table.
## Coloured glass out of a window.
static func pane() -> Paper:
	var p := Paper.new()
	p.shape([-7, -12, 0, -18, 7, -12, 7, 12, -7, 12], _t("#ff9a3c"))
	p.shape([-7, -12, 0, -18, 0, 12, -7, 12], _t("#ffc46a"))
	return p


static func cup() -> Paper:
	var p := Paper.new()
	p.shape([-5, -8, 5, -8, 3.6, 0, -3.6, 0], _t("#ffe0b0"))
	p.shape([-5, -8, 5, -8, 4.7, -6.4, -4.7, -6.4], _t("#8a3f30"))
	return p


static func teapot_lid() -> Paper:
	var p := Paper.new()
	p.shift(-366., -640.)
	var gold := Paper.ramp(_t("#ffd76e"), _t("#f3a640"), 0., 612., 0., 655.)
	p.shape(Paper.join([[352, 640.4, 353, 639], Paper.curve([353, 639, 358, 630, 364, 626], 3), [365, 622, 363, 619, 367, 612, 371, 619, 369, 622, 370, 626], Paper.curve([370, 626, 376, 631, 381, 639], 3), [382, 640.4]]), gold)
	return p


static func teapot() -> Paper:
	var p := Paper.new()
	p.shift(-366., -655.)
	var gold := Paper.ramp(_t("#ffd76e"), _t("#f3a640"), 0., 612., 0., 655.)
	p.shape(Paper.join([[352, 640], [382, 640], Paper.curve([382, 640, 382, 647, 377, 652, 373, 655], 3), [361, 655], Paper.curve([361, 655, 355, 651, 351, 646, 352, 640], 3)]), gold)
	p.shape([354, 645, 380, 645, 377, 651, 357, 651], _t("#a8662c"))
	p.shape(Paper.join([[354, 648], Paper.curve([354, 648, 349, 642, 347, 638, 341, 636], 3), Paper.curve([341, 633.4, 348, 634, 352, 638, 356, 642], 3)]), gold)
	p.line(Paper.curve([380, 641, 386, 636, 390, 641, 387, 648, 379, 651], 4), 2.2, gold)
	return p


## The back of the chair stands behind whoever sits, the rest in front.
static func chair_back() -> Paper:
	var p := Paper.new()
	p.shift(-245., -748.)
	var wood := Paper.ramp(_t("#3a1e36", .3), _t("#5a2d40", .3), 0., 618., 0., 700.)
	p.shape([189, 630, 202, 617, 215, 617, 218, 650, 224, 674, 227, 696, 213, 696, 206, 660, 197, 635], wood)
	p.shape([240, 700, 249, 700, 246, 746, 241, 746], _t("#4a2438", .3))
	return p


static func chair_seat() -> Paper:
	var p := Paper.new()
	p.shift(-245., -748.)
	var arm := Paper.ramp(_t("#5a2d40", .3), _t("#2c1630", .3), 221., 0., 272., 0.)
	p.shape([221, 672.6, 273, 672.6, 262, 678.6, 221, 679.4], arm)
	p.shape([221, 672.6, 273, 672.6, 271, 674, 221, 674], _t("#8a4650", .3))
	p.shape([206, 692, 285, 692.6, 285, 702.6, 206, 702.6], Paper.ramp(_t("#6a3344", .3), _t("#41203a", .3), 230., 0., 262., 0.))
	p.shape([206, 692, 285, 692.6, 285, 694, 206, 693.4], _t("#a0544e", .3))
	p.shape([209, 702.6, 217.4, 702.6, 213.4, 745, 209.4, 745], _t("#4a2438", .3))
	p.shape([271.4, 702.6, 281.6, 702.6, 279, 747, 274.4, 747], _t("#4a2438", .3))
	return p


## The coffee pot the server pours from. Its handle is at the origin.
static func dallah() -> Paper:
	var p := Paper.new()
	p.shift(-440., -603.)
	var warm := Vector4(1., 0., 0., 0.)
	var brass := Paper.ramp(Paper.tone("#5b4f86", "#9a5f33", warm), Paper.tone("#463c74", "#7a4529", warm), 418., 604., 440., 638.)
	var dusk := Paper.tone("#352e62", "#5b3420", warm)
	var gold := Paper.tone("#948ac6", "#f3ab4c", warm)
	# Spout: a long beak that leaves the foot of it.
	p.shape(Paper.join([
		Paper.curve([393.4, 614.2, 395.8, 609.4, 402, 608, 410, 611, 417, 619, 419.6, 629], 4), [419, 638],
		Paper.curve([418.4, 638, 416, 634, 414.6, 625, 410, 616.4, 404, 611.6, 398, 611.4, 393.4, 614.2], 4)
	]), Paper.tone("#3d3468", "#714022", warm))
	# Body: waisted, then wide at the foot.
	p.shape(Paper.join([
		[414, 603.6, 430, 599.4], Paper.curve([430, 599.4, 432, 608, 436, 616, 443, 624, 445.4, 631], 4), Paper.curve([445.4, 631, 444, 637, 439, 641.4, 430, 643.2, 421, 641.6, 418.4, 638], 4),
		Paper.curve([418.4, 638, 420, 627, 419.6, 615, 414, 603.6], 4)
	]), brass)
	p.shape(Paper.join([
		[414, 603.6, 418, 602.6], Paper.curve([418, 602.6, 423.4, 613, 425.4, 624, 424.8, 636.4], 4), [418.6, 638],
		Paper.curve([418.6, 638, 420, 627, 419.6, 615, 414, 603.6], 4)
	]), gold)
	p.shape(Paper.join([[418.5, 638, 445.4, 631], Paper.curve([445.4, 631, 444, 637, 439, 641.4, 430, 643.2, 421, 641.6, 418.4, 638], 4)]), dusk)
	# Lid, its bright rim, and the beads on top.
	p.shape(Paper.join([[412.6, 602.4], Paper.curve([412.6, 602.4, 413.4, 597.6, 418, 594, 424, 592.6, 427.6, 593.6, 429.4, 598], 4)]), dusk)
	p.shape(Paper.join([[414.6, 601], Paper.curve([414.6, 601, 415.4, 598, 419, 595.4, 424, 594], 3), [421, 597.4, 417, 600.4]]), Paper.tone("#6e64a2", "#b9793c", warm))
	p.shape([411.4, 603.8, 430.8, 598, 431, 600, 411.8, 605.8], gold)
	p.shape([416, 590, 418.6, 594, 421, 592.6, 420, 588.6], dusk)
	p.disc(Vector2(417.6, 587), 2.7, brass, 1., 10)
	p.disc(Vector2(416.8, 586.2), 1.2, gold, 1., 8)
	p.shape(Paper.join([Paper.curve([415.2, 584, 413.2, 580.4, 414.6, 577.6], 3), Paper.curve([416.4, 580.2, 416.6, 582, 416.2, 584], 3)]), dusk)
	# Handle.
	p.line(Paper.curve([430.6, 599.2, 437, 597.6, 441.6, 599.6, 440.6, 606, 436.4, 610.4, 435, 615], 4), 2.8, dusk)
	return p


## A glass of tea, held by its foot.
static func glass() -> Paper:
	var p := Paper.new()
	p.shape([-6.6, -17, 6.6, -17, 4.4, -8, 5.2, 0, -5.2, 0, -4.4, -8], Paper.tone("#8a86cc", "#ffdcb4", IN))
	p.shape([-5.2, -13, 5.2, -13, 3.6, -7.6, 4., -2, -4., -2, -3.6, -7.6], Paper.tone("#6a2f6a", "#e5432f", IN))
	p.shape([-6.6, -17, 6.6, -17, 6.2, -15.2, -6.2, -15.2], Paper.tone("#b9b6ec", "#fff1d6", IN))
	return p


## The crate the porter pushes: a front and a side, seen from the left.
static func crate() -> Paper:
	var p := Paper.new()
	var w := 101.
	var h := 104.
	var e := Vector2(31., -11.)
	var warm := Vector4(.16, 0., 0., 0.)
	var frame := Paper.ramp(Paper.tone("#3c4fc0", "#7a62b6", warm, 1.), Paper.tone("#2d3fa8", "#6a54a8", warm, 1.), 0., -h, 0., 0.)
	var deep := Paper.tone("#17226f", null, Paper.DARK, 1.)
	var plank := Paper.tone("#24338f", "#4c418c", warm, 1.)
	# Side.
	p.shape([w, -h, w + e.x, -h + e.y, w + e.x, e.y, w, 0], Paper.tone("#1f2c82"))
	p.shape([w + 6, -h + 13, w + e.x - 5, -h + 4, w + e.x - 5, e.y - 7, w + 6, -11], Paper.tone("#141d5c"))
	p.shape([w + 6, -h + 13, w + 12, -h + 11, w + e.x - 5, e.y - 14, w + e.x - 5, e.y - 7, w + e.x - 9, e.y - 6], Paper.tone("#24318c"))
	# Front: planks set back in a frame.
	p.shape([0, -h, w, -h, w, 0, 0, 0], deep)
	for x in [11., 34., 57., 80.]:
		p.shape([x, -h + 10, x + 21, -h + 10, x + 21, -10, x, -10], plank)
	p.shape([57, -44, 58.4, -60, 59.6, -28], deep)
	p.shape([34, -10, 35.4, -34, 36.4, -10], deep)
	p.shape([13, -9, 24, -9, 92, -84, 92, -95, 80, -95, 11, -22, 11, -10], Paper.ramp(Paper.tone("#4a5dce", "#8a70c2", warm, 1.), Paper.tone("#3648b6", "#745cb2", warm, 1.), 0., -95., 0., -9.))
	p.shape([13, -9, 24, -9, 26, -11.4, 14, -11.4], deep)
	p.shape([0, -h, w, -h, w, -h + 14, 0, -h + 14], frame)
	p.shape([0, -12, w, -12, w, 0, 0, 0], frame)
	p.shape([0, -h + 14, 11, -h + 14, 11, -12, 0, -12], frame)
	p.shape([w - 11, -h + 14, w, -h + 14, w, -12, w - 11, -12], frame)
	p.shape([11, -h + 14, w - 11, -h + 14, w - 11, -h + 16.4, 13, -h + 16.4, 13, -12, 11, -12], deep)
	# The lid, full in the moon.
	p.shape([0, -h, e.x, -h + e.y, w + e.x, -h + e.y, w, -h], Paper.ramp(Paper.tone("#7c8bea", "#b496d6", warm, 1.), Paper.tone("#6676dc", "#a088cc", warm, 1.), 0., 0., w + e.x, 0.))
	p.shape([0, -h, w, -h, w, -h + 1.6, 0, -h + 1.6], Paper.tone("#a9b4f4"))
	return p


## Boxes and a trunk stacked in the wall's shade.
static func stack() -> Paper:
	var p := Paper.new()
	p.shift(-50.)
	var plum := Paper.ramp(Paper.tone("#40336f"), Paper.tone("#372c68"), 0., 580., 0., 722.)
	var dark := Paper.tone("#1f2670")
	var mid := Paper.tone("#262d7e")
	p.shape([740, 581, 760, 592, 760, 719, 740, 719], Paper.tone("#2b38a2"))
	p.shape([676, 579, 723, 579, 740, 581, 736, 575, 690, 574], Paper.tone("#3a4090"))
	p.shape([652, 580, 677, 580, 677, 617, 652, 617], mid)
	p.shape([676, 579, 723, 579, 723, 720, 676, 720], plum)
	p.shape([723, 579, 740, 581, 740, 719, 723, 720], Paper.tone("#191f5f"))
	p.shape([631, 617, 652, 617, 652, 653, 631, 653], dark)
	p.shape([652, 617, 689, 617, 689, 653, 652, 653], plum)
	p.shape([689, 617, 689, 653, 664, 653], Paper.tone("#2f2660"))
	p.shape([631, 652, 645, 652, 645, 723, 631, 722], dark)
	p.shape([644, 652, 707, 652, 707, 723, 644, 723], plum)
	p.shape([644, 652, 707, 652, 707, 654, 644, 654], Paper.tone("#6a4a80"))
	p.shape([654, 664, 692, 664, 692, 712, 654, 712], Paper.tone("#2b235c"))
	p.shape([654, 712, 654, 700, 683, 666, 692, 666, 692, 673, 662, 712], Paper.tone("#4a3b7c"))
	p.shape([632, 723, 709, 723, 760, 719, 760, 722, 712, 728, 632, 727], Paper.tone("#26349a"))
	return p


## The small box that stands on it, from the middle of its foot.
static func stack_box() -> Paper:
	var p := Paper.new()
	p.shape([-28, -50, 14, -50, 14, 0, -28, 0], Paper.ramp(Paper.tone("#262d80"), Paper.tone("#1f2670"), 0., -50., 0., 0.))
	p.shape([14, -50, 28, -49, 28, 1, 14, 0], Paper.tone("#191f5f"))
	p.shape([-28, -50, 14, -50, 14, -47.6, -28, -47.6], Paper.tone("#3a4296"))
	p.shape([-25, -44, -21, -44, 11, -6, 11, -2, 7, -2, -25, -40], Paper.tone("#2f3890"))
	return p


## The load on the crane: bigger timber, slung from a knot at the origin.
const LOAD := Rect2(-41., 58., 82., 84.)

static func load_box() -> Paper:
	var p := Paper.new()
	var a := LOAD.position
	var b := LOAD.end
	var frame := Paper.ramp(Paper.tone("#7a4a86"), Paper.tone("#5a3270"), 0., a.y, 0., b.y)
	var plank := Paper.ramp(Paper.tone("#523066"), Paper.tone("#40265a"), 0., a.y, 0., b.y)
	var deep := Paper.tone("#1d143f")
	p.shape([a.x + 2, a.y + 6, b.x - 2, a.y + 6, b.x - 2, b.y - 5, a.x + 2, b.y - 5], deep)
	for i in 6:
		var x := a.x + 4.5 + i * 12.4
		p.shape([x, a.y + 10, x + 11, a.y + 10, x + 11, b.y - 9, x, b.y - 9], plank)
	p.shape([a.x + 7, b.y - 12, a.x + 7, b.y - 22, b.x - 18, a.y + 12, b.x - 7, a.y + 12, b.x - 7, a.y + 21, a.x + 18, b.y - 12], frame)
	p.shape([a.x, a.y, b.x, a.y, b.x, a.y + 12, a.x, a.y + 12], frame)
	p.shape([a.x, b.y - 13, b.x, b.y - 13, b.x, b.y - 2, a.x, b.y - 2], frame)
	p.shape([a.x, a.y, b.x, a.y, b.x, a.y + 2, a.x, a.y + 2], Paper.tone("#a57bb0"))
	p.shape([a.x + 5, b.y - 2, a.x + 17, b.y - 2, a.x + 17, b.y + 3, a.x + 5, b.y + 3], deep)
	p.shape([b.x - 17, b.y - 2, b.x - 5, b.y - 2, b.x - 5, b.y + 3, b.x - 17, b.y + 3], deep)
	return p


## The wheel, turning on its own middle.
static func wheel() -> Paper:
	var p := Paper.new()
	p.disc(Vector2.ZERO, 15., Paper.tone("#1a1238"), 1., 20)
	p.disc(Vector2.ZERO, 11.6, Paper.tone("#4a2a58"), 1., 18)
	p.disc(Vector2.ZERO, 8.8, Paper.tone("#241644"), 1., 16)
	for i in 3:
		var u := Vector2.UP.rotated(TAU * i / 3.)
		var n := u.orthogonal() * 1.7
		p.shape(PackedVector2Array([n, u * 9.6 + n, u * 9.6 - n, -n]), Paper.tone("#6b4276"))
	p.disc(Vector2.ZERO, 3.2, Paper.tone("#7c4f86"), 1., 10)
	return p


## The gate: a lattice of squared timber that drops from inside the tower.
const GATE := Rect2(1505., 78., 51., 270.)

static func grille() -> Paper:
	var p := Paper.new()
	var wood := Paper.ramp(Paper.tone("#3a2458", "#241236", Paper.GATE), Paper.tone("#2a1b4c", "#2e1838", Paper.GATE), 0., 80., 0., 346.)
	var edge := Paper.tone("#5a3c78", "#8a4a56", Paper.GATE)
	for i in 5:
		var x := GATE.position.x + 2. + i * 11.4
		p.shape([x, GATE.position.y - 60, x + 5, GATE.position.y - 60, x + 5, GATE.end.y - 9, x + 2.5, GATE.end.y, x, GATE.end.y - 9], wood)
		p.shape([x, GATE.position.y - 60, x + 1.2, GATE.position.y - 60, x + 1.2, GATE.end.y - 6, x, GATE.end.y - 9], edge)
	for j in 11:
		var y := GATE.position.y - 40. + j * 26.
		p.shape([GATE.position.x, y, GATE.end.x, y + 1.6, GATE.end.x, y + 6.6, GATE.position.x, y + 5], wood)
		p.shape([GATE.position.x, y, GATE.end.x, y + 1.6, GATE.end.x, y + 2.8, GATE.position.x, y + 1.2], edge)
	return p


## The letter, held at its left edge.
const LETTER := Vector2(31., 20.)

static func letter() -> Paper:
	var p := Paper.new()
	var w := LETTER.x
	var h := LETTER.y * .5
	var paper := Paper.ramp(Paper.tone("#c3bfe8", "#ffe6c2", Paper.HALL), Paper.tone("#aaa6dc", "#f6cfa2", Paper.HALL), 0., -h, 0., h)
	var line := Paper.tone("#7d78bd", "#b98a64", Paper.HALL)
	p.shape([0, -h, w, -h, w, h, 0, h], paper)
	p.shape([1, -h + .4, w * .5, .8, w - 1, -h + .4, w - .2, -h + .4, w * .5, 2., .2, -h + .4], line)
	p.shape([.4, h - .4, w * .36, -.6, w * .38, -.2, 1.2, h - .4], line)
	p.shape([w - .4, h - .4, w * .64, -.6, w * .62, -.2, w - 1.2, h - .4], line)
	p.disc(Vector2(w * .5, 1.2), 3.7, Paper.tone("#7c2550", "#c9282e", Paper.HALL), 1., 12)
	p.disc(Vector2(w * .5, 1.2), 2.4, Paper.tone("#94305c", "#e04038", Paper.HALL), 1., 10)
	return p


## A corner of it with half the seal, torn down one side.
static func scrap() -> Paper:
	var p := Paper.new()
	var paper := Paper.ramp(Paper.tone("#c3bfe8", "#ffe6c2", Paper.HALL), Paper.tone("#aaa6dc", "#f6cfa2", Paper.HALL), 0., -9., 0., 7.)
	p.shape([-1, -8, 12, -9, 14.6, -4.4, 12.6, -1.6, 15.4, 2.6, 11.8, 6.4, 0, 7], paper)
	p.shape([-.6, -7.4, 13.2, 1.2, 13.8, .2, .8, -8], Paper.tone("#7d78bd", "#b98a64", Paper.HALL))
	p.disc(Vector2(12.4, .6), 3.2, Paper.tone("#7c2550", "#c9282e", Paper.HALL), 1., 10)
	return p


static func spearhead() -> Paper:
	var p := Paper.new()
	p.shape([0, -37, 6.6, -10, 2.6, -1, -2.6, -1, -6.6, -10], Paper.tone("#10153f"))
	p.shape([0, -37, -6.6, -10, -2.6, -1, -1.4, -9], Paper.tone("#5666cc"))
	p.shape([-2.6, -2, 2.6, -2, 2.2, 5, -2.2, 5], Paper.tone("#0d1236"))
	return p


## A dove facing right, standing on the origin.
static func dove() -> Paper:
	var p := Paper.new()
	var lit := Paper.tone("#c9cdf6")
	var dim := Paper.tone("#8b94df")
	p.shape(Paper.join([[-13, -5.6, -5, -8.4], Paper.curve([-5, -8.4, 0, -11, 3.6, -12.6], 3), Paper.curve([3.6, -12.6, 5., -15.6, 7.8, -15.4, 8.8, -13.2], 3), [11, -12.4, 8.7, -11.6], Paper.curve([8.7, -11.6, 8, -7, 4.6, -3.4, 0, -2.4], 3), [-6, -3.6]]), lit)
	p.shape([-13, -5.6, -3, -8.8, 2.4, -7, -1, -4.2, -7, -3.4], dim)
	p.shape([.4, -2.8, 1.4, -2.8, 1.5, 0, .5, 0], Paper.tone("#4a3a80"))
	p.shape([2.6, -3., 3.5, -3., 3.6, 0, 2.7, 0], Paper.tone("#4a3a80"))
	return p
