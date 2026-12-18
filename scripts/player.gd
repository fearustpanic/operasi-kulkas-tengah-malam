extends CharacterBody2D

const DonatVisualScript = preload("res://scripts/donat_visual.gd")

@export var max_speed: float = 175.0
@export var acceleration: float = 650.0
@export var friction: float = 480.0

var is_disguised: bool = false
var wobble_time: float = 0.0
var step_timer: float = 0.0
var visual: Node2D

func _ready() -> void:
    add_to_group("player")
    _setup_nodes_by_code()

func _setup_nodes_by_code() -> void:
    visual = DonatVisualScript.new()
    visual.name = "Visual"
    add_child(visual)

    var col := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 24.0
    col.shape = shape
    add_child(col)

    var occluder := LightOccluder2D.new()
    var poly := OccluderPolygon2D.new()
    var points := PackedVector2Array()
    for i in range(16):
        var angle := (TAU / 16.0) * i
        points.append(Vector2(cos(angle) * 24.0, sin(angle) * 20.0))
    poly.polygon = points
    occluder.occluder = poly
    add_child(occluder)

    var cam := Camera2D.new()
    cam.position_smoothing_enabled = true
    cam.limit_left = 0
    cam.limit_top = 0
    cam.limit_right = 1280
    cam.limit_bottom = 720
    add_child(cam)

func _physics_process(delta: float) -> void:
    if Input.is_action_just_pressed("disguise"):
        toggle_disguise()

    if is_disguised:
        velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)
        move_and_slide()
        return

    var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if input_dir != Vector2.ZERO:
        velocity = velocity.move_toward(input_dir * max_speed, acceleration * delta)
        visual.rotation = lerp_angle(visual.rotation, input_dir.angle(), 10.0 * delta)
        wobble_time += delta * 10.0
        visual.scale = Vector2(1.0 + sin(wobble_time) * 0.08, 1.0 - sin(wobble_time) * 0.08)

        step_timer -= delta
        if step_timer <= 0.0:
            step_timer = 0.28
            SoundManager.play_step()
    else:
        velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
        visual.scale = visual.scale.lerp(Vector2.ONE, 10.0 * delta)
        step_timer = 0.0

    move_and_slide()

func toggle_disguise() -> void:
    is_disguised = !is_disguised
    visual.call("set_disguised", is_disguised)
    SoundManager.play_disguise(is_disguised)
    var tween := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    if is_disguised:
        tween.tween_property(visual, "scale", Vector2(1.25, 0.85), 0.35)
    else:
        tween.tween_property(visual, "scale", Vector2.ONE, 0.35)

func is_hidden() -> bool:
    return is_disguised
