extends SceneTree
var game
var failed := false

func _initialize() -> void:
    capture.call_deferred()

func take(n: String) -> void:
    if DisplayServer.get_name()=="headless": return
    for i in 3:
        await RenderingServer.frame_post_draw
    var img = root.get_texture().get_image()
    if img.save_png("res://build/"+n+".png")!=OK: failed=true
    print(n," ",img.get_size(), " @ ",game.focus)

func toggle() -> void:
    var pixel: Vector2=game.toggle.get_global_rect().get_center()
    for down in [true,false]:
        var touch:=InputEventScreenTouch.new()
        touch.index=1
        touch.position=pixel
        touch.pressed=down
        root.push_input(touch,true)

func walk_from_door() -> void:
    game.focus=Vector2(-4.23,.26)
    game.view.follow(game.focus,0.,Vector2.ZERO,true)
    game.hero.position = game.lane.point(game.focus)
    game.hero.rotation.y=1.53
    game.pad.value=Vector2(.70,.74)
    for i in 97:
        game._process(1./60.)
    game.pad.value=Vector2.ZERO
    game.view.follow(game.focus,.0,Vector2.ZERO,true)
    print("Walking trial ",game.focus," phase ",game.view.tone)
    if game.focus.distance_to(Vector2(1.22,-1.44))>.44: failed=true

func capture() -> void:
    game=load("res://street.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game.elapsed=6.
    game.dial.tick(16.3,false)
    walk_from_door()
    await take("day")
    toggle()
    for i in 90: game._process(1./60.)
    if not game.night or game.view.tone<.999: failed=true
    walk_from_door()
    await take("night")
    game.view.zoom=.829
    game.view.follow(game.focus,.0,Vector2.ZERO,true)
    await take("night-close")
    toggle()
    for i in 90: game._process(1./60.)
    if game.night or game.view.tone>.001: failed=true
    walk_from_door()
    await take("day-close")
    print("Study test failures: ",int(failed))
    quit(int(failed))
