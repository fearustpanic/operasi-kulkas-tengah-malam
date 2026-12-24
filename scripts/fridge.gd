extends Area2D

signal salmon_stolen
signal raid_progress_changed(value: float)

@export var raid_duration: float = 2.5
@export var face_right: bool = false

var player_nearby: bool = false
var current_progress: float = 0.0
var tick_timer: float = 0.0
var completed: bool = false
var door_light: PointLight2D

func _ready() -> void:
    var col := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 82.0
    col.shape = shape
    add_child(col)

    var dir_x: float = 1.0 if face_right else -1.0
    door_light = PointLight2D.new()
    door_light.position = Vector2(32.0 * dir_x, 0)
    door_light.color = Color("#FFE891")
    door_light.energy = 1.2
    door_light.texture = _create_radial_light(512)
    door_light.texture_scale = 1.4
    door_light.shadow_enabled = true
    add_child(door_light)

    body_entered.connect(func(b): if b.is_in_group("player"): player_nearby = true)
    body_exited.connect(func(b): if b.is_in_group("player"): player_nearby = false)

func is_player_ready() -> bool:
    return (not completed) and player_nearby

func _create_radial_light(size: int) -> GradientTexture2D:
    var tex := GradientTexture2D.new()
    tex.width = size
    tex.height = size
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(0.5, 0.0)
    var grad := Gradient.new()
    grad.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
    tex.gradient = grad
    return tex

func _draw() -> void:
    var dir_x: float = 1.0 if face_right else -1.0
    draw_rect(Rect2(Vector2(-32, -52), Vector2(64, 104)), Color("#EFF7F6"), true)
    draw_rect(Rect2(Vector2(-32, -52), Vector2(64, 104)), Color("#9FB8C2"), false, 3.0)
    draw_line(Vector2(-30, -10), Vector2(30, -10), Color("#B8CCD4"), 2.0)

    # Pegangan kulkas menghadap sisi ruangan
    draw_line(Vector2(24.0 * dir_x, -38), Vector2(24.0 * dir_x, -18), Color("#6C8591"), 4.5)
    draw_line(Vector2(24.0 * dir_x, 4), Vector2(24.0 * dir_x, 38), Color("#6C8591"), 4.5)

    # Sticky note & magnet warna-warni
    draw_rect(Rect2(Vector2(-9, -40), Vector2(18, 18)), Color("#FFE066"), true)
    draw_circle(Vector2(0, -39), 3.0, Color("#FF7B9C"))
    draw_circle(Vector2(-10.0 * dir_x, 14), 4.5, Color("#74C0FC"))
    draw_circle(Vector2(-4.0 * dir_x, 26), 4.0, Color("#8CE99A"))

    if current_progress > 0.0:
        var glow_x: float = 29.0 if face_right else -38.0
        draw_rect(Rect2(Vector2(glow_x, -46), Vector2(9, 92)), Color("#FFF3B0"), true)

func _process(delta: float) -> void:
    if completed:
        return

    if player_nearby and Input.is_action_pressed("interact"):
        current_progress += delta
        door_light.energy = 1.2 + (current_progress / raid_duration) * 1.5
        queue_redraw()
        emit_signal("raid_progress_changed", (current_progress / raid_duration) * 100.0)

        tick_timer -= delta
        if tick_timer <= 0.0:
            tick_timer = 0.22
            SoundManager.play_tick()

        if current_progress >= raid_duration:
            completed = true
            SoundManager.play_alarm()
            emit_signal("salmon_stolen")
    elif current_progress > 0.0:
        current_progress = maxf(0.0, current_progress - delta * 1.5)
        door_light.energy = 1.2
        queue_redraw()
        emit_signal("raid_progress_changed", (current_progress / raid_duration) * 100.0)
