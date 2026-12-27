extends RefCounted

const OUTLINE := Color("#24152E")

static func draw_capsule(canvas: Node2D, a: Vector2, b: Vector2, col: Color, width: float) -> void:
    var r := width * 0.5
    canvas.draw_line(a, b, col, width, true)
    canvas.draw_circle(a, r, col)
    canvas.draw_circle(b, r, col)

static func draw_outlined_capsule(canvas: Node2D, a: Vector2, b: Vector2, fill_col: Color, width: float, border: float = 5.0) -> void:
    draw_capsule(canvas, a, b, OUTLINE, width + border)
    draw_capsule(canvas, a, b, fill_col, width)

static func draw_donat(
    canvas: Node2D,
    pos: Vector2,
    sc: Vector2,
    body_rot: float,
    state: String,
    phase: float,
    pal: Dictionary,
    carried_fish: String = "none",
    is_blinking: bool = false,
    mouth_open: float = 0.0,
    is_calico: bool = false
) -> void:
    var base_c: Color = pal["base"]
    var spot_c: Color = pal["spot"]
    var stripe_c: Color = pal["stripe"]
    var belly_c: Color = pal["belly"]
    var cheek_c: Color = pal["cheek"]
    var nose_c: Color = pal["nose"]
    var under_c: Color = pal["under"]

    # Mode BERGULING: bola kucing chubby berputar mulus dengan garis kecepatan!
    if state == "roll":
        canvas.draw_set_transform(pos + Vector2(0, 4), phase * 1.4, sc)
        canvas.draw_circle(Vector2.ZERO, 28.0, OUTLINE)
        canvas.draw_circle(Vector2.ZERO, 24.5, base_c)
        # Belang / bercak berputar
        for i in range(4):
            var a := float(i) * (TAU * 0.25)
            var p1 := Vector2(cos(a), sin(a)) * 12.0
            var p2 := Vector2(cos(a + 0.35), sin(a + 0.35)) * 23.0
            canvas.draw_line(p1, p2, spot_c if (is_calico and i % 2 == 0) else stripe_c, 6.0, true)
        # Ekor melingkar di dalam bola
        canvas.draw_arc(Vector2.ZERO, 17.0, 0.3, 2.4, 16, OUTLINE, 8.0, true)
        canvas.draw_arc(Vector2.ZERO, 17.0, 0.3, 2.4, 16, stripe_c, 4.5, true)
        # Perut krem & cakar terlipat di tengah
        canvas.draw_circle(Vector2(6, 2), 11.0, belly_c)
        canvas.draw_circle(Vector2(2, 6), 4.5, OUTLINE)
        canvas.draw_circle(Vector2(2, 6), 3.0, belly_c)
        canvas.draw_circle(Vector2(11, 5), 4.5, OUTLINE)
        canvas.draw_circle(Vector2(11, 5), 3.0, belly_c)
        canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        # Garis gerak angin di luar bola
        canvas.draw_arc(pos + Vector2(0, 4), 33.0, -0.5 + phase * 0.5, 0.7 + phase * 0.5, 10, Color(1, 1, 1, 0.55), 2.5, true)
        canvas.draw_arc(pos + Vector2(0, 4), 33.0, 2.6 + phase * 0.5, 3.8 + phase * 0.5, 10, Color(1, 1, 1, 0.55), 2.5, true)
        return

    var run_bob := 0.0
    var stride_pitch := 0.0
    if state == "run":
        run_bob = -absf(sin(phase)) * 5.5
        stride_pitch = cos(phase) * 0.08
    elif state == "idle":
        run_bob = sin(phase * 1.2) * 1.8
    elif state == "crouch":
        run_bob = 5.0
        stride_pitch = -0.10
    elif state == "dizzy":
        stride_pitch = sin(phase * 1.4) * 0.14

    canvas.draw_set_transform(pos + Vector2(0, run_bob), body_rot + stride_pitch, sc)

    # 1. Ekor beruas 3 segmen yang melambai halus (gelombang tertunda!)
    var tail_base := Vector2(-24, 2)
    var tw1 := sin(phase * 0.85) * 7.0
    var tw2 := sin(phase * 0.85 - 1.0) * 12.0
    var t_mid := tail_base + Vector2(-13, -7 + tw1)
    var t_tip := tail_base + Vector2(-24, -18 + tw2)
    if state == "sulky" or state == "dizzy":
        t_mid = tail_base + Vector2(-12, 10)
        t_tip = tail_base + Vector2(-23, 14 + sin(phase * 0.5) * 3.0)
    draw_capsule(canvas, tail_base, t_mid, OUTLINE, 13.0)
    draw_capsule(canvas, t_mid, t_tip, OUTLINE, 12.0)
    draw_capsule(canvas, tail_base, t_mid, stripe_c, 8.2)
    draw_capsule(canvas, t_mid, t_tip, base_c, 7.6)
    canvas.draw_circle(t_tip, 4.2, belly_c)

    # 2. Hitung posisi 4 kaki mengayuh elips alami (bukan cuma geser kiri-kanan!)
    var leg_fb := _cat_leg_pos(Vector2(-15, 14), phase + PI, state, false)
    var leg_ff := _cat_leg_pos(Vector2(14, 14), phase + 0.5, state, true)
    var leg_nb := _cat_leg_pos(Vector2(-19, 15), phase, state, false)
    var leg_nf := _cat_leg_pos(Vector2(11, 15), phase + PI + 0.5, state, true)

    # Gambar 2 kaki sisi jauh (belakang tubuh)
    _draw_cat_leg(canvas, Vector2(-15, 13), leg_fb, under_c, belly_c)
    _draw_cat_leg(canvas, Vector2(14, 13), leg_ff, under_c, belly_c)

    # 3. Badan chubby organik (kapsul empuk + perut krem + belang)
    var torso_l := Vector2(-13, 1)
    var torso_r := Vector2(11, 0)
    draw_outlined_capsule(canvas, torso_l, torso_r, base_c, 42.0, 6.0)
    # Perut krem hangat di bawah-depan
    draw_capsule(canvas, Vector2(-4, 10), Vector2(15, 6), belly_c, 22.0)
    # Bayangan lembut bawah perut
    draw_capsule(canvas, Vector2(-11, 17), Vector2(6, 17), under_c, 7.0)

    # Motif belang atau bercak Belang Tiga (Calico)
    if is_calico:
        canvas.draw_circle(Vector2(-12, -8), 11.0, spot_c)
        canvas.draw_circle(Vector2(2, -11), 9.0, stripe_c)
        canvas.draw_circle(Vector2(-20, 4), 8.0, stripe_c)
    else:
        draw_capsule(canvas, Vector2(-16, -16), Vector2(-12, -5), stripe_c, 5.5)
        draw_capsule(canvas, Vector2(-6, -18), Vector2(-3, -6), stripe_c, 5.5)
        draw_capsule(canvas, Vector2(4, -17), Vector2(6, -7), stripe_c, 5.0)
        canvas.draw_circle(Vector2(-14, 5), 5.0, spot_c)

    # 4. Gambar 2 kaki sisi dekat (di depan tubuh)
    _draw_cat_leg(canvas, Vector2(-19, 14), leg_nb, base_c, belly_c)
    _draw_cat_leg(canvas, Vector2(11, 14), leg_nf, base_c, belly_c)

    # 5. Kepala dengan gerak susulan (follow-through) + telinga ekspresif
    var head_bob := sin(phase - 0.6) * 2.2 if state == "run" else 0.0
    var head := Vector2(22, -7 + head_bob)
    var ear_fold := 6.0 if (state == "sulky" or state == "dizzy") else (-2.0 if state == "jump" else 0.0)

    # Telinga belakang & depan
    var ear_b := PackedVector2Array([head + Vector2(1, -13), head + Vector2(9, -27 + ear_fold), head + Vector2(16, -10)])
    canvas.draw_colored_polygon(ear_b, OUTLINE)
    var ear_bi := PackedVector2Array([head + Vector2(3, -13), head + Vector2(9, -23 + ear_fold), head + Vector2(13, -11)])
    canvas.draw_colored_polygon(ear_bi, base_c)

    var ear_f := PackedVector2Array([head + Vector2(-14, -10), head + Vector2(-10, -28 + ear_fold), head + Vector2(2, -15)])
    canvas.draw_colored_polygon(ear_f, OUTLINE)
    var ear_fi := PackedVector2Array([head + Vector2(-11, -11), head + Vector2(-9, -24 + ear_fold), head + Vector2(0, -15)])
    canvas.draw_colored_polygon(ear_fi, base_c)
    var ear_fp := PackedVector2Array([head + Vector2(-9, -13), head + Vector2(-8, -20 + ear_fold), head + Vector2(-3, -15)])
    canvas.draw_colored_polygon(ear_fp, cheek_c)

    # Bulatan kepala & moncong krem
    canvas.draw_circle(head, 19.5, OUTLINE)
    canvas.draw_circle(head, 16.5, base_c)
    canvas.draw_circle(head + Vector2(6, 5), 10.5, belly_c)
    # Belang dahi
    canvas.draw_line(head + Vector2(-2, -15), head + Vector2(0, -9), spot_c if is_calico else stripe_c, 3.0, true)
    canvas.draw_line(head + Vector2(4, -15), head + Vector2(5, -10), stripe_c, 2.8, true)

    # Pipi merona
    canvas.draw_circle(head + Vector2(-2, 5), 4.2, Color(cheek_c.r, cheek_c.g, cheek_c.b, 0.78))
    canvas.draw_circle(head + Vector2(14, 5), 3.4, Color(cheek_c.r, cheek_c.g, cheek_c.b, 0.72))

    # Mata ekspresif (berkedip / pusing spiral / berkaca-kaca!)
    var eye_l := head + Vector2(4, -3)
    var eye_r := head + Vector2(14, -3)
    if state == "dizzy":
        canvas.draw_arc(eye_l, 4.2, 0.0, TAU, 12, OUTLINE, 2.2, true)
        canvas.draw_circle(eye_l + Vector2(sin(phase * 3.0), cos(phase * 3.0)), 1.6, OUTLINE)
        canvas.draw_arc(eye_r, 3.8, 0.0, TAU, 12, OUTLINE, 2.2, true)
        canvas.draw_circle(eye_r + Vector2(cos(phase * 3.0), sin(phase * 3.0)), 1.5, OUTLINE)
    elif is_blinking:
        canvas.draw_line(eye_l + Vector2(-3, 0), eye_l + Vector2(3, 0), OUTLINE, 2.5, true)
        canvas.draw_line(eye_r + Vector2(-2.5, 0), eye_r + Vector2(2.5, 0), OUTLINE, 2.5, true)
    else:
        canvas.draw_circle(eye_l, 4.0, OUTLINE)
        canvas.draw_circle(eye_l + Vector2(1.2, -1.2), 1.4, Color.WHITE)
        canvas.draw_circle(eye_r, 3.6, OUTLINE)
        canvas.draw_circle(eye_r + Vector2(1.0, -1.2), 1.3, Color.WHITE)
        if state == "sulky":
            # Air mata lucu di bawah mata
            canvas.draw_circle(eye_l + Vector2(-1, 5), 2.8, Color("#74C0FC"))
            canvas.draw_circle(eye_r + Vector2(0, 5), 2.4, Color("#74C0FC"))

    # Hidung pink & mulut bergerak saat bicara/melompat/pusing
    var nose := head + Vector2(10, 2)
    canvas.draw_circle(nose, 2.6, nose_c)
    if mouth_open > 0.15 or state == "dizzy" or (state == "jump" and carried_fish == "none"):
        var mh := 3.5 + mouth_open * 3.5
        canvas.draw_circle(nose + Vector2(0, 4.5), mh, OUTLINE)
        canvas.draw_circle(nose + Vector2(0, 5.2), mh * 0.65, Color("#FF758F"))
    else:
        canvas.draw_arc(nose + Vector2(-3, 3.5), 3.2, 0.1, PI - 0.1, 8, OUTLINE, 2.0, true)
        canvas.draw_arc(nose + Vector2(3, 3.5), 3.2, 0.1, PI - 0.1, 8, OUTLINE, 2.0, true)

    # Kumis lentur
    canvas.draw_line(head + Vector2(-6, 3), head + Vector2(-15, 1), OUTLINE, 1.5, true)
    canvas.draw_line(head + Vector2(-6, 7), head + Vector2(-15, 8), OUTLINE, 1.5, true)
    canvas.draw_line(head + Vector2(15, 2), head + Vector2(22, 0), OUTLINE, 1.5, true)
    canvas.draw_line(head + Vector2(15, 6), head + Vector2(22, 7), OUTLINE, 1.5, true)

    # 6. Ikan di mulut Donat (Ikan Salmon merah atau Ikan Asin biru)
    if carried_fish != "none":
        draw_fish(canvas, head + Vector2(26, 6), carried_fish, 0.88, phase * 1.4)

    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _cat_leg_pos(hip: Vector2, ph: float, state: String, is_front: bool) -> Vector2:
    if state == "run":
        var sx := cos(ph) * 14.0
        var sy := minf(0.0, sin(ph)) * 9.0
        return hip + Vector2(sx, 14.0 + sy)
    elif state == "jump":
        return hip + (Vector2(13.0, 2.0) if is_front else Vector2(-13.0, 12.0))
    elif state == "crouch":
        return hip + Vector2(2.0 if is_front else -2.0, 9.0)
    elif state == "dizzy" or state == "sulky":
        return hip + (Vector2(8.0, 12.0) if is_front else Vector2(-4.0, 13.0))
    elif state == "carried":
        var kick := sin(ph * 1.6) * 6.0
        return hip + Vector2(kick, 14.0 + absf(kick) * 0.3)
    return hip + Vector2(0.0, 14.0)

static func _draw_cat_leg(canvas: Node2D, hip: Vector2, paw: Vector2, leg_col: Color, paw_col: Color) -> void:
    draw_outlined_capsule(canvas, hip, paw, leg_col, 10.5, 5.0)
    canvas.draw_circle(paw, 6.2, OUTLINE)
    canvas.draw_circle(paw, 4.2, paw_col)

static func draw_human(
    canvas: Node2D,
    bottom_pos: Vector2,
    role: String,
    phase: float,
    facing_left: bool = false,
    pose: String = "run",
    mouth_open: float = 0.0,
    held_fish: String = "none",
    draw_front_arm_only: bool = false
) -> void:
    var dir := -1.0 if facing_left else 1.0
    var bob := -absf(sin(phase)) * 6.5 if pose == "run" else (sin(phase * 1.2) * 1.5 if pose == "idle" else 0.0)
    var lean := 0.16 if pose == "run" else (0.38 if pose == "bend" else 0.0)
    var crouch_y := 12.0 if pose == "bend" else 0.0

    var shirt_c := Color("#74C0FC")
    var pants_c := Color("#3B5BDB")
    var hair_c := Color("#59372B")
    var skin_c := Color("#FFD6B0")
    var shoe_c := Color("#FFF8EE")

    if role == "merchant":
        shirt_c = Color("#2B6CB0")
        pants_c = Color("#343A40")
        hair_c = Color("#2B1D16")
        skin_c = Color("#F5C29B")
        shoe_c = Color("#212529")
    elif role == "warga":
        shirt_c = Color("#52B788")
        pants_c = Color("#7F5539")
        hair_c = Color("#6F4518")
        skin_c = Color("#FFD6B0")
        shoe_c = Color("#D9534F")

    var hip := bottom_pos + Vector2(0.0, -34.0 + bob + crouch_y)
    var shoulder := hip + Vector2(sin(lean) * 28.0 * dir, -cos(lean) * 28.0)

    # Mode khusus: hanya gambar lengan depan Kak Rina agar melingkar DI DEPAN perut Donat saat menggendong!
    if draw_front_arm_only:
        var elbow := shoulder + Vector2(16.0 * dir, 16.0)
        var hand := shoulder + Vector2(36.0 * dir, 6.0)
        draw_outlined_capsule(canvas, shoulder, elbow, shirt_c, 10.5, 4.5)
        draw_outlined_capsule(canvas, elbow, hand, shirt_c, 9.5, 4.5)
        canvas.draw_circle(hand, 6.2, OUTLINE)
        canvas.draw_circle(hand, 4.2, skin_c)
        return

    # Bayangan di trotoar
    canvas.draw_set_transform(bottom_pos + Vector2(0, 2), 0.0, Vector2(1.4, 0.35))
    canvas.draw_circle(Vector2.ZERO, 19.0, Color(0, 0, 0, 0.28))
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    # 1. Kaki 2-sendi (paha + betis menekuk di lutut saat berlari!)
    _draw_human_leg(canvas, hip + Vector2(-2 * dir, 0), phase + PI, dir, pose, pants_c.darkened(0.16), shoe_c)
    _draw_human_leg(canvas, hip + Vector2(2 * dir, 0), phase, dir, pose, pants_c, shoe_c)

    # 2. Lengan belakang (di balik tubuh)
    var back_arm_a := sin(phase) * 0.85 if pose == "run" else 0.2
    var b_elbow := shoulder + Vector2(sin(back_arm_a) * 16.0 * dir, cos(back_arm_a) * 16.0)
    var b_hand := b_elbow + Vector2(sin(back_arm_a + 0.5) * 15.0 * dir, cos(back_arm_a + 0.5) * 15.0)
    if pose == "carry":
        b_elbow = shoulder + Vector2(18.0 * dir, 4.0)
        b_hand = shoulder + Vector2(36.0 * dir, -6.0)
    elif pose == "bend":
        b_elbow = shoulder + Vector2(18.0 * dir, 14.0)
        b_hand = shoulder + Vector2(30.0 * dir, 28.0)
    draw_outlined_capsule(canvas, shoulder, b_elbow, shirt_c.darkened(0.14), 9.5, 4.5)
    draw_outlined_capsule(canvas, b_elbow, b_hand, shirt_c.darkened(0.14), 9.0, 4.5)
    canvas.draw_circle(b_hand, 5.5, OUTLINE)
    canvas.draw_circle(b_hand, 3.8, skin_c)

    # 3. Torso (kapsul rapi + celemek putih untuk Pak Pedagang)
    draw_outlined_capsule(canvas, hip + Vector2(0, -3), shoulder + Vector2(0, 4), shirt_c, 26.0, 5.5)
    if role == "merchant":
        draw_outlined_capsule(canvas, hip + Vector2(2 * dir, 2), shoulder + Vector2(2 * dir, 9), Color("#FFF8EE"), 18.0, 3.5)
    elif role == "warga":
        draw_capsule(canvas, hip + Vector2(4 * dir, -2), shoulder + Vector2(4 * dir, 5), Color("#FFF3D6"), 11.0)

    # 4. Kepala + rambut + pita/ikat kepala berkibar!
    var head := shoulder + Vector2(sin(lean) * 12.0 * dir, -19.0)
    var flutter := sin(phase * 1.4) * 5.0

    if role == "rina":
        # Pita pink berkibar & cepol rambut
        draw_outlined_capsule(canvas, head + Vector2(-14 * dir, -8), head + Vector2((-28 + flutter * 0.4) * dir, -2 + flutter), Color("#FF8FAB"), 6.5, 3.5)
        draw_outlined_capsule(canvas, head + Vector2(-14 * dir, -6), head + Vector2((-25 - flutter * 0.3) * dir, 5 + flutter), Color("#FF8FAB"), 6.0, 3.5)
        canvas.draw_circle(head + Vector2(-15 * dir, -11), 10.0, OUTLINE)
        canvas.draw_circle(head + Vector2(-15 * dir, -11), 7.5, hair_c)
        canvas.draw_circle(head + Vector2(-11 * dir, -10), 4.5, Color("#FF8FAB"))
    elif role == "merchant":
        # Ekor ikat kepala putih hachimaki berkibar!
        draw_outlined_capsule(canvas, head + Vector2(-14 * dir, -9), head + Vector2(-28 * dir, -4 + flutter), Color("#FFFFFF"), 6.0, 3.5)

    canvas.draw_circle(head, 17.5, OUTLINE)
    canvas.draw_circle(head, 14.8, skin_c)
    canvas.draw_arc(head, 14.8, PI * 0.9 if dir > 0 else -0.1, PI * 2.1 if dir > 0 else PI * 1.1, 14, hair_c, 8.5, true)
    # Poni & ikat kepala
    canvas.draw_circle(head + Vector2(3 * dir, -12), 7.0, hair_c)
    if role == "merchant":
        draw_outlined_capsule(canvas, head + Vector2(-14 * dir, -9), head + Vector2(13 * dir, -9), Color("#FFFFFF"), 6.5, 3.0)

    # Wajah (mata, pipi, mulut berbicara/teriak!)
    canvas.draw_circle(head + Vector2(7 * dir, -1), 2.7, OUTLINE)
    canvas.draw_circle(head + Vector2(7.8 * dir, -1.8), 1.0, Color.WHITE)
    canvas.draw_circle(head + Vector2(5 * dir, 5), 3.2, Color(1.0, 0.56, 0.72, 0.65))
    if pose == "run" or mouth_open > 0.15:
        var mr := 3.2 + mouth_open * 2.2
        canvas.draw_circle(head + Vector2(10 * dir, 6), mr, OUTLINE)
        canvas.draw_circle(head + Vector2(10 * dir, 6.5), mr * 0.6, Color("#FF758F"))
    else:
        canvas.draw_arc(head + Vector2(9 * dir, 5), 3.2, 0.1, PI - 0.1, 8, OUTLINE, 2.0, true)

    # 5. Lengan depan + properti (jaring ikan / keranjang / ikan yang dipegang)
    if pose == "carry":
        return # Lengan depan digambar pada pass overlay agar melingkari depan perut Donat!

    var f_arm_a := -sin(phase) * 0.85 if pose == "run" else -0.25
    var f_elbow := shoulder + Vector2(sin(f_arm_a) * 16.0 * dir, cos(f_arm_a) * 16.0)
    var f_hand := f_elbow + Vector2(sin(f_arm_a + 0.7) * 15.0 * dir, cos(f_arm_a + 0.7) * 15.0)
    if pose == "bend":
        f_elbow = shoulder + Vector2(14.0 * dir, 16.0)
        f_hand = shoulder + Vector2(26.0 * dir, 30.0)
    elif pose == "offer":
        f_elbow = shoulder + Vector2(16.0 * dir, 6.0)
        f_hand = shoulder + Vector2(32.0 * dir, 2.0)
    elif pose == "celebrate":
        f_elbow = shoulder + Vector2(14.0 * dir, -10.0)
        f_hand = shoulder + Vector2(22.0 * dir, -24.0)
    elif role == "merchant" and pose == "run":
        f_elbow = shoulder + Vector2(14.0 * dir, 2.0)
        f_hand = shoulder + Vector2(28.0 * dir, -6.0 + sin(phase) * 5.0)

    draw_outlined_capsule(canvas, shoulder, f_elbow, shirt_c, 10.0, 4.5)
    draw_outlined_capsule(canvas, f_elbow, f_hand, shirt_c, 9.2, 4.5)
    canvas.draw_circle(f_hand, 5.8, OUTLINE)
    canvas.draw_circle(f_hand, 4.0, skin_c)

    if role == "merchant" and pose == "run":
        # Jaring ikan bergoyang!
        var pole_end := f_hand + Vector2(36.0 * dir, -18.0 + cos(phase) * 4.0)
        draw_outlined_capsule(canvas, f_hand - Vector2(12.0 * dir, -6.0), pole_end, Color("#B07D56"), 5.0, 3.0)
        canvas.draw_circle(pole_end + Vector2(12.0 * dir, -4.0), 15.0, Color(0.85, 0.96, 1.0, 0.35))
        canvas.draw_arc(pole_end + Vector2(12.0 * dir, -4.0), 15.0, 0.0, TAU, 18, OUTLINE, 3.5, true)
    elif role == "warga":
        # Keranjang anyaman bergoyang di tangan!
        var bp := f_hand + Vector2(0.0, 12.0)
        canvas.draw_arc(bp + Vector2(0, -6), 9.0, PI, TAU, 10, OUTLINE, 3.0, true)
        draw_outlined_capsule(canvas, bp + Vector2(-7, 2), bp + Vector2(7, 2), Color("#D99B58"), 14.0, 4.0)

    if held_fish != "none":
        draw_fish(canvas, f_hand + Vector2(14.0 * dir, -8.0), held_fish, 0.95, phase * 1.2)

static func _draw_human_leg(canvas: Node2D, hip: Vector2, ph: float, dir: float, pose: String, pants_c: Color, shoe_c: Color) -> void:
    var hip_ang := 0.0
    var knee_bend := 0.0
    if pose == "run":
        hip_ang = sin(ph) * 0.72
        knee_bend = maxf(0.0, -cos(ph)) * 0.98
    elif pose == "bend":
        hip_ang = 0.55
        knee_bend = 0.95
    elif pose == "carry":
        hip_ang = sin(ph * 0.75) * 0.45
        knee_bend = maxf(0.0, -cos(ph * 0.75)) * 0.55

    var thigh_len := 17.0
    var shin_len := 17.0
    var knee := hip + Vector2(sin(hip_ang) * thigh_len * dir, cos(hip_ang) * thigh_len)
    var foot := knee + Vector2(sin(hip_ang - knee_bend) * shin_len * dir, cos(hip_ang - knee_bend) * shin_len)

    draw_outlined_capsule(canvas, hip, knee, pants_c, 10.5, 4.5)
    draw_outlined_capsule(canvas, knee, foot, pants_c, 9.5, 4.5)
    draw_outlined_capsule(canvas, foot, foot + Vector2(7.0 * dir, 0.0), shoe_c, 8.0, 4.0)

static func draw_fish(canvas: Node2D, pos: Vector2, kind: String, sc: float, wiggle_t: float = 0.0) -> void:
    var wag := sin(wiggle_t * 3.0) * 3.5
    canvas.draw_set_transform(pos, sin(wiggle_t * 1.5) * 0.06, Vector2(sc, sc))
    if kind == "red":
        # Ikan Salmon Merah Mahal (kepala & sirip hijau, badan merah berkilau & tutul cyan!)
        var tail := PackedVector2Array([Vector2(-20, 0), Vector2(-33, -11 + wag), Vector2(-29, 0 + wag * 0.5), Vector2(-33, 11 + wag)])
        canvas.draw_colored_polygon(tail, OUTLINE)
        var tail_i := PackedVector2Array([Vector2(-21, 0), Vector2(-30, -8 + wag), Vector2(-27, 0 + wag * 0.5), Vector2(-30, 8 + wag)])
        canvas.draw_colored_polygon(tail_i, Color("#37B24D"))
        # Sirip punggung & perut
        canvas.draw_colored_polygon(PackedVector2Array([Vector2(-8, -11), Vector2(0, -19), Vector2(7, -11)]), OUTLINE)
        canvas.draw_colored_polygon(PackedVector2Array([Vector2(-6, -11), Vector2(0, -16), Vector2(5, -11)]), Color("#37B24D"))
        # Badan merah melengkung
        draw_outlined_capsule(canvas, Vector2(-17, 0), Vector2(14, 0), Color("#EE3B2B"), 21.0, 5.0)
        draw_capsule(canvas, Vector2(-12, 6), Vector2(10, 6), Color("#FF922B"), 6.0)
        # Tutul cyan berkilau
        for sx in [-10.0, -2.0, 5.0]:
            canvas.draw_circle(Vector2(sx, -5.0), 2.3, Color("#66D9E8"))
        # Kepala hijau + mata
        canvas.draw_circle(Vector2(17, 0), 11.5, OUTLINE)
        canvas.draw_circle(Vector2(17, 0), 8.8, Color("#2F9E44"))
        canvas.draw_circle(Vector2(21, -2), 3.0, Color.WHITE)
        canvas.draw_circle(Vector2(22, -2), 1.6, OUTLINE)
    else:
        # Ikan Asin Biru Murah (ramping perak-biru!)
        var tail := PackedVector2Array([Vector2(-18, 0), Vector2(-29, -9 + wag), Vector2(-25, 0 + wag * 0.5), Vector2(-29, 9 + wag)])
        canvas.draw_colored_polygon(tail, OUTLINE)
        var tail_i := PackedVector2Array([Vector2(-19, 0), Vector2(-26, -6 + wag), Vector2(-23, 0 + wag * 0.5), Vector2(-26, 6 + wag)])
        canvas.draw_colored_polygon(tail_i, Color("#6C8EAD"))
        draw_outlined_capsule(canvas, Vector2(-15, 0), Vector2(15, 0), Color("#749DC2"), 15.0, 4.5)
        draw_capsule(canvas, Vector2(-10, 3), Vector2(12, 3), Color("#D0E6F7"), 6.0)
        for sx in [-7.0, 0.0, 6.0]:
            canvas.draw_circle(Vector2(sx, -3.0), 1.8, Color("#66D9E8"))
        canvas.draw_circle(Vector2(18, -1.5), 2.6, Color.WHITE)
        canvas.draw_circle(Vector2(18.8, -1.5), 1.4, OUTLINE)
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_biscuit(canvas: Node2D, pos: Vector2, sc: float) -> void:
    canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))
    canvas.draw_circle(Vector2.ZERO, 16.5, OUTLINE)
    canvas.draw_circle(Vector2.ZERO, 13.8, Color("#F2A649"))
    canvas.draw_circle(Vector2.ZERO, 10.8, Color("#FFD166"))
    # Emboss wajah kucing kecil di biskuit!
    canvas.draw_circle(Vector2(-3.5, -1.5), 1.5, Color("#8D5524"))
    canvas.draw_circle(Vector2(3.5, -1.5), 1.5, Color("#8D5524"))
    canvas.draw_arc(Vector2(0, 1.5), 2.8, 0.1, PI - 0.1, 6, Color("#8D5524"), 1.6, true)
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_heart(canvas: Node2D, pos: Vector2, filled: bool, sc: float = 1.0) -> void:
    var fill_c := Color("#FF4D6D") if filled else Color("#2C3454")
    canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))
    var pts := PackedVector2Array([
        Vector2(0, 17), Vector2(-18, 1), Vector2(-18, -8),
        Vector2(-10, -15), Vector2(0, -7), Vector2(10, -15),
        Vector2(18, -8), Vector2(18, 1)
    ])
    canvas.draw_colored_polygon(pts, fill_c)
    canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), OUTLINE, 3.2, true)
    if filled:
        canvas.draw_circle(Vector2(-7, -6), 3.6, Color(1, 1, 1, 0.72))
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
