extends "res://src/runtime/stage.gd"
## One letter, one balcony, one way out. Everybody's evening runs on its own
## until a round changes it.
const Town := preload("res://src/set/town.gd")
const Balcony := preload("res://src/set/balcony.gd")
const Court := preload("res://src/set/court.gd")
const Cafe := preload("res://src/set/cafe.gd")
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const Wares := preload("res://src/props/wares.gd")
const Bits := preload("res://src/props/bits.gd")
const Lantern := preload("res://src/props/lantern.gd")
const Gate := preload("res://src/props/gate.gd")
const Spear := preload("res://src/props/spear.gd")
const Cord := preload("res://src/props/cord.gd")
const Doves := preload("res://src/props/doves.gd")
const Tumble := preload("res://src/props/tumble.gd")
const Scar := preload("res://src/props/scar.gd")
const Lamps := preload("res://src/light/lamps.gd")
const Shade := preload("res://src/light/shade.gd")
const Figure := preload("res://src/cast/figure.gd")
const Part := preload("res://src/level/part.gd")
const ENTER := 2.2
const TEAPOT := Vector2(312., 655.)
const CUP := Vector2(352., 655.)
const TABLE := Vector3(284., 404., 655.)
const BOX := Vector2(655., 580.)
const YARD := 750.

var town := Town.new()
var lamps := Lamps.new()
var shade := Shade.new()
var wind := .5

var courier: Part
var buyer: Part
var guard: Part
var porter: Part
var server: Part
var patron: Part
var parts: Array[Part] = []

var letter: Node2D
var gate := Gate.new()
var lantern: Lantern
var tower: Lantern          # on the gate tower's far side
var hall: Lantern
var crate: Node2D
var doves: Doves
var last_shot := Vector2(800., 450.)
var noise := Vector2(800., 450.)    # the last thing worth turning round for
var last_brass := false     # the metal it struck was only a coffee pot
var facts := {}
var raise := 0.             # 1 once the eye is at the scope: the rifle's out of the picture

var _pots: Array[Dictionary] = []
var _up_bits := Bits.new()
var _bits := Bits.new()
var _paper_bits: Array = []
var _glass_bits: Array = []
var _hall_bits: Array = []
var _tower_bits: Array = []
var _halo: Node2D           # the tower lantern's light on its wall
var _rims: Node2D           # and along its bracket
var _tea_bits: Array = []
var _pane_bits: Array = []
var _glass: Node2D
var _scrap: Node2D          # a corner of the letter, for whoever picks it up
var _dallah: Node2D
var _in_bits := Bits.new()  # against the coffee house's back wall
var _leaves := Bits.new()   # off the palm
var _box: Node2D            # the small one on top of the stack
var _box_shade: Node2D      # and its shade on the wall
var _teapot: Node2D
var _lid: Node2D
var _cup: Node2D
var _cup_bits: Array = []
var _set_down := {}         # the table: which of its things still stand
var _ware := {}
var _moon_of := {}
var _crate_shade: Node2D    # the crate's, by the moon
var _crate_dark: Node2D     # and by the coffee house's lamp
var _load_shade: Node2D
var _rays: Node2D           # bars of the hall lamp's frame on the wall
var _hood: Node2D           # and its hood
var _kick := 0.
var _kick_v := 0.
var _flushed := -9.
var _arch := Balcony.night_hole()


func _ready() -> void:
	super()
	add_child(shade)
	add_child(town)
	_furnish()
	_cast_all()
	_shadows()
	gate.landed.connect(_landed)


# --- Building ---------------------------------------------------------------


func _furnish() -> void:
	town.doorway.add_child(gate.grille)
	town.hanging.add_child(gate)
	lantern = Lantern.new(lamps.lantern, Vector2(78., 322.), 15., 1.02, Paper.LANTERN, Vector4(0., .8, 0., 0.), 757., true)
	town.eaves.add_child(lantern)
	lantern.smashed.connect(_smashed.bind(lantern))
	hall = Lantern.new(lamps.hall, Vector2(1165., 38.), 17., .51, Paper.HALL, Vector4(0., 0., .8, 0.), 354.)
	hall.smashed.connect(_smashed.bind(hall))
	tower = Lantern.new(lamps.tower, Court.HOOK, 9., .40, Paper.GATE, Vector4(0., 0., 0., .8), 346.)
	tower.smashed.connect(_smashed.bind(tower))
	var halo := Court.halo()
	_halo = _put(town.porch, halo[0], lamps.tower.at)
	town.porch.add_child(Sheet.new(Court.bracket()))
	_rims = _put(town.porch, halo[1], Vector2.ZERO)
	town.porch.add_child(tower)
	town.shade_side.add_child(Sheet.new(Wares.stack()))
	_box_shade = _put(town.shade_side, Wares.stack_shade(), BOX)
	_box = _put(town.shade_side, Wares.stack_box(), BOX)
	for which: String in Cafe.WARE:
		var draw: Callable = Cafe.ware.bind(which)
		var big: Vector2 = Cafe.WARE[which][1]
		var row := {"node": _put(town.shelf, draw.call(), Cafe.WARE[which][0]), "big": big, "stands": true}
		if which != "pot":
			row.bits = Bits.cut(draw, Vector2(0., -big.y * .5), 5, 1, 3 + _ware.size())
		_ware[which] = row
	town.shelf.add_child(_in_bits)
	town.tree.add_child(_leaves)
	for bits in [_bits, _up_bits, _in_bits]:
		bits.knocked.connect(func(what: String, at: Vector2) -> void: cue.emit(what, at))
	doves = Doves.new([
		Vector3(386., 22., 0.), Vector3(588., 24., .1), Vector3(622., 26., 1.), Vector3(712., 34., 0.), Vector3(742., 30., .55), Vector3(172., 22., .4),
	], func(x: float) -> float: return _parapet(x) - .5)
	town.perch.add_child(doves)
	doves.went.connect(func(at: Vector2) -> void:
		if clock - _flushed > 1.2:
			_flushed = clock
			cue.emit("doves", at))
	_put(town.indoors, Wares.chair_back(), Vector2(195., 748.))
	_put(town.indoors, Wares.table(), Vector2(345., 748.))
	_teapot = _put(town.indoors, Wares.teapot(), TEAPOT)
	_lid = _put(town.indoors, Wares.teapot_lid(), TEAPOT - Vector2(0., 15.))
	_cup = _put(town.indoors, Wares.cup(), CUP)
	_cup_bits = Bits.cut(Wares.cup, Vector2(0., -4.), 4, 1, 6)
	_scrap = Sheet.new(Wares.scrap())
	_dallah = Sheet.new(Wares.dallah())
	_glass = Sheet.new(Wares.glass())
	letter = Sheet.new(Wares.letter())
	crate = Sheet.new(Wares.crate())
	for q in [[24., 744., 92., 156., true, Vector4(.7, .5, 0., 0.)], [96., 743., 66., 91., false, Vector4(.7, .5, 0., 0.)], [1567., 741., 66., 91., false, Vector4(0., 0., 0., .7)]]:
		var draw: Callable = Cafe.pot.bind(q[2], q[3], q[4], q[5])
		var node := Sheet.new(draw.call())
		node.position = Vector2(q[0], q[1])
		town.yard.add_child(node)
		_pots.append({
			"node": node, "w": q[2], "h": q[3], "whole": true,
			"bits": Bits.cut(draw, Vector2(0., -q[3] * .55), 7, 2, 5 + int(q[0]))
		})
	_paper_bits = Bits.cut(Wares.letter, Vector2(15., 0.), 6, 1, 11)
	_glass_bits = Bits.cut(func() -> Paper: return Wares.lantern(Paper.LANTERN, Vector4(0., .8, 0., 0.), true)[1], Vector2(0., 88.), 8, 2, 4)
	_tower_bits = Bits.cut(func() -> Paper: return Wares.lantern(Paper.GATE, Vector4(0., 0., 0., .8))[1], Vector2(0., 88.), 6, 1, 12)
	_hall_bits = Bits.cut(func() -> Paper: return Wares.lantern(Paper.HALL, Vector4(0., 0., .8, 0.))[1], Vector2(0., 88.), 7, 2, 9)
	_tea_bits = Bits.cut(Wares.glass, Vector2(0., -9.), 5, 1, 2)
	_pane_bits = Bits.cut(Wares.pane, Vector2(1., -2.), 6, 1, 8)


static func _put(into: Node2D, paper: Paper, at: Vector2) -> Sheet:
	var sheet := Sheet.new(paper)
	sheet.position = at
	into.add_child(sheet)
	return sheet


func _cast_all() -> void:
	courier = _enter("courier", town.upstairs, -260., .24, 360.)
	buyer = _enter("buyer", town.upstairs, buyer_mark(), 2.05, 360.)
	town.upstairs.add_child(hall)
	town.upstairs.add_child(_up_bits)
	patron = _enter("patron", town.indoors, 184., .30, 748.)
	_put(town.indoors, Wares.chair_seat(), Vector2(195., 748.))
	server = _enter("server", town.yard, 484., PI - .22, 748.)
	town.yard.add_child(crate)
	porter = _enter("porter", town.yard, 548., .2, 752.)
	guard = _enter("guard", town.yard, 1300., 1., 757.)
	town.yard.add_child(_bits)
	var spear := Spear.new()
	guard.spear = spear
	guard.who.carry(Part.LEFT, spear)
	var stream := Cord.new(2., 0., Color("#a8562c"), Color("#6a2f22"))
	server.stream = stream
	town.indoors.add_child(stream)
	porter.crate = crate


static func buyer_mark() -> float:
	return 1230.


func _enter(kind: String, into: Node2D, x: float, faces: float, line: float) -> Part:
	var figure: Figure = load("res://src/cast/%s.gd" % kind).new()
	into.add_child(figure)
	figure.phase_offset = parts.size() * 2.37
	var part: Part = load("res://src/level/%s.gd" % kind).new(self, figure, x, faces, line)
	parts.append(part)
	shade.follow(figure)
	return part


## Shadows of what doesn't move, laid once.
func _shadows() -> void:
	var sun := []
	for p in _pots:
		var at: Vector2 = p.node.position
		var out := PackedVector2Array([Vector2(-.3, 0.), Vector2(-.5, -.6), Vector2(-.3, -.98), Vector2(.3, -.98), Vector2(.5, -.7), Vector2(.28, 0.)])
		for i in out.size():
			out[i] = at + out[i] * Vector2(p.w, p.h)
		p.shade = shade.lay([Shade.fall(out, at.y)], Shade.MOON)
	sun.append(Shade.fall(Paper.pts([581, 727, 581, 652, 602, 617, 627, 530, 683, 531, 710, 545, 710, 720]), 727.))
	shade.lay(sun, Shade.MOON)
	# The coffee house's lamp throws its doorpost out across the yard, and
	# lays the furniture down short beside itself.
	var lamp := _deep_lamp()
	shade.lay([
		Shade.fall(Paper.pts([285, 655, 403, 655, 379, 748, 330, 748]), 748., lamp, 1.45),
		Shade.fall(Paper.pts([443, 402, 468, 402, 468, 748, 443, 748]), 748., lamp),
		# What comes past the stairs' foot leaves the ground along them dark.
		Paper.pts([896, 751, 1210, 751, 1400, 759.5, 1570, 797, 1290, 779, 1120, 765, 985, 757.6]),
	], Shade.ROOM)
	var box := Paper.pts([0, 0, 0, -104, 31, -115, 132, -115, 132, -11, 101, 0])
	var lit := []
	lit.append(Shade.fall(box, 0.))
	_crate_shade = shade.lay(lit, Shade.MOON)
	# And by the coffee house's lamp, as it falls with the crate at 700.
	var thrown := PackedVector2Array()
	for q in box:
		thrown.append(q + Vector2(700., 752.))
	thrown = Shade.fall(thrown, 752., lamp)
	for i in thrown.size():
		thrown[i] -= Vector2(700., 752.)
	_crate_dark = shade.lay([thrown], Shade.ROOM)
	_load_shade = shade.lay([Paper.pts([-50, -6, 34, -10, 56, 2, -30, 8])], Shade.MOON)
	# The hall lamp again, measured from its flame: the hood keeps the top of the
	# wall dark, with one long edge down it, and the frame lays two broad bars
	# across the rest. All of it swings when the lamp does.
	_hood = shade.lay([Paper.pts([38, -128, -35.8, -54.2, -88.2, -1, -276, 189.6, -276, -128])], Shade.MOON)
	_rays = shade.lay([
		Paper.pts([144.8, -117.7, 162, -120, 63.4, -1.9, -2.4, 76.6, -185, 294.6, -201.8, 274, -96.3, 155.1, 54.4, -15.4]),
		Paper.pts([193, -74, 300, -74, 300, 300, -138, 300, -20.5, 166.9, 50.8, 86.6]),
	], Shade.HALL)


## Where the coffee house's light comes from, for what it throws on the ground.
## It hangs well inside, so shadows come towards us as they run.
func _deep_lamp() -> Vector3:
	return Vector3(lamps.cafe.at.x, lamps.cafe.at.y, -170.)


# --- A round -----------------------------------------------------------------


func start() -> void:
	super()
	facts = {}
	lamps.reset()
	lantern.begin_round()
	tower.begin_round()
	hall.begin_round()
	gate.begin_round()
	doves.begin_round()
	_flushed = -9.
	for bits in [_bits, _up_bits, _in_bits, _leaves]:
		bits.clear()
	for place in [town.scars, town.rents, town.notches]:
		for mark in place.get_children():
			mark.queue_free()
	town.regrow()
	town.neighbour.begin_round()
	town.sentry.begin_round()
	for row in [[_box, BOX], [_teapot, TEAPOT], [_lid, TEAPOT - Vector2(0., 15.)], [_cup, CUP]]:
		_stand(row[0], row[1])
		_set_down[row[0]] = true
	for which: String in _ware:
		_stand(_ware[which].node, Cafe.WARE[which][0])
		_ware[which].stands = true
	for p in _pots:
		p.whole = true
		p.node.visible = true
		p.shade.visible = true
	courier.letter = null
	courier.who.carry(Part.LEFT, null)
	courier.who.visible = true
	letter.scale = Vector2.ONE
	_scrap.visible = false
	letter.visible = false
	buyer.letter = null
	buyer.has_hold = false
	buyer.pocketed = false
	buyer.groping = false
	buyer.who.carry(Part.RIGHT, null)
	guard.begin()
	guard.spear.hold()
	if guard.spear.get_parent() != guard.who:
		guard.who.carry(Part.LEFT, guard.spear)
	if guard.who.get_parent() != town.yard:
		guard.who.get_parent().remove_child(guard.who)
		town.yard.add_child(guard.who)
		town.yard.move_child(_bits, -1)
	guard.who.gait.climbing = false
	guard.who.gait.plane = 0.
	guard.who.gait.slope = 0.
	porter.leg = 0
	crate.position = Vector2(548. + porter.GAP, 752.)
	server.pot = _dallah
	server.tip = 0.
	server.who.carry(Part.LEFT, _dallah)
	_dallah.rotation = 0.
	_kick = 0.
	_kick_v = 0.
	last_brass = false
	patron.glass = _glass
	patron.who.carry(Part.LEFT, _glass)
	for row in [[courier, -260., .24, &"offstage"], [buyer, buyer.MARK, 2.05, &"wait"], [guard, 1290., 1.75, &"patrol"], [porter, 548., .2, &"shove"], [server, 484., PI - .22, &"serve"], [patron, 184., .30, &"sit"]]:
		var part: Part = row[0]
		part.down = false
		part.jolt = 0.
		part.feel = 0.
		part.who.gait.run = 0.
		part.who.gait.kneel = 0.
		part.who.gait.rooted = part == patron
		part.who.bare_head = false
		if part == courier or part == buyer:
			part.who.gait.slope = .0285
			part.who.gait.plane = -(869. * .0285) / part.who.size
		part.who.stand(row[1], row[2])
		part.facing = row[2]
		part._spin = 0.
		part.go(row[3])
		part.ease_off()
	if patron:
		# The feet of someone sitting are out in front of the chair.
		var g := patron.who.gait
		g.left.x += 35.
		g.right.x += 47.
	for part in parts:
		for i in 40:
			part.advance(1. / 60.)
		part.t = 0.
	for part in parts:
		part.go(part.doing)
	_props(0.)
	present(Vector2.ZERO)


static func _stand(node: Node2D, at: Vector2) -> void:
	node.position = at
	node.rotation = 0.
	node.visible = true


func publish(key: String, value := true) -> void:
	if facts.get(key, false) == value:
		return
	facts[key] = value
	super(key, value)


func advance(dt: float) -> void:
	clock += dt
	var now := clock + offset
	wind = .55 + .30 * sin(now * .43) + .22 * sin(now * .91 + 1.3) + .13 * sin(now * 2.3)
	lamps.advance(dt, now)
	lantern.simulate(dt, now, wind * .9)
	tower.simulate(dt, now, wind * .7)
	hall.simulate(dt, now, wind * .30)
	_under_lanterns()
	gate.simulate(dt, now, wind * .16)
	for part in parts:
		var w := part.who
		w.breeze = wind * (.5 if part == buyer or part == courier else .8)
		w.gust = wind
		if part == courier:
			w.wind = Vector2(-120. - 150. * wind - w.gait.v * w.size * .75, -6.)
		part.advance(dt)
	if courier.who.visible and courier.place() < 860.:
		doves.pass_by(courier.who.on_stage(courier.who.waist), courier.doing == &"bolt")
	doves.advance(dt)
	town.neighbour.advance(dt)
	town.sentry.advance(dt)
	_props(dt)
	# The rifle jumps back and settles on its rest.
	_kick_v += (-_kick * 420. - _kick_v * 30.) * dt
	_kick += _kick_v * dt
	if courier.place() < -330. and courier.doing == &"bolt" and not facts.get("letter.gone", false) and not facts.get("handed", false):
		publish("bolted")
	if buyer.place() > 1556. and buyer.who.visible:
		if facts.get("handed", false) and not facts.get("letter.gone", false):
			publish("away")
		elif not facts.get("letter.gone", false) and courier.doing != &"bolt":
			publish("bolted")
	pending = gate.cut and not gate.shut or _bits.busy()


func _props(dt: float) -> void:
	guard.set_spear()
	var rang: int = guard.spear.rang
	guard.spear.advance(dt, 757.)
	if guard.spear.rang != rang and rang < 3:
		cue.emit("clatter", guard.spear.butt)
	server.set_pot()
	patron.set_glass()
	if letter.visible and letter.get_parent() in [courier.who, buyer.who]:
		var who: Figure = courier.who if courier.letter else buyer.who
		var side := 1. if courier.letter else -1.
		var fist := Part.LEFT if courier.letter else Part.RIGHT
		letter.position = who.palm_at[fist]
		letter.rotation = who.palm_turn[fist] + (0. if side > 0. else PI)
		letter.scale = Vector2(side, 1.)
	for bits in [_bits, _up_bits, _in_bits, _leaves]:
		bits.advance(dt)
	# The teapot takes the cup along if it goes that way.
	if _set_down.get(_cup, false) and not _set_down.get(_teapot, true) and _teapot.position.distance_to(CUP) < 30.:
		_set_down[_cup] = false
		_cup.visible = false
		_in_front(_cup_bits, Transform2D(0., CUP), _teapot.position)
		cue.emit("glass", CUP)


## Whatever a falling lantern meets on its way down.
func _under_lanterns() -> void:
	if lantern.falling():
		for p in _pots:
			var at: Vector2 = p.node.position
			var top := Vector2(lantern.lamp.at.x, lantern.lamp.at.y + 48.)
			if p.whole and absf(top.x - at.x) < p.w * .5 + 14. and top.y > at.y - p.h + 6.:
				_break_pot(p, top)
				impact.emit(top, "pot")
				lantern.check(.42)
	if hall.falling() and letter.visible and letter.get_parent() in [courier.who, buyer.who]:
		for u in [.25, .6, .95]:
			var at: Vector2 = letter.transform * Vector2(Wares.LETTER.x * u, 0.)
			if hall.covers(at):
				_tear(at, lamps.hall.alive)
				courier.hear(at, "letter")
				buyer.hear(at, "letter")
				return


func _smashed(at: Vector2, whole: bool, which: Lantern) -> void:
	if which == hall:
		if whole:
			_up_bits.scatter(_hall_bits, hall.glass_at(), at, 356., 150., 70.)
		_up_bits.dust(at, Paper.tone("#b98cc4"), 4, 20., 7.)
	elif which == tower:
		if whole:
			_bits.scatter(_tower_bits, tower.glass_at(), at, 348., 140., 60.)
		_bits.dust(at, Paper.tone("#7f8be0"), 4, 18., 7.)
	else:
		if whole:
			_bits.scatter(_glass_bits, lantern.glass_at(), at, 757., 170., 80.)
		_bits.dust(at, Paper.tone("#8b94e0"), 5, 30., 9.)
	noise = at
	impact.emit(at, "lamp")
	doves.startle(at)
	for part in parts:
		if not part.down:
			part.hear(at, "lamp")


## Up where the two of them meet, and not on the tower beside it.
func in_gallery(at: Vector2) -> bool:
	return at.y < 380. and at.x > 1000. and at.x < 1500.


## The buyer has it now.
func pass_letter() -> void:
	courier.who.carry(Part.LEFT, null)
	buyer.letter = letter
	buyer.who.carry(Part.RIGHT, letter)
	buyer.go(&"inspect")
	publish("handed")


func move_to_steps(part: Part) -> void:
	part.who.get_parent().remove_child(part.who)
	town.steps.add_child(part.who)


# --- Light ---------------------------------------------------------------------


func present(drift: Vector2) -> void:
	lamps.show()
	# Three sheets at three distances, as on an animator's bench.
	town.far.position = drift * Vector2(5., 2.)
	town.tree.position = drift * Vector2(-15., -5.)
	town.nest.position = drift * Vector2(-24., -9.) + Vector2(-60., 260.) * raise * raise
	town.nest.visible = raise < .999
	town.rifle.position = town.REST + Vector2(-1., .16) * _kick * 26.
	town.rifle.rotation = -.085 * _kick
	var ground := [lamps.cafe, lamps.lantern, lamps.gate]
	var above := [lamps.hall]
	for part in parts:
		var w := part.who
		var x := part.place()
		if part == courier or part == buyer:
			var chest := w.on_stage(w.shoulders)
			var l := lamps.upon(chest, above)
			var open := 1. - smoothstep(812., 892., x) * (1. - smoothstep(1418., 1470., x))
			w.light(Vector2(l.x, l.y), l.z * smoothstep(800., 900., x), open)
			if x > 700.:
				shade.on_wall(w, Vector3(lamps.hall.at.x, lamps.hall.at.y, lamps.hall.z), -52.)
			continue
		var l := lamps.upon(w.on_stage(w.shoulders), ground)
		var moon := lerpf(.30, 1., smoothstep(400., 610., x)) * (1. - .42 * smoothstep(880., 960., x) * (1. - smoothstep(1380., 1460., x)))
		if part == guard and w.gait.base > 20.:
			moon = 1.
		w.light(Vector2(l.x, l.y), l.z, moon)
		var line := w.on_stage(Vector3(0., w.gait.base, 0.)).y
		shade.on_ground(w, line, _deep_lamp(), Shade.ROOM, 1.7 if part == patron else 6.2)
	_box_shade.visible = _set_down.get(_box, true)
	_crate_shade.position = crate.position
	# Further from the door the same height reaches further.
	var lamp := _deep_lamp()
	_crate_dark.transform = Transform2D(Vector2.RIGHT, Vector2((crate.position.x - 700.) / (-lamp.z * Shade.GROUND_TILT), 1.), crate.position)
	var high := gate.height()
	_load_shade.position = Vector2(gate.load_at.x + 8., 757.)
	_load_shade.scale = Vector2.ONE * lerpf(1., .84, clampf(high / 420., 0., 1.))
	_halo.position = lamps.tower.at
	_halo.visible = lamps.tower.level > .004
	_halo.modulate.a = lamps.tower.level
	_rims.visible = _halo.visible and not tower.loose
	_rims.modulate.a = lamps.tower.level
	_rays.position = lamps.hall.at
	_rays.rotation = hall.lean() * 1.3
	_hood.position = lamps.hall.at
	_hood.rotation = hall.lean() * 1.3
	for i in town.palm.size():
		var leaf := town.palm[i]
		var s := sin((clock + offset) * (1.1 + i * .13) + i * 1.7)
		leaf.rotation = (.012 + .014 * wind) * s + .02 * (wind - .5)


# --- Shots -----------------------------------------------------------------------


## The rifle's own recoil.
func kick() -> void:
	_kick_v = 38.


## Where to look once a round is decided: a place on the stage and a zoom.
func finale(ending: String) -> Vector3:
	match ending:
		"torn", "burnt": return Vector3(buyer.place() - 14., 236., 2.3)
		"gate": return Vector3(1592., 232., 2.)
		"dark": return Vector3(1592., 232., 2.)
		"crushed": return Vector3(guard.place() * .7 + gate.load_at.x * .3, 636., 2.)
		"hit":
			for part in parts:
				if part.down:
					var at := part.who.on_stage(part.who.waist)
					return Vector3(at.x, at.y + 34., 2.4)
			return Vector3(last_shot.x, last_shot.y, 2.2)
		"away": return Vector3(1500., 235., 2.2)
		"bolted": return Vector3(1080., 235., 1.7)
	return Vector3(1165., 232., 1.8)


func shoot(at: Vector2) -> String:
	last_shot = at
	noise = at
	var kind := _find(at)
	doves.startle(at)
	town.neighbour.alarm()
	town.sentry.alarm()
	# A leaf in the way loses its end, and the round goes on.
	var ends := town.lop(at)
	if not ends.is_empty():
		_shed_leaf(ends, at)
	for part in parts:
		if part.down:
			continue
		# With the lamp coming down over them they only look up.
		if hall.falling() and part in [courier, buyer]:
			part.jolt = 1.
		else:
			part.hear(at, kind)
	return kind


## Nearest first.
func _find(at: Vector2) -> String:
	var from_left := at.x > 420.
	last_brass = false
	var g := gate.hit(at)
	if g == "rope":
		gate.sever(at)
		return "rope"
	if g == "crate":
		gate.shove()
		_bits.chip(at, Paper.tone("#8a5a96"), 7, 757.)
		return "crate"
	if g == "metal":
		return "metal"
	if lantern.on_chain(at):
		lantern.sever(at)
		_bits.chip(at, Paper.tone("#3a2450", "#8a4a48", Vector4(0., .8, 0., 0.)), 4, 757., 150., 2.6)
		return "metal"
	if lantern.holds(at):
		var whole := not lantern.broken
		lantern.strike(from_left)
		if not whole:
			return "metal"
		_bits.scatter(_glass_bits, lantern.glass_at(), at, 752., 120., 60.)
		return "lamp"
	if Geometry2D.is_point_in_polygon(at, Paper.pts(Cafe.CLOTH)):
		_mark(town.rents, "cloth", at)
		return "cloth"
	for part in [guard, porter, server, patron]:
		var h: String = part.who.hit(at)
		if h == "hat":
			_doff(part, at)
			return "hat"
		if h != "":
			_wound(part, at)
			return "body"
	if not guard.spear.loose and Geometry2D.get_closest_point_to_segment(at, guard.spear.butt, guard.spear.tip()).distance_to(at) < 5.:
		guard.tilt += .34 if from_left else -.34
		return "metal"
	if patron.glass and at.distance_to(_glass.position + Vector2(0., -9.)) < 12.:
		_break_glass(at)
		return "glass"
	if server.pot and at.distance_to(_dallah.transform * Vector2(-16., 14.)) < 24.:
		_drop_pot(Vector2(-90., -190.), -5.)
		last_brass = true
		return "metal"
	for p in _pots:
		if p.whole and Rect2(-p.w * .5, -p.h, p.w, p.h).has_point(at - p.node.position):
			_break_pot(p, at)
			return "pot"
	if Rect2(0., -116., 132., 116.).has_point(at - crate.position):
		_bits.chip(at, Paper.tone("#7f90e6"), 7, 757.)
		return "crate"
	var near := _find_indoors(at)
	if near != "":
		return near
	if town.neighbour.hit(at):
		_bits.scatter(_pane_bits, Transform2D(0., at), at, 752., 90., 30.)
		return "lamp"
	if _set_down[_box] and Rect2(-28., -50., 56., 50.).has_point(at - BOX):
		_knock(_bits, _box, Paper.pts([-28, -50, 28, -50, 28, 0, -28, 0]), 731., "box", Vector2(120. if at.x < BOX.x + 6. else -96., -110.), 2.6 if at.x < BOX.x + 6. else -2.4)
		_bits.chip(at, Paper.tone("#4a56b4"), 5, 740.)
		return "crate"
	if tower.on_chain(at):
		tower.sever(at)
		_bits.chip(at, Paper.tone("#3a2450", "#8a4a48", Vector4(0., 0., 0., .8)), 3, 346., 110., 1.5)
		return "metal"
	if tower.holds(at):
		var whole := not tower.broken
		tower.strike(from_left)
		if not whole:
			return "metal"
		_bits.scatter(_tower_bits, tower.glass_at(), at, 344., 90., 36.)
		return "lamp"
	for timber in Court.CRANE:
		if Geometry2D.is_point_in_polygon(at, Paper.pts(timber)):
			_bits.chip(at, Paper.tone("#7b4a83"), 7, 757.)
			_mark(town.notches, "wood", at)
			return "crate"
	var up := _find_upstairs(at)
	if up != "":
		return up
	return _find_wall(at)


## The table and the shelves.
func _find_indoors(at: Vector2) -> String:
	if _set_down[_teapot] and Rect2(-26., -43., 50., 43.).has_point(at - TEAPOT):
		var way := 1. if at.x < TEAPOT.x + 4. else -1.
		_knock(_bits, _lid, Paper.pts([-14, 0, -8, -11, 0, -28, 8, -11, 15, 0]), 752., "brass", Vector2(60. * way, -330.), 9. * way)
		_knock(_bits, _teapot, Paper.pts([-14, -16, -8, -3, -4, 0, 7, 0, 12, -3, 16, -16, 0, -19]), 752., "brass", Vector2(390. * way, -210.), 5.6 * way, TABLE)
		_bits.spill(Vector2(TEAPOT.x + 122. * way, 755.), Paper.tone("#4a3a86", "#a8502c", Paper.CAFE), 26.)
		last_brass = true
		return "metal"
	if _set_down[_cup] and Rect2(-7., -11., 14., 13.).has_point(at - CUP):
		_set_down[_cup] = false
		_cup.visible = false
		_in_front(_cup_bits, Transform2D(0., CUP), at)
		return "glass"
	for which: String in _ware:
		var row: Dictionary = _ware[which]
		var foot: Vector2 = Cafe.WARE[which][0]
		if not row.stands or not Rect2(foot - Vector2(row.big.x * .5 + 2., row.big.y), row.big + Vector2(4., 1.)).has_point(at):
			continue
		row.stands = false
		if which == "pot":
			var way := 1. if at.x < foot.x else -1.
			_knock(_in_bits, row.node, Paper.pts([-14, 0, -20, -36, -8, -48, 0, -62, 9, -48, 22, -42, 14, 0]), 741., "brass", Vector2(54. * way, -90.), 3.2 * way)
			last_brass = true
			return "metal"
		row.node.visible = false
		_in_bits.scatter(row.bits, row.node.transform, at, 739., 110., 60.)
		return "crock"
	return ""


## Sets a whole thing going.
func _knock(bits: Bits, node: Node2D, hull: PackedVector2Array, ground: float, says: String, v: Vector2, roll: float, over := Vector3.ZERO) -> void:
	_set_down[node] = false
	var thing := Tumble.new(node, hull, ground, says)
	thing.ledge = over
	thing.throw(v, roll)
	bits.toss(thing)


func _in_front(pieces: Array, from: Transform2D, at: Vector2) -> void:
	_bits.scatter(pieces, from, at, 754., 120., 90.)


## Off comes the hat. They're a good deal more careful after that.
func _doff(part: Part, at: Vector2) -> void:
	var high: bool = part in [courier, buyer]
	var bits := _up_bits if high else _bits
	var way := 1. if at.x < part.who.on_stage(part.who.skull).x else -1.
	var hat: Array = part.who.doff(Paper.HALL if high else Paper.CAFE)
	bits.add_child(hat[0])
	var ground: float = part.who.on_stage(Vector3(0., part.who.gait.base, 0.)).y - (6. if high else -3.)
	var thing := Tumble.new(hat[0], hat[1], ground)
	thing.kept = false
	thing.bounce = .18
	thing.throw(Vector2(95. * way, -285.), 7.5 * way)
	bits.toss(thing)
	part.feel = 2.1


func _mark(place: Node2D, what: String, at: Vector2) -> void:
	var mark := Sheet.new(Scar.of(what, int(at.x * 7. + at.y * 13.)))
	mark.position = at
	place.add_child(mark)


func _shed_leaf(ends: Array, at: Vector2) -> void:
	var pieces := []
	for row in ends:
		var leaf: Node2D = row[0]
		var shape: PackedVector2Array = row[1]
		var mid := Vector2.ZERO
		for p in shape:
			mid += p / shape.size()
		var sheet := Sheet.new(town.leaf_of(shape))
		sheet.position = -mid
		var node := Node2D.new()
		node.add_child(sheet)
		pieces.append([node, leaf.transform * mid])
	_leaves.shed(pieces, at, 1200.)
	cue.emit("cloth", at)


func _break_pot(p: Dictionary, at: Vector2) -> void:
	p.whole = false
	p.node.visible = false
	p.shade.visible = false
	_bits.scatter(p.bits, p.node.transform, at, p.node.position.y + 3., 230., 150.)


func _find_upstairs(at: Vector2) -> String:
	if at.x > 868. and at.x < 1500.:
		if at.y > Balcony.rail_y(at.x) and at.y < Balcony.beam_y(at.x) + 22. and at.x < 1456.:
			_up_bits.chip(at, Paper.tone("#7b4a83"), 7, 380.)
			_mark(town.scars, "wood", at)
			return "crate"
		for x in [878., 1345.]:
			if at.x > x - 2. and at.x < x + 35. and at.y > 60. and at.y < 380.:
				_up_bits.chip(at, Paper.tone("#7b4a83"), 7, 380.)
				_mark(town.scars, "wood", at)
				return "crate"
	elif at.x <= 868. and at.y > _parapet(at.x):
		return ""
	if hall.on_chain(at):
		hall.sever(at)
		_up_bits.chip(at, Paper.tone("#3a2450", "#8a4a48", Vector4(0., 0., .8, 0.)), 4, 354., 130., 1.6)
		return "metal"
	if hall.holds(at):
		var whole := not hall.broken
		hall.strike(at.x < 1165.)
		if not whole:
			return "metal"
		_up_bits.scatter(_hall_bits, hall.glass_at(), at, 352., 100., 40.)
		return "lamp"
	if letter.visible and letter.get_parent():
		var q := letter.transform.affine_inverse() * at
		if Rect2(Vector2(-2., -Wares.LETTER.y * .5 - 2.), Wares.LETTER + Vector2(4., 4.)).has_point(q):
			_tear(at)
			return "letter"
	for part in [courier, buyer]:
		var h: String = part.who.hit(at)
		if h == "hat":
			_doff(part, at)
			return "hat"
		if h != "":
			_wound(part, at)
			return "body"
	if gate.cut and Wares.GATE.has_point(at):
		return "metal"
	# Out through the arch at the end.
	if Geometry2D.is_point_in_polygon(at, _arch):
		if town.sentry.hit(at):
			publish("hurt")
			return "body"
		if at.y < town.sentry.WALL:
			return "air"
		_up_bits.dust(at, Paper.tone("#4a5fc8"), 2, 3., 3.)
		return "stone"
	return ""


func _break_glass(at: Vector2) -> void:
	patron.glass = null
	patron.who.carry(Part.LEFT, null)
	_bits.scatter(_tea_bits, _glass.transform, at, 752., 130., 80.)


func _drop_pot(v: Vector2, roll: float) -> void:
	server.pot = null
	server.who.carry(Part.LEFT, null)
	town.yard.add_child(_dallah)
	town.yard.move_child(_bits, -1)
	_knock(_bits, _dallah, Paper.pts([-24, 36, -28, 0, -46, 6, -18, -24, -6, -8, 4, 2, 5, 38]), 754., "brass", v, roll)


## Somebody's hit. Whatever they held falls.
func _wound(part: Part, at: Vector2) -> void:
	publish("hurt")
	part.wound()
	_let_go(part, at)


func _let_go(part: Part, at: Vector2) -> void:
	if part == guard:
		if guard.spear.loose:
			return
		guard.who.carry(Part.LEFT, null)
		guard.who.get_parent().add_child(guard.spear)
		guard.spear.drop(1. if cos(guard.who.gait.yaw) > 0. else -1.)
	elif part == server and server.pot:
		_drop_pot(Vector2(-30., 40.), -1.5)
	elif part == patron and patron.glass:
		_break_glass(at)
	elif part.get("letter"):
		part.letter = null
		part.who.carry(Part.LEFT if part == courier else Part.RIGHT, null)
		_up_bits.flutter([[letter, Vector2.ZERO]], letter.transform, at, 356.)


func _tear(at: Vector2, alight := false) -> void:
	if alight:
		_up_bits.burn(_paper_bits, letter.transform, at, 356.)
		publish("burnt")
	else:
		_up_bits.flutter(_paper_bits, letter.transform, at, 356.)
	letter.visible = false
	courier.who.carry(Part.LEFT, null)
	courier.letter = null
	buyer.who.carry(Part.RIGHT, null)
	buyer.letter = null
	publish("letter.gone")


static func _parapet(x: float) -> float:
	for m in [[78., 132., 189.], [143., 205., 201.], [358., 418., 208.], [-92., -28., 184.], [-262., -198., 180.]]:
		if x > m[0] and x < m[1]:
			return m[2] + 4.
	if x < 505.:
		return 238.
	return lerpf(216., 193., clampf((x - 555.) / 313., 0., 1.))


func _find_wall(at: Vector2) -> String:
	if at.y > 735.:
		_bits.dust(at, Paper.tone("#8b94e0"), 5, 14., 8.)
		return "stone"
	var solid := at.y > _parapet(at.x) if at.x < 868. else (at.y > 384. or at.x > 1500. and at.y > -40. or at.x < 1356. and at.y > 60.)
	if solid and _is_wood(at):
		_bits.chip(at, Paper.tone("#7b4a83"), 6, 748.)
		_mark(town.scars, "wood", at)
		return "crate"
	if solid:
		_mark(town.scars, "stone", at)
		_bits.chip(at, Paper.tone("#9aa4ec"), 5, 748., 130., 3.)
		_bits.dust(at, Paper.tone("#7d88dd"), 3, 5., 7.)
		return "stone"
	return "air"


## The bay window's box and the timber round the awning.
static func _is_wood(at: Vector2) -> bool:
	return Rect2(674., 236., 156., 164.).has_point(at) or Rect2(110., 372., 23., 150.).has_point(at) or Rect2(443., 409., 25., 118.).has_point(at) or Rect2(562., 408., 23., 77.).has_point(at) or Rect2(1690., 170., 68., 75.).has_point(at) and (at.x > 1748. or at.y < 186.)


func _landed(what: String, at: Vector2) -> void:
	noise = at
	doves.startle(at)
	if what == "crash":
		_bits.dust(at, Paper.tone("#7f8ae0"), 12, 62., 17.)
		_bits.chip(at + Vector2(0., -8.), Paper.tone("#8a5a96"), 6, 757., 240.)
		if absf(guard.place() - at.x) < 58. and not guard.climbing and not guard.down:
			publish("hurt")
			guard.wound()
			guard.go(&"floored")
			_let_go(guard, at)
		elif not guard.down:
			guard.hear(at, "crash")
		impact.emit(at, "crate")
		for part in [porter, server, patron]:
			if not part.down:
				part.hear(at, "crash")
	else:
		_up_bits.dust(at, Paper.tone("#b98cc4"), 5, 18., 8.)
		impact.emit(at, "gate")
		if not guard.down:
			guard.hear(at, "gate")


func burst(_at: Vector2, _kind: String) -> void:
	pass


func idle(dt: float, _at: float) -> void:
	# Before the round opens the town breathes, but nobody sets out.
	clock -= dt
	advance(dt)


func aftermath(dt: float, _at: float) -> void:
	advance(dt)
