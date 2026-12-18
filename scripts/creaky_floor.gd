extends Area2D

signal noise_made(amount: float)
@export var floor_size := Vector2(120, 76)
@export var noise_amount: float = 28.0

var cooldown: bool = false
var shake_t: float = 0.0

func _ready() -> void:
    add_to_group("hazards")
    var col := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = floor_size
    col.shape = rect
    add_child(col)
    body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
    if shake_t > 0.0:
        shake_t = maxf(0.0, shake_t - delta)
        queue_redraw()

func _draw() -> void:
    var half := floor_size * 0.5
    var shift := Vector2(sin(shake_t * 50.0) * 3.0, 0.0) if shake_t > 0.0 else Vector2.ZERO
    var rect := Rect2(-half + shift, floor_size)

    # Papan kayu tua gelap dengan garis retak mencolok
    draw_rect(rect, Color("#5E3A26"), true)
    draw_rect(rect, Color("#3A2215"), false, 2.5)
    for y in range(int(-half.y) + 18, int(half.y), 19):
        draw_line(Vector2(-half.x, y) + shift, Vector2(half.x, y) + shift, Color("#3A2215"), 2.0)

    # Garis retak zig-zag & paku kendur sebagai penanda visual
    var crack := PackedVector2Array([
        Vector2(-26, -14) + shift, Vector2(-8, -4) + shift,
        Vector2(6, -10) + shift, Vector2(24, 6) + shift
    ])
    draw_polyline(crack, Color("#24140C"), 2.4, true)
    draw_circle(Vector2(-half.x + 12, -half.y + 10) + shift, 2.5, Color("#D9B89C"))
    draw_circle(Vector2(half.x - 12, half.y - 10) + shift, 2.5, Color("#D9B89C"))

func _on_body_entered(body: Node2D) -> void:
    if cooldown or not body.is_in_group("player"):
        return
    if body.has_method("is_hidden") and body.is_hidden():
        return
    if body.has_method("is_riding_vacuum") and body.is_riding_vacuum():
        return

    cooldown = true
    shake_t = 0.35
    SoundManager.play_creak()
    emit_signal("noise_made", noise_amount)
    await get_tree().create_timer(1.6).timeout
    cooldown = false
