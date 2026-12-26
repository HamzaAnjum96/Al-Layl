extends SceneTree
## Paints the app's icon with the game's own paper and cast: the courier in
## the marksman's circle, scarf blowing out past the rim.
## godot --rendering-method gl_compatibility --script tools/icon.gd
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const Balcony := preload("res://src/set/balcony.gd")
const FULL := 432            # an adaptive icon's canvas; the launcher shows the middle 288
const OVER := 4
const MID := Vector2(216., 216.)
const RIM := 112.

const MOUNT := "
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene : filter_linear;
uniform sampler2D who : filter_linear;
uniform float over;
uniform int kind;
const vec3 GILT = vec3(.965, .878, .710);
float disc(vec2 p, float r) { return clamp((r - length(p)) * over + .5, 0., 1.); }
float gem(vec2 p, float r) { return clamp((r - abs(p.x) - abs(p.y)) * over * .7 + .5, 0., 1.); }
void fragment() {
	vec2 p = UV * 432. - vec2(216.);
	vec4 s = texture(scene, UV);
	vec4 w = texture(who, UV);
	float inside = disc(p, 112.);
	vec4 c = vec4(s.rgb, inside);
	// The glass darkens a little towards its rim.
	c.rgb *= mix(1., .80, smoothstep(94., 112., length(p)));
	float ring = disc(p, 118.5) - disc(p, 111.5);
	ring = max(ring, .75 * (disc(p, 124.6) - disc(p, 123.)));
	for (int i = 0; i < 4; i++) {
		vec2 at = vec2(i == 0 ? 1. : i == 1 ? -1. : 0., i == 2 ? 1. : i == 3 ? -1. : 0.);
		ring = max(ring, gem(p - at * 123.8, 7.));
	}
	c = mix(c, vec4(GILT, 1.), ring);
	// Only the scarf leaves the circle.
	float red = smoothstep(.10, .24, w.r - max(w.g, w.b)) * smoothstep(.4, .6, w.a);
	c = mix(c, vec4(w.rgb, 1.), red * step(p.x, 0.));
	if (kind == 1) {
		float light = max(red, smoothstep(.45, .7, w.g) * w.a);
		float shape = inside * w.a * mix(.42, 1., light);
		c = vec4(1., 1., 1., max(max(shape, ring), red * step(p.x, 0.)));
	}
	COLOR = c;
}"


func _initialize() -> void:
	paint.call_deferred()


## Tries: yaw=, wind=, for=, big=, at=x,y, out=
func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other


func paint() -> void:
	RenderingServer.global_shader_parameter_set("px", 1. / OVER)
	RenderingServer.global_shader_parameter_set("lamps", Vector4(1., 1., 1., 1.))
	RenderingServer.global_shader_parameter_set("hall_at", Vector4(216., 100., 4000., 0.))
	var scene := _stage()
	scene.add_child(Sheet.new(_wall()))
	var shade := _figure(false)
	shade.position += Vector2(30., 16.)
	var dim := _stage(true)
	dim.add_child(shade)
	var cast := Sprite2D.new()
	cast.centered = false
	cast.texture = dim.get_texture()
	cast.scale = Vector2.ONE / OVER
	var flatten := Shader.new()
	flatten.code = "shader_type canvas_item; render_mode unshaded; void fragment() { COLOR = vec4(.46, .13, .22, texture(TEXTURE, UV).a * .5); }"
	cast.material = Sheet.shared(flatten)
	scene.add_child(cast)
	scene.add_child(_figure(true))
	var who := _stage(true)
	who.add_child(_figure(true))
	var made := {}
	for kind in 2:
		var mount := _stage(true)
		var face := ColorRect.new()
		face.size = Vector2(FULL, FULL)
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = MOUNT
		mat.set_shader_parameter("scene", scene.get_texture())
		mat.set_shader_parameter("who", who.get_texture())
		mat.set_shader_parameter("over", float(OVER))
		mat.set_shader_parameter("kind", kind)
		face.material = mat
		mount.add_child(face)
		made[kind] = mount
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var fore: Image = made[0].get_texture().get_image()
	var mono: Image = made[1].get_texture().get_image()
	for i in [fore, mono]:
		i.convert(Image.FORMAT_RGBA8)
	var back := Image.create(FULL, FULL, false, Image.FORMAT_RGBA8)
	for y in FULL:
		for x in FULL:
			var t := clampf(Vector2(x - 170, y - 120).length() / 330., 0., 1.)
			back.set_pixel(x, y, Color("#1b2769").lerp(Color("#090d2b"), t))
	if arg("out", "") != "":
		_save(fore, FULL, arg("out", ""))
		quit()
		return
	_save(fore, FULL, "res://art/launcher/fore.png")
	_save(mono, FULL, "res://art/launcher/mono.png")
	back.save_png(ProjectSettings.globalize_path("res://art/launcher/back.png"))
	# One flat picture for places that don't stack layers.
	var flat: Image = back.duplicate()
	flat.resize(FULL * OVER, FULL * OVER, Image.INTERPOLATE_CUBIC)
	flat.blend_rect(fore, Rect2i(Vector2i.ZERO, fore.get_size()), Vector2i.ZERO)
	var cut := flat.get_region(Rect2i(66 * OVER, 66 * OVER, 300 * OVER, 300 * OVER))
	_round(cut, 66. * OVER)
	_save(cut, 512, "res://art/icon.png")
	_save(cut, 192, "res://art/launcher/main.png")
	quit()


static func _save(image: Image, side: int, path: String) -> void:
	var out: Image = image.duplicate()
	out.resize(side, side, Image.INTERPOLATE_LANCZOS)
	out.save_png(ProjectSettings.globalize_path(path))


static func _round(image: Image, r: float) -> void:
	var n := image.get_width()
	for y in n:
		if y > r and y < n - r:
			continue
		for x in n:
			if x > r and x < n - r:
				continue
			var q := Vector2(clampf(x, r, n - r), clampf(y, r, n - r))
			var a := clampf(r - Vector2(x + .5, y + .5).distance_to(q) + .5, 0., 1.)
			if a < 1.:
				var c := image.get_pixel(x, y)
				c.a *= a
				image.set_pixel(x, y, c)


func _stage(clear := false) -> SubViewport:
	var out := SubViewport.new()
	out.size = Vector2i(FULL, FULL) * OVER
	out.transparent_bg = clear
	out.canvas_transform = Transform2D(0., Vector2.ONE * OVER, 0., Vector2.ZERO)
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(out)
	return out


func _wall() -> Paper:
	var p := Paper.new()
	var dusk := func(at: Vector2) -> Paper.Tone:
		var u := smoothstep(110., 250., at.x + at.y * .18)
		return Paper.tone(Color("#4a3a88").lerp(Color("#b4584f"), u))
	p.field(Rect2(0., 0., 432., 432.), 24, 24, dusk)
	p.shape(Balcony.horseshoe(262., 104., 460., 186., 62.), Paper.tone("#8e4148"))
	p.shape(Balcony.horseshoe(262., 95., 460., 187., 76.), Paper.ramp(Paper.tone("#ff8f3c"), Paper.tone("#ffb04e"), 0., 90., 0., 330.))
	return p


func _figure(lit: bool) -> Node2D:
	var f = load("res://src/cast/courier.gd").new()
	f.floor_at = 0.
	f.stand(0., float(arg("yaw", ".16")))
	f.breeze = .4
	var wind := arg("wind", "-190,-20").split(",")
	f.wind = Vector2(float(wind[0]), float(wind[1]))
	for i in int(arg("for", "70")):
		f.advance(1. / 60.)
	f.light(Vector2(.7, .4), 1. if lit else 0., 1.)
	var k := float(arg("big", "5.9")) / 2.46
	f.scale = Vector2.ONE * k
	var head: Vector2 = f.on_stage(f.skull)
	var at := arg("at", "229,170").split(",")
	f.position = Vector2(float(at[0]), float(at[1])) - head * k
	return f
