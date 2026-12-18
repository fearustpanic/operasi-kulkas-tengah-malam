extends Node2D

@export var move_speed: float = 135.0
var waypoints: Array[Vector2] = [
    Vector2(290, 550),
    Vector2(520, 550),
    Vector2(520, 370),
    Vector2(760, 370),
    Vector2(760, 220),
    Vector2(1040, 220)
]
var current_idx: int = 1
var direction_step: int = 1
var pulse: float = 0.0
var interact_area: Area2D

func _ready() -> void:
    if waypoints.size() > 0:
        position = waypoints[0]
    current_idx = 1 if waypoints.size() > 1 else 0
    interact_area = Area2D.new()
    var col := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 48.0
    col.shape = shape
    interact_area.add_child(col)
    interact_area.body_entered.connect(_on_body_entered)
    interact_area.body_exited.connect(_on_body_exited)
    add_child(interact_area)

func set_waypoints(pts: Array[Vector2]) -> void:
    waypoints = pts
    if waypoints.size() > 0:
        position = waypoints[0]
    current_idx = 1 if waypoints.size() > 1 else 0
    direction_step = 1

func _process(delta: float) -> void:
    if waypoints.size() < 2:
        return
    pulse += delta * 6.0
    var target := waypoints[current_idx]
    var to_target := target - position
    if to_target.length() < 6.0:
        current_idx += direction_step
        if current_idx >= waypoints.size():
            current_idx = waypoints.size() - 2
            direction_step = -1
        elif current_idx < 0:
            current_idx = 1
            direction_step = 1
    else:
        position += to_target.normalized() * move_speed * delta
        rotation = lerp_angle(rotation, to_target.angle(), 8.0 * delta)
    queue_redraw()

func _draw() -> void:
    draw_circle(Vector2.ZERO, 27.0, Color("#1D222B"))
    draw_circle(Vector2.ZERO, 24.0, Color("#364152"))
    draw_arc(Vector2.ZERO, 22.0, -0.8, 0.8, 12, Color("#60A5FA"), 3.0)
    var led_alpha := 0.5 + 0.5 * sin(pulse)
    draw_circle(Vector2(4, 0), 5.0, Color(0.25, 0.85, 1.0, led_alpha))
    draw_circle(Vector2(-8, 0), 4.0, Color("#1E293B"))

func _on_body_entered(body: Node2D) -> void:
    if body.is_in_group("player") and body.has_method("set_nearby_vacuum"):
        body.set_nearby_vacuum(self)

func _on_body_exited(body: Node2D) -> void:
    if body.is_in_group("player") and body.has_method("clear_nearby_vacuum"):
        body.clear_nearby_vacuum(self)
