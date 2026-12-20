@tool
extends "res://src/props/pot.gd"
## Just the jar. The chased brass cover has its own shape, light and motion.
## The water reflection instantiates this same script and never shows a ghost lid.
const MOUTH = [
	-16,0,-16,-4,-12,-8,-22,-17,-32,-42,-32,-54,-26,-66,-14,-76,-14,-79,-21,-81,-21,-82,
	21,-82,21,-81,14,-79,14,-76,26,-66,32,-54,32,-42,22,-17,12,-8,16,-4,16,0]


func _profile() -> Array:
	return MOUTH


func _lidded(dark: String, clay: String, side: String, rim: String, bronze: String) -> void:
	g(side, clay, [-14,-76,14,-76,26,-66,31,-48,18,-25,11,-14,-12,-8,-22,-17,-32,-42,-32,-54,-26,-66])
	p(dark, [3,-76,14,-76,26,-66,32,-54,32,-42,22,-17,12,-8,-6,-13,6,-22,15,-47,13,-60])
	p(side, [-22,-17,-32,-42,-32,-54,-26,-66,-14,-76,-4,-76,-14,-59,-16,-40,-12,-10])
	p(bronze, [-32,-44,-32,-54,-26,-66,-14,-76,-9,-76,-22,-62])
	p(rim, [-32,-54,-26,-66,-14,-76,-22,-66])
	p("ffbd6585", [32,-51,32,-42,22,-17,14,-10,25,-36])
	# An inlaid mouth and a dark inside edge remain after the brass lifts.
	p(dark, [-21,-82,21,-82,21,-81,14,-79,12,-75,-14,-75,-14,-79,-21,-81])
	p("190f30", [-18,-82,18,-82,13,-80,-13,-80])
	p(bronze, [-20,-81,-12,-79,10,-79,-12,-78])
	p(rim, [-14,-76,0,-76,-13,-75])
	g("304464","171539",[-32,-55,32,-55,32,-42,30,-37,-30,-37,-32,-42],0)
	l(bronze, [-31,-55,31,-55], 1.9)
	l(bronze, [-30,-37,30,-37], 1.8)
	for x in [-27,-17,9,22]:
		p(bronze, [x-4,-46,x,-50,x+4,-46,x,-42])
		p(dark, [x-2,-46,x,-48,x+2,-46,x,-44])
	star(rim,-4,-46,12.)
	star(clay,-4,-46,6.9)
	p(bronze, [-18,-15,13,-15,9,-13,-16,-13])
