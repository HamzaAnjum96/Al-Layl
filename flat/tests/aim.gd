extends RefCounted
## Reads the tests' shot lists: time:x:y or time:name, parted by semicolons.


static func read(text: String) -> Array:
	var out := []
	for s in text.split(";", false):
		var q := s.split(":")
		out.append([float(q[0]), Vector2(float(q[1]), float(q[2])) if q.size() > 2 else q[1]])
	return out


## Where to aim for a thing that moves.
static func at(stage, what) -> Vector2:
	if what is Vector2:
		return what
	match what:
		"letter": return stage.letter.transform * Vector2(15., 0.)
		"rope": return Vector2(1439., 150.)
		"hall": return stage.hall.glass_at() * Vector2(0., 92.)
		"lantern": return stage.lantern.glass_at() * Vector2(0., 92.)
		"crate": return stage.crate.position + Vector2(50., -50.)
		"glass": return stage._glass.position + Vector2(0., -9.)
		"dallah": return stage._dallah.transform * Vector2(-16., 14.)
		"load": return stage.gate.load_at + Vector2(0., 100.)
		"courier", "buyer", "guard", "porter", "server", "patron":
			var who = stage.get(what).who
			return who.on_stage(who.shoulders.lerp(who.waist, .5))
		"hall.chain": return stage.hall.position + Vector2(0., 9.)
		"lantern.chain": return stage.lantern.position + Vector2(0., 13.)
		"tower": return stage.tower.glass_at() * Vector2(0., 92.)
		"tower.chain": return stage.tower.position + Vector2(0., 6.)
		"teapot": return stage.TEAPOT + Vector2(-5., -20.)
		"cup": return stage.CUP + Vector2(0., -4.)
		"box": return stage.BOX + Vector2(-9., -26.)
		"window": return Vector2(741., 318.)
		"spear": return stage.guard.spear.butt.lerp(stage.guard.spear.tip(), .82)
	if String(what).ends_with(".hat"):
		var them = stage.get(String(what).get_slice(".", 0)).who
		var sum := Vector2.ZERO
		for i in 12:
			sum += them.pts[them.Parts.HAT + i] / 12.
		return sum
	if stage.Cafe.WARE.has(what):
		return stage.Cafe.WARE[what][0] - Vector2(0., stage.Cafe.WARE[what][1].y * .4)
	if String(what).begins_with("pot"):
		var p = stage._pots[int(String(what).substr(3))]
		return p.node.position + Vector2(0., -p.h * .5)
	push_error("Nothing called " + str(what))
	return Vector2.ZERO


## Fires every shot that's due.
static func fire(stage, shots: Array) -> void:
	while not shots.is_empty() and stage.clock >= shots[0][0] - .0001:
		var there := at(stage, shots[0][1])
		print("%.2f shot %s at %s: %s" % [stage.clock, shots[0][1], there.round(), stage.shoot(there)])
		shots.pop_front()
