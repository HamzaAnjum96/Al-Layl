extends "res://src/runtime/stage.gd"
## One letter, one balcony, one way out. Everybody's evening runs on its own
## until a round changes it.
const Town := preload("res://src/set/town.gd")
const Balcony := preload("res://src/set/balcony.gd")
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
const Lamps := preload("res://src/light/lamps.gd")
const Shade := preload("res://src/light/shade.gd")
const Figure := preload("res://src/cast/figure.gd")
const Part := preload("res://src/level/part.gd")
const ENTER := 2.2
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
var _tea_bits: Array = []
var _glass: Node2D
var _scrap: Node2D          # a corner of the letter, for whoever picks it up
var _dallah: Node2D
var _spin := 0.
var _dallah_v := Vector2.INF
var _moon_of := {}
var _crate_shade: Node2D
var _load_shade: Node2D
var _rays: Node2D
var _kick := 0.
var _kick_v := 0.
var _flushed := -9.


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
	lantern = Lantern.new(lamps.lantern, Vector2(78., 322.), 24., 1.02, Paper.LANTERN, Vector4(0., .8, 0., 0.), 757.)
	town.eaves.add_child(lantern)
	lantern.smashed.connect(_smashed.bind(lantern))
	hall = Lantern.new(lamps.hall, Vector2(1165., 38.), 15., .60, Paper.HALL, Vector4(0., 0., .8, 0.), 354.)
	hall.smashed.connect(_smashed.bind(hall))
	town.shade_side.add_child(Sheet.new(Wares.stack()))
	doves = Doves.new([
		Vector3(386., 22., 0.), Vector3(588., 24., .1), Vector3(622., 26., 1.), Vector3(712., 34., 0.), Vector3(742., 30., .55), Vector3(172., 22., .4),
	], func(x: float) -> float: return _parapet(x) - 3.4)
	town.perch.add_child(doves)
	doves.went.connect(func(at: Vector2) -> void:
		if clock - _flushed > 1.2:
			_flushed = clock
			cue.emit("doves", at))
	_put(town.indoors, Wares.chair_back(), Vector2(195., 748.))
	_put(town.indoors, Wares.table(), Vector2(345., 748.))
	_put(town.indoors, Wares.teapot(), Vector2(312., 655.))
	var cup := Paper.new()
	cup.shape([-5, -8, 5, -8, 3.6, 0, -3.6, 0], Paper.room("#ffe0b0", Paper.CAFE))
	cup.shape([-5, -8, 5, -8, 4.7, -6.4, -4.7, -6.4], Paper.room("#8a3f30", Paper.CAFE))
	_put(town.indoors, cup, Vector2(352., 655.))
	_scrap = Sheet.new(Wares.scrap())
	_dallah = Sheet.new(Wares.dallah())
	_glass = Sheet.new(Wares.glass())
	letter = Sheet.new(Wares.letter())
	crate = Sheet.new(Wares.crate())
	for q in [[-20., 747., 90., 156., .54, 0], [54., 747., 66., 94., .54, 0], [1567., 741., 66., 91., .35, 1]]:
		var draw: Callable = Cafe.pot.bind(q[2], q[3], q[4])
		var node := Sheet.new(draw.call())
		node.position = Vector2(q[0], q[1])
		town.yard.add_child(node)
		_pots.append({
			"node": node, "w": q[2], "h": q[3], "whole": true,
			"bits": Bits.cut(draw, Vector2(0., -q[3] * .55), 7, 2, 5 + int(q[0]))
		})
	_paper_bits = Bits.cut(Wares.letter, Vector2(15., 0.), 6, 1, 11)
	_glass_bits = Bits.cut(func() -> Paper: return Wares.lantern(Paper.LANTERN, Vector4(0., .8, 0., 0.))[1], Vector2(0., 88.), 8, 2, 4)
	_hall_bits = Bits.cut(func() -> Paper: return Wares.lantern(Paper.HALL, Vector4(0., 0., .8, 0.))[1], Vector2(0., 88.), 7, 2, 9)
	_tea_bits = Bits.cut(Wares.glass, Vector2(0., -9.), 5, 1, 2)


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
	var lamp := Vector3(lamps.cafe.at.x, lamps.cafe.at.y, lamps.cafe.z)
	shade.lay([
		Shade.fall(Paper.pts([285, 655, 403, 655, 379, 748, 330, 748]), 748., lamp, 1.45),
		Shade.fall(Paper.pts([443, 402, 468, 402, 468, 748, 443, 748]), 748., lamp),
	], Shade.ROOM)
	var box := Paper.pts([0, 0, 0, -104, 31, -115, 132, -115, 132, -11, 101, 0])
	var lit := []
	lit.append(Shade.fall(box, 0.))
	_crate_shade = shade.lay(lit, Shade.MOON)
	_load_shade = shade.lay([Paper.pts([-50, -6, 34, -10, 56, 2, -30, 8])], Shade.MOON)
	# The hall lamp's frame throws one broad bar each way across the wall.
	var bars := []
	for w in [[36., 47.], [-49., -39.]]:
		bars.append(PackedVector2Array([
			Vector2(0., 9.).rotated(deg_to_rad(w[0])), Vector2(0., 9.).rotated(deg_to_rad(w[1])),
			Vector2(0., 620.).rotated(deg_to_rad(w[1])), Vector2(0., 620.).rotated(deg_to_rad(w[0]))
		]))
	_rays = shade.lay(bars, Shade.HALL)


# --- A round -----------------------------------------------------------------


func start() -> void:
	super()
	facts = {}
	lamps.reset()
	lantern.begin_round()
	hall.begin_round()
	gate.begin_round()
	doves.begin_round()
	_flushed = -9.
	_bits.clear()
	_up_bits.clear()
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
	_dallah_v = Vector2.INF
	_kick = 0.
	_kick_v = 0.
	last_brass = false
	patron.glass = _glass
	patron.who.carry(Part.LEFT, _glass)
	for row in [[courier, -260., .24, &"offstage"], [buyer, buyer.MARK, 2.05, &"wait"], [guard, 1290., 1.75, &"patrol"], [porter, 548., .2, &"shove"], [server, 484., PI - .22, &"serve"], [patron, 184., .30, &"sit"]]:
		var part: Part = row[0]
		part.down = false
		part.jolt = 0.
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
	_bits.advance(dt)
	_up_bits.advance(dt)
	if _dallah_v.is_finite():
		_dallah_v.y += 1650. * dt
		_dallah.position += _dallah_v * dt
		_dallah.rotation += _spin * dt
		if _dallah.position.y > 730.:
			_dallah.position.y = 730.
			if _dallah_v.y > 200.:
				cue.emit("brass", _dallah.position)
				_dallah_v = Vector2(_dallah_v.x * .5, -_dallah_v.y * .28)
				_spin *= .5
			else:
				_dallah_v = Vector2.INF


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


func _smashed(at: Vector2, which: Lantern) -> void:
	if which == hall:
		_up_bits.scatter(_hall_bits, hall.glass_at(), at, 356., 150., 70.)
		_up_bits.dust(at, Paper.tone("#b98cc4"), 4, 20., 7.)
	else:
		_bits.scatter(_glass_bits, lantern.glass_at(), at, 757., 170., 80.)
		_bits.dust(at, Paper.tone("#8b94e0"), 5, 30., 9.)
	noise = at
	impact.emit(at, "lamp")
	doves.startle(at)
	for part in parts:
		if not part.down:
			part.hear(at, "lamp")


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
		shade.on_ground(w, line, Vector3(lamps.cafe.at.x, lamps.cafe.at.y, lamps.cafe.z), Shade.ROOM, 1.7 if part == patron else 6.2)
	_crate_shade.position = crate.position
	var high := gate.height()
	_load_shade.position = Vector2(gate.load_at.x + 8., 757.)
	_load_shade.scale = Vector2.ONE * lerpf(1., .84, clampf(high / 420., 0., 1.))
	_rays.position = lamps.hall.at
	_rays.rotation = hall.lean() * 1.5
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
		return "metal"
	if lantern.holds(at):
		var whole := not lantern.broken
		lantern.strike(from_left)
		if not whole:
			return "metal"
		_bits.scatter(_glass_bits, lantern.glass_at(), at, 752., 120., 60.)
		return "lamp"
	for part in [guard, porter, server, patron]:
		var h: String = part.who.hit(at)
		if h != "":
			_wound(part, at)
			return "body"
	if patron.glass and at.distance_to(_glass.position + Vector2(0., -9.)) < 12.:
		_break_glass(at)
		return "glass"
	if server.pot and at.distance_to(_dallah.transform * Vector2(-16., 14.)) < 24.:
		_drop_pot(Vector2(-60., -150.))
		last_brass = true
		return "metal"
	for p in _pots:
		if p.whole and Rect2(-p.w * .5, -p.h, p.w, p.h).has_point(at - p.node.position):
			_break_pot(p, at)
			return "pot"
	if Rect2(0., -116., 132., 116.).has_point(at - crate.position):
		_bits.chip(at, Paper.tone("#7f90e6"), 7, 757.)
		return "crate"
	var up := _find_upstairs(at)
	if up != "":
		return up
	return _find_wall(at)


func _break_pot(p: Dictionary, at: Vector2) -> void:
	p.whole = false
	p.node.visible = false
	p.shade.visible = false
	_bits.scatter(p.bits, p.node.transform, at, p.node.position.y + 3., 230., 150.)


func _find_upstairs(at: Vector2) -> String:
	if at.x > 868. and at.x < 1500.:
		if at.y > Balcony.rail_y(at.x) and at.y < Balcony.beam_y(at.x) + 22. and at.x < 1456.:
			_up_bits.chip(at, Paper.tone("#7b4a83"), 7, 380.)
			return "crate"
		for x in [878., 1345.]:
			if at.x > x - 2. and at.x < x + 35. and at.y > 60. and at.y < 380.:
				_up_bits.chip(at, Paper.tone("#7b4a83"), 7, 380.)
				return "crate"
	elif at.x <= 868. and at.y > _parapet(at.x):
		return ""
	if hall.on_chain(at):
		hall.sever(at)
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
		if part.who.hit(at) != "":
			_wound(part, at)
			return "body"
	if gate.cut and Wares.GATE.has_point(at):
		return "metal"
	return ""


func _break_glass(at: Vector2) -> void:
	patron.glass = null
	patron.who.carry(Part.LEFT, null)
	_bits.scatter(_tea_bits, _glass.transform, at, 752., 130., 80.)


func _drop_pot(v: Vector2) -> void:
	server.pot = null
	server.who.carry(Part.LEFT, null)
	town.yard.add_child(_dallah)
	_dallah_v = v
	_spin = -5.


## Somebody's hit. Whatever they held falls.
func _wound(part: Part, at: Vector2) -> void:
	publish("hurt")
	part.wound()
	_let_go(part, at)


func _let_go(part: Part, at: Vector2) -> void:
	if part == guard:
		guard.who.carry(Part.LEFT, null)
		guard.who.get_parent().add_child(guard.spear)
		guard.spear.drop(1. if cos(guard.who.gait.yaw) > 0. else -1.)
	elif part == server and server.pot:
		_drop_pot(Vector2(-30., 40.))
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
	if solid:
		_bits.chip(at, Paper.tone("#9aa4ec"), 5, 748., 130., 3.)
		_bits.dust(at, Paper.tone("#7d88dd"), 3, 5., 7.)
		return "stone"
	return "air"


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
