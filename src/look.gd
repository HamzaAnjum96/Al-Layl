extends Node3D
## Single-pose art study. Keep animation and collision drivers in the live 3D world.
const ART = preload("res://art/traveller-b.webp")
const CLOTH = preload("res://src/still.gdshader")
const GLOW = preload("res://src/halo.gdshader")
const INK = preload("res://src/silhouette.gdshader")
var figure : MeshInstance3D
var lantern : MeshInstance3D
var penumbra : MeshInstance3D
var lens : Basis
var origin := Vector3.ZERO

func quad(shader: Shader, dimensions: Vector2, rank: int) -> MeshInstance3D:
    var result := MeshInstance3D.new()
    var plane := QuadMesh.new()
    plane.size = dimensions
    result.mesh = plane
    var surface := ShaderMaterial.new()
    surface.shader = shader
    surface.render_priority = rank
    result.material_override = surface
    result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(result)
    return result

func setup(scene) -> void:
    lens=scene.view.lens
    for part in scene.hero.get_children():
        if part is Node3D: part.hide()
    figure=quad(CLOTH,Vector2(1.32,2.425),4)
    figure.rotation.y=PI/4.
    figure.material_override.set_shader_parameter("cloth",ART)
    lantern=quad(GLOW,Vector2.ONE*1.48,5)
    lantern.basis=lens
    var shared = scene.traces.shade.material_override.get_shader_parameter("terrain")
    penumbra=quad(INK,Vector2.ONE,1)
    var sheet=PlaneMesh.new()
    sheet.size=Vector2.ONE*6.4
    sheet.subdivide_width=32
    sheet.subdivide_depth=32
    penumbra.mesh=sheet
    penumbra.material_override.set_shader_parameter("terrain",shared)
    penumbra.material_override.set_shader_parameter("cloth",ART)
    scene.traces.shade.hide()
    follow(scene)

func follow(scene) -> void:
    position=scene.hero.position
    var light: Vector3=scene.lane.light(scene.focus)
    var t: float=scene.view.tone
    figure.position=Vector3.UP*1.08-lens.x*.078
    lantern.position=figure.position+lens.x*.532+Vector3.UP*.081+lens.z*.08
    for part in [figure,lantern,penumbra]:
        part.material_override.set_shader_parameter("dusk",t)
    figure.material_override.set_shader_parameter("shelter",(1.-light.y)*(1.-t))
    penumbra.material_override.set_shader_parameter("light",light.x)
