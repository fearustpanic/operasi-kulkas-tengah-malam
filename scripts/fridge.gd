extends Area2D

signal salmon_stolen
signal raid_progress_changed(value: float)

@export var raid_duration: float = 2.5
var player_nearby: bool = false
var current_progress: float = 0.0
var tick_timer: float = 0.0
var completed: bool = false
var door_light: PointLight2D

func _ready() -> void:
    var col := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 75.0
    col.shape = shape
    add_child(col)

    # Cahaya kuning hangat dari celah pintu kulkas
    door_light = PointLight2D.new()
    door_light.position = Vector2(-28, 0)
    door_light.color = Color("#FFE680")
    door_light.energy = 1.4
    door_light.texture = _create_radial_light(512)
    door_light.texture_scale = 1.3
    door_light.shadow_enabled = true
    add_child(door_light)

    body_entered.connect(func(b): if b.is_in_group("player"): player_nearby = true)
    body_exited.connect(func(b): if b.is_in_group("player"): player_nearby = false)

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
    # Badan kulkas putih bersih dengan pegangan
    draw_rect(Rect2(Vector2(-32, -48), Vector2(64, 96)), Color("#E8EEF2"), true)
    draw_rect(Rect2(Vector2(-32, -48), Vector2(64, 96)), Color("#9BA8B4"), false, 3.0)
    draw_line(Vector2(-26, -30), Vector2(-26, -6), Color("#5C6B73"), 4.0)
    draw_line(Vector2(-26, 6), Vector2(-26, 36), Color("#5C6B73"), 4.0)
    # Kilau celah pintu saat dibuka
    if current_progress > 0.0:
        draw_rect(Rect2(Vector2(-36, -42), Vector2(8, 84)), Color("#FFF3B0"), true)

func _process(delta: float) -> void:
    if completed:
        return

    if player_nearby and Input.is_action_pressed("interact"):
        current_progress += delta
        door_light.energy = 1.4 + (current_progress / raid_duration) * 1.6
        queue_redraw()
        emit_signal("raid_progress_changed", (current_progress / raid_duration) * 100.0)

        tick_timer -= delta
        if tick_timer <= 0.0:
            tick_timer = 0.22
            SoundManager.play_tick()

        if current_progress >= raid_duration:
            completed = true
            SoundManager.play_victory()
            emit_signal("salmon_stolen")
    elif current_progress > 0.0:
        current_progress = maxf(0.0, current_progress - delta * 1.5)
        door_light.energy = 1.4
        queue_redraw()
        emit_signal("raid_progress_changed", (current_progress / raid_duration) * 100.0)
