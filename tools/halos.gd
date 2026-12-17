extends SceneTree
## Offline point-spread profiles for the Compatibility renderer.
## Run from the root with godot --headless --script tools/halos.gd,
## then godot --headless --import. No blur or framebuffer required in play.


func _initialize() -> void:
	var ok := _bake("aura", 192, _aura)
	ok = _bake("lantern", 320, _lantern) and ok
	ok = _bake("glint", 128, _glint) and ok
	quit(0 if ok else 1)


func _bake(label: String, size: int, sample: Callable) -> bool:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var uv := (Vector2(x, y) + Vector2(.5, .5)) * (2. / size) - Vector2.ONE
			image.set_pixel(x, y, sample.call(uv))
	return image.save_png("res://src/lighting/" + label + ".png") == OK


# Three Gaussian lobes give the droplet-sized hotspot a long penumbra.
func _haze(p: Vector2) -> float:
	var r := p.length_squared()
	var a := .315 * exp(-r * 64.) + .405 * exp(-r * 13.3) + .28 * exp(-r * 3.85)
	return a * (1. - smoothstep(.70, 1., r))


func _aura(p: Vector2) -> Color:
	return Color(1., 1., 1., _haze(p))


# A wick behind hexagonal glass, with a pale centre and copper scatter.
# Combine the layers in straight alpha here to keep each lamp to one quad.
func _lantern(p: Vector2) -> Color:
	var tilt := Vector2(p.x + .034 * p.y, p.y)
	var field := Color(1., .218, .061, _haze(tilt) * .84)
	var glass := Vector2(tilt.x, tilt.y * 1.11)
	field = field.blend(Color(1., .44, .081, .94 * _haze(glass * 1.92)))
	field = field.blend(Color(1., .83, .34, .95 * _haze(glass * 3.56)))
	field = field.blend(Color(1., .98, .55, .79 * _haze(tilt * 6.2)))
	return field


# Focused glass throws horizontal wings, with a faint pair of oblique rays.
func _glint(p: Vector2) -> Color:
	p.y *= .22
	var glare := .85 * _haze(p * Vector2(1., 20.))
	for slope in [-.56, .56]:
		glare += .29 * _haze(Vector2(3.1 * p.x, 25. * (p.y + slope * p.x)))
	return Color(1., 1., 1., minf(1., glare))
