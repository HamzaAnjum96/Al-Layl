extends RefCounted
## Closed pairs of timber shutters in the shadow of the Marlowe's return wall.
## All faces go into the same masonry batch, including the bevels and ironwork.
const INK := "0d0a1c"
const EDGE := "68607a"


func paint(ink, x: float, y: float, h: float) -> void:
	# At this angle the right reveal is visible. Sink both leaves behind
	# the edge of the stone, leaving a fine black seam between the stiles.
	var base := y + h
	ink.box(INK, x - 40., y, 80., h)
	ink.g("281c36", "694054", [x + 32, y + 3, x + 40, y, x + 40, base, x + 32, base - 2], 0)
	for joint in 4:
		var z := y + (joint + 1) * h / 5.
		ink.l("20142c", [x + 32, z, x + 40, z - .7], 1.3)
	ink.p("372439", [x - 40, y, x + 40, y, x + 32, y + 3, x - 38, y + 3])
	var seam := x - 3.
	for d in [-1., 1.]:
		_leaf(ink, seam, y + 4., h - 7., d)
	# A slide bolt over the meeting rails, with an oxidised brass keeper.
	var rail := y + 4. + (h - 7.) * .63
	ink.box(INK, seam - 8., rail - 1.3, 16., 4.1)
	ink.box("89625a", seam - 7., rail - 1.4, 14., 2.)
	ink.box("d5a985", seam - 7., rail - 1.4, 11.6, .51)
	for pin in [-5., 3.]:
		ink.box("3a2734", seam + pin, rail - 2.1, 2., 4.)
		ink.box("ab8375", seam + pin, rail - 2.1, 2., 1.)
	# The lintel's cast shadow cuts across the upper slats.
	ink.g("0a091dcb", "100a2000", [x - 40, y, x + 40, y, x + 40, y + 14., x - 40, y + 25.])


func _leaf(ink, seam: float, top: float, height: float, d: float) -> void:
	var x := seam + d * 17.6
	var base := top + height
	var rail := top + height * .63
	var outer := x + d * 16.8
	ink.g("4e3749", "271b31", [x - 16.8, top, x + 16.8, top, x + 16.8, base, x - 16.8, base], 0)
	ink.box("746078", x - 16.8, top, .97, height)
	ink.box("171122", x + 15.55, top, 1.25, height)
	ink.box("170e25", x - 13., top + 5., 26., rail - top - 8.)
	var pitch := (rail - top - 9.) / 8.
	for i in 8:
		var v := top + 6. + i * pitch
		var lip := v + pitch - 1.3
		ink.g("22182e", "483854", [x - 12.3, v, x + 12.3, v, x + 12.3, lip, x - 12.3, lip])
		ink.box(EDGE if i % 3 else "5b4c65", x - 12.3, lip - .72, 24.6, .72)
	ink.box("10091a75", x + 9.8, top + 5., 3.3, rail - top - 8.)
	# Recessed, solid kick panel under the louvered section.
	ink.box(INK, x - 13., rail + 4., 26., base - rail - 9.)
	ink.g(
		"30233a",
		"493248",
		[x - 10., rail + 7., x + 10., rail + 7., x + 10., base - 8., x - 10., base - 8.]
	)
	ink.p(
		"68516a", [x - 13., base - 5., x - 10., base - 8., x + 10., base - 8., x + 13., base - 5.]
	)
	ink.l("644960", [x - 10., base - 8., x - 10., rail + 7., x + 10., rail + 7.], .86)
	ink.box("846878", x - 12.9, rail - 2.9, 25.8, .79)
	for hinge in [top + 6., base - 7.]:
		var tip := outer - d * 10.
		ink.p(
			INK,
			[
				outer,
				hinge - 2.,
				tip,
				hinge - .8,
				tip - d * 2.,
				hinge,
				tip,
				hinge + 1.4,
				outer,
				hinge + 2.
			]
		)
		ink.l("6c647f", [outer, hinge - 2., tip, hinge - .8], .64)
		ink.box("181324", outer - .95, hinge - 3.8, 1.9, 7.6)
		ink.box("968294", outer - .95, hinge - 3.8, 1.9, .86)
		ink.box("927674", tip + d * 2. - .75, hinge - .37, 1.5, 1.)
