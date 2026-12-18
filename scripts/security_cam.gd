extends Node2D

signal player_spotted

@export var sweep_angle: float = 42.0
@export var sweep_speed: float = 1.15
@export var vision_range: float = 270.0

var base_rotation: float
var time_passed: float = 0.0
var player_in_cone: Node2D = null
var vision_cone: Area2D
var raycast: RayCast2D

func _ready() -> void:
    add_to_group("hazards")
    base_rotation = rotation_degrees
    _setup_nodes_by_code()

func _setup_nodes_by_code() -> void:
    var cone_pts := PackedVector2Array([
        Vector2.ZERO,
        Vector2(vision_range, -95),
        Vector2(vision_range, 95)
    ])

    vision_cone = Area2D.new()
    var col_poly := CollisionPolygon2D.new()
    col_poly.polygon = cone_pts
    vision_cone.add_child(col_poly)

    var cone_vis := Polygon2D.new()
    cone_vis.polygon = cone_pts
    cone_vis.color = Color(1.0, 0.28, 0.28, 0.28)
    vision_cone.add_child(cone_vis)

    vision_cone.body_entered.connect(_on_cone_entered)
    vision_cone.body_exited.connect(_on_cone_exited)
    add_child(vision_cone)

    raycast = RayCast2D.new()
    raycast.enabled = true
    add_child(raycast)

func _draw() -> void:
    # Badan kamera & lampu merah menyala
    draw_rect(Rect2(Vector2(-12, -10), Vector2(24, 20)), Color("#2B2D42"), true)
    draw_rect(Rect2(Vector2(10, -6), Vector2(8, 12)), Color("#8D99AE"), true)
    draw_circle(Vector2(0, 0), 4.0, Color("#FF3B30"))

func _physics_process(delta: float) -> void:
    time_passed += delta * sweep_speed
    rotation_degrees = base_rotation + sin(time_passed) * sweep_angle

    if player_in_cone != null:
        check_line_of_sight()

func check_line_of_sight() -> void:
    if player_in_cone.has_method("is_hidden") and player_in_cone.is_hidden():
        return

    raycast.target_position = to_local(player_in_cone.global_position)
    raycast.force_raycast_update()
    if raycast.is_colliding() and raycast.get_collider() == player_in_cone:
        SoundManager.play_spotted()
        emit_signal("player_spotted")

func _on_cone_entered(body: Node2D) -> void:
    if body.is_in_group("player"):
        player_in_cone = body

func _on_cone_exited(body: Node2D) -> void:
    if body == player_in_cone:
        player_in_cone = null
