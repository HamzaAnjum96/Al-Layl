extends Node2D
## The whole set, back to front, with places left for people to stand in.
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const Backdrop := preload("res://src/set/backdrop.gd")
const Wall := preload("res://src/set/wall.gd")
const Cafe := preload("res://src/set/cafe.gd")
const Balcony := preload("res://src/set/balcony.gd")
const Court := preload("res://src/set/court.gd")
const Front := preload("res://src/set/front.gd")

var doorway := Node2D.new()     # the gate, inside its opening
var upstairs := Node2D.new()    # rampart, balcony and gallery
var indoors := Node2D.new()     # the coffee house's furniture
var shade_side := Node2D.new()  # what stands against the middle wall
var eaves := Node2D.new()       # hung from the awning's timber
var yard := Node2D.new()        # everyone on the ground
var steps := Node2D.new()       # whoever is on the stairs
var hanging := Node2D.new()     # rope and load, nearest of all
var palm: Array[Node2D] = []
var rifle: Node2D


func _init() -> void:
	_lay(Backdrop.paint())
	_lay(Balcony.room(), Sheet.GROUND)
	_lay(Court.gate_back())
	add_child(doorway)
	_lay(Court.gate_face())
	add_child(upstairs)
	_lay(Court.gate_front())
	_lay(Wall.paint(), Sheet.GROUND)
	_lay(Wall.windows())
	_lay(Balcony.frame())
	_lay(Cafe.room(), Sheet.GROUND)
	_lay(Court.ground(), Sheet.GROUND)
	_lay(Court.stairs(), Sheet.GROUND)
	_lay(Court.arch(), Sheet.GROUND)
	add_child(shade_side)
	_lay(Cafe.awning())
	add_child(steps)
	add_child(indoors)
	add_child(yard)
	_lay(Cafe.cloth())
	_lay(Cafe.beams())
	add_child(eaves)
	_lay(Court.crane())
	add_child(hanging)
	_lay(Front.trunk())
	for f in Front.fronds():
		var p := Paper.new()
		var root: Vector2 = f.root
		p.shape(f.shape, Paper.ramp(Paper.tone("#0a0f2b"), Paper.tone("#101a4a"), 0., 0., 420., 160.))
		var leaf := Sheet.new(p)
		leaf.position = root
		add_child(leaf)
		palm.append(leaf)
	_lay(Front.ledge())
	rifle = Sheet.new(Front.rifle())
	rifle.position = Vector2(420., 858.)
	add_child(rifle)


func _lay(painting: Paper, shader: Shader = Sheet.SET) -> Node2D:
	var sheet := Sheet.new(painting, shader)
	add_child(sheet)
	return sheet
