extends RefCounted
## One shared stage-space irradiance map. The 25-point cells carry additive
## RGB. Stamp only the rows touched by each light. Publishing
## once before drawing avoids a viewport pass and a one-frame readback lag.
const WIDTH := 64
const HEIGHT := 36
const CELL := 25.
const HONEY := Color(1., .52, .137)
const FLAME := Color(1., .375, .082)
const LIME := Color(1., .81, .415)

var _cells := PackedColorArray()
var _image := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
var texture := ImageTexture.create_from_image(_image)


func _init() -> void:
	_cells.resize(WIDTH * HEIGHT)


func clear() -> void:
	_cells.fill(Color(0., 0., 0., 0.))


func pool(at: Vector2, radius: Vector2, tint: Color, energy: float) -> void:
	if energy <= .001 or radius.x <= 0. or radius.y <= 0.:
		return
	var center := at / CELL - Vector2(.5, .5)
	var reach := radius / CELL
	var dx := 1. / reach.x
	var dy := 1. / reach.y
	var ink := tint * energy
	var bottom := mini(HEIGHT, ceili(center.y + reach.y))
	for y in range(maxi(0, ceili(center.y - reach.y)), bottom):
		var v := (y - center.y) * dy
		var span2 := maxf(0., 1. - v * v)
		var extent := reach.x * sqrt(span2)
		var first := maxi(0, ceili(center.x - extent))
		var last := mini(WIDTH, ceili(center.x + extent))
		var row := y * WIDTH
		for x in range(first, last):
			var u := (x - center.x) * dx
			var falloff := span2 - u * u
			_cells[row + x] += ink * (falloff * falloff)


func cone(origin: Vector2, end: Vector2, radius: float, tint: Color) -> void:
	# The spot's axis follows the operator. A small feather lets a moving
	# cuff enter the light before the rest of the body reaches it.
	var span := end - origin
	if span.y <= 0.:
		return
	var bottom := mini(HEIGHT, ceili(end.y / CELL))
	for y in range(maxi(0, floori(origin.y / CELL)), bottom):
		var t := clampf(((y + .5) * CELL - origin.y) / span.y, 0., 1.)
		var center := (origin.x + t * span.x) / CELL - .5
		var width := lerpf(24., radius, t) / CELL
		var row := y * WIDTH
		var first := maxi(0, ceili(center - width - 1.))
		var last := mini(WIDTH, ceili(center + width + 1.))
		for x in range(first, last):
			var v := 1. - smoothstep(width - 1., width + .45, absf(x - center))
			_cells[row + x] += tint * (.75 * v)


func publish() -> void:
	# Convert in one native loop. Keep the same 9 KiB texture and sampler
	# bindings throughout a round, including replay.
	_image.set_data(WIDTH, HEIGHT, false, Image.FORMAT_RGBAF, _cells.to_byte_array())
	_image.convert(Image.FORMAT_RGBA8)
	texture.update(_image)


func sample(at: Vector2) -> Color:
	# CPU effects use the same bilinear footprint as the shader. No GPU readback.
	var p := (at / CELL - Vector2(.5, .5)).clamp(Vector2.ZERO, Vector2(WIDTH - 1, HEIGHT - 1))
	var x := mini(WIDTH - 2, floori(p.x))
	var y := mini(HEIGHT - 2, floori(p.y))
	var a := _image.get_pixel(x, y).lerp(_image.get_pixel(x + 1, y), p.x - x)
	var b := _image.get_pixel(x, y + 1).lerp(_image.get_pixel(x + 1, y + 1), p.x - x)
	return a.lerp(b, p.y - y)
