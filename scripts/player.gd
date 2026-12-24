extends CharacterBody2D

const DonatVisualScript = preload("res://scripts/donat_visual.gd")

@export var max_speed: float = 175.0
@export var salmon_speed: float = 142.0
@export var acceleration: float = 650.0
@export var friction: float = 480.0

var is_disguised: bool = false
var has_salmon: bool = false
var block_vacuum_mount: bool = false
var wobble_time: float = 0.0
var step_timer: float = 0.0

var nearby_vacuum: Node2D = null
var mounted_vacuum: Node2D = null

var visual: Node2D
var poof_particles: CPUParticles2D

func _ready() -> void:
    add_to_group("player")
    z_index = 5
    _setup_nodes_by_code()

func _setup_nodes_by_code() -> void:
    visual = DonatVisualScript.new()
    visual.name = "Visual"
    add_child(visual)

    var col := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 23.0
    col.shape = shape
    add_child(col)

    var occluder := LightOccluder2D.new()
    var poly := OccluderPolygon2D.new()
    var points := PackedVector2Array()
    for i in range(16):
        var angle := (TAU / 16.0) * i
        points.append(Vector2(cos(angle) * 23.0, sin(angle) * 19.0))
    poly.polygon = points
    occluder.occluder = poly
    add_child(occluder)

    poof_particles = CPUParticles2D.new()
    poof_particles.emitting = false
    poof_particles.one_shot = true
    poof_particles.amount = 16
    poof_particles.lifetime = 0.45
    poof_particles.explosiveness = 0.9
    poof_particles.spread = 180.0
    poof_particles.gravity = Vector2.ZERO
    poof_particles.initial_velocity_min = 45.0
    poof_particles.initial_velocity_max = 110.0
    poof_particles.scale_amount_min = 4.0
    poof_particles.scale_amount_max = 8.0
    poof_particles.color = Color("#FFE5C4")
    add_child(poof_particles)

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

    if Input.is_action_just_pressed("interact") and not block_vacuum_mount:
        if mounted_vacuum != null:
            dismount_vacuum()
        elif nearby_vacuum != null:
            mount_vacuum(nearby_vacuum)

    if mounted_vacuum != null:
        global_position = mounted_vacuum.global_position
        if not is_disguised:
            visual.rotation = mounted_vacuum.rotation
        else:
            visual.rotation = lerp_angle(visual.rotation, 0.0, 12.0 * delta)
        return

    if is_disguised:
        visual.rotation = lerp_angle(visual.rotation, 0.0, 12.0 * delta)
        velocity = velocity.move_toward(Vector2.ZERO, friction * 2.0 * delta)
        move_and_slide()
        return

    var current_max := salmon_speed if has_salmon else max_speed
    var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if input_dir != Vector2.ZERO:
        velocity = velocity.move_toward(input_dir * current_max, acceleration * delta)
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
    poof_particles.restart()
    var tween := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    if is_disguised:
        tween.tween_property(visual, "scale", Vector2(1.18, 0.92), 0.35)
    else:
        tween.tween_property(visual, "scale", Vector2.ONE, 0.35)

func set_has_salmon(state: bool) -> void:
    has_salmon = state
    visual.call("set_has_salmon", state)

func set_block_vacuum_mount(state: bool) -> void:
    block_vacuum_mount = state

func set_nearby_vacuum(vac: Node2D) -> void:
    nearby_vacuum = vac

func clear_nearby_vacuum(vac: Node2D) -> void:
    if nearby_vacuum == vac:
        nearby_vacuum = null

func has_nearby_vacuum() -> bool:
    return nearby_vacuum != null

func mount_vacuum(vac: Node2D) -> void:
    mounted_vacuum = vac
    velocity = Vector2.ZERO
    SoundManager.play_mount()
    poof_particles.restart()

func dismount_vacuum() -> void:
    mounted_vacuum = null
    SoundManager.play_mount()

func is_riding_vacuum() -> bool:
    return mounted_vacuum != null

func is_hidden() -> bool:
    return is_disguised
