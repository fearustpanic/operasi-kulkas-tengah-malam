extends Node2D

var vel_y: float = 0.0
var is_grounded: bool = true
var jumps_left: int = 2
var is_rolling: bool = false
var roll_timer: float = 0.0
var pass_through_timer: float = 0.0
var has_salmon: bool = false
var invuln_timer: float = 0.0
var is_running_anim: bool = false
var is_captured: bool = false

var run_phase: float = 0.0
var visual_scale := Vector2.ONE
var dust_particles: CPUParticles2D

const GRAVITY := 1750.0
const JUMP_FORCE := -680.0
const DOUBLE_JUMP_FORCE := -610.0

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

func try_jump() -> void:
    if is_captured or jumps_left <= 0:
        return
    is_rolling = false
    roll_timer = 0.0
    vel_y = JUMP_FORCE if jumps_left == 2 else DOUBLE_JUMP_FORCE
    jumps_left -= 1
    is_grounded = false
    visual_scale = Vector2(0.84, 1.22)
    dust_particles.restart()
    SoundManager.play_jump()

func try_roll(drop_down: bool = false) -> void:
    if is_captured:
        return
    is_rolling = true
    roll_timer = 0.65
    if drop_down:
        pass_through_timer = 0.28
        if is_grounded:
            position.y += 6.0
            is_grounded = false
    if not is_grounded:
        vel_y = maxf(vel_y, 580.0)
    visual_scale = Vector2(1.18, 0.84)
    dust_particles.restart()
    SoundManager.play_disguise(true)

func land_on(surface_y: float) -> void:
    if not is_grounded and vel_y > 160.0:
        visual_scale = Vector2(1.22, 0.80)
        dust_particles.restart()
    position.y = surface_y
    vel_y = 0.0
    is_grounded = true
    jumps_left = 2

func trigger_hurt() -> void:
    invuln_timer = 1.6
    visual_scale = Vector2(1.28, 0.75)
    SoundManager.play_hurt()
    SoundManager.play_meow()

func get_hitbox() -> Rect2:
    if is_rolling:
        return Rect2(position + Vector2(-24, 0), Vector2(48, 30))
    return Rect2(position + Vector2(-26, -24), Vector2(52, 54))

func _process(delta: float) -> void:
    if is_captured:
        run_phase += delta * 16.0
        queue_redraw()
        return

    if invuln_timer > 0.0:
        invuln_timer = maxf(0.0, invuln_timer - delta)
    if pass_through_timer > 0.0:
        pass_through_timer = maxf(0.0, pass_through_timer - delta)
    if is_rolling:
        roll_timer -= delta
        if roll_timer <= 0.0:
            is_rolling = false

    if is_running_anim:
        run_phase += delta * (18.0 if is_grounded else 10.0)
    else:
        run_phase += delta * 4.0

    visual_scale = visual_scale.lerp(Vector2.ONE, 11.0 * delta)
    queue_redraw()

func _draw() -> void:
    if invuln_timer > 0.0 and (int(invuln_timer * 18.0) % 2 == 0):
        return

    var pal: Dictionary = GameState.get_cat_palette()
    var base_c: Color = pal["base"]
    var spot_c: Color = pal["spot"]
    var stripe_c: Color = pal["stripe"]
    var belly_c: Color = pal["belly"]
    var cheek_c: Color = pal["cheek"]
    var nose_c: Color = pal["nose"]
    var outline := Color("#24150E")

    # Bayangan bulat lembut di tanah
    if is_grounded and not is_captured:
        draw_set_transform(Vector2(0, 31), 0.0, Vector2(1.35, 0.34))
        draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.28))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    if is_rolling:
        # Wujud GULING: Persis bola kucing tutul melingkar dari referensi yang berputar!
        draw_set_transform(Vector2(0, 6), run_phase * 0.85, visual_scale)
        draw_circle(Vector2.ZERO, 26.5, outline)
        draw_circle(Vector2.ZERO, 23.8, base_c)
        for sp in [
            Vector3(-14, -8, 4.6), Vector3(-15, 4, 5.2), Vector3(-7, 13, 4.8),
            Vector3(-6, -15, 4.2), Vector3(-2, -6, 3.6)
        ]:
            draw_circle(Vector2(sp.x, sp.y), sp.z, spot_c)
        # Ekor melingkar di tepi bawah
        draw_arc(Vector2(0, 1), 20.0, 0.2, 2.4, 16, outline, 8.0)
        draw_arc(Vector2(0, 1), 20.0, 0.2, 2.4, 16, stripe_c, 5.2)
        # Wajah krem mungil meringkuk di sisi kanan
        draw_circle(Vector2(8, -2), 14.0, belly_c)
        draw_circle(Vector2(4, 1), 3.2, cheek_c)
        draw_circle(Vector2(15, 4), 3.2, cheek_c)
        draw_circle(Vector2(7, -4), 2.3, outline)
        draw_circle(Vector2(15, -1), 2.3, outline)
        draw_circle(Vector2(11, -1), 1.8, nose_c)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        return

    var rot := 0.0
    if not is_grounded and not is_captured:
        rot = clampf(vel_y * 0.00032, -0.2, 0.24)
    var bounce_y := -absf(sin(run_phase)) * 4.0 if (is_running_anim and is_grounded) else 0.0

    draw_set_transform(Vector2(0, bounce_y), rot, visual_scale)

    # 1. Kaki bulat mungil mengayuh lucu
    var leg_a := sin(run_phase) * 9.0 if (is_running_anim or is_captured) else 0.0
    var leg_b := -leg_a
    draw_circle(Vector2(-13 + leg_b * 0.6, 25), 6.5, outline)
    draw_circle(Vector2(-13 + leg_b * 0.6, 25), 4.6, stripe_c)
    draw_circle(Vector2(13 + leg_a * 0.6, 25), 6.5, outline)
    draw_circle(Vector2(13 + leg_a * 0.6, 25), 4.6, stripe_c)

    # 2. Badan kucing SUPER BULAT bertutul (gaya referensi!)
    draw_circle(Vector2(0, 0), 30.5, outline)
    draw_circle(Vector2(0, 0), 27.6, base_c)

    # Tutul-tutul bulat khas kucing referensi di punggung & sisi belakang
    for sp in [
        Vector3(-18, -9, 5.2), Vector3(-19, 4, 5.8), Vector3(-10, 15, 5.2),
        Vector3(-8, -19, 4.6), Vector3(-3, -9, 4.0), Vector3(-12, -2, 3.8)
    ]:
        draw_circle(Vector2(sp.x, sp.y), sp.z, spot_c)

    # Ekor bergaris bulat melingkar lembut di bagian belakang-bawah
    var tail_w := sin(run_phase * 0.7) * 0.16
    draw_arc(Vector2(-2, 2), 23.5, 0.45 + tail_w, 2.55 + tail_w, 16, outline, 9.5)
    draw_arc(Vector2(-2, 2), 23.5, 0.45 + tail_w, 2.55 + tail_w, 16, stripe_c, 6.2)
    draw_circle(Vector2(-18, 16), 4.2, spot_c)

    # Wajah & dada krem bundar di sisi kanan
    draw_circle(Vector2(11, -2), 17.5, belly_c)
    draw_circle(Vector2(6, 10), 11.5, belly_c)

    # Kaki depan mungil warna krem
    draw_circle(Vector2(-17 + leg_a * 0.7, 26), 6.8, outline)
    draw_circle(Vector2(-17 + leg_a * 0.7, 26), 4.8, belly_c)
    draw_circle(Vector2(17 + leg_b * 0.7, 26), 6.8, outline)
    draw_circle(Vector2(17 + leg_b * 0.7, 26), 4.8, belly_c)

    # Telinga kecil bulat lucu di atas kanan
    draw_colored_polygon(PackedVector2Array([Vector2(4, -22), Vector2(12, -36), Vector2(19, -20)]), outline)
    draw_colored_polygon(PackedVector2Array([Vector2(6, -22), Vector2(12, -32), Vector2(17, -20)]), base_c)
    draw_colored_polygon(PackedVector2Array([Vector2(9, -22), Vector2(12, -28), Vector2(15, -22)]), belly_c)

    draw_colored_polygon(PackedVector2Array([Vector2(19, -15), Vector2(31, -20), Vector2(26, -6)]), outline)
    draw_colored_polygon(PackedVector2Array([Vector2(20, -14), Vector2(28, -18), Vector2(25, -8)]), base_c)

    # Belang dahi manis
    draw_line(Vector2(15, -19), Vector2(20, -13), spot_c, 2.6, true)
    draw_line(Vector2(20, -15), Vector2(24, -10), spot_c, 2.2, true)

    # Pipi merona, mata bulat menggemaskan & hidung mungil
    draw_circle(Vector2(5, 2), 4.0, cheek_c)
    draw_circle(Vector2(21, 5), 4.0, cheek_c)
    draw_circle(Vector2(10, -5), 3.3, outline)
    draw_circle(Vector2(20, -3), 3.3, outline)
    draw_circle(Vector2(11, -6), 1.1, Color.WHITE)
    draw_circle(Vector2(21, -4), 1.1, Color.WHITE)
    draw_circle(Vector2(16, -1), 2.2, nose_c)

    # Potongan salmon di mulut begitu selesai mencuri!
    if has_salmon:
        var s_pos := Vector2(28, 3)
        var salmon_poly := PackedVector2Array([
            s_pos + Vector2(-4, -5), s_pos + Vector2(17, -8),
            s_pos + Vector2(22, 0), s_pos + Vector2(17, 8), s_pos + Vector2(-4, 5)
        ])
        draw_colored_polygon(salmon_poly, outline)
        var salmon_in := PackedVector2Array([
            s_pos + Vector2(-2, -3.5), s_pos + Vector2(15, -6.5),
            s_pos + Vector2(19, 0), s_pos + Vector2(15, 6.5), s_pos + Vector2(-2, 3.5)
        ])
        draw_colored_polygon(salmon_in, Color("#FF7F6B"))
        draw_line(s_pos + Vector2(4, -4), s_pos + Vector2(4, 4), Color("#FFF0E6"), 2.2)
        draw_line(s_pos + Vector2(10, -5), s_pos + Vector2(10, 5), Color("#FFF0E6"), 2.2)

    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
