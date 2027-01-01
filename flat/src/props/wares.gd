extends RefCounted
## Everything that can be picked up, cut down or broken, drawn round its own
## origin so it can swing, fall or be carried.
const Paper := preload("res://src/paint/paper.gd")
const IN := Paper.CAFE


static func _t(warm, night := .13) -> Paper.Tone:
	return Paper.room(warm, IN, night)


## A lantern hung from its origin, seen a little from below. `lamp` is the light
## it carries. It has six sides. `corner` makes it a square one, edge on to us.
static func lantern(lamp: Vector4, warm: Vector4, corner := false) -> Array:
	var p := Paper.new()
	# Iron, cold and violet on top and rusty red wherever the flame gets at it.
	var iron := func(y0: float, y1: float, top: String, foot: String) -> Paper.Ramp:
		return Paper.ramp(Paper.tone("#241a4a", top, warm), Paper.tone("#1e1542", foot, warm), 0., y0, 0., y1)
	var cap: Paper.Ramp = iron.call(28., 46., "#3c2049", "#3a1d36")
	var skirt: Paper.Ramp = iron.call(46., 64., "#3b1f3c", "#54262c") if corner else iron.call(46., 64., "#3a1c34", "#74331f")
	var rim: Paper.Ramp = iron.call(60., 68., "#46283a", "#472430") if corner else iron.call(60., 68., "#55262f", "#4a1f26")
	var bar: Paper.Ramp = iron.call(64., 112., "#4a2836", "#6c2a26") if corner else iron.call(64., 112., "#6c2a20", "#a03e1e")
	var bowl: Paper.Ramp = iron.call(110., 130., "#62292a", "#4c2530") if corner else iron.call(110., 130., "#74292a", "#52212a")
	var dim := Paper.tone("#150f34", "#2b152d", warm)
	# A knob, and the cap drawn in under it.
	p.shape([-3.2, 15.4, 3, 15.4, 5.6, 17.6, 6, 20.6, 2.6, 25, -2.8, 25, -6, 20.6, -5.6, 17.6], iron.call(15., 25., "#46304e", "#3a2440"))
	p.shape([.4, 15.4, 3, 15.4, 5.6, 17.6, 6, 20.6, 2.6, 25, .4, 25], iron.call(15., 25., "#33203f", "#2b1834"))
	p.shape([-2, 24.6, 1.9, 24.6, 1.5, 28.4, 2.7, 30, -2.7, 30, -1.6, 28.4], dim)
	if corner:
		p.shape([-2.9, 29.4, 0, 29, 0, 46.6, -11.4, 46, -15.2, 40.2], cap)
		p.shape([0, 29, 2.9, 29.4, 15.2, 40.8, 12.2, 46.4, 0, 46.6], iron.call(28., 46., "#35204a", "#301a38"))
		p.shape([-15.2, 40.2, 0, 41.2, 15.2, 40.8, 15, 41.9, 0, 42.4, -15, 41.3], Paper.tone("#3c2f6a", "#6a3a52", warm))
		# A roof that flares out, glass between its ribs.
		p.shape(Paper.join([Paper.curve([-11.4, 45.6, -14.6, 52, -22.4, 58.8, -33.4, 63.6], 4), [0, 59.6], Paper.curve([33.4, 63.4, 22.6, 58.2, 15, 51.6, 12, 45.8], 4)]), skirt)
		var sky := Paper.ramp(Paper.tone("#2a1b48", "#f0641c", lamp), Paper.tone("#30204e", "#fb8a30", lamp), 0., 47., 0., 61.)
		p.shape(Paper.join([[-8.4, 47.4, -6.8, 47.3], [-12.6, 58.6], Paper.curve([-28.6, 62, -20.4, 58, -13, 52.6, -8.4, 47.4], 3)]), sky)
		p.shape([-4.9, 47.2, -2.4, 47.2, -2.4, 57.3, -10.6, 58.3], sky)
		p.shape(Paper.join([[2.6, 47.2, 8.6, 47.4], Paper.curve([8.6, 47.4, 13.4, 52.6, 20.6, 57.6, 28.8, 61.6], 3), [2.6, 57.4]]), sky)
		p.shape([-34.6, 63, -24, 61.4, 0, 57.8, 24, 61.2, 34.6, 62.8, 32.2, 67.8, 0, 65, -32, 68.2], rim)
		p.shape([0, 57.8, 24, 61.2, 34.6, 62.8, 32.2, 67.8, 0, 65], iron.call(60., 68., "#3d2336", "#3a1c2a"))
	else:
		p.shape([-2.7, 29.4, 1.4, 29, 1.2, 46, -9.6, 45.6, -12.4, 39.9], cap)
		p.shape([1.4, 29, 2.6, 29.4, 11.4, 39.6, 9, 45.6, 1.2, 46], iron.call(28., 46., "#301a40", "#2a152e"))
		p.shape([-12.4, 39.9, 1.3, 41, 11.4, 39.6, 9, 45.6, -9.6, 45.6], iron.call(40., 46., "#54263a", "#44202f"))
		# A roof on four ribs, glass between them.
		p.shape(Paper.join([Paper.curve([-9.6, 45, -14, 51, -22, 57.6, -33, 63.8], 4), [-10, 61, 20, 61], Paper.curve([33.8, 63.8, 23.4, 57.4, 14.6, 50.6, 9, 45], 4)]), skirt)
		var sky := Paper.ramp(Paper.tone("#2a1b48", "#d9581c", lamp), Paper.tone("#30204e", "#f98a2e", lamp), 0., 47., 0., 62.)
		p.shape(Paper.join([[-7.6, 49.4, -10.6, 60.6], Paper.curve([-23.6, 62.4, -18, 58.4, -12, 53.8, -7.6, 49.4], 3)]), sky)
		p.shape([-.4, 50.4, 6.2, 50.4, 14, 60.4, -5.6, 60.4], sky)
		p.shape([10.8, 50.2, 26.2, 62.6, 20, 61], sky)
		p.shape([-34.8, 64.6, -10, 60, 20, 60, 35.4, 65, 31.4, 69, 20.2, 66.8, -9.8, 66.4, -30.8, 68.6], rim)
		p.shape([20, 60, 35.4, 65, 31.4, 69, 20.2, 66.8], iron.call(60., 68., "#42202c", "#3a1a24"))
		p.shape([-34.8, 64.6, -10, 60, 20, 60, 35.4, 65, 20, 61.4, -10, 61.4], Paper.tone("#3c2f6a", "#7a3434", warm))
	var glass := Paper.new()
	# The flame stands low and fills the foot of every pane. The pane that turns
	# away stays red longest.
	var hot := func(top: String, foot: String) -> Paper.Ramp:
		return Paper.ramp(Paper.tone("#2a2150", top, lamp), Paper.tone("#241c4a", foot, lamp), 0., 66., 0., 106.)
	var tongue := Paper.tone("#2a2150", "#ffd98c", lamp)
	if corner:
		glass.shape([-27, 67.6, -1.6, 65.2, -1.2, 110.6, -17, 113], hot.call("#f67a24", "#fcae4e"))
		glass.shape([2.8, 65.2, 27, 67.4, 18.6, 112.6, 2.8, 110.6], hot.call("#f77e26", "#fdb656"))
		glass.glow(Vector2(.6, 99.), 19., Paper.tone("#2a2150", "#ffc866", lamp), 1.25, .75)
		glass.shape(Paper.join([Paper.curve([-1.5, 82.4, -6.6, 84, -9.6, 90.6, -10.2, 98.6, -7.6, 105.6, -6.8, 111.4], 3), [-1.2, 110.6]]), tongue, .5)
		glass.shape(Paper.join([[2.8, 110.6, 9.6, 111.5], Paper.curve([9.6, 111.5, 12.4, 104, 12.9, 95.6, 10.4, 87, 6.4, 82.6, 2.8, 82], 3)]), tongue, .5)
		glass.shape(Paper.join([Paper.curve([-10.4, 92, -14.4, 96, -16.4, 102, -15.4, 108.4, -13.4, 112.4], 3), [-7.6, 111.5]]), Paper.tone("#2a2150", "#fcc066", lamp), .5)
	else:
		glass.shape([-27.4, 68.6, -11.2, 66.2, -7.4, 110.6, -18.6, 112.4], hot.call("#f7801f", "#fdbb52"))
		glass.shape([-6, 66.4, 17, 66.6, 12, 110.6, -3.6, 110.6], hot.call("#f9862a", "#fdc661"))
		glass.shape([20.4, 67, 29.8, 69, 21.8, 112, 15, 110.8], hot.call("#f4741d", "#f7a032"))
		glass.glow(Vector2(1.5, 98.), 17., Paper.tone("#2a2150", "#ffd070", lamp), 1.3, .7)
		# One flame, and what the other panes make of it.
		glass.shape(Paper.join([Paper.curve([2.2, 78.6, 7.2, 86, 9.4, 94, 8.4, 102, 2.6, 106.6], 4), Paper.curve([2.6, 106.6, -2.6, 103.6, -4.6, 96, -2.4, 87, 2.2, 78.6], 4)]), Paper.tone("#2a2150", "#ffe59c", lamp), .4)
		glass.shape(Paper.join([Paper.curve([-10.2, 84.6, -14.6, 87, -16.4, 94, -15.4, 102, -14, 111.6], 3), [-7.4, 110.6]]), Paper.tone("#2a2150", "#ffd383", lamp), .4)
		glass.shape(Paper.join([Paper.curve([20.2, 85.6, 22.8, 90, 23.2, 97.6, 20.6, 106.6], 3), [15, 110.8, 16.4, 102]]), Paper.tone("#2a2150", "#fbb850", lamp), .4)
	var bars := Paper.new()
	if corner:
		bars.shape([-31, 67.4, -26.2, 67, -16.4, 113, -20.4, 113.4], bar)
		bars.shape([-2, 64.8, 3.2, 64.8, 3.2, 111, -1.4, 111], bar)
		bars.shape([26.6, 66.8, 31, 67, 21.8, 113, 18, 112.6], bar)
		# A broad band for a foot, a bowl, and the drop it ends in.
		bars.shape([-22, 114.8, 22.6, 114.8, 4.2, 129.8, -4.6, 129.8], bowl)
		bars.shape([2, 114.8, 22.6, 114.8, 4.2, 129.8, .6, 129.8], iron.call(110., 130., "#54232a", "#41202e"))
		bars.shape([-23.6, 112.8, -17, 111, 0, 109.8, 18, 110.8, 24, 112.8, 22.4, 115.4, -21.8, 115.4], iron.call(110., 115., "#743230", "#5a262a"))
		bars.shape([-4, 129.4, 3.6, 129.4, 3, 132, -3.4, 132], iron.call(129., 132., "#6a3036", "#4a2638"))
		bars.shape([-3.6, 131.6, 3.2, 131.6, 8.4, 135.4, .2, 153, -8.6, 135.4], Paper.tone("#1d1a4e", "#3b2a50", warm))
		bars.shape([.2, 131.6, 3.2, 131.6, 8.4, 135.4, .2, 153], Paper.tone("#17143f", "#2d2147", warm))
	else:
		bars.shape([-30.4, 68.4, -26.8, 68, -18, 112.8, -21, 113], bar)
		bars.shape([-11.4, 66, -5.8, 66, -3.2, 111, -7.6, 111], bar)
		bars.shape([16.8, 66.2, 20.6, 66.6, 15.2, 111, 11.6, 111], bar)
		bars.shape([29, 68.6, 30.6, 69, 22.6, 112.8, 21, 112.6], iron.call(64., 112., "#a84a22", "#cc5a26"))
		bars.shape([-22.6, 115.6, -7, 114, -1.4, 129.6, -4.4, 129.6], bowl)
		bars.shape([-7, 114, 13.4, 114, 2.4, 129.6, -1.4, 129.6], iron.call(112., 130., "#8a3524", "#5a2428"))
		bars.shape([13.4, 114, 23.6, 115.6, 4.4, 129.6, 2.4, 129.6], iron.call(112., 130., "#70291f", "#4a1f26"))
		bars.shape([-23.8, 112.8, -18.6, 110.8, -7.2, 109.6, 14.6, 109.6, 22.4, 111, 24.4, 113, 23.8, 116, 13.4, 114.4, -7, 114.4, -23.2, 116], iron.call(110., 116., "#a04424", "#70302c"))
		bars.shape([-3.6, 129.2, 3.8, 129.2, 3.2, 131.8, -3, 131.8], iron.call(129., 132., "#6a2e34", "#4e2433"))
		bars.shape([-3.2, 131.4, 3.4, 131.4, 7.2, 135, .2, 151.6, -7, 135], iron.call(131., 152., "#56283a", "#2b1a34"))
		bars.shape([.2, 131.4, 3.4, 131.4, 7.2, 135, .2, 151.6], iron.call(131., 152., "#42202f", "#22142c"))
	# Broken, it keeps a few teeth along the frame and the wick's little cup.
	var teeth := Paper.new()
	for q in [
		[-26.4, 68.2, -11, 66.6, -13, 72, -17, 69.5, -20, 77, -23, 72.5, -24.6, 80], [-18, 111.6, -20.2, 99, -16, 104, -13, 101, -10.4, 108, -6.8, 110],
		[-10.6, 66.4, 3, 66.5, -2, 71.6, -5.4, 69.4, -9, 81], [9.2, 110, 10.6, 94, 6, 102, 2, 106, -2.4, 110], [13, 66.8, 27.6, 68.8, 25.6, 80, 20, 72, 16.6, 76, 14.4, 71],
		[18.2, 111.6, 21, 98, 15.6, 105, 12.4, 106, 9.4, 110]
	]:
		teeth.shape(q, Paper.tone("#3a2f68", "#c98a4a", warm))
	teeth.shape([-5, 110.4, -4, 104.5, 6, 104.5, 7, 110.4], dim)
	teeth.shape([.6, 104.5, .6, 100.5, 2.2, 100.5, 2.2, 104.5], Paper.tone("#120d2c"))
	return [p, glass, bars, teeth]


## Links of chain hanging from the origin: one face on, the next on its edge.
const LINK := 10.4

static func links(count: int, warm: Vector4) -> Paper:
	var p := Paper.new()
	var lit := Paper.tone("#33204f", "#9c4630", warm)
	var dark := Paper.tone("#1d143c", "#4a2029", warm)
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
	var warm := Vector4(.10, 0., 0., 0.)
	var t := func(cool: String, hot: String) -> Paper.Tone: return Paper.tone(cool, hot, warm, .4)
	var deep := Paper.tone("#0c1966", null, Paper.DARK, .4)
	# Side: a rail over a panel set well back.
	p.shape([w, -h, w + e.x, -h + e.y, w + e.x, e.y, w, 0], Paper.ramp(Paper.tone("#1d2b84"), Paper.tone("#141f6c"), w, 0., w + e.x, 0.))
	p.shape([w + 5, -h + 17, w + e.x - 4, -h + 6, w + e.x - 4, e.y - 8, w + 5, -13], Paper.tone("#0f1b62"))
	p.shape([w + 5, -h + 17, w + e.x - 4, -h + 6, w + e.x - 4, -h + 9, w + 7.4, -h + 19.4, w + 7.4, -13.6, w + 5, -13], Paper.tone("#0a1350"))
	p.shape([w + 7.4, -15, w + 7.4, -25, w + e.x - 8, -h + 10.4, w + e.x - 4, -h + 9, w + e.x - 4, -h + 18, w + 12, -16], Paper.tone("#18257a"))
	# Front: planks set back in a frame.
	p.shape([4, -h + 6, w - 4, -h + 6, w - 4, -6, 4, -6], deep)
	var plank := Paper.ramp(t.call("#26359a", "#5a4aa0"), t.call("#1c2a88", "#4c3f92"), 0., -h, 0., 0.)
	for q in [[18.6, 35.6], [37.4, 61.4], [62.8, 82.4]]:
		p.shape([q[0], -h + 16.6, q[1], -h + 16.6, q[1], -11, q[0], -11], plank)
		p.grain([q[1], -h + 18, q[1], -12, q[0], -12, q[0], -h + 18], plank, 5, 3 + int(q[0]), .5, 3.2)
	p.shape([61.4, -24, 62.8, -24, 63.6, -11, 61., -11], deep)
	var frame := Paper.ramp(t.call("#2e40a8", "#6a58ae"), t.call("#2236a0", "#5c4ea4"), 0., -h, 0., 0.)
	p.shape([0, -h + 12, 14, -h + 12, 14, -10, 0, -10], frame)
	p.grain([14, -h + 14, 14, -12, 0, -12, 0, -h + 14], frame, 4, 21, .5, 3.)
	p.shape([86, -h + 12, w, -h + 12, w, -10, 86, -10], frame)
	p.grain([w, -h + 14, w, -12, 86, -12, 86, -h + 14], frame, 4, 22, .5, 3.)
	p.shape([0, -12.6, w, -12.6, w, 0, 0, 0], Paper.ramp(t.call("#2336a0", "#5c4ea4"), t.call("#1c2e8e", "#50459a"), 0., -12., 0., 0.))
	p.grain([0, -12, w, -12, w, -1, 0, -1], t.call("#2033a0", "#5a4ca2"), 5, 23, .45, 2.6)
	# The brace lies over all that and throws a thin shade under itself.
	p.shape([92.6, -h + 24, 93, -h + 28.4, 15, -4.6, 10.4, -4.4], deep)
	var brace := Paper.ramp(t.call("#4152ba", "#7c66b8"), t.call("#394ab0", "#7460b0"), 0., -95., 0., -9.)
	p.shape([14.4, -27.6, 80.6, -h + 13, w, -h + 13, 99, -h + 18, 92.6, -h + 24.4, 9.4, -4.4], brace)
	p.grain([14.4, -26, 82, -h + 14, 93, -h + 23, 11, -6], brace, 6, 24, .5, 3.4)
	p.shape([14.4, -27.6, 15.6, -26.6, 10.2, -5.4, 9.4, -4.4], t.call("#7c88dc", "#a890d0"))
	p.shape([14.4, -27.6, 80.6, -h + 13, 82.2, -h + 13, 15, -26.4], t.call("#5c6cce", "#8f78c4"))
	# Top rail, and the lid full in the moon.
	p.shape([0, -h, w, -h, w, -h + 13.4, 0, -h + 13.4], Paper.ramp(t.call("#3044ac", "#6e5cb0"), t.call("#293ba2", "#6252a8"), 0., -h, 0., -h + 13.))
	p.grain([0, -h + 1, w, -h + 1, w, -h + 13, 0, -h + 13], t.call("#2d40a8", "#6a58ae"), 5, 25, .45, 2.8)
	p.shape([0, -h + 13.4, 86, -h + 13.4, 86, -h + 14.6, 0, -h + 14.6], deep)
	var lid := Paper.ramp(Paper.tone("#8799f2", "#b9a0de", warm, .8), Paper.tone("#7a8ced", "#a892d6", warm, .8), 0., 0., w + e.x, 0.)
	p.shape([0, -h, e.x, -h + e.y, w + e.x, -h + e.y, w, -h], lid)
	p.grain([4, -h - .6, e.x + 2, -h + e.y + .8, w + e.x - 3, -h + e.y + .8, w, -h - .6], lid, 4, 26, .3, 1.6)
	p.shape([0, -h, w, -h, w, -h + 1.3, 0, -h + 1.3], Paper.tone("#b2bdf8", null, Paper.DARK, .8))
	# Its near corner takes a sliver of it too.
	p.shape([w - .9, -h, w + .7, -h, w + .5, -h + 17, w - 3.6, -h + 31, w - 1.4, -h + 16], Paper.tone("#8290e6", null, Paper.DARK, .8))
	return p


## Boxes and crates stacked in the wall's shade.
static func stack() -> Paper:
	var p := Paper.new()
	p.shift(-50.)
	# Their own shade on the wall.
	p.shape([740, 580, 761, 592, 761, 718, 740, 718], Paper.tone("#2a39a0"))
	# A tall chest.
	var plum := Paper.ramp(Paper.tone("#3c3077"), Paper.tone("#352a6a"), 0., 580., 0., 718.)
	p.shape([652, 578.6, 677, 578, 677, 617, 652, 617], Paper.ramp(Paper.tone("#252a74"), Paper.tone("#1f226c"), 0., 578., 0., 617.))
	p.shape([676, 578, 723.2, 578, 723.2, 718, 676, 718], plum)
	p.grain([722, 580, 722, 716, 677, 716, 677, 580], plum, 9, 31, .4, 4.)
	p.shape([723.2, 578, 740, 580, 740, 718, 723.2, 718], Paper.ramp(Paper.tone("#1b1f66"), Paper.tone("#171a5a"), 0., 580., 0., 718.))
	p.shape([652, 578.6, 676, 578, 723.2, 578, 740, 580, 740, 581.2, 723.2, 579.4, 676, 579.4, 652, 580], Paper.tone("#56498c"))
	# A small one with its front split by the light.
	p.shape([631, 616, 652.4, 616, 652.4, 651, 631, 651], Paper.tone("#1f236c"))
	p.shape([652.4, 616, 689.4, 616, 689.4, 651, 652.4, 651], Paper.tone("#40326f"))
	p.shape([689.4, 617, 689.4, 651, 664, 651], Paper.tone("#2c2461"))
	p.shape([631, 616, 689.4, 616, 689.4, 617.3, 631, 617.3], Paper.tone("#584a86"))
	# A framed crate in front.
	p.shape([631.4, 650.4, 644.6, 650.4, 644.6, 721.6, 631.4, 721.6], Paper.tone("#171a5c"))
	p.shape([701.4, 651, 707.6, 651.6, 707.6, 721.6, 701.4, 721.6], Paper.tone("#1e1f66"))
	var frame := Paper.ramp(Paper.tone("#44326f"), Paper.tone("#4b3672"), 0., 650., 0., 722.)
	p.shape([644.2, 650.4, 701.8, 650.4, 701.8, 721.6, 644.2, 721.6], frame)
	p.grain([653, 652, 653, 720, 645, 720, 645, 652], frame, 3, 32, .45, 2.4)
	p.grain([701, 652, 701, 720, 693, 720, 693, 652], frame, 3, 33, .45, 2.4)
	p.shape([653.8, 663, 692.2, 663, 692.2, 712, 653.8, 712], Paper.tone("#1e184d"))
	p.shape([655.6, 665, 692.2, 665, 692.2, 712, 655.6, 712], Paper.tone("#2d2561"))
	p.shape([653.8, 712, 653.8, 697, 683, 665, 692.2, 665, 692.2, 670, 657, 712], frame)
	p.shape([653.8, 697, 683, 665, 684.6, 665, 654.6, 698], Paper.tone("#63497f"))
	p.shape([631.4, 650.4, 701.8, 650.4, 707.6, 651, 707.6, 652.2, 701.8, 651.8, 631.4, 651.8], Paper.ramp(Paper.tone("#8a4c72"), Paper.tone("#56488a"), 636., 0., 690., 0.))
	# Where they stand.
	p.shape([631, 721.4, 708, 721.4, 741, 717.6, 758, 718, 712, 725, 634, 724.4], Paper.tone("#2f3590"))
	return p


## The small box that stands on it, from the middle of its foot.
static func stack_box() -> Paper:
	var p := Paper.new()
	p.shape([-28, -51, 13.6, -51, 13.6, 0, -28, 0], Paper.ramp(Paper.tone("#242a78"), Paper.tone("#1e216f"), 0., -50., 0., 0.))
	p.grain([-28, -49, 13, -49, 13, -2, -28, -2], Paper.tone("#21267a"), 7, 34, .4, 3.6)
	p.shape([13.6, -51, 29, -50, 29, 1, 13.6, 0], Paper.ramp(Paper.tone("#181c60"), Paper.tone("#141755"), 0., -50., 0., 0.))
	p.shape([-28, -51, 13.6, -51, 29, -50, 29, -48.8, 13.6, -49.6, -28, -49.6], Paper.tone("#3e4796"))
	p.shape([-28, -40.4, 13.6, -40.4, 29, -39.4, 29, -38.4, 13.6, -39.2, -28, -39.2], Paper.tone("#161a5a"))
	return p


## The shade that box throws on the wall. It goes when the box does.
static func stack_shade() -> Paper:
	var p := Paper.new()
	p.shape([29, -50, 56, -34, 56, 14, 35, 1, 29, 1], Paper.tone("#2a39a0"))
	return p


## The load on the crane: bigger timber, slung from a knot at the origin.
const LOAD := Rect2(-41., 58., 82., 84.)

static func load_box() -> Paper:
	var p := Paper.new()
	var a := LOAD.position
	var b := LOAD.end
	var w := 32.                # where its front ends and its side begins
	var give := Vector4(0., 0., .22, 0.)
	var t := func(cool: String, hot: String) -> Paper.Tone: return Paper.tone(cool, hot, give)
	var deep := Paper.tone("#150e33")
	# The side, turned from the moon.
	p.shape([w, a.y + 3, b.x - 1.6, a.y + 1.6, b.x - 1.6, b.y - 3.4, w, b.y - 3], Paper.tone("#2a1745"))
	p.shape([w, a.y, b.x, a.y - 1.4, b.x, a.y + 11, w, a.y + 13], Paper.tone("#3a2053"))
	p.shape([w, b.y - 14, b.x, b.y - 14.6, b.x, b.y - 3.6, w, b.y - 2], Paper.tone("#321b4b"))
	# Planks, with the dark between them.
	p.shape([a.x + 2, a.y + 6, w - 1, a.y + 6, w - 1, b.y - 5, a.x + 2, b.y - 5], deep)
	var plank := Paper.ramp(t.call("#53306a", "#8a4a5c"), t.call("#3d2257", "#6c3a54"), 0., a.y, 0., b.y)
	for i in 6:
		var x := a.x + 3.4 + i * 11.7
		p.shape([x, a.y + 10, x + 10.4, a.y + 10, x + 10.4, b.y - 9, x, b.y - 9], plank)
		p.grain([x + 10, a.y + 13, x + 10, b.y - 14, x + .6, b.y - 14, x + .6, a.y + 13], plank, 3, 41 + i, .6, 2.6)
	p.shape([a.x + 2, a.y + 12, w - 1, a.y + 12, w - 1, a.y + 16.4, a.x + 2, a.y + 16.4], deep)
	# The brace, and its shade.
	var frame := Paper.ramp(t.call("#754a88", "#b0686c"), t.call("#593270", "#8a4c62"), 0., a.y, 0., b.y)
	p.shape([a.x + 6, b.y - 10, w - 10, a.y + 16, w - 3, a.y + 21, a.x + 14, b.y - 8], deep)
	p.shape([a.x + 3.4, b.y - 13, a.x + 3.4, b.y - 23, w - 15, a.y + 12, w - 3, a.y + 12, w - 3, a.y + 19, a.x + 14, b.y - 13], frame)
	p.grain([a.x + 5, b.y - 20, w - 13, a.y + 12, w - 4, a.y + 17, a.x + 12, b.y - 14], frame, 5, 51, .55, 2.8)
	p.shape([a.x + 3.4, b.y - 23, w - 15, a.y + 12, w - 13, a.y + 12, a.x + 3.4, b.y - 21.4], t.call("#9c74b2", "#c98a86"))
	# Battens over the ends of the planks.
	p.shape([a.x, a.y, w, a.y, w, a.y + 13, a.x, a.y + 13], frame)
	p.grain([a.x + 1, a.y + 2, w - 1, a.y + 2, w - 1, a.y + 12, a.x + 1, a.y + 12], frame, 7, 52, .55, 2.6)
	p.shape([a.x, b.y - 14, w, b.y - 14, w, b.y - 2, a.x, b.y - 2], frame)
	p.grain([a.x + 1, b.y - 13, w - 1, b.y - 13, w - 1, b.y - 3, a.x + 1, b.y - 3], frame, 6, 53, .55, 2.6)
	p.shape([a.x, a.y, w, a.y, b.x, a.y - 1.4, b.x, a.y + .4, w, a.y + 2, a.x, a.y + 2], t.call("#b38cc2", "#e0a892"))
	p.shape([a.x, b.y - 14, w, b.y - 14, w, b.y - 12.6, a.x, b.y - 12.6], t.call("#8d66a4", "#bb7c7c"))
	p.shape([a.x, a.y, a.x + 1.6, a.y, a.x + 1.6, a.y + 13, a.x, a.y + 13], t.call("#a27cb8", "#d09a8c"))
	for q in [[a.x + 4., a.y + 6.6], [w - 4., a.y + 6.6], [a.x + 4., b.y - 8.], [w - 4., b.y - 8.]]:
		p.disc(Vector2(q[0], q[1]), 1.1, deep, 1., 6)
	# Two skids under it.
	p.shape([a.x + 6, b.y - 2, a.x + 18, b.y - 2, a.x + 18, b.y + 3, a.x + 6, b.y + 3], deep)
	p.shape([w - 16, b.y - 2, w - 4, b.y - 2, w - 4, b.y + 3, w - 16, b.y + 3], deep)
	return p


## The wheel in three layers: the cheek behind the rope, the one before it that
## turns, and the strap it all hangs by.
static func wheel() -> Array[Paper]:
	var back := Paper.new()
	back.disc(Vector2(.6, .6), 17.4, Paper.tone("#150e33"), 1., 28)
	back.disc(Vector2.ZERO, 16.6, Paper.tone("#33204e"), 1., 28)
	var front := Paper.new()
	front.disc(Vector2.ZERO, 12.9, Paper.tone("#150e33"), 1., 26)
	front.disc(Vector2.ZERO, 12., Paper.tone("#6a3c66"), 1., 26)
	front.disc(Vector2.ZERO, 9.2, Paper.tone("#3d2250"), 1., 24)
	front.disc(Vector2.ZERO, 8., Paper.tone("#150e33"), 1., 24)
	for i in 3:
		var u := Vector2.UP.rotated(TAU * i / 3. + .5)
		var n := u.orthogonal() * 1.5
		front.shape(PackedVector2Array([n, u * 8.6 + n, u * 8.6 - n, -n]), Paper.tone("#5a3260"))
	front.disc(Vector2.ZERO, 3.4, Paper.tone("#6a3c66"), 1., 12)
	var strap := Paper.new()
	# The rim finds the moon at the top left.
	strap.shape(Paper.join([Paper.curve([-11.9, -1.6, -10.8, -8.6, -4.6, -12.2, 2.4, -11.8], 6), Paper.curve([2.4, -11.8, -4., -10.8, -9., -7.6, -11.9, -1.6], 6)]), Paper.tone("#a87bac"))
	strap.shape([-3., -34, 3., -34, 2.8, 2, 0, 4.4, -2.8, 2], Paper.tone("#1e163e"))
	strap.shape([-3., -34, -1.5, -34, -1.4, 3.2, -2.8, 2], Paper.tone("#6a5692"))
	strap.disc(Vector2(0., -.4), 1.7, Paper.tone("#8a76ae"), 1., 8)
	return [back, front, strap]


## Four turns of the rope round its own end, where the slings meet.
static func knot() -> Paper:
	var p := Paper.new()
	p.shape([-4.4, -12, 4.4, -12, 5, 1, 2.4, 3.4, -2.4, 3.4, -5, 1], Paper.tone("#5c3344"))
	for i in 4:
		var y := -11.4 + i * 3.5
		var w := 4.9 + .5 * sin(i * 1.4)
		p.shape(Paper.join([Paper.curve([-w, y + 1.9, -2., y + .9, 2., y - .1, w, y - .5], 3), Paper.curve([w, y + 1.5, 2., y + 2.3, -2., y + 3.3, -w, y + 3.7], 3)]), Paper.ramp(Paper.tone("#f0bb6c"), Paper.tone("#b0713f"), -w, 0., w, 0.))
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
