extends Area2D

signal safely_asleep

var active: bool = false
var player_ref: Node2D = null
var pulse: float = 0.0

func _ready() -> void:
    var col := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(150, 110)
    col.shape = rect
    add_child(col)

    body_entered.connect(func(b): if b.is_in_group("player"): player_ref = b)
    body_exited.connect(func(b): if b == player_ref: player_ref = null)

func activate_escape_goal() -> void:
    active = true
    queue_redraw()

func is_player_ready() -> bool:
    return active and player_ref != null

func _process(delta: float) -> void:
    if not active:
        return
    pulse += delta * 5.0
    queue_redraw()

    if player_ref != null and Input.is_action_just_pressed("interact"):
        active = false
        player_ref.global_position = global_position + Vector2(10, 0)
        SoundManager.play_victory()
        emit_signal("safely_asleep")

func _draw() -> void:
    # Rangka kasur kayu hangat, bantal empuk, dan selimut pastel
    draw_rect(Rect2(Vector2(-70, -50), Vector2(140, 100)), Color("#6B4C3B"), true)
    draw_rect(Rect2(Vector2(-63, -43), Vector2(126, 86)), Color("#FFF4E6"), true)
    # Selimut biru-lavender + lipatan atas
    draw_rect(Rect2(Vector2(-12, -43), Vector2(75, 86)), Color("#748FFC"), true)
    draw_rect(Rect2(Vector2(-18, -43), Vector2(14, 86)), Color("#BAC8FF"), true)
    # 2 bantal putih rapi
    draw_rect(Rect2(Vector2(-56, -36), Vector2(30, 32)), Color("#FFFFFF"), true)
    draw_rect(Rect2(Vector2(-56, 4), Vector2(30, 32)), Color("#FFFFFF"), true)

    if active:
        var glow_alpha := 0.45 + 0.55 * absf(sin(pulse))
        draw_rect(Rect2(Vector2(-76, -56), Vector2(152, 112)), Color(0.45, 1.0, 0.62, glow_alpha), false, 4.5)
