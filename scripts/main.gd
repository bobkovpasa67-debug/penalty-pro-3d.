extends Node3D

const BALL_START := Vector3(0, 0.22, 3.2)
const GOAL_Z := -14.0
var ball: MeshInstance3D
var keeper: Node3D
var camera: Camera3D
var hud: CanvasLayer
var status_label: Label
var score_label: Label
var aim_label: Label
var power := 0.72
var aim := Vector2.ZERO
var goals := 0
var saves := 0
var shots := 0
var moving := false
var drag_start := Vector2.ZERO
var drag_now := Vector2.ZERO
var message_timer := 0.0

func _ready() -> void:
    _build_world()
    _build_hud()
    _reset_ball()
    _show_message("ПРОВЕДИ ПАЛЬЦЕМ ПО ЭКРАНУ, ЧТОБЫ ПРИЦЕЛИТЬСЯ")

func _build_world() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0, 2.0, 8.0)
    camera.rotation_degrees = Vector3(-5, 0, 0)
    camera.fov = 72
    add_child(camera)
    camera.current = true

    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.015, 0.035, 0.09)
    sky_mat.sky_horizon_color = Color(0.12, 0.18, 0.24)
    sky_mat.ground_bottom_color = Color(0.015, 0.025, 0.025)
    sky_mat.ground_horizon_color = Color(0.08, 0.12, 0.10)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.62, 0.72)
    env.ambient_light_energy = 0.65
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    add_child(sun)

    _box("Pitch", Vector3(0, -0.12, -3), Vector3(34, 0.2, 42), Color(0.055, 0.32, 0.12))
    # Mown grass stripes
    for i in range(10):
        var z := -21.0 + float(i) * 4.0
        _box("GrassStripe", Vector3(0, -0.012, z), Vector3(33.8, 0.015, 2.0), Color(0.065 if i % 2 == 0 else 0.05, 0.36 if i % 2 == 0 else 0.29, 0.13))
    _box("GoalLine", Vector3(0, 0.005, -13.6), Vector3(8.2, 0.025, 0.12), Color.WHITE)
    # Goal posts and crossbar
    _box("LeftPost", Vector3(-3.66, 1.22, -14), Vector3(0.16, 2.45, 0.16), Color(0.94, 0.95, 0.92))
    _box("RightPost", Vector3(3.66, 1.22, -14), Vector3(0.16, 2.45, 0.16), Color(0.94, 0.95, 0.92))
    _box("Crossbar", Vector3(0, 2.42, -14), Vector3(7.45, 0.16, 0.16), Color(0.94, 0.95, 0.92))
    # Goal net, back and sides
    for x in range(-3, 4):
        _box("NetBack", Vector3(float(x) * 1.18, 1.2, -16.2), Vector3(0.025, 2.4, 0.025), Color(0.72, 0.82, 0.85, 0.45))
    for y in range(0, 3):
        _box("NetCross", Vector3(0, float(y) * 1.1 + 0.1, -16.2), Vector3(7.2, 0.025, 0.025), Color(0.72, 0.82, 0.85, 0.45))
    _box("NetLeftSide", Vector3(-3.65, 1.2, -15.1), Vector3(0.025, 2.4, 2.2), Color(0.72, 0.82, 0.85, 0.35))
    _box("NetRightSide", Vector3(3.65, 1.2, -15.1), Vector3(0.025, 2.4, 2.2), Color(0.72, 0.82, 0.85, 0.35))
    # Stands on both sides and behind goal
    for side in [-1, 1]:
        for row in range(5):
            _box("Stand", Vector3(float(side) * (8.0 + row * 0.8), 1.0 + row * 0.48, -5.0), Vector3(3.0, 0.38, 28.0), Color(0.12 + row * 0.012, 0.15, 0.21))
    for row in range(5):
        _box("FarStand", Vector3(0, 1.0 + row * 0.48, -22.0 - row * 0.5), Vector3(20.0, 0.38, 2.0), Color(0.12, 0.15, 0.21))
    # Floodlight towers
    for x in [-12, 12]:
        _box("FloodTower", Vector3(x, 6, -8), Vector3(0.22, 12, 0.22), Color(0.22, 0.25, 0.29))
        var lamp := OmniLight3D.new()
        lamp.position = Vector3(x, 11.5, -8)
        lamp.light_color = Color(0.72, 0.83, 1.0)
        lamp.light_energy = 3.2
        lamp.omni_range = 28
        add_child(lamp)

    keeper = _make_keeper()
    add_child(keeper)

func _make_keeper() -> Node3D:
    var root := Node3D.new()
    root.name = "Goalkeeper"
    root.position = Vector3(0, 0, -13.25)
    _make_part(root, "Body", Vector3(0, 1.05, 0), Vector3(0.72, 1.0, 0.38), Color(0.95, 0.52, 0.06))
    _make_part(root, "Head", Vector3(0, 1.78, 0), Vector3(0.38, 0.38, 0.38), Color(0.72, 0.48, 0.32), true)
    _make_part(root, "LeftArm", Vector3(-0.58, 1.22, 0), Vector3(0.72, 0.18, 0.2), Color(0.95, 0.52, 0.06))
    _make_part(root, "RightArm", Vector3(0.58, 1.22, 0), Vector3(0.72, 0.18, 0.2), Color(0.95, 0.52, 0.06))
    _make_part(root, "LeftGlove", Vector3(-0.95, 1.22, 0), Vector3(0.24, 0.24, 0.24), Color(0.9, 0.92, 0.2), true)
    _make_part(root, "RightGlove", Vector3(0.95, 1.22, 0), Vector3(0.24, 0.24, 0.24), Color(0.9, 0.92, 0.2), true)
    _make_part(root, "LeftLeg", Vector3(-0.22, 0.35, 0), Vector3(0.25, 0.72, 0.28), Color(0.08, 0.12, 0.2))
    _make_part(root, "RightLeg", Vector3(0.22, 0.35, 0), Vector3(0.25, 0.72, 0.28), Color(0.08, 0.12, 0.2))
    return root

func _make_part(parent: Node3D, part_name: String, pos: Vector3, size: Vector3, color: Color, sphere := false) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    if sphere:
        var mesh := SphereMesh.new()
        mesh.radius = size.x * 0.5
        mesh.height = size.y
        mesh_instance.mesh = mesh
    else:
        var mesh := CapsuleMesh.new()
        mesh.radius = min(size.x, size.z) * 0.5
        mesh.height = max(size.y, mesh.radius * 2.0)
        mesh_instance.mesh = mesh
    mesh_instance.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.72
    mesh_instance.material_override = mat
    parent.add_child(mesh_instance)

func _box(n: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var m := MeshInstance3D.new()
    m.name = n
    var box := BoxMesh.new()
    box.size = size
    m.mesh = box
    m.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.9
    m.material_override = mat
    add_child(m)
    return m

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.position = Vector2(18, 16)
    panel.size = Vector2(300, 82)
    panel.color = Color(0.015, 0.025, 0.045, 0.78)
    hud.add_child(panel)
    score_label = Label.new()
    score_label.position = Vector2(34, 24)
    score_label.add_theme_font_size_override("font_size", 25)
    hud.add_child(score_label)
    status_label = Label.new()
    status_label.anchor_left = 0.5
    status_label.anchor_right = 0.5
    status_label.position = Vector2(-330, 28)
    status_label.size = Vector2(660, 54)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", 20)
    status_label.add_theme_color_override("font_color", Color(1, 1, 1))
    hud.add_child(status_label)
    aim_label = Label.new()
    aim_label.anchor_left = 0.5
    aim_label.anchor_right = 0.5
    aim_label.anchor_top = 1.0
    aim_label.anchor_bottom = 1.0
    aim_label.position = Vector2(-240, -100)
    aim_label.size = Vector2(480, 36)
    aim_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    aim_label.add_theme_font_size_override("font_size", 18)
    hud.add_child(aim_label)
    var hint := Label.new()
    hint.anchor_left = 0.5
    hint.anchor_right = 0.5
    hint.anchor_top = 1.0
    hint.anchor_bottom = 1.0
    hint.position = Vector2(-330, -55)
    hint.size = Vector2(660, 32)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.text = "СДВИНЬ ПАЛЕЦ ВВЕРХ И В СТОРОНУ — УДАР"
    hint.add_theme_font_size_override("font_size", 15)
    hint.add_theme_color_override("font_color", Color(0.85, 0.9, 0.95))
    hud.add_child(hint)
    var reset := Button.new()
    reset.text = "НОВАЯ СЕРИЯ"
    reset.position = Vector2(18, 112)
    reset.size = Vector2(170, 48)
    reset.pressed.connect(_new_series)
    hud.add_child(reset)
    _update_score()

func _update_score() -> void:
    score_label.text = "ГОЛЫ  %d    СЕЙВЫ  %d\nУДАРЫ  %d / 5" % [goals, saves, shots]
    aim_label.text = "СИЛА: %d%%" % int(power * 100)

func _show_message(msg: String) -> void:
    status_label.text = msg
    message_timer = 2.6

func _reset_ball() -> void:
    if is_instance_valid(ball):
        ball.queue_free()
    ball = MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.22
    sphere.height = 0.44
    ball.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.94, 0.95, 0.92)
    mat.roughness = 0.32
    mat.metallic = 0.05
    ball.material_override = mat
    ball.position = BALL_START
    add_child(ball)
    moving = false
    aim = Vector2.ZERO
    power = 0.72
    _update_score()

func _input(event: InputEvent) -> void:
    if moving:
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            drag_start = event.position
            drag_now = event.position
        else:
            drag_now = event.position
            if drag_start.distance_to(drag_now) > 25:
                _shoot(drag_now - drag_start)
    elif event is InputEventScreenDrag:
        drag_now = event.position
        var delta := drag_now - drag_start
        aim = Vector2(clamp(delta.x / 250.0, -1.0, 1.0), clamp(-delta.y / 250.0, -1.0, 1.0))
        power = clamp(0.55 + abs(delta.y) / 550.0, 0.55, 1.0)
        _update_score()
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
            if drag_start.distance_to(drag_now) > 25:
                _shoot(drag_now - drag_start)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        drag_now = event.position

func _shoot(delta: Vector2) -> void:
    if moving or shots >= 5:
        return
    var horizontal := clamp(delta.x / 230.0, -1.0, 1.0)
    var lift := clamp(-delta.y / 260.0, -0.25, 1.0)
    if abs(horizontal) < 0.08 and abs(lift) < 0.08:
        horizontal = 0.0
        lift = 0.2
    var target := Vector3(horizontal * 3.15, clamp(0.45 + lift * 1.7, 0.25, 2.2), GOAL_Z)
    var keeper_side := sign(randf_range(-1.0, 1.0))
    var keeper_x := clamp(horizontal * 3.0 + randf_range(-1.1, 1.1), -3.1, 3.1)
    var keeper_y := clamp(target.y, 0.5, 2.0)
    var keeper_tween := create_tween()
    keeper_tween.set_parallel(true)
    keeper_tween.tween_property(keeper, "position:x", keeper_x, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    keeper_tween.tween_property(keeper, "position:y", 0.2 if abs(horizontal) > 0.35 else 0.0, 0.32)
    moving = true
    shots += 1
    _update_score()
    var end_point := Vector3(target.x, target.y, GOAL_Z - 0.2)
    var duration := lerp(0.95, 0.62, power)
    var tween := create_tween()
    tween.tween_method(_animate_ball.bind(end_point), 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    await tween.finished
    var keeper_reaches := abs(target.x - keeper_x) < 1.15 and target.y < 2.0
    if abs(target.x) > 3.55 or target.y > 2.45 or target.y < 0.12:
        _show_message("МИМО! ЕЩЁ ОДНА ПОПЫТКА")
    elif keeper_reaches:
        saves += 1
        _show_message("СЕЙВ! ВРАТАРЬ ОТБИЛ УДАР")
    else:
        goals += 1
        _show_message("ГООООЛ!")
    _update_score()
    await get_tree().create_timer(1.7).timeout
    if shots >= 5:
        _show_message("СЕРИЯ ЗАВЕРШЕНА — НАЖМИ «НОВАЯ СЕРИЯ»")
        moving = true
    else:
        keeper.position = Vector3(0, 0, -13.25)
        _reset_ball()

func _animate_ball(t: float, end_point: Vector3) -> void:
    var start := BALL_START
    ball.position = start.lerp(end_point, t)
    ball.position.y += sin(t * PI) * (0.9 + power * 0.7)
    ball.rotate_x(0.16)
    ball.rotate_z(0.08)

func _new_series() -> void:
    goals = 0
    saves = 0
    shots = 0
    keeper.position = Vector3(0, 0, -13.25)
    _reset_ball()
    _show_message("НОВАЯ СЕРИЯ! У ТЕБЯ 5 УДАРОВ")
