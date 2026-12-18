extends Area2D

signal safely_asleep

var active: bool = false
var player_ref: Node2D = null
var pulse: float = 0.0

func _ready() -> void:
    var col := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(130, 90)
    col.shape = rect
    add_child(col)

    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
    if body.is_in_group("player"):
        player_ref = body

func _on_body_exited(body: Node2D) -> void:
    if body == player_ref:
        player_ref = null

func activate_escape_goal() -> void:
    active = true
    queue_redraw()

func _process(delta: float) -> void:
    if not active:
        return
    pulse += delta * 5.0
    queue_redraw()

    if player_ref != null and player_ref.has_method("is_hidden") and player_ref.is_hidden():
        active = false
        SoundManager.play_victory()
        emit_signal("safely_asleep")

func _draw() -> void:
    draw_rect(Rect2(Vector2(-70, -50), Vector2(140, 100)), Color("#4E3629"), true)
    draw_rect(Rect2(Vector2(-64, -44), Vector2(128, 88)), Color("#F2E9E4"), true)
    draw_rect(Rect2(Vector2(-10, -44), Vector2(74, 88)), Color("#5C7AEA"), true)
    draw_rect(Rect2(Vector2(-56, -34), Vector2(34, 68)), Color("#FFFFFF"), true)

    if active:
        var glow_alpha := 0.4 + 0.5 * absf(sin(pulse))
        draw_rect(Rect2(Vector2(-76, -56), Vector2(152, 112)), Color(0.45, 1.0, 0.55, glow_alpha), false, 4.0)
