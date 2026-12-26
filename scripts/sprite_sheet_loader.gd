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
    var cache_key := "%s_%dx%d" % [base_name, cols, rows]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var images: Array[Image] = _extract_sheet_images(base_name, cols, rows, inner_clear_cells, crop_top_ratios)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_donat_skin(skin_idx: int) -> Array[Texture2D]:
    var cache_key := "donat_skin_%d" % skin_idx
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var base_images: Array[Image] = []
    if GameState.sprite_cache.has("donat_base_images"):
        base_images = GameState.sprite_cache["donat_base_images"]
    else:
        base_images = _extract_sheet_images("donat_sheet", 3, 2, [], {})
        GameState.sprite_cache["donat_base_images"] = base_images

    var frames: Array[Texture2D] = []
    for im in base_images:
        if skin_idx == 0:
            frames.append(ImageTexture.create_from_image(im))
        else:
            var recolored: Image = _recolor_donat_fur(im, skin_idx)
            frames.append(ImageTexture.create_from_image(recolored))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func _extract_sheet_images(base_name: String, cols: int, rows: int, inner_clear_cells: Array, crop_top_ratios: Dictionary) -> Array[Image]:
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

    # Hapus potensi tanda air kecil di pojok kanan bawah gambar agar sel terakhir tidak terpotong melebar!
    var bg_sample: Color = src_img.get_pixel(4, 4)
    var wm_w: int = int(float(sw) * 0.08)
    var wm_h: int = int(float(sh) * 0.12)
    for y in range(sh - wm_h, sh):
        for x in range(sw - wm_w, sw):
            src_img.set_pixel(x, y, bg_sample)

    var cell_idx: int = 0
    for r in range(rows):
        for c in range(cols):
            var cell := src_img.get_region(Rect2i(c * cw, r * ch, cw, ch))
            var target_w: int = 210
            var target_h: int = maxi(1, int(round(210.0 * float(ch) / float(cw))))
            cell.resize(target_w, target_h, Image.INTERPOLATE_NEAREST)
            var clear_inner: bool = inner_clear_cells.has(cell_idx)
            _strip_outer_background(cell, clear_inner)
            var used: Rect2i = cell.get_used_rect()
            if used.size.x > 4 and used.size.y > 4:
                if crop_top_ratios.has(cell_idx):
                    var keep_ratio: float = float(crop_top_ratios[cell_idx])
                    used.size.y = maxi(8, int(round(float(used.size.y) * keep_ratio)))
                var pad: int = 2
                var cropped := Image.create_empty(used.size.x + pad * 2, used.size.y + pad * 2, false, Image.FORMAT_RGBA8)
                cropped.blit_rect(cell, used, Vector2i(pad, pad))
                result.append(cropped)
            else:
                result.append(cell)
            cell_idx += 1

    return result

static func _recolor_donat_fur(src: Image, skin_idx: int) -> Image:
    var img: Image = src.duplicate()
    var w: int = img.get_width()
    var h: int = img.get_height()

    for y in range(h):
        for x in range(w):
            var c: Color = img.get_pixel(x, y)
            if c.a < 0.5:
                continue
            var hue: float = c.h
            var sat: float = c.s
            var val: float = c.v

            # Targetkan HANYA bulu oranye & belang coklat-oranye Donat (outline, ikan merah/hijau/biru, & bintang kuning aman!)
            var is_orange_fur: bool = (hue >= 0.032 and hue <= 0.130 and sat >= 0.24 and val >= 0.25)
            if not is_orange_fur:
                continue

            var nc: Color = c
            if skin_idx == 1:
                # Moka Latte (coklat hangat lembut)
                nc = Color.from_hsv(0.070, sat * 0.52, val * 0.72, c.a)
            elif skin_idx == 2:
                # Abu Mochi (abu-abu kebiruan manis)
                nc = Color.from_hsv(0.59, sat * 0.22, lerpf(val * 0.80, 0.78, 0.20), c.a)
            elif skin_idx == 3:
                # Putih Salju (putih bersih dengan belang perak super halus)
                if val < 0.74:
                    nc = Color.from_hsv(0.09, sat * 0.14, lerpf(val, 0.86, 0.52), c.a)
                else:
                    nc = Color.from_hsv(0.09, sat * 0.06, lerpf(val, 0.97, 0.78), c.a)
            elif skin_idx == 4:
                # Belang Tiga / Calico (bercak putih, oranye, & hitam kecoklatan!)
                var nx: float = float(x) / maxf(1.0, float(w))
                var ny: float = float(y) / maxf(1.0, float(h))
                var patch: float = sin(nx * 7.2 + ny * 3.4) + cos(ny * 6.2 - nx * 2.8)
                if patch > 0.68:
                    nc = c
                elif patch < -0.55:
                    nc = Color.from_hsv(0.06, sat * 0.26, val * 0.34, c.a)
                else:
                    nc = Color.from_hsv(0.09, sat * 0.06, lerpf(val, 0.96, 0.74), c.a)
            elif skin_idx == 5:
                # Stroberi Pink (pink pastel menggemaskan)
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
    var bg: Color = img.get_pixel(2, 2)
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

    var thresh_sq: float = 0.028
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

    if clear_inner_pockets:
        for y in range(h):
            for x in range(w):
                var c: Color = img.get_pixel(x, y)
                if c.a < 0.1:
                    continue
                var dr: float = c.r - bg.r
                var dg: float = c.g - bg.g
                var db: float = c.b - bg.b
                if (dr * dr + dg * dg + db * db) <= 0.015:
                    img.set_pixel(x, y, Color(0, 0, 0, 0))

    for y in range(1, h - 1):
        for x in range(1, w - 1):
            var c: Color = img.get_pixel(x, y)
            if c.a < 0.1:
                continue
            var near_trans: bool = (
                img.get_pixel(x - 1, y).a < 0.1 or img.get_pixel(x + 1, y).a < 0.1 or
                img.get_pixel(x, y - 1).a < 0.1 or img.get_pixel(x, y + 1).a < 0.1
            )
            if near_trans:
                var dr: float = c.r - bg.r
                var dg: float = c.g - bg.g
                var db: float = c.b - bg.b
                if (dr * dr + dg * dg + db * db) <= 0.055:
                    img.set_pixel(x, y, Color(0, 0, 0, 0))
