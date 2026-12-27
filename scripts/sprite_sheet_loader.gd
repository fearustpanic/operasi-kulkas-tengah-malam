extends RefCounted

static func load_single_texture(base_name: String) -> Texture2D:
    var cache_key := "single_" + base_name
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var found_path: String = _find_asset_path(base_name)
    if found_path == "":
        GameState.sprite_cache[cache_key] = null
        return null

    var img := Image.load_from_file(found_path)
    if img == null or img.is_empty():
        GameState.sprite_cache[cache_key] = null
        return null

    var tex := ImageTexture.create_from_image(img)
    GameState.sprite_cache[cache_key] = tex
    return tex

static func load_sheet(base_name: String, cols: int = 3, rows: int = 2, inner_clear_cells: Array = [], crop_top_ratios: Dictionary = {}) -> Array[Texture2D]:
    var cache_key := "sheet_%s_%dx%d" % [base_name, cols, rows]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var images: Array[Image] = _extract_sheet_images(base_name, cols, rows, inner_clear_cells, crop_top_ratios, false)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_anim_sheet(base_name: String, cols: int = 3, rows: int = 2) -> Array[Texture2D]:
    var cache_key := "anim_%s_%dx%d" % [base_name, cols, rows]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var images: Array[Image] = _extract_sheet_images(base_name, cols, rows, [], {}, true)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_accessories() -> Array[Texture2D]:
    return load_sheet("accessories_sheet", 3, 2, [2, 3], {})

static func draw_accessory_on_cat(canvas: Node2D, cat_rect: Rect2, acc_idx: int, acc_frames: Array[Texture2D]) -> void:
    if acc_idx < 0 or acc_idx >= GameState.accessories.size() or acc_idx >= acc_frames.size():
        return
    var info: Dictionary = GameState.accessories[acc_idx]
    var tex: Texture2D = acc_frames[acc_idx]
    var asp: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
    var ah: float = cat_rect.size.y * float(info["scale"])
    var aw: float = ah * asp
    var cx: float = cat_rect.position.x + cat_rect.size.x * (0.5 + float(info["ox"]))
    var cy: float = cat_rect.position.y + cat_rect.size.y * float(info["oy"])
    canvas.draw_texture_rect(tex, Rect2(Vector2(cx - aw * 0.5, cy - ah * 0.5), Vector2(aw, ah)), false)

static func load_donat_skin(base_name: String, skin_idx: int, is_anim: bool = false) -> Array[Texture2D]:
    var cache_key := "donat_%s_skin_%d" % [base_name, skin_idx]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var raw_key := "raw_%s" % base_name
    var base_images: Array[Image] = []
    if GameState.sprite_cache.has(raw_key):
        base_images = GameState.sprite_cache[raw_key]
    else:
        base_images = _extract_sheet_images(base_name, 3, 2, [], {}, is_anim)
        GameState.sprite_cache[raw_key] = base_images

    var frames: Array[Texture2D] = []
    for im in base_images:
        if skin_idx == 0:
            frames.append(ImageTexture.create_from_image(im))
        else:
            var recolored: Image = _recolor_fur_region(im, skin_idx, 0.0, 0.0, 1.0, 1.0, 0.24, 0.25)
            frames.append(ImageTexture.create_from_image(recolored))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_rina_with_cat_skin(skin_idx: int) -> Array[Texture2D]:
    var cache_key := "rina_skin_%d" % skin_idx
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var base_images: Array[Image] = []
    if GameState.sprite_cache.has("rina_base_images"):
        base_images = GameState.sprite_cache["rina_base_images"]
    else:
        base_images = _extract_sheet_images("rina_sheet", 3, 2, [], {}, false)
        GameState.sprite_cache["rina_base_images"] = base_images

    var frames: Array[Texture2D] = []
    for i in range(base_images.size()):
        var im: Image = base_images[i]
        if skin_idx == 0 or i < 2:
            frames.append(ImageTexture.create_from_image(im))
        else:
            var rx0: float = 0.22
            var ry0: float = 0.44
            if i == 2:
                rx0 = 0.30
                ry0 = 0.56
            elif i == 3:
                rx0 = 0.34
                ry0 = 0.40
            elif i == 4:
                rx0 = 0.14
                ry0 = 0.44
            elif i == 5:
                rx0 = 0.42
                ry0 = 0.52
            var recolored: Image = _recolor_fur_region(im, skin_idx, rx0, ry0, 1.0, 1.0, 0.46, 0.46)
            frames.append(ImageTexture.create_from_image(recolored))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func _extract_sheet_images(base_name: String, cols: int, rows: int, inner_clear_cells: Array, crop_top_ratios: Dictionary, uniform_anim_bounds: bool) -> Array[Image]:
    var result: Array[Image] = []
    var found_path: String = _find_asset_path(base_name)
    if found_path == "":
        print("[SpriteSheetLoader] File belum ditemukan: assets/sprites/%s.(jpg/png)" % base_name)
        return result

    var src_img := Image.load_from_file(found_path)
    if src_img == null or src_img.is_empty():
        return result

    src_img.convert(Image.FORMAT_RGBA8)
    var sw: int = src_img.get_width()
    var sh: int = src_img.get_height()
    var cw: int = sw / cols
    var ch: int = sh / rows

    var bg_sample: Color = src_img.get_pixel(4, 4)
    var wm_w: int = int(float(sw) * 0.08)
    var wm_h: int = int(float(sh) * 0.12)
    for y in range(sh - wm_h, sh):
        for x in range(sw - wm_w, sw):
            src_img.set_pixel(x, y, bg_sample)

    var cleaned_cells: Array[Image] = []
    var used_rects: Array[Rect2i] = []
    var cell_idx: int = 0

    for r in range(rows):
        for c in range(cols):
            var cell := src_img.get_region(Rect2i(c * cw, r * ch, cw, ch))
            var target_w: int = 210
            var target_h: int = maxi(1, int(round(210.0 * float(ch) / float(cw))))
            cell.resize(target_w, target_h, Image.INTERPOLATE_NEAREST)
            var clear_inner: bool = inner_clear_cells.has(cell_idx)
            _strip_outer_background(cell, clear_inner)
            cleaned_cells.append(cell)
            used_rects.append(cell.get_used_rect())
            cell_idx += 1

    if uniform_anim_bounds:
        var max_w: int = 8
        var max_h: int = 8
        for ur in used_rects:
            if ur.size.x > max_w:
                max_w = ur.size.x
            if ur.size.y > max_h:
                max_h = ur.size.y

        var pad: int = 2
        var out_w: int = max_w + pad * 2
        var out_h: int = max_h + pad * 2
        for i in range(cleaned_cells.size()):
            var cell: Image = cleaned_cells[i]
            var ur: Rect2i = used_rects[i]
            var canvas_img := Image.create_empty(out_w, out_h, false, Image.FORMAT_RGBA8)
            if ur.size.x > 4 and ur.size.y > 4:
                var dst_x: int = (out_w - ur.size.x) / 2
                var dst_y: int = out_h - pad - ur.size.y
                canvas_img.blit_rect(cell, ur, Vector2i(dst_x, dst_y))
            result.append(canvas_img)
        return result

    for i in range(cleaned_cells.size()):
        var cell: Image = cleaned_cells[i]
        var ur: Rect2i = used_rects[i]
        if ur.size.x > 4 and ur.size.y > 4:
            if crop_top_ratios.has(i):
                var keep_ratio: float = float(crop_top_ratios[i])
                ur.size.y = maxi(8, int(round(float(ur.size.y) * keep_ratio)))
            var pad: int = 2
            var cropped := Image.create_empty(ur.size.x + pad * 2, ur.size.y + pad * 2, false, Image.FORMAT_RGBA8)
            cropped.blit_rect(cell, ur, Vector2i(pad, pad))
            result.append(cropped)
        else:
            result.append(cell)

    return result

static func _recolor_fur_region(src: Image, skin_idx: int, rx0: float, ry0: float, rx1: float, ry1: float, min_sat: float, min_val: float) -> Image:
    var img: Image = src.duplicate()
    var w: int = img.get_width()
    var h: int = img.get_height()
    var x_start: int = int(float(w) * rx0)
    var y_start: int = int(float(h) * ry0)
    var x_end: int = int(float(w) * rx1)
    var y_end: int = int(float(h) * ry1)

    for y in range(y_start, y_end):
        for x in range(x_start, x_end):
            var c: Color = img.get_pixel(x, y)
            if c.a < 0.5:
                continue
            var hue: float = c.h
            var sat: float = c.s
            var val: float = c.v

            var is_orange_fur: bool = (hue >= 0.032 and hue <= 0.130 and sat >= min_sat and val >= min_val)
            if not is_orange_fur:
                continue

            var nc: Color = c
            if skin_idx == 1:
                nc = Color.from_hsv(0.070, sat * 0.52, val * 0.72, c.a)
            elif skin_idx == 2:
                nc = Color.from_hsv(0.59, sat * 0.22, lerpf(val * 0.80, 0.78, 0.20), c.a)
            elif skin_idx == 3:
                if val < 0.74:
                    nc = Color.from_hsv(0.09, sat * 0.14, lerpf(val, 0.86, 0.52), c.a)
                else:
                    nc = Color.from_hsv(0.09, sat * 0.06, lerpf(val, 0.97, 0.78), c.a)
            elif skin_idx == 4:
                var nx: float = float(x - x_start) / maxf(1.0, float(x_end - x_start))
                var ny: float = float(y - y_start) / maxf(1.0, float(y_end - y_start))
                var patch: float = sin(nx * 8.5 + ny * 3.0) + cos(ny * 5.5 - nx * 4.2)
                if ny > 0.68:
                    nc = Color.from_hsv(0.09, sat * 0.08, lerpf(val, 0.96, 0.72), c.a)
                elif patch > 0.72:
                    nc = c
                elif patch < -0.78:
                    nc = Color.from_hsv(0.06, sat * 0.24, val * 0.36, c.a)
                else:
                    nc = Color.from_hsv(0.09, sat * 0.07, lerpf(val, 0.96, 0.74), c.a)
            elif skin_idx == 5:
                nc = Color.from_hsv(0.945, sat * 0.56, minf(1.0, val * 1.06), c.a)

            img.set_pixel(x, y, nc)
    return img

static func _find_asset_path(base_name: String) -> String:
    for ext in ["png", "jpg", "jpeg", "webp"]:
        var res_path := "res://assets/sprites/%s.%s" % [base_name, ext]
        var abs_path := ProjectSettings.globalize_path(res_path)
        if FileAccess.file_exists(abs_path):
            return abs_path
    return ""

static func _strip_outer_background(img: Image, clear_inner_pockets: bool) -> void:
    var w: int = img.get_width()
    var h: int = img.get_height()
    # Ambil rata-rata 4 sudut agar tidak meleset jika ada noise JPEG!
    var bg: Color = (img.get_pixel(2, 2) + img.get_pixel(w - 3, 2) + img.get_pixel(2, h - 3) + img.get_pixel(w - 3, h - 3)) * 0.25
    var visited := PackedByteArray()
    visited.resize(w * h)
    var queue: Array[int] = []

    for x in range(w):
        var top_i: int = x
        var bot_i: int = (h - 1) * w + x
        if visited[top_i] == 0:
            visited[top_i] = 1
            queue.append(top_i)
        if visited[bot_i] == 0:
            visited[bot_i] = 1
            queue.append(bot_i)

    for y in range(h):
        var left_i: int = y * w
        var right_i: int = y * w + (w - 1)
        if visited[left_i] == 0:
            visited[left_i] = 1
            queue.append(left_i)
        if visited[right_i] == 0:
            visited[right_i] = 1
            queue.append(right_i)

    # Ambang batas ketat (0.018) agar TIDAK PERNAH memakan baju biru, mobil biru, atau outline gelap (anti bolong!)
    var thresh_sq: float = 0.018
    var head: int = 0
    while head < queue.size():
        var idx: int = queue[head]
        head += 1
        var px: int = idx % w
        var py: int = idx / w
        var col: Color = img.get_pixel(px, py)
        var dr: float = col.r - bg.r
        var dg: float = col.g - bg.g
        var db: float = col.b - bg.b
        if (dr * dr + dg * dg + db * db) > thresh_sq:
            continue
        img.set_pixel(px, py, Color(0, 0, 0, 0))

        if px > 0:
            var n1: int = idx - 1
            if visited[n1] == 0:
                visited[n1] = 1
                queue.append(n1)
        if px < w - 1:
            var n2: int = idx + 1
            if visited[n2] == 0:
                visited[n2] = 1
                queue.append(n2)
        if py > 0:
            var n3: int = idx - w
            if visited[n3] == 0:
                visited[n3] = 1
                queue.append(n3)
        if py < h - 1:
            var n4: int = idx + w
            if visited[n4] == 0:
                visited[n4] = 1
                queue.append(n4)

    # Bersihkan HANYA kantong latar persis di sel yang ditandai (ambang super ketat 0.007 agar isi sprite aman!)
    if clear_inner_pockets:
        for y in range(h):
            for x in range(w):
                var c: Color = img.get_pixel(x, y)
                if c.a < 0.1:
                    continue
                var dr: float = c.r - bg.r
                var dg: float = c.g - bg.g
                var db: float = c.b - bg.b
                if (dr * dr + dg * dg + db * db) <= 0.007:
                    img.set_pixel(x, y, Color(0, 0, 0, 0))

    # Pembersihan pinggiran tipis: HANYA hapus warna latar yang terang (v > 0.25) agar outline gelap tak pernah bolong!
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            var c: Color = img.get_pixel(x, y)
            if c.a < 0.1 or c.v < 0.26:
                continue
            var near_trans: bool = (
                img.get_pixel(x - 1, y).a < 0.1 or img.get_pixel(x + 1, y).a < 0.1 or
                img.get_pixel(x, y - 1).a < 0.1 or img.get_pixel(x, y + 1).a < 0.1
            )
            if near_trans:
                var dr: float = c.r - bg.r
                var dg: float = c.g - bg.g
                var db: float = c.b - bg.b
                if (dr * dr + dg * dg + db * db) <= 0.024:
                    img.set_pixel(x, y, Color(0, 0, 0, 0))
