extends Area2D

signal noise_made(amount: float)
@export var noise_amount: float = 35.0
var cooldown: bool = false

func _ready() -> void:
    add_to_group("hazards")
    var col := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 16.0
    col.shape = shape
    add_child(col)
    body_entered.connect(_on_body_entered)

func _draw() -> void:
    draw_circle(Vector2.ZERO, 13.0, Color("#FFD43B"))
    draw_circle(Vector2(6, -5), 7.0, Color("#FFD43B"))
    draw_colored_polygon(PackedVector2Array([Vector2(12, -7), Vector2(19, -4), Vector2(12, -2)]), Color("#FF7A00"))
    draw_circle(Vector2(8, -6), 1.8, Color("#1E1E1E"))

func _on_body_entered(body: Node2D) -> void:
    if cooldown or not body.is_in_group("player"):
        return
    if body.has_method("is_hidden") and body.is_hidden():
        return
    if body.has_method("is_riding_vacuum") and body.is_riding_vacuum():
        return

    cooldown = true
    SoundManager.play_squeak()
    emit_signal("noise_made", noise_amount)

    var tween := create_tween()
    tween.tween_property(self, "scale", Vector2(1.45, 0.55), 0.1)
    tween.tween_property(self, "scale", Vector2.ONE, 0.25)
    await get_tree().create_timer(1.5).timeout
    cooldown = false
