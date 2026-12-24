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

var game_started: bool = false
var game_over: bool = false
var phase: int = 1
var holding_steal: bool = false
var steal_progress: float = 0.0
var steal_duration: float = 0.95
var stall_world_x: float = 550.0

var scroll_x: float = 0.0
var run_speed: float = 340.0
var distance_m: int = 0
var level_goal_unlocked: bool = false
var anim_t: float = 0.0

var max_hp: int = 3
var hp: int = 3

var count_salmon: int = 0
var count_anchovy: int = 0
var count_biscuit: int = 0

var next_spawn_x: float = 920.0
var platforms: Array = []
var puddles: Array = []
var obstacles: Array = []
var collectibles: Array = []

var chaser_offset: float = 0.0

var lbl_salmon: Label
var lbl_anchovy: Label
var lbl_biscuit: Label
var lbl_dist: Label
var lbl_time: Label
var steal_bar_panel: Panel
var steal_bar: ProgressBar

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
    cat.position = Vector2(260.0, GROUND_Y - 28.0)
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

    run_speed = 335.0 if GameState.current_level == 1 else 395.0
    _generate_chunks_ahead()
    get_tree().paused = true

func _make_style(bg: Color, border: Color, radius: int = 24, bw: int = 3) -> StyleBoxFlat:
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

    lbl_salmon = _make_hud_num(Vector2(800, 22))
    lbl_anchovy = _make_hud_num(Vector2(955, 22))
    lbl_biscuit = _make_hud_num(Vector2(1110, 22))

    lbl_dist = Label.new()
    lbl_dist.text = "0m"
    lbl_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_dist.position = Vector2(490, 14)
    lbl_dist.size = Vector2(220, 40)
    lbl_dist.add_theme_font_size_override("font_size", 30)
    lbl_dist.add_theme_color_override("font_color", Color("#FFE891"))
    lbl_dist.add_theme_color_override("font_outline_color", Color("#24150E"))
    lbl_dist.add_theme_constant_override("outline_size", 7)
    hud_layer.add_child(lbl_dist)

    lbl_time = Label.new()
    lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_time.position = Vector2(485, 50)
    lbl_time.size = Vector2(230, 26)
    lbl_time.add_theme_font_size_override("font_size", 14)
    lbl_time.add_theme_color_override("font_color", Color("#FFF3DE"))
    lbl_time.add_theme_color_override("font_outline_color", Color("#24150E"))
    lbl_time.add_theme_constant_override("outline_size", 4)
    hud_layer.add_child(lbl_time)

    steal_bar_panel = Panel.new()
    steal_bar_panel.position = Vector2(450, 622)
    steal_bar_panel.size = Vector2(360, 44)
    steal_bar_panel.visible = false
    steal_bar_panel.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.13, 0.25, 0.90), Color("#FFE066"), 22, 3))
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
    l.add_theme_color_override("font_outline_color", Color("#24150E"))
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

    # Kartu lebih lega agar teks skor dan tombol tidak pernah bertumpuk!
    var card := Panel.new()
    card.position = Vector2(330, 150)
    card.size = Vector2(620, 395)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#FF9F4A"), 36, 5))
    result_layer.add_child(card)

    result_title = Label.new()
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_title.position = Vector2(20, 26)
    result_title.size = Vector2(580, 52)
    result_title.add_theme_font_size_override("font_size", 36)
    result_title.add_theme_color_override("font_color", Color("#E03131"))
    card.add_child(result_title)

    result_desc = Label.new()
    result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
    result_desc.position = Vector2(35, 92)
    result_desc.size = Vector2(550, 165)
    result_desc.add_theme_font_size_override("font_size", 20)
    result_desc.add_theme_color_override("font_color", Color("#3D2418"))
    card.add_child(result_desc)

    result_btn_retry = Button.new()
    result_btn_retry.text = "ULANGI LEVEL"
    result_btn_retry.position = Vector2(60, 290)
    result_btn_retry.size = Vector2(230, 68)
    _style_popup_btn(result_btn_retry, Color("#FF9F4A"), Color("#FFB36B"))
    result_btn_retry.pressed.connect(_on_retry_pressed)
    card.add_child(result_btn_retry)

    result_btn_next = Button.new()
    result_btn_next.text = "LEVEL 2 >>"
    result_btn_next.position = Vector2(330, 290)
    result_btn_next.size = Vector2(230, 68)
    _style_popup_btn(result_btn_next, Color("#69DB7C"), Color("#8CE99A"))
    result_btn_next.pressed.connect(_on_next_level_pressed)
    card.add_child(result_btn_next)

func _style_popup_btn(btn: Button, bg: Color, hover: Color) -> void:
    btn.add_theme_stylebox_override("normal", _make_style(bg, Color("#3D2418"), 30, 3))
    btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#3D2418"), 30, 3))
    btn.add_theme_color_override("font_color", Color("#2B1B12"))
    btn.add_theme_font_size_override("font_size", 21)

func _on_mission_ready() -> void:
    game_started = true
    hud_layer.visible = true
    controls.call("set_active", true)
    controls.call("set_steal_mode", true)
    get_tree().paused = false
    ui_flow.call("show_temp_instruction", "Tahan [CURI / E / Spasi] untuk curi salmon lalu kabur tanpa henti!", 3.0)

func _on_jump_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_jump")

func _on_roll_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_roll", true)

func _on_steal_hold_changed(is_holding: bool) -> void:
    holding_steal = is_holding

func _input(event: InputEvent) -> void:
    if not game_started or game_over:
        return
    if event is InputEventKey:
        var ke := event as InputEventKey
        if not ke.pressed or ke.echo:
            return
        if phase == 2:
            # Panah Atas / W -> LOMPAT (bisa double jump!)
            if ke.keycode == KEY_UP or ke.keycode == KEY_W:
                cat.call("try_jump")
            # Spasi -> BERGULING jadi bola kucing!
            elif ke.keycode == KEY_SPACE:
                cat.call("try_roll", false)
            # Panah Bawah / S -> TURUN dari tenda & BERGULING!
            elif ke.keycode == KEY_DOWN or ke.keycode == KEY_S:
                cat.call("try_roll", true)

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
    var key_steal: bool = holding_steal or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER)
    var target_x := stall_world_x - 72.0

    # Donat langsung mengendap-lari kecil mendekati lapak secara otomatis agar terasa hidup
    if cat.position.x < target_x:
        var approach_spd := 250.0 if key_steal else 95.0
        cat.position.x = move_toward(cat.position.x, target_x, approach_spd * delta)
        cat.set("is_running_anim", true)
    else:
        cat.set("is_running_anim", false)

    if key_steal and cat.position.x >= target_x - 16.0:
        steal_progress += delta
        steal_bar_panel.visible = true
        steal_bar.value = (steal_progress / steal_duration) * 100.0
        if int(steal_progress * 10.0) != int((steal_progress - delta) * 10.0):
            SoundManager.play_tick()
        if steal_progress >= steal_duration:
            _start_endless_chase()
    elif steal_progress > 0.0:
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
    ui_flow.call("show_temp_instruction", "KABUR! [Panah Atas/W] Lompat 2x  |  [Spasi/Panah Bawah] Berguling!", 3.0)

func _process_chase_phase(delta: float) -> void:
    cat.position.x = lerpf(cat.position.x, CAT_CHASE_X, 4.5 * delta)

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
        ui_flow.call("show_temp_instruction", "300m TERCAPAI! Level 2 terbuka - terus lari kejar rekor!", 3.0)

    var desired_offset := float(max_hp - hp) * 46.0
    chaser_offset = lerpf(chaser_offset, desired_offset, 4.0 * delta)

    var prev_bottom: float = cat.position.y + 28.0
    var vy: float = float(cat.get("vel_y"))
    vy += 1750.0 * delta
    cat.set("vel_y", vy)
    cat.position.y += vy * delta
    var curr_bottom: float = cat.position.y + 28.0
    var cat_world_x: float = scroll_x + cat.position.x
    var landed := false
    var allow_platform: bool = float(cat.get("pass_through_timer")) <= 0.0

    if vy >= 0.0 and allow_platform:
        for p_item in platforms:
            var p: Dictionary = p_item
            var px: float = float(p["x"])
            var py: float = float(p["y"])
            var pw: float = float(p["w"])
            if cat_world_x > px - 18.0 and cat_world_x < px + pw + 18.0:
                if prev_bottom <= py + 15.0 and curr_bottom >= py:
                    cat.call("land_on", py - 28.0)
                    landed = true
                    break

    if not landed and curr_bottom >= GROUND_Y:
        if _is_over_puddle(cat_world_x):
            cat.set("vel_y", -530.0)
            cat.set("is_grounded", false)
            cat.set("jumps_left", 1)
            _damage_cat()
        else:
            cat.call("land_on", GROUND_Y - 28.0)
            landed = true

    if not landed and cat.position.y + 28.0 < GROUND_Y - 2.0:
        cat.set("is_grounded", false)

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
        if c_pos.distance_to(cat.position) < 44.0:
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
    result_desc.text = "Kak Rina berhasil menangkap & menggendong Donat ke kandang!\n\nJarak: %dm  |  Rekor: %dm\nSalmon: %d   |   Ikan Teri: %d   |   Biskuit: %d" % [
        distance_m, GameState.best_distance, count_salmon, count_anchovy, count_biscuit
    ]

    var can_next: bool = (GameState.current_level < GameState.max_level) and (level_goal_unlocked or distance_m >= LEVEL_GOAL_METERS)
    result_btn_next.visible = can_next
    result_btn_retry.position.x = 60 if can_next else 195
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
            # Genangan cuci ikan + atap tenda empuk di atasnya + ikan teri
            puddles.append({"x": x0 + 60.0, "w": 170.0})
            platforms.append({"x": x0 + 85.0, "y": 430.0, "w": 175.0, "col_idx": 0})
            for i in range(4):
                collectibles.append({"x": x0 + 102.0 + float(i) * 44.0, "y": 382.0, "kind": "anchovy", "collected": false})
            next_spawn_x += 435.0

        elif pattern == 1:
            # Keranjang bundar Semangka & Jeruk Pasar (lompat!)
            obstacles.append({"x": x0 + 85.0, "y": GROUND_Y - 56.0, "w": 66.0, "h": 56.0, "kind": "watermelon", "hit": false})
            for i in range(5):
                var arc_y := GROUND_Y - 96.0 - sin(float(i) / 4.0 * PI) * 85.0
                collectibles.append({"x": x0 + 38.0 + float(i) * 44.0, "y": arc_y, "kind": "salmon", "collected": false})
            next_spawn_x += 385.0

        elif pattern == 2:
            # Lampion & Ikan Asin Gantung di atas (harus BERGULING dengan Spasi / Panah Bawah!)
            obstacles.append({"x": x0 + 90.0, "y": GROUND_Y - 126.0, "w": 108.0, "h": 76.0, "kind": "lanterns", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 95.0 + float(i) * 44.0, "y": GROUND_Y - 22.0, "kind": "biscuit", "collected": false})
            next_spawn_x += 400.0

        elif pattern == 3:
            # 2 Platform tenda bulat bertingkat + Tumpukan Karung Beras Gembung
            platforms.append({"x": x0 + 40.0, "y": 445.0, "w": 165.0, "col_idx": 1})
            platforms.append({"x": x0 + 250.0, "y": 340.0, "w": 175.0, "col_idx": 2})
            obstacles.append({"x": x0 + 275.0, "y": GROUND_Y - 56.0, "w": 72.0, "h": 56.0, "kind": "rice_sacks", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 68.0 + float(i) * 46.0, "y": 398.0, "kind": "biscuit", "collected": false})
            for i in range(3):
                collectibles.append({"x": x0 + 280.0 + float(i) * 46.0, "y": 292.0, "kind": "salmon", "collected": false})
            next_spawn_x += 530.0

        else:
            # Ember Ikan Segar -> Genangan Air -> Platform tenda
            obstacles.append({"x": x0 + 50.0, "y": GROUND_Y - 52.0, "w": 56.0, "h": 52.0, "kind": "fish_bucket", "hit": false})
            puddles.append({"x": x0 + 215.0, "w": 145.0})
            platforms.append({"x": x0 + 245.0, "y": 440.0, "w": 145.0, "col_idx": 3})
            for i in range(3):
                collectibles.append({"x": x0 + 265.0 + float(i) * 44.0, "y": 392.0, "kind": "anchovy", "collected": false})
            next_spawn_x += 490.0

func _cleanup_passed_objects() -> void:
    var cut_x := scroll_x - 320.0
    platforms = platforms.filter(func(p: Dictionary) -> bool: return float(p["x"]) + float(p["w"]) > cut_x)
    puddles = puddles.filter(func(p: Dictionary) -> bool: return float(p["x"]) + float(p["w"]) > cut_x)
    obstacles = obstacles.filter(func(o: Dictionary) -> bool: return float(o["x"]) + float(o["w"]) > cut_x)
    collectibles = collectibles.filter(func(c: Dictionary) -> bool: return (not bool(c["collected"])) and float(c["x"]) > cut_x)

func _draw() -> void:
    var outline := Color("#24150E")

    _draw_market_ground(outline)

    var stall_sx := stall_world_x - scroll_x
    if stall_sx > -260.0 and stall_sx < 1400.0:
        _draw_starting_salmon_stall(stall_sx, outline)

    # Platform Tenda Pasar berbentuk bulat empuk (bukan papan kotak tajam!)
    var plat_tops := [Color("#FF758F"), Color("#74C0FC"), Color("#FFD43B"), Color("#8CE99A")]
    for p_item in platforms:
        var p: Dictionary = p_item
        var sx: float = float(p["x"]) - scroll_x
        var sy: float = float(p["y"])
        var sw: float = float(p["w"])
        if sx + sw < -40.0 or sx > 1320.0:
            continue
        var top_col: Color = plat_tops[int(p["col_idx"]) % plat_tops.size()]
        # Badan kapsul kayu bulat
        draw_line(Vector2(sx + 16, sy + 20), Vector2(sx + sw - 16, sy + 20), outline, 28.0, true)
        draw_line(Vector2(sx + 16, sy + 20), Vector2(sx + sw - 16, sy + 20), Color("#A6724E"), 22.0, true)
        # Kanopi empuk bergelombang di atasnya
        draw_line(Vector2(sx + 10, sy + 6), Vector2(sx + sw - 10, sy + 6), outline, 20.0, true)
        draw_line(Vector2(sx + 10, sy + 6), Vector2(sx + sw - 10, sy + 6), top_col, 14.0, true)
        for bx in range(int(sx + 14), int(sx + sw - 10), 22):
            draw_circle(Vector2(bx, sy + 13), 8.5, top_col)

    # Rintangan Barang-Barang Pasar (semua berbentuk bulat & berwarna ceria!)
    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        var ox: float = float(ob["x"]) - scroll_x
        var oy: float = float(ob["y"])
        var ow: float = float(ob["w"])
        var oh: float = float(ob["h"])
        if ox + ow < -40.0 or ox > 1320.0:
            continue
        var kind: String = str(ob["kind"])
        if kind == "watermelon":
            _draw_watermelon_basket(Vector2(ox + ow * 0.5, oy + oh), outline)
        elif kind == "fish_bucket":
            _draw_fish_bucket(Vector2(ox + ow * 0.5, oy + oh), outline)
        elif kind == "rice_sacks":
            _draw_rice_sacks(Vector2(ox + ow * 0.5, oy + oh), outline)
        else:
            _draw_hanging_market_lanterns(ox, oy, ow, oh, outline)

    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var cx: float = float(col["x"]) - scroll_x
        if cx < -40.0 or cx > 1320.0:
            continue
        var cy: float = float(col["y"]) + sin(anim_t * 5.0 + float(col["x"]) * 0.02) * 5.0
        _draw_collectible_icon(self, Vector2(cx, cy), str(col["kind"]), 1.05)

    if phase == 2 and not game_over:
        _draw_chaser_crowd(outline)

func _draw_watermelon_basket(bottom_center: Vector2, outline: Color) -> void:
    # Semangka bulat bergaris + 2 jeruk bulat di atas keranjang rotan bulat!
    var c := bottom_center
    # Semangka kiri
    draw_circle(c + Vector2(-12, -38), 18.0, outline)
    draw_circle(c + Vector2(-12, -38), 15.5, Color("#40C057"))
    draw_arc(c + Vector2(-12, -38), 11.0, -1.0, 1.4, 10, Color("#2B8A3E"), 3.0)
    # Jeruk & Apel kanan
    draw_circle(c + Vector2(14, -36), 14.0, outline)
    draw_circle(c + Vector2(14, -36), 11.6, Color("#FF922B"))
    draw_circle(c + Vector2(3, -48), 11.0, outline)
    draw_circle(c + Vector2(3, -48), 8.8, Color("#FA5252"))
    # Keranjang rotan bundar di bagian bawah
    draw_line(c + Vector2(-22, -16), c + Vector2(22, -16), outline, 32.0, true)
    draw_line(c + Vector2(-22, -16), c + Vector2(22, -16), Color("#D99B58"), 26.0, true)
    draw_line(c + Vector2(-24, -26), c + Vector2(24, -26), outline, 8.0, true)
    draw_line(c + Vector2(-24, -26), c + Vector2(24, -26), Color("#F2C48D"), 4.0, true)

func _draw_fish_bucket(bottom_center: Vector2, outline: Color) -> void:
    var c := bottom_center
    # Ekor ikan & es batu menyembul di atas ember
    draw_circle(c + Vector2(-10, -44), 10.0, outline)
    draw_circle(c + Vector2(-10, -44), 7.8, Color("#74C0FC"))
    draw_circle(c + Vector2(10, -46), 11.0, outline)
    draw_circle(c + Vector2(10, -46), 8.6, Color("#A5D8FF"))
    draw_circle(c + Vector2(0, -40), 9.0, Color("#E7F5FF"))
    # Ember bulat melengkung warna biru-tosca
    draw_line(c + Vector2(-14, -20), c + Vector2(14, -20), outline, 38.0, true)
    draw_line(c + Vector2(-14, -20), c + Vector2(14, -20), Color("#339AF0"), 32.0, true)
    draw_line(c + Vector2(-20, -34), c + Vector2(20, -34), outline, 9.0, true)
    draw_line(c + Vector2(-20, -34), c + Vector2(20, -34), Color("#D0EBFF"), 4.5, true)

func _draw_rice_sacks(bottom_center: Vector2, outline: Color) -> void:
    var c := bottom_center
    # 2 karung beras gembung di bawah + 1 di atas
    for off in [Vector2(-16, -18), Vector2(16, -18), Vector2(0, -38)]:
        draw_set_transform(c + off, 0.0, Vector2(1.25, 0.88))
        draw_circle(Vector2.ZERO, 20.0, outline)
        draw_circle(Vector2.ZERO, 17.5, Color("#E9D8A6"))
        draw_circle(Vector2(0, -4), 10.0, Color("#FFF4D6"))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        draw_line(c + off + Vector2(-10, -14), c + off + Vector2(10, -14), Color("#CA6702"), 3.0, true)

func _draw_hanging_market_lanterns(ox: float, oy: float, ow: float, oh: float, outline: Color) -> void:
    # Tali gantung + 2 Lampion Merah-Kuning Bulat + Ikan Asin Gantung (harus BERGULING di bawah!)
    draw_line(Vector2(ox + 18, 0), Vector2(ox + 18, oy + 14), outline, 3.5, true)
    draw_line(Vector2(ox + ow - 18, 0), Vector2(ox + ow - 18, oy + 14), outline, 3.5, true)
    draw_line(Vector2(ox + 6, oy + 14), Vector2(ox + ow - 6, oy + 14), outline, 7.0, true)
    draw_line(Vector2(ox + 6, oy + 14), Vector2(ox + ow - 6, oy + 14), Color("#B07D56"), 3.5, true)

    var swing := sin(anim_t * 4.5 + ox * 0.01) * 4.0
    # Lampion bulat kiri & kanan
    for lx in [ox + 26.0, ox + ow - 26.0]:
        var lp := Vector2(lx + swing, oy + 46.0)
        draw_circle(lp, 26.0, Color(1.0, 0.82, 0.35, 0.24))
        draw_circle(lp, 20.0, outline)
        draw_circle(lp, 17.5, Color("#FF595E"))
        draw_circle(lp, 10.0, Color("#FFCA3A"))
        draw_line(lp + Vector2(0, 18), lp + Vector2(0, 28), Color("#FFCA3A"), 4.0, true)

    # Ikan asin gantung di tengah
    var fp := Vector2(ox + ow * 0.5 + swing, oy + 48.0)
    draw_line(Vector2(ox + ow * 0.5, oy + 16), fp + Vector2(0, -16), outline, 2.5)
    draw_circle(fp, 14.0, outline)
    draw_circle(fp, 11.5, Color("#A5D8FF"))
    draw_circle(fp + Vector2(4, -3), 2.2, outline)

func _draw_market_ground(outline: Color) -> void:
    draw_rect(Rect2(Vector2(0, GROUND_Y), Vector2(1280, 720.0 - GROUND_Y)), Color("#8D5B3E"), true)
    # Permukaan batu bulat bergelombang lembut (bukan garis kotak kaku!)
    var stone_w := 56.0
    var base_s := -fposmod(scroll_x, stone_w)
    for i in range(-1, 25):
        var sx := base_s + float(i) * stone_w
        draw_circle(Vector2(sx + 28, GROUND_Y + 12), 20.0, outline)
        draw_circle(Vector2(sx + 28, GROUND_Y + 12), 16.5, Color("#E3D5CA"))
    draw_rect(Rect2(Vector2(0, GROUND_Y + 16), Vector2(1280, 140)), Color("#8D5B3E"), true)

    # Detail batu bundar & tulang ikan halus di lapisan tanah bawah
    var tile_w := 260.0
    var base_x := -fposmod(scroll_x, tile_w)
    for i in range(-1, 7):
        var tx := base_x + float(i) * tile_w
        var fy := GROUND_Y + 75.0
        draw_line(Vector2(tx + 55, fy), Vector2(tx + 120, fy), Color("#C9966B"), 4.5, true)
        for rx in [70.0, 86.0, 102.0]:
            draw_line(Vector2(tx + rx, fy - 11), Vector2(tx + rx, fy + 11), Color("#C9966B"), 3.2, true)
        draw_circle(Vector2(tx + 190, GROUND_Y + 95), 11.0, Color("#734830"))
        draw_circle(Vector2(tx + 215, GROUND_Y + 62), 7.0, Color("#734830"))

    # Genangan air tosca dengan buih gelombang bundar
    for pd_item in puddles:
        var pd: Dictionary = pd_item
        var px: float = float(pd["x"]) - scroll_x
        var pw: float = float(pd["w"])
        if px + pw < -40.0 or px > 1320.0:
            continue
        draw_rect(Rect2(Vector2(px, GROUND_Y - 2), Vector2(pw, 160)), Color("#2EC4B6"), true)
        draw_rect(Rect2(Vector2(px, GROUND_Y + 16), Vector2(pw, 145)), Color("#20A498"), true)
        for wx in range(int(px + 12), int(px + pw - 10), 22):
            var wy := GROUND_Y + 6.0 + sin(anim_t * 6.0 + float(wx) * 0.08) * 3.5
            draw_circle(Vector2(wx, wy), 9.0, Color("#CBF3F0"))
        draw_circle(Vector2(px, GROUND_Y + 10), 10.0, Color("#8D5B3E"))
        draw_circle(Vector2(px + pw, GROUND_Y + 10), 10.0, Color("#8D5B3E"))

func _draw_starting_salmon_stall(sx: float, outline: Color) -> void:
    # Lapak Ikan Segar bergaya bulat & ramah
    draw_line(Vector2(sx - 80, 365), Vector2(sx - 80, GROUND_Y), outline, 8.0, true)
    draw_line(Vector2(sx + 80, 365), Vector2(sx + 80, GROUND_Y), outline, 8.0, true)
    # Meja lapak berujung bulat
    draw_line(Vector2(sx - 76, 515), Vector2(sx + 76, 515), outline, 96.0, true)
    draw_line(Vector2(sx - 76, 515), Vector2(sx + 76, 515), Color("#C68B59"), 88.0, true)

    # Kanopi atap bulat bergelombang merah-putih
    draw_line(Vector2(sx - 84, 362), Vector2(sx + 84, 362), outline, 38.0, true)
    draw_line(Vector2(sx - 84, 362), Vector2(sx + 84, 362), Color("#FF6B6B"), 32.0, true)
    for i in range(6):
        var bx := sx - 76.0 + float(i) * 30.0
        var col := Color("#FF6B6B") if (i % 2 == 0) else Color("#FFF8EE")
        draw_circle(Vector2(bx, 376), 15.0, outline)
        draw_circle(Vector2(bx, 376), 12.5, col)

    # Bak es bulat + Salmon besar berkilau!
    draw_line(Vector2(sx - 56, 464), Vector2(sx + 56, 464), outline, 26.0, true)
    draw_line(Vector2(sx - 56, 464), Vector2(sx + 56, 464), Color("#D0EBFF"), 20.0, true)
    if phase == 1:
        var pulse := 1.0 + sin(anim_t * 6.0) * 0.1
        draw_circle(Vector2(sx, 444), 36.0 * pulse, Color(1.0, 0.90, 0.45, 0.34))
        _draw_collectible_icon(self, Vector2(sx, 444), "salmon", 1.55)

func _draw_chaser_crowd(outline: Color) -> void:
    var run_bob := absf(sin(anim_t * 14.0)) * 9.0
    var base_x := 115.0 + chaser_offset
    _draw_runner_person(Vector2(base_x - 68.0, GROUND_Y - 34.0 - run_bob), Color("#F4A261"), Color("#4A2C2A"), true, outline)
    _draw_runner_person(Vector2(base_x - 22.0, GROUND_Y - 34.0 - absf(cos(anim_t * 14.0)) * 9.0), Color("#52B788"), Color("#2B2D42"), false, outline)
    _draw_runner_person(Vector2(base_x + 34.0, GROUND_Y - 34.0 - run_bob), Color("#74C0FC"), Color("#4A2C2A"), false, outline, true)

func _draw_runner_person(pos: Vector2, shirt: Color, hair: Color, has_net: bool, outline: Color, is_rina: bool = false) -> void:
    var sw := sin(anim_t * 16.0) * 14.0
    draw_line(pos + Vector2(-3, 12), pos + Vector2(-5 + sw, 34), outline, 11.0, true)
    draw_line(pos + Vector2(5, 12), pos + Vector2(5 - sw, 34), outline, 11.0, true)
    # Badan kapsul membulat (tidak kotak!)
    draw_line(pos + Vector2(0, -12), pos + Vector2(0, 8), outline, 32.0, true)
    draw_line(pos + Vector2(0, -12), pos + Vector2(0, 8), shirt, 26.0, true)

    var head := pos + Vector2(3, -40)
    if is_rina:
        draw_circle(head + Vector2(-16, -4), 8.5, hair)
        draw_circle(head + Vector2(-11, -8), 4.5, Color("#FF8FAB"))
    draw_circle(head, 16.0, outline)
    draw_circle(head, 13.5, Color("#FFD6B0"))
    draw_arc(head, 14.0, PI * 0.8, PI * 2.0, 12, hair, 7.0)
    draw_circle(head + Vector2(7, -2), 2.4, outline)

    var arm_end := pos + Vector2(24, -18 - sin(anim_t * 16.0) * 6.0)
    draw_line(pos + Vector2(4, -12), arm_end, outline, 9.0, true)
    draw_line(pos + Vector2(4, -12), arm_end, shirt, 6.0, true)
    if has_net:
        draw_line(arm_end, arm_end + Vector2(26, -18), Color("#6B4C3B"), 4.0, true)
        draw_arc(arm_end + Vector2(32, -22), 12.0, 0.0, TAU, 14, Color("#FFF8EE"), 2.5)

func _on_hud_draw() -> void:
    for i in range(max_hp):
        _draw_heart(hud_art, Vector2(56.0 + float(i) * 58.0, 42.0), i < hp)

    _draw_collectible_icon(hud_art, Vector2(768, 42), "salmon", 1.15)
    _draw_collectible_icon(hud_art, Vector2(922, 42), "anchovy", 1.15)
    _draw_collectible_icon(hud_art, Vector2(1078, 42), "biscuit", 1.15)

func _draw_heart(canvas: Node2D, pos: Vector2, filled: bool) -> void:
    var outline := Color("#24150E")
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
    var outline := Color("#24150E")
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
        canvas.draw_circle(Vector2(0, 0), 13.0, outline)
        canvas.draw_circle(Vector2(0, 0), 10.5, Color("#FFD43B"))
        canvas.draw_circle(Vector2(-4, -3), 2.0, Color("#B07D56"))
        canvas.draw_circle(Vector2(4, -2), 2.0, Color("#B07D56"))
        canvas.draw_circle(Vector2(0, 4), 2.0, Color("#B07D56"))
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
