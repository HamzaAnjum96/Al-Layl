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
const Neighbour := preload("res://src/props/neighbour.gd")
const Sentry := preload("res://src/props/sentry.gd")

const REST := Vector2(420., 858.)       # what the rifle lies and turns on

var doorway := Node2D.new()     # the gate, inside its opening
var upstairs := Node2D.new()    # rampart, balcony and gallery
var indoors := Node2D.new()     # the coffee house's furniture
var shade_side := Node2D.new()  # what stands against the middle wall
var eaves := Node2D.new()       # hung from the awning's timber
var yard := Node2D.new()        # everyone on the ground
var steps := Node2D.new()       # whoever is on the stairs
var perch := Node2D.new()       # along the top of the wall
var shelf := Node2D.new()       # the coffee house's back wall
var porch := Node2D.new()       # the lantern on the gate tower
var scars := Node2D.new()       # where rounds have struck
var rents := Node2D.new()       # and where they went through the awning
var notches := Node2D.new()     # or into the crane
var neighbour := Neighbour.new()
var sentry := Sentry.new()      # a long way off, through the balcony's arch
var hanging := Node2D.new()     # rope and load, nearest of all
var far := Node2D.new()         # the sky and the far town
var tree := Node2D.new()        # the palm in front of it all
var nest := Node2D.new()        # the ledge and the rifle
var palm: Array[Node2D] = []
var rifle: Node2D


func _init() -> void:
	add_child(far)
	far.add_child(Sheet.new(Backdrop.paint()))
	add_child(sentry)
	_lay(Balcony.room(), Sheet.GROUND)
	_lay(Court.gate_back())
	add_child(doorway)
	_lay(Court.gate_face())
	add_child(upstairs)
	_lay(Court.gate_front())
	_lay(Wall.paint(), Sheet.GROUND)
	add_child(neighbour)
	add_child(perch)
	_lay(Balcony.frame())
	_lay(Cafe.room(), Sheet.GROUND)
	add_child(shelf)
	_lay(Court.ground(), Sheet.GROUND)
	_lay(Court.stairs(), Sheet.GROUND)
	_lay(Court.arch(), Sheet.GROUND)
	add_child(porch)
	add_child(scars)
	add_child(shade_side)
	_lay(Cafe.awning())
	add_child(steps)
	add_child(indoors)
	add_child(yard)
	_lay(Cafe.cloth())
	add_child(rents)
	_lay(Cafe.beams())
	add_child(eaves)
	_lay(Court.crane())
	add_child(notches)
	add_child(hanging)
	add_child(tree)
	tree.add_child(Sheet.new(Front.trunk()))
	for f in Front.fronds():
		var leaf := Sheet.new(leaf_of(Paper.pts(f.shape)))
		leaf.position = f.root
		leaf.set_meta(&"shape", Paper.pts(f.shape))
		leaf.set_meta(&"whole", leaf.mesh)
		tree.add_child(leaf)
		palm.append(leaf)
	add_child(nest)
	nest.add_child(Sheet.new(Front.ledge()))
	rifle = Sheet.new(Front.rifle())
	rifle.position = REST
	nest.add_child(rifle)


func _lay(painting: Paper, shader: Shader = Sheet.SET) -> Node2D:
	var sheet := Sheet.new(painting, shader)
	add_child(sheet)
	return sheet


static func leaf_of(shape: PackedVector2Array) -> Paper:
	var p := Paper.new()
	p.shape(shape, Paper.ramp(Paper.tone("#0a0f2b"), Paper.tone("#101a4a"), 0., 0., 420., 160.))
	return p


## Cuts a palm leaf across, square to its rib. Returns what comes away, as
## pieces that hang where they hung.
func lop(at: Vector2) -> Array:
	var out := []
	for i in range(palm.size() - 1, -1, -1):
		var leaf := palm[i]
		var shape: PackedVector2Array = leaf.get_meta(&"left", leaf.get_meta(&"shape"))
		var here := leaf.transform.affine_inverse() * (at - tree.position)
		if not Geometry2D.is_point_in_polygon(here, shape):
			continue
		var way := here.normalized()
		var side := way.orthogonal() * 900.
		var beyond := PackedVector2Array([here - side, here + side, here + side + way * 900., here - side + way * 900.])
		var stub := PackedVector2Array()
		for piece in Geometry2D.clip_polygons(shape, beyond):
			if stub.is_empty() or _area(piece) > _area(stub):
				stub = piece
		for piece in Geometry2D.intersect_polygons(shape, beyond):
			if _area(piece) > 30. and not Geometry2D.triangulate_polygon(piece).is_empty():
				out.append([leaf, piece])
		if stub.size() < 3 or Geometry2D.triangulate_polygon(stub).is_empty():
			return []
		leaf.set_meta(&"left", stub)
		(leaf as MeshInstance2D).mesh = leaf_of(stub).mesh()
		break
	return out


func regrow() -> void:
	for leaf in palm:
		leaf.remove_meta(&"left")
		(leaf as MeshInstance2D).mesh = leaf.get_meta(&"whole")


static func _area(ring: PackedVector2Array) -> float:
	var out := 0.
	for i in ring.size():
		out += ring[i].cross(ring[(i + 1) % ring.size()])
	return absf(out) * .5
