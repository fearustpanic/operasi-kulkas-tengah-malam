extends Node2D

const AnimActors = preload("res://scripts/anim_actors.gd")

var vel_y: float = 0.0
var is_grounded: bool = true
var jumps_left: int = 2
var is_rolling: bool = false
var roll_timer: float = 0.0
var keep_rolling: bool = false
var under_ceiling: bool = false
var pass_through_timer: float = 0.0

var carried_fish: String = "none"
var is_running_anim: bool = false
var is_crouching_pounce: bool = false
var is_steal_leaping: bool = false
var is_captured: bool = false
var is_dizzy: bool = false
var is_sulky: bool = false
var is_being_carried: bool = false

var run_phase: float = 0.0
var dizzy_phase: float = 0.0
var blink_timer: float = 2.4
var is_blinking: bool = false
var visual_scale := Vector2.ONE
var dust_particles: CPUParticles2D

const GRAVITY := 1750.0
const JUMP_FORCE := -685.0
const DOUBLE_JUMP_FORCE := -615.0

func _ready() -> void:
    z_index = 6
    dust_particles = CPUParticles2D.new()
    dust_particles.position = Vector2(-10, 28)
    dust_particles.emitting = false
    dust_particles.one_shot = true
    dust_particles.amount = 14
    dust_particles.lifetime = 0.36
    dust_particles.explosiveness = 0.9
    dust_particles.spread = 140.0
    dust_particles.gravity = Vector2(0, 120)
    dust_particles.initial_velocity_min = 45.0
    dust_particles.initial_velocity_max = 115.0
    dust_particles.scale_amount_min = 5.0
    dust_particles.scale_amount_max = 9.0
    dust_particles.color = Color("#FFF0D9")
    add_child(dust_particles)

func set_carried_fish(kind: String) -> void:
    carried_fish = kind
    queue_redraw()

func set_captured(state: bool) -> void:
    is_captured = state
    if state:
        is_rolling = false
        keep_rolling = false
        under_ceiling = false
        roll_timer = 0.0
        visual_scale = Vector2.ONE
    queue_redraw()

func set_dizzy(state: bool) -> void:
    is_dizzy = state
    if state:
        visual_scale = Vector2(1.24, 0.80)
    queue_redraw()

func set_sulky(state: bool) -> void:
    is_sulky = state
    queue_redraw()

func set_being_carried(state: bool) -> void:
    is_being_carried = state
    queue_redraw()

func get_mouth_position() -> Vector2:
    return position + Vector2(36.0, 2.0)

func spawn_dust() -> void:
    dust_particles.restart()

func try_jump() -> void:
    if is_captured or jumps_left <= 0:
        return
    if is_rolling and under_ceiling:
        return
    is_rolling = false
    roll_timer = 0.0
    vel_y = JUMP_FORCE if jumps_left == 2 else DOUBLE_JUMP_FORCE
    jumps_left -= 1
    is_grounded = false
    visual_scale = Vector2(0.84, 1.20)
    dust_particles.restart()
    SoundManager.play_jump()

func try_roll(drop_down: bool = false) -> void:
    if is_captured:
        return
    is_rolling = true
    roll_timer = 0.85
    if drop_down:
        pass_through_timer = 0.28
        if is_grounded:
            position.y += 6.0
            is_grounded = false
    if not is_grounded:
        vel_y = maxf(vel_y, 620.0)
    visual_scale = Vector2(1.18, 0.82)
    dust_particles.restart()
    SoundManager.play_disguise(true)

func land_on(surface_y: float) -> void:
    if not is_grounded and vel_y > 160.0:
        visual_scale = Vector2(1.20, 0.82)
        dust_particles.restart()
    position.y = surface_y
    vel_y = 0.0
    is_grounded = true
    jumps_left = 2

func get_hitbox() -> Rect2:
    if is_rolling:
        return Rect2(position + Vector2(-20, 8), Vector2(40, 20))
    return Rect2(position + Vector2(-24, -22), Vector2(48, 50))

func _process(delta: float) -> void:
    blink_timer -= delta
    if blink_timer <= 0.0:
        if is_blinking:
            is_blinking = false
            blink_timer = randf_range(2.0, 4.2)
        else:
            is_blinking = true
            blink_timer = 0.13

    if is_dizzy:
        dizzy_phase += delta * 6.5

    if is_captured:
        run_phase += delta * 10.0
        visual_scale = visual_scale.lerp(Vector2.ONE, 10.0 * delta)
        queue_redraw()
        return

    if pass_through_timer > 0.0:
        pass_through_timer = maxf(0.0, pass_through_timer - delta)

    if is_rolling:
        if keep_rolling or under_ceiling:
            roll_timer = maxf(roll_timer, 0.14)
        else:
            roll_timer -= delta
            if roll_timer <= 0.0:
                is_rolling = false

    if is_running_anim or is_rolling:
        run_phase += delta * (15.0 if is_grounded else 9.0)
    else:
        run_phase += delta * 3.2

    var target_scale := Vector2(1.22, 0.78) if is_crouching_pounce else Vector2.ONE
    visual_scale = visual_scale.lerp(target_scale, 12.0 * delta)
    queue_redraw()

func _draw() -> void:
    if is_grounded and not is_captured and not is_steal_leaping:
        draw_set_transform(Vector2(0, 29), 0.0, Vector2(1.5, 0.35))
        draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.28))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var st := "idle"
    var rot := 0.0
    if is_captured:
        if is_dizzy:
            st = "dizzy"
        elif is_sulky:
            st = "sulky"
        elif is_being_carried:
            st = "carried"
    elif is_steal_leaping:
        st = "jump"
        rot = -0.14 if carried_fish == "none" else 0.10
    elif is_rolling:
        st = "roll"
    elif not is_grounded:
        st = "jump"
        rot = clampf(vel_y * 0.00032, -0.22, 0.24)
    elif is_running_anim:
        st = "run"
    elif is_crouching_pounce:
        st = "crouch"

    var is_calico := (GameState.cat_skin_index == 4)
    AnimActors.draw_donat(
        self, Vector2.ZERO, visual_scale, rot, st, run_phase,
        GameState.get_cat_palette(), carried_fish, is_blinking, 0.0, is_calico
    )

    if is_dizzy:
        var center := Vector2(8, -42)
        draw_set_transform(center, 0.0, Vector2(1.4, 0.42))
        draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 20, Color(1.0, 0.94, 0.55, 0.6), 2.5, true)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        for i in range(3):
            var ang := dizzy_phase + float(i) * (TAU / 3.0)
            var sp := center + Vector2(cos(ang) * 26.0, sin(ang) * 9.0)
            draw_circle(sp, 6.0, Color("#24152E"))
            draw_circle(sp, 4.2, Color("#FFE066"))
            draw_circle(sp + Vector2(-1, -1), 1.6, Color.WHITE)
