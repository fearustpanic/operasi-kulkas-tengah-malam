extends Node2D

const CityBGScript = preload("res://scripts/city_market_bg.gd")
const RunnerCatScript = preload("res://scripts/runner_cat.gd")
const RunnerControlsScript = preload("res://scripts/runner_controls.gd")
const SideCutsceneScript = preload("res://scripts/side_capture_cutscene.gd")
const UiFlowScript = preload("res://scripts/ui_flow.gd")

const GROUND_Y := 565.0
const CAT_CHASE_X := 335.0
const LEVEL_GOAL_METERS := 300

var bg_node: Node2D
var cat: Node2D
var controls: CanvasLayer
var ui_flow: CanvasLayer
var hud_layer: CanvasLayer
var hud_art: Node2D

# Status Game
var game_started: bool = false
var game_over: bool = false
var phase: int = 1 # 1 = Curi Salmon di Lapak Awal, 2 = Lari Endless Dikejar!
var holding_steal: bool = false
var steal_progress: float = 0.0
var steal_duration: float = 1.45
var stall_world_x: float = 580.0

var scroll_x: float = 0.0
var run_speed: float = 340.0
var distance_m: int = 0
var level_goal_unlocked: bool = false
var anim_t: float = 0.0

# Nyawa (3 Hati = 6 setengah-hati? Kita pakai 3 Hati penuh seperti referensi, 1 hit = 1 hati!)
var max_hp: int = 3
var hp: int = 3

# 3 Jenis Koleksi (seperti wortel, sawi, kubis di referensi!)
var count_salmon: int = 0
var count_anchovy: int = 0
var count_biscuit: int = 0

# Generator Endless
var next_spawn_x: float = 950.0
var platforms: Array = []    # {x, y, w, col_idx}
var puddles: Array = []      # {x, w}
var obstacles: Array = []    # {x, y, w, h, kind, hit}
var collectibles: Array = [] # {x, y, kind, collected}

# Pengejar di belakang Donat (Kak Rina + 2 Pedagang Pasar)
var chaser_offset: float = 0.0

# Widget HUD
var lbl_salmon: Label
var lbl_anchovy: Label
var lbl_biscuit: Label
var lbl_dist: Label
var lbl_time: Label
var steal_bar_panel: Panel
var steal_bar: ProgressBar

# Popup Hasil
var result_layer: CanvasLayer
var result_title: Label
var result_desc: Label
var result_btn_retry: Button
var result_btn_next: Button

func _ready() -> void:
    SoundManager.set_panic_mode(false)
    SoundManager.play_bgm("cute")

    bg_node = CityBGScript.new()
    add_child(bg_node)

    cat = RunnerCatScript.new()
    cat.position = Vector2(270.0, GROUND_Y - 28.0)
    add_child(cat)

    controls = RunnerControlsScript.new()
    controls.connect("jump_pressed", _on_jump_input)
    controls.connect("roll_pressed", _on_roll_input)
    controls.connect("steal_changed", _on_steal_hold_changed)
    add_child(controls)

    _setup_hud()
    _setup_result_popup()

    ui_flow = UiFlowScript.new()
    ui_flow.connect("mission_ready", _on_mission_ready)
    add_child(ui_flow)

    run_speed = 330.0 if GameState.current_level == 1 else 390.0
    _generate_chunks_ahead()
    get_tree().paused = true

func _make_style(bg: Color, border: Color, radius: int = 18, bw: int = 3) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.border_width_left = bw
    sb.border_width_top = bw
    sb.border_width_right = bw
    sb.border_width_bottom = bw
    sb.corner_radius_top_left = radius
    sb.corner_radius_top_right = radius
    sb.corner_radius_bottom_left = radius
    sb.corner_radius_bottom_right = radius
    return sb

func _setup_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.layer = 15
    hud_layer.visible = false
    add_child(hud_layer)

    hud_art = Node2D.new()
    hud_art.draw.connect(_on_hud_draw)
    hud_layer.add_child(hud_art)

    # 3 Counter Item di Kanan Atas (teks putih ber-outline gelap ala referensi!)
    lbl_salmon = _make_hud_num(Vector2(800, 22))
    lbl_anchovy = _make_hud_num(Vector2(955, 22))
    lbl_biscuit = _make_hud_num(Vector2(1110, 22))

    # Jarak Lari & Waktu Real-Time Perangkat (tengah atas ringkas)
    lbl_dist = Label.new()
    lbl_dist.text = "0m"
    lbl_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_dist.position = Vector2(490, 16)
    lbl_dist.size = Vector2(220, 40)
    lbl_dist.add_theme_font_size_override("font_size", 30)
    lbl_dist.add_theme_color_override("font_color", Color("#FFE891"))
    lbl_dist.add_theme_color_override("font_outline_color", Color("#2B1B12"))
    lbl_dist.add_theme_constant_override("outline_size", 7)
    hud_layer.add_child(lbl_dist)

    lbl_time = Label.new()
    lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_time.position = Vector2(485, 52)
    lbl_time.size = Vector2(230, 26)
    lbl_time.add_theme_font_size_override("font_size", 14)
    lbl_time.add_theme_color_override("font_color", Color("#FFF3DE"))
    lbl_time.add_theme_color_override("font_outline_color", Color("#2B1B12"))
    lbl_time.add_theme_constant_override("outline_size", 4)
    hud_layer.add_child(lbl_time)

    # Bar Curi Salmon (hanya tampil saat fase 1 sedang mencuri)
    steal_bar_panel = Panel.new()
    steal_bar_panel.position = Vector2(450, 622)
    steal_bar_panel.size = Vector2(360, 44)
    steal_bar_panel.visible = false
    steal_bar_panel.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.13, 0.25, 0.90), Color("#FFE066"), 20, 3))
    hud_layer.add_child(steal_bar_panel)

    var s_lbl := Label.new()
    s_lbl.text = "CURI SALMON"
    s_lbl.position = Vector2(16, 10)
    s_lbl.add_theme_font_size_override("font_size", 14)
    s_lbl.add_theme_color_override("font_color", Color("#FFE066"))
    steal_bar_panel.add_child(s_lbl)

    steal_bar = ProgressBar.new()
    steal_bar.position = Vector2(132, 12)
    steal_bar.size = Vector2(210, 20)
    steal_bar.show_percentage = false
    steal_bar.add_theme_stylebox_override("background", _make_style(Color("#2D284A"), Color("#564E7A"), 10, 1))
    steal_bar.add_theme_stylebox_override("fill", _make_style(Color("#FF7F6B"), Color("#FFE5D9"), 10, 0))
    steal_bar_panel.add_child(steal_bar)

func _make_hud_num(pos: Vector2) -> Label:
    var l := Label.new()
    l.text = "0"
    l.position = pos
    l.size = Vector2(90, 40)
    l.add_theme_font_size_override("font_size", 28)
    l.add_theme_color_override("font_color", Color.WHITE)
    l.add_theme_color_override("font_outline_color", Color("#2B1B12"))
    l.add_theme_constant_override("outline_size", 7)
    hud_layer.add_child(l)
    return l

func _setup_result_popup() -> void:
    result_layer = CanvasLayer.new()
    result_layer.layer = 22
    result_layer.visible = false
    add_child(result_layer)

    var dim := ColorRect.new()
    dim.size = Vector2(1280, 720)
    dim.color = Color(0.08, 0.08, 0.16, 0.58)
    result_layer.add_child(dim)

    var card := Panel.new()
    card.position = Vector2(340, 175)
    card.size = Vector2(600, 340)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#FF9F4A"), 30, 5))
    result_layer.add_child(card)

    result_title = Label.new()
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_title.position = Vector2(20, 28)
    result_title.size = Vector2(560, 54)
    result_title.add_theme_font_size_override("font_size", 36)
    result_title.add_theme_color_override("font_color", Color("#E03131"))
    card.add_child(result_title)

    result_desc = Label.new()
    result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
    result_desc.position = Vector2(35, 95)
    result_desc.size = Vector2(530, 115)
    result_desc.add_theme_font_size_override("font_size", 20)
    result_desc.add_theme_color_override("font_color", Color("#3D2418"))
    card.add_child(result_desc)

    result_btn_retry = Button.new()
    result_btn_retry.text = "ULANGI LEVEL"
    result_btn_retry.position = Vector2(50, 232)
    result_btn_retry.size = Vector2(230, 66)
    _style_popup_btn(result_btn_retry, Color("#FF9F4A"), Color("#FFB36B"))
    result_btn_retry.pressed.connect(_on_retry_pressed)
    card.add_child(result_btn_retry)

    result_btn_next = Button.new()
    result_btn_next.text = "LEVEL 2 >>"
    result_btn_next.position = Vector2(320, 232)
    result_btn_next.size = Vector2(230, 66)
    _style_popup_btn(result_btn_next, Color("#69DB7C"), Color("#8CE99A"))
    result_btn_next.pressed.connect(_on_next_level_pressed)
    card.add_child(result_btn_next)

func _style_popup_btn(btn: Button, bg: Color, hover: Color) -> void:
    btn.add_theme_stylebox_override("normal", _make_style(bg, Color("#3D2418"), 24, 3))
    btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#3D2418"), 24, 3))
    btn.add_theme_color_override("font_color", Color("#2B1B12"))
    btn.add_theme_font_size_override("font_size", 21)

func _on_mission_ready() -> void:
    game_started = true
    hud_layer.visible = true
    controls.call("set_active", true)
    controls.call("set_steal_mode", true)
    get_tree().paused = false
    ui_flow.call("show_temp_instruction", "Tahan [CURI / E] untuk mencuri salmon di lapak lalu kabur!", 3.0)

func _on_jump_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_jump")

func _on_roll_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_roll")

func _on_steal_hold_changed(is_holding: bool) -> void:
    holding_steal = is_holding

func _unhandled_input(event: InputEvent) -> void:
    if not game_started or game_over:
        return
    if phase == 2:
        if event.is_action_pressed("move_up") or event.is_action_pressed("disguise"):
            cat.call("try_jump")
        elif event.is_action_pressed("move_down"):
            cat.call("try_roll")

func _process(delta: float) -> void:
    anim_t += delta
    lbl_time.text = str(bg_node.call("get_time_badge_text"))

    if not game_started or game_over:
        return

    if phase == 1:
        _process_steal_phase(delta)
    else:
        _process_chase_phase(delta)

    hud_art.queue_redraw()
    queue_redraw()

func _process_steal_phase(delta: float) -> void:
    var key_steal: bool = Input.is_action_pressed("interact") or holding_steal
    var target_x := stall_world_x - 75.0

    if key_steal:
        # Donat mengendap maju ke lapak salmon lalu mencuri!
        if cat.position.x < target_x:
            cat.position.x = move_toward(cat.position.x, target_x, 220.0 * delta)
            cat.set("is_running_anim", true)
        else:
            cat.set("is_running_anim", false)
            steal_progress += delta
            steal_bar_panel.visible = true
            steal_bar.value = (steal_progress / steal_duration) * 100.0
            if int(steal_progress * 10.0) != int((steal_progress - delta) * 10.0):
                SoundManager.play_tick()
            if steal_progress >= steal_duration:
                _start_endless_chase()
    else:
        cat.set("is_running_anim", false)
        if steal_progress > 0.0:
            steal_progress = maxf(0.0, steal_progress - delta * 1.4)
            steal_bar.value = (steal_progress / steal_duration) * 100.0
            steal_bar_panel.visible = steal_progress > 0.05

func _start_endless_chase() -> void:
    phase = 2
    steal_bar_panel.visible = false
    cat.set("has_salmon", true)
    cat.set("is_running_anim", true)
    count_salmon += 1
    lbl_salmon.text = str(count_salmon)

    controls.call("set_steal_mode", false)
    SoundManager.play_alarm()
    SoundManager.play_meow()
    SoundManager.set_panic_mode(true)
    ui_flow.call("show_temp_instruction", "MALING SALMON! [LOMPAT / Spasi] Lompat 2x  |  [GULING / S] Menunduk!", 3.0)

func _process_chase_phase(delta: float) -> void:
    # Kembalikan posisi X Donat halus ke posisi lari ideal
    cat.position.x = lerpf(cat.position.x, CAT_CHASE_X, 4.5 * delta)

    # Kecepatan perlahan bertambah seperti Subway Surfers!
    var max_spd := 640.0 if GameState.current_level == 1 else 720.0
    run_speed = minf(max_spd, run_speed + 7.5 * delta)
    scroll_x += run_speed * delta
    bg_node.call("set_scroll", scroll_x)

    distance_m = int(scroll_x / 22.0)
    lbl_dist.text = "%dm" % distance_m
    if distance_m > GameState.best_distance:
        GameState.best_distance = distance_m

    if not level_goal_unlocked and distance_m >= LEVEL_GOAL_METERS and GameState.current_level < GameState.max_level:
        level_goal_unlocked = true
        SoundManager.play_victory()
        ui_flow.call("show_temp_instruction", "300m TERCAPAI! Level 2 terbuka ? Terus lari kejar rekor!", 3.0)

    # Pengejar mendekat secara dramatis sesuai sisa nyawa hati
    var desired_offset := float(max_hp - hp) * 46.0
    chaser_offset = lerpf(chaser_offset, desired_offset, 4.0 * delta)

    # Fisika vertikal Donat + Pendaratan Platform Satu Arah (One-Way)
    var prev_bottom: float = cat.position.y + 28.0
    var vy: float = float(cat.get("vel_y"))
    vy += 1750.0 * delta
    cat.set("vel_y", vy)
    cat.position.y += vy * delta
    var curr_bottom: float = cat.position.y + 28.0
    var cat_world_x: float = scroll_x + cat.position.x
    var landed := false

    if vy >= 0.0:
        for p_item in platforms:
            var p: Dictionary = p_item
            var px: float = float(p["x"])
            var py: float = float(p["y"])
            var pw: float = float(p["w"])
            if cat_world_x > px - 18.0 and cat_world_x < px + pw + 18.0:
                if prev_bottom <= py + 14.0 and curr_bottom >= py:
                    cat.call("land_on", py - 28.0)
                    landed = true
                    break

    if not landed and curr_bottom >= GROUND_Y:
        if _is_over_puddle(cat_world_x):
            # Tercebur genangan air! Memantul naik sambil kehilangan 1 hati
            cat.set("vel_y", -520.0)
            cat.set("is_grounded", false)
            cat.set("jumps_left", 1)
            _damage_cat()
        else:
            cat.call("land_on", GROUND_Y - 28.0)
            landed = true

    if not landed and cat.position.y + 28.0 < GROUND_Y - 2.0:
        cat.set("is_grounded", false)

    # Cek tabrakan rintangan & ambil koleksi
    var cat_box: Rect2 = cat.call("get_hitbox")
    var world_cat_box := Rect2(cat_box.position + Vector2(scroll_x, 0.0), cat_box.size)

    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        if bool(ob["hit"]):
            continue
        var ob_rect := Rect2(Vector2(float(ob["x"]), float(ob["y"])), Vector2(float(ob["w"]), float(ob["h"])))
        if world_cat_box.intersects(ob_rect):
            ob["hit"] = true
            _damage_cat()

    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var c_pos := Vector2(float(col["x"]) - scroll_x, float(col["y"]))
        if c_pos.distance_to(cat.position) < 42.0:
            col["collected"] = true
            SoundManager.play_coin()
            var k: String = str(col["kind"])
            if k == "salmon":
                count_salmon += 1
                lbl_salmon.text = str(count_salmon)
            elif k == "anchovy":
                count_anchovy += 1
                lbl_anchovy.text = str(count_anchovy)
            else:
                count_biscuit += 1
                lbl_biscuit.text = str(count_biscuit)

    _generate_chunks_ahead()
    _cleanup_passed_objects()

func _is_over_puddle(wx: float) -> bool:
    for pd_item in puddles:
        var pd: Dictionary = pd_item
        var px: float = float(pd["x"])
        var pw: float = float(pd["w"])
        if wx > px + 14.0 and wx < px + pw - 14.0:
            return true
    return false

func _damage_cat() -> void:
    if game_over or float(cat.get("invuln_timer")) > 0.0:
        return
    hp -= 1
    cat.call("trigger_hurt")
    if hp <= 0:
        _trigger_caught_cutscene()

func _trigger_caught_cutscene() -> void:
    game_over = true
    SoundManager.set_panic_mode(false)
    controls.call("set_active", false)
    cat.set("is_running_anim", false)
    cat.position.y = minf(cat.position.y, GROUND_Y - 28.0)

    var cut := SideCutsceneScript.new()
    add_child(cut)
    cut.connect("cutscene_finished", _show_game_over_popup)
    cut.call("start_sequence", 120.0 + chaser_offset, cat, GROUND_Y)

func _show_game_over_popup() -> void:
    result_title.text = "MASUK KANDANG!"
    result_desc.text = "Kak Rina berhasil menangkap & menggendong Donat ke kandang!\n\nJarak: %dm  (Rekor: %dm)\nSalmon: %d  |  Ikan Teri: %d  |  Biskuit: %d" % [
        distance_m, GameState.best_distance, count_salmon, count_anchovy, count_biscuit
    ]

    var can_next: bool = (GameState.current_level < GameState.max_level) and (level_goal_unlocked or distance_m >= LEVEL_GOAL_METERS)
    result_btn_next.visible = can_next
    if can_next:
        result_btn_retry.position.x = 50
    else:
        result_btn_retry.position.x = 185
    result_layer.visible = true

func _on_retry_pressed() -> void:
    SoundManager.stop_dialog()
    GameState.skip_title_once = true
    get_tree().paused = false
    get_tree().reload_current_scene()

func _on_next_level_pressed() -> void:
    SoundManager.stop_dialog()
    GameState.current_level += 1
    GameState.skip_title_once = true
    get_tree().paused = false
    get_tree().reload_current_scene()

func _generate_chunks_ahead() -> void:
    var target_x := scroll_x + 2100.0
    while next_spawn_x < target_x:
        var pattern := randi() % 5
        var x0 := next_spawn_x

        if pattern == 0:
            # Genangan air pasar + platform tenda di atasnya + jejeran ikan!
            puddles.append({"x": x0 + 60.0, "w": 175.0})
            platforms.append({"x": x0 + 85.0, "y": 430.0, "w": 170.0, "col_idx": 0})
            for i in range(4):
                collectibles.append({"x": x0 + 100.0 + float(i) * 44.0, "y": 382.0, "kind": "anchovy", "collected": false})
            next_spawn_x += 430.0

        elif pattern == 1:
            # Peti kayu pasar (lompat!) + lengkungan potongan salmon di udara
            obstacles.append({"x": x0 + 90.0, "y": GROUND_Y - 56.0, "w": 56.0, "h": 56.0, "kind": "crate", "hit": false})
            for i in range(5):
                var arc_y := GROUND_Y - 95.0 - sin(float(i) / 4.0 * PI) * 85.0
                collectibles.append({"x": x0 + 40.0 + float(i) * 44.0, "y": arc_y, "kind": "salmon", "collected": false})
            next_spawn_x += 380.0

        elif pattern == 2:
            # Papan gantung pasar (harus GULING di bawahnya!) + biskuit di lantai
            obstacles.append({"x": x0 + 95.0, "y": GROUND_Y - 125.0, "w": 96.0, "h": 76.0, "kind": "sign", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 95.0 + float(i) * 44.0, "y": GROUND_Y - 22.0, "kind": "biscuit", "collected": false})
            next_spawn_x += 390.0

        elif pattern == 3:
            # 2 Platform bertingkat (ala Sheep Jumpy!) + banyak koleksi
            platforms.append({"x": x0 + 40.0, "y": 445.0, "w": 160.0, "col_idx": 1})
            platforms.append({"x": x0 + 250.0, "y": 340.0, "w": 170.0, "col_idx": 2})
            obstacles.append({"x": x0 + 275.0, "y": GROUND_Y - 54.0, "w": 58.0, "h": 54.0, "kind": "basket", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 68.0 + float(i) * 46.0, "y": 398.0, "kind": "biscuit", "collected": false})
            for i in range(3):
                collectibles.append({"x": x0 + 280.0 + float(i) * 46.0, "y": 292.0, "kind": "salmon", "collected": false})
            next_spawn_x += 520.0

        else:
            # Kombo cepat: Keranjang ikan -> Genangan air -> Platform rendah
            obstacles.append({"x": x0 + 50.0, "y": GROUND_Y - 52.0, "w": 56.0, "h": 52.0, "kind": "basket", "hit": false})
            puddles.append({"x": x0 + 215.0, "w": 145.0})
            platforms.append({"x": x0 + 245.0, "y": 440.0, "w": 135.0, "col_idx": 3})
            for i in range(3):
                collectibles.append({"x": x0 + 265.0 + float(i) * 44.0, "y": 392.0, "kind": "anchovy", "collected": false})
            next_spawn_x += 480.0

func _cleanup_passed_objects() -> void:
    var cut_x := scroll_x - 320.0
    platforms = platforms.filter(func(p: Dictionary) -> bool: return float(p["x"]) + float(p["w"]) > cut_x)
    puddles = puddles.filter(func(p: Dictionary) -> bool: return float(p["x"]) + float(p["w"]) > cut_x)
    obstacles = obstacles.filter(func(o: Dictionary) -> bool: return float(o["x"]) + float(o["w"]) > cut_x)
    collectibles = collectibles.filter(func(c: Dictionary) -> bool: return (not bool(c["collected"])) and float(c["x"]) > cut_x)

func _draw() -> void:
    var outline := Color("#2B1B12")

    # 1. Gambar Tanah & Trotoar Pasar (dengan tekstur batu & tulang ikan lucu di bawah ala referensi!)
    _draw_market_ground(outline)

    # 2. Gambar Lapak Ikan Salmon Awal (tetap ikut bergeser ke kiri saat fase lari!)
    var stall_sx := stall_world_x - scroll_x
    if stall_sx > -260.0 and stall_sx < 1400.0:
        _draw_starting_salmon_stall(stall_sx, outline)

    # 3. Gambar Platform Atap Tenda Pasar Bertingkat
    var plat_tops := [Color("#FF7B7B"), Color("#74C0FC"), Color("#FFD43B"), Color("#8CE99A")]
    for p_item in platforms:
        var p: Dictionary = p_item
        var sx: float = float(p["x"]) - scroll_x
        var sy: float = float(p["y"])
        var sw: float = float(p["w"])
        if sx + sw < -40.0 or sx > 1320.0:
            continue
        # Badan kayu + atap empuk bergelombang warna-warni
        draw_rect(Rect2(Vector2(sx + 6, sy + 12), Vector2(sw - 12, 26)), Color("#9C6644"), true)
        draw_rect(Rect2(Vector2(sx + 6, sy + 12), Vector2(sw - 12, 26)), outline, false, 3.0)
        var top_col: Color = plat_tops[int(p["col_idx"]) % plat_tops.size()]
        draw_rect(Rect2(Vector2(sx, sy), Vector2(sw, 16)), top_col, true)
        draw_rect(Rect2(Vector2(sx, sy), Vector2(sw, 16)), outline, false, 3.0)
        for bx in range(int(sx + 10), int(sx + sw - 8), 22):
            draw_circle(Vector2(bx, sy + 16), 8.0, top_col)

    # 4. Gambar Rintangan (Peti Kayu, Keranjang Ikan, Papan Gantung)
    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        var ox: float = float(ob["x"]) - scroll_x
        var oy: float = float(ob["y"])
        var ow: float = float(ob["w"])
        var oh: float = float(ob["h"])
        if ox + ow < -40.0 or ox > 1320.0:
            continue
        var kind: String = str(ob["kind"])
        if kind == "crate":
            draw_rect(Rect2(Vector2(ox, oy), Vector2(ow, oh)), Color("#B07D56"), true)
            draw_rect(Rect2(Vector2(ox, oy), Vector2(ow, oh)), outline, false, 3.5)
            draw_line(Vector2(ox + 5, oy + 5), Vector2(ox + ow - 5, oy + oh - 5), Color("#7F5539"), 4.0)
            draw_line(Vector2(ox + ow - 5, oy + 5), Vector2(ox + 5, oy + oh - 5), Color("#7F5539"), 4.0)
        elif kind == "basket":
            draw_rect(Rect2(Vector2(ox, oy + 12), Vector2(ow, oh - 12)), Color("#E6B87A"), true)
            draw_rect(Rect2(Vector2(ox, oy + 12), Vector2(ow, oh - 12)), outline, false, 3.0)
            draw_circle(Vector2(ox + ow * 0.35, oy + 10), 10.0, Color("#74C0FC"))
            draw_circle(Vector2(ox + ow * 0.68, oy + 12), 10.0, Color("#A5D8FF"))
        else:
            # Papan gantung pasar (ada celah di bawahnya untuk GULING!)
            draw_line(Vector2(ox + 16, 0), Vector2(ox + 16, oy), Color("#3D2418"), 4.0)
            draw_line(Vector2(ox + ow - 16, 0), Vector2(ox + ow - 16, oy), Color("#3D2418"), 4.0)
            draw_rect(Rect2(Vector2(ox, oy), Vector2(ow, oh)), Color("#FF8FAB"), true)
            draw_rect(Rect2(Vector2(ox, oy), Vector2(ow, oh)), outline, false, 3.5)
            draw_rect(Rect2(Vector2(ox + 10, oy + 12), Vector2(ow - 20, oh - 24)), Color("#FFF0F6"), true)

    # 5. Gambar 3 Jenis Item Koleksi Mengambang Berkilau
    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var cx: float = float(col["x"]) - scroll_x
        if cx < -40.0 or cx > 1320.0:
            continue
        var cy: float = float(col["y"]) + sin(anim_t * 5.0 + float(col["x"]) * 0.02) * 5.0
        _draw_collectible_icon(self, Vector2(cx, cy), str(col["kind"]), 1.0)

    # 6. Gambar Para Pengejar (Kak Rina + 2 Pedagang Pasar) di belakang Donat!
    if phase == 2 and not game_over:
        _draw_chaser_crowd(outline)

func _draw_market_ground(outline: Color) -> void:
    # Potongan tanah utama
    draw_rect(Rect2(Vector2(0, GROUND_Y), Vector2(1280, 720.0 - GROUND_Y)), Color("#8D5B3E"), true)
    # Permukaan trotoar / batu pasar terang
    draw_rect(Rect2(Vector2(0, GROUND_Y), Vector2(1280, 20)), Color("#D8C3A5"), true)
    draw_line(Vector2(0, GROUND_Y), Vector2(1280, GROUND_Y), outline, 4.0)
    draw_line(Vector2(0, GROUND_Y + 20), Vector2(1280, GROUND_Y + 20), outline, 2.5)

    # Detail tulang ikan & batu bata lucu di lapisan bawah tanah (terinspirasi referensi!)
    var tile_w := 260.0
    var base_x := -fposmod(scroll_x, tile_w)
    for i in range(-1, 7):
        var tx := base_x + float(i) * tile_w
        # Garis blok trotoar
        draw_line(Vector2(tx, GROUND_Y), Vector2(tx, GROUND_Y + 20), outline, 2.0)
        draw_line(Vector2(tx + 130, GROUND_Y), Vector2(tx + 130, GROUND_Y + 20), outline, 2.0)
        # Ornamen tulang ikan fosil lucu di tanah bawah
        var fy := GROUND_Y + 75.0
        draw_line(Vector2(tx + 55, fy), Vector2(tx + 125, fy), Color("#C9966B"), 4.0, true)
        for rx in [70.0, 86.0, 102.0]:
            draw_line(Vector2(tx + rx, fy - 12), Vector2(tx + rx, fy + 12), Color("#C9966B"), 3.0, true)
        draw_circle(Vector2(tx + 190, GROUND_Y + 95), 10.0, Color("#734830"))
        draw_circle(Vector2(tx + 215, GROUND_Y + 62), 6.0, Color("#734830"))

    # Gambar Genangan Air / Saluran Pasar berwarna biru tosca berkilau
    for pd_item in puddles:
        var pd: Dictionary = pd_item
        var px: float = float(pd["x"]) - scroll_x
        var pw: float = float(pd["w"])
        if px + pw < -40.0 or px > 1320.0:
            continue
        draw_rect(Rect2(Vector2(px, GROUND_Y - 2), Vector2(pw, 160)), Color("#2EC4B6"), true)
        draw_rect(Rect2(Vector2(px, GROUND_Y + 14), Vector2(pw, 145)), Color("#20A498"), true)
        # Gelombang permukaan air bergerak
        for wx in range(int(px + 10), int(px + pw - 10), 24):
            var wy := GROUND_Y + 6.0 + sin(anim_t * 6.0 + float(wx) * 0.08) * 3.0
            draw_circle(Vector2(wx, wy), 8.0, Color("#CBF3F0"))
        draw_line(Vector2(px, GROUND_Y), Vector2(px, 720), outline, 3.5)
        draw_line(Vector2(px + pw, GROUND_Y), Vector2(px + pw, 720), outline, 3.5)

func _draw_starting_salmon_stall(sx: float, outline: Color) -> void:
    # Tiang & Meja Lapak Ikan Segar
    draw_line(Vector2(sx - 85, 360), Vector2(sx - 85, GROUND_Y), outline, 7.0)
    draw_line(Vector2(sx + 85, 360), Vector2(sx + 85, GROUND_Y), outline, 7.0)
    draw_rect(Rect2(Vector2(sx - 92, 470), Vector2(184, GROUND_Y - 470)), Color("#C68B59"), true)
    draw_rect(Rect2(Vector2(sx - 92, 470), Vector2(184, GROUND_Y - 470)), outline, false, 3.5)

    # Atap tenda merah-putih khas lapak ikan
    for i in range(6):
        var col := Color("#FF6B6B") if (i % 2 == 0) else Color("#FFF8EE")
        draw_rect(Rect2(Vector2(sx - 96 + float(i) * 32, 345), Vector2(32, 34)), col, true)
    draw_rect(Rect2(Vector2(sx - 96, 345), Vector2(192, 34)), outline, false, 3.5)

    # Bak es & Salmon raksasa berkilau (hilang setelah dicuri!)
    draw_rect(Rect2(Vector2(sx - 72, 452), Vector2(144, 22)), Color("#D0EBFF"), true)
    draw_rect(Rect2(Vector2(sx - 72, 452), Vector2(144, 22)), outline, false, 2.5)
    if phase == 1:
        var pulse := 1.0 + sin(anim_t * 6.0) * 0.1
        draw_circle(Vector2(sx, 444), 34.0 * pulse, Color(1.0, 0.90, 0.45, 0.32))
        _draw_collectible_icon(self, Vector2(sx, 444), "salmon", 1.5)

func _draw_chaser_crowd(outline: Color) -> void:
    var run_bob := absf(sin(anim_t * 14.0)) * 9.0
    var base_x := 115.0 + chaser_offset

    # 1. Pedagang Pasar 1 (bawa jaring ikan!)
    _draw_runner_person(Vector2(base_x - 68.0, GROUND_Y - 34.0 - run_bob), Color("#F4A261"), Color("#4A2C2A"), true, outline)
    # 2. Pedagang Pasar 2 (topi caping/celemek hijau)
    _draw_runner_person(Vector2(base_x - 22.0, GROUND_Y - 34.0 - absf(cos(anim_t * 14.0)) * 9.0), Color("#52B788"), Color("#2B2D42"), false, outline)
    # 3. Kak Rina di baris paling depan mengejar Donat!
    _draw_runner_person(Vector2(base_x + 34.0, GROUND_Y - 34.0 - run_bob), Color("#74C0FC"), Color("#4A2C2A"), false, outline, true)

func _draw_runner_person(pos: Vector2, shirt: Color, hair: Color, has_net: bool, outline: Color, is_rina: bool = false) -> void:
    var sw := sin(anim_t * 16.0) * 14.0
    draw_line(pos + Vector2(-3, 12), pos + Vector2(-5 + sw, 34), outline, 10.0, true)
    draw_line(pos + Vector2(5, 12), pos + Vector2(5 - sw, 34), outline, 10.0, true)
    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), shirt, true)
    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), outline, false, 3.0)

    var head := pos + Vector2(3, -40)
    if is_rina:
        draw_circle(head + Vector2(-16, -4), 8.5, hair)
        draw_circle(head + Vector2(-11, -8), 4.5, Color("#FF8FAB"))
    draw_circle(head, 16.0, outline)
    draw_circle(head, 13.5, Color("#FFD6B0"))
    draw_arc(head, 14.0, PI * 0.8, PI * 2.0, 12, hair, 7.0)
    draw_circle(head + Vector2(7, -2), 2.4, outline)

    # Tangan terangkat mengejar
    var arm_end := pos + Vector2(24, -18 - sin(anim_t * 16.0) * 6.0)
    draw_line(pos + Vector2(4, -12), arm_end, outline, 9.0, true)
    draw_line(pos + Vector2(4, -12), arm_end, shirt, 6.0, true)
    if has_net:
        draw_line(arm_end, arm_end + Vector2(26, -18), Color("#6B4C3B"), 4.0)
        draw_arc(arm_end + Vector2(32, -22), 12.0, 0.0, TAU, 14, Color("#FFF8EE"), 2.5)

func _on_hud_draw() -> void:
    # 1. Gambar 3 Ikon Hati di Kiri Atas (gaya Sheep Jumpy!)
    for i in range(max_hp):
        var hx := 56.0 + float(i) * 58.0
        var hy := 42.0
        var full := i < hp
        _draw_heart(hud_art, Vector2(hx, hy), full)

    # 2. Gambar 3 Ikon Koleksi di Kanan Atas (sebelah kiri tiap angka)
    _draw_collectible_icon(hud_art, Vector2(768, 42), "salmon", 1.15)
    _draw_collectible_icon(hud_art, Vector2(922, 42), "anchovy", 1.15)
    _draw_collectible_icon(hud_art, Vector2(1078, 42), "biscuit", 1.15)

func _draw_heart(canvas: Node2D, pos: Vector2, filled: bool) -> void:
    var outline := Color("#2B1B12")
    var fill_col := Color("#FF5C77") if filled else Color("#283655")
    var pts := PackedVector2Array([
        pos + Vector2(0, 18), pos + Vector2(-19, 1), pos + Vector2(-19, -9),
        pos + Vector2(-10, -16), pos + Vector2(0, -8), pos + Vector2(10, -16),
        pos + Vector2(19, -9), pos + Vector2(19, 1)
    ])
    canvas.draw_colored_polygon(pts, fill_col)
    canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), outline, 3.2, true)
    if filled:
        canvas.draw_circle(pos + Vector2(-8, -7), 3.5, Color(1, 1, 1, 0.72))

func _draw_collectible_icon(canvas: Node2D, pos: Vector2, kind: String, sc: float) -> void:
    var outline := Color("#2B1B12")
    canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))
    if kind == "salmon":
        var p := PackedVector2Array([Vector2(-16, -7), Vector2(14, -10), Vector2(19, 0), Vector2(14, 10), Vector2(-16, 7)])
        canvas.draw_colored_polygon(p, Color("#FF7F6B"))
        canvas.draw_polyline(p + PackedVector2Array([p[0]]), outline, 2.5, true)
        canvas.draw_line(Vector2(-6, -6), Vector2(-6, 6), Color("#FFF0E6"), 2.5)
        canvas.draw_line(Vector2(4, -7), Vector2(4, 7), Color("#FFF0E6"), 2.5)
    elif kind == "anchovy":
        var tail := PackedVector2Array([Vector2(-18, -8), Vector2(-9, 0), Vector2(-18, 8)])
        canvas.draw_colored_polygon(tail, Color("#4EA8DE"))
        canvas.draw_circle(Vector2(2, 0), 11.0, outline)
        canvas.draw_circle(Vector2(2, 0), 8.8, Color("#74C0FC"))
        canvas.draw_circle(Vector2(7, -2), 2.0, outline)
    else:
        # Biskuit ikan/kucing warna keemasan
        canvas.draw_circle(Vector2(0, 0), 13.0, outline)
        canvas.draw_circle(Vector2(0, 0), 10.5, Color("#FFD43B"))
        canvas.draw_circle(Vector2(-4, -3), 2.0, Color("#B07D56"))
        canvas.draw_circle(Vector2(4, -2), 2.0, Color("#B07D56"))
        canvas.draw_circle(Vector2(0, 4), 2.0, Color("#B07D56"))
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
