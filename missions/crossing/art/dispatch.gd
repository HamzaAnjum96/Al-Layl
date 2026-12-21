@tool
extends RefCounted
## A soft leather dispatch case. The hook rotates with the belt, the
## weighted bottom trails the stride and the seals share one rigid cel.
const OUTLINE := [-27,5, -24,1, 4,0, 8,4, 9,26, 6,30, -24,32, -28,27]
const STUD := Vector2(-7,15)
var case := Transform2D.IDENTITY
var _base := PackedVector2Array()
var _mesh := PackedVector2Array()
var _colors := PackedColorArray()
var _tri := PackedInt32Array()
var _edge := PackedVector2Array()
var _bevel := 0


func _init() -> void:
	# Rolled edge, dyed gusset and the fold that catches moonlight.
	_panel("0c102d", OUTLINE)
	_edge = _base.duplicate()
	_panel("562042", [-26,5, -20,3, -19,27, -24,30, -27,26])
	_panel("ba5440", [-21,4, 5,2, 7,25, 4,28, -20,30])
	_panel("681830", [-20,13, 6,10, 7,25, -20,28])
	_panel("390f29", [-25,10, 2,7, 7,12, -5,22, -21,21])
	_panel("b42331", [-25,4, 5,2, 7,11, -6,18, -23,14])
	_panel("fc7044", [-26,5, -24,2, 4,1, 7,4, -21,5, -25,9])
	_panel("990f28", [-21,5, 5,4, -6,15])
	_panel("ffae52", [-21,13, -7,16, 7,10, -6,18])
	_panel("ffc05d", [-20,29, 4,27, 6,25, 5,28, -17,30])
	_panel("3c1934", [-11,4, -4,4, -2,22, -6,25, -10,22])
	_panel("b64b32", [-10,4, -6,4, -4,21, -7,23, -9,20])
	# A gilt lozenge like the buckle and sleeve. Leave the dark core
	# broad enough to read against the red leather at street scale.
	_panel("43122b", [-15,15, -7,8, 1,15, -7,23])
	_panel("ffb443", [-14,15, -7,9, 0,15, -7,21])
	_bevel = _base.size()
	_panel("fff8bf", [-14,15, -7,9, -1,14, -7,11])
	_panel("092444", [-11,15, -7,12, -3,15, -7,18])
	_panel("76cee0", [-10,15, -7,12, -4,15, -7,14])
	_panel("78b8e3", [-27,5, -24,1, -16,1, -24,3, -26,13])
	_panel("e48b52", [-22,22, -22,27, -25,28, -24,23])
	_panel("efb46e", [4,19, 6,15, 6,21, 4,24])
	for x in [-19, -14, -2]:
		_panel("e19b55", [x,25, x+3,24.7, x+3,25.6, x,26])


func _panel(ink: String, xy: Array) -> void:
	var polygon := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		polygon.append(Vector2(xy[i], xy[i+1]))
		_colors.append(Color(ink))
	for i in Geometry2D.triangulate_polygon(polygon):
		_tri.append(_base.size() + i)
	_base.append_array(polygon)


# Meet the palm in torso space. A runner checks the fastening once
# before sprinting. Touching the clasp arrests the pendulum.
static func fastening(hip: Vector2, lean: float) -> Transform2D:
	return Transform2D(.10, hip + Vector2(-14., -9.).rotated(lean))


func pose(hip: Vector2, lean: float, coat: Transform2D, swing: float, hold: float) -> void:
	case = fastening(hip, lean)
	# The pivot follows the hips, even during a fall. Flatten the
	# hanging body against the leg once it reaches the slate.
	var low := smoothstep(-43.,-14.,case.origin.y)
	var slope := lerpf(swing * (1. - hold), 1.39, low)
	case = case.rotated_local(slope)
	case.origin.y = minf(case.origin.y, -16.)
	# The illuminated edge walks across the brass as the flap tips.
	# Suppress the glint under the glove and in the final fall.
	var glint := (1. - hold) * (1. - low)
	for i in 4:
		var rake := 1. - smoothstep(0., .23, absf(slope - .16 - .046 * i))
		_colors[_bevel + i] = Color("d48531").lerp(Color("ffffc1"), rake * glint)
	_mesh = (coat.affine_inverse() * case) * _base


func hit(local: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(case.affine_inverse() * local, _edge)


func draw(layer: Node2D, mask: PackedColorArray) -> void:
	if not _mesh.is_empty():
		RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(), _tri, _mesh,
				mask if mask.size() == 1 else _colors)
