extends RefCounted

static func build_texture(rows: Array[String], colors: Dictionary) -> ImageTexture:
    var h: int = rows.size()
    var w: int = 0
    for r in rows:
        if r.length() > w:
            w = r.length()
    var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
    for y in range(h):
        var row: String = rows[y]
        for x in range(row.length()):
            var ch: String = row.substr(x, 1)
            if colors.has(ch):
                img.set_pixel(x, y, colors[ch])
    return ImageTexture.create_from_image(img)

static func get_cat_color_map(pal: Dictionary) -> Dictionary:
    var base_c: Color = pal["base"]
    var spot_c: Color = pal["spot"]
    var belly_c: Color = pal["belly"]
    var cheek_c: Color = pal["cheek"]
    var under_c: Color = pal["under"]
    return {
        "K": Color("#200B38"),
        "O": base_c,
        "L": base_c.lightened(0.32),
        "S": spot_c,
        "C": belly_c,
        "P": cheek_c,
        "W": Color("#FFFFFF"),
        "B": under_c,
        "V": under_c.darkened(0.28),
        "T": Color("#5CE1E6")
    }

static func make_cat_textures(pal: Dictionary) -> Dictionary:
    var cm: Dictionary = get_cat_color_map(pal)

    # Frame 1: Idle / Berdiri (mengikuti Chubby cat pixel art T-Shirt)
    var idle_rows: Array[String] = [
        "........KKK.....KKK.....",
        ".......KOPK....KOPK.....",
        "......KOPOKKKKKKOPOK....",
        ".....KSOOOSSOOOOOLWOK...",
        "....KSSOOOOSOOOOLWOOOK..",
        "....KSOOOOOOOOOOOOOOOK..",
        "...KSSOOOOOOKKCCKKOOOK..",
        ".KKKSOOOOOPPKWCCKWPPK...",
        "KWWKSSOOOOOOCCPKCCOOOK..",
        "KOOKSSOOOOOOCCKKCCOOOK..",
        "KSSKSSSOOOCCPPCCPPCOK...",
        ".KKKSSSOOCCCCCCCCCCOK...",
        "...KSOSSOOCCCCCCCCCOK...",
        "...KSOSSOOCCCCCCCCCOK...",
        "...KSOOOOOOCCCCCCCCOK...",
        "....KSOOOOOOCCCCCCOK....",
        "....KKBOOOOKBBKOOOKK....",
        ".....KBBVVKKBBKKBBK.....",
        "......KKKK..KK..KK......"
    ]

    # Frame 2: Lari A (kaki kiri-kanan mengayuh, badan chubby memantul)
    var run1_rows: Array[String] = [
        "........KKK.....KKK.....",
        ".......KOPK....KOPK.....",
        "......KOPOKKKKKKOPOK....",
        ".....KSOOOSSOOOOOLWOK...",
        "....KSSOOOOSOOOOLWOOOK..",
        ".KK.KSOOOOOOOOOOOOOOOK..",
        "KWWKSSOOOOOOKKCCKKOOOK..",
        "KOOKSOOOOOPPKWCCKWPPK...",
        "KSSKSSOOOOOOCCPKCCOOOK..",
        ".KKKSSOOOOOOCCKKCCOOOK..",
        "...KSSSOOOCCPPCCPPCOK...",
        "...KSOSSOOCCCCCCCCCOK...",
        "...KSOSSOOCCCCCCCCCOK...",
        "....KSOOOOOOCCCCCCOK....",
        "...KKSOOOOOOCCCCCCOKK...",
        "..KBBK.KKBBKKKKBBK.KBBK.",
        "..KKK....KK....KK...KKK.",
        "........................",
        "........................"
    ]

    # Frame 3: Lari B (kaki merapat di tengah, badan turun empuk)
    var run2_rows: Array[String] = [
        "........................",
        "........KKK.....KKK.....",
        ".......KOPK....KOPK.....",
        "......KOPOKKKKKKOPOK....",
        ".....KSOOOSSOOOOOLWOK...",
        "....KSSOOOOSOOOOLWOOOK..",
        "....KSOOOOOOOOOOOOOOOK..",
        "...KSSOOOOOOKKCCKKOOOK..",
        "KK.KSOOOOOPPKWCCKWPPK...",
        "WWKKSSOOOOOOCCPKCCOOOK..",
        "OOKKSSOOOOOOCCKKCCOOOK..",
        "SSKKSSSOOOCCPPCCPPCOK...",
        ".KKKSOSSOOCCCCCCCCCOK...",
        "...KSOSSOOCCCCCCCCCOK...",
        "...KSOOOOOOCCCCCCCCOK...",
        "....KSOOOOOOCCCCCCOK....",
        ".....KKKBBKVVKKBBKK.....",
        ".......KBBK..KBBK.......",
        "........KK....KK........"
    ]

    # Frame 4: Lompat (kaki depan terangkat lucu, ekor menjuntai!)
    var jump_rows: Array[String] = [
        "........KKK.....KKK.....",
        ".......KOPK....KOPK.....",
        "......KOPOKKKKKKOPOK....",
        ".....KSOOOSSOOOOOLWOK...",
        "....KSSOOOOSOOOOLWOOOK..",
        "....KSOOOOOOOOOOOOOOOK..",
        "...KSSOOOOOOKKCCKKOOOK..",
        "...KSOOOOOPPKWCCKWPPK...",
        "..KKSSOOOOOOCCPKCCOOOK..",
        ".KSSKSOOOOOOCCKKCCOOOKK.",
        "KOOKSSSOOOCCPPCCPPCOKBBK",
        "KWWKSOSSOOCCCCCCCCCOK.KK",
        ".KKKSOSSOOCCCCCCCCCOK...",
        "...KSOOOOOOCCCCCCCCOK...",
        "..KKBOOOOOOKBBKOOOKK....",
        ".KBBK.KKKK..KK.KKK......",
        "..KK....................",
        "........................",
        "........................"
    ]

    # Frame 5: Berguling A (bola kucing chubby berputar!)
    var roll1_rows: Array[String] = [
        "........................",
        "........................",
        ".......KKKKKKKKKK.......",
        ".....KKSSOOOOOOLWKK.....",
        "....KSSOOOOSSOOOLWOK....",
        "...KSSOOOOOOSOOOOOOOK...",
        "..KSOOSSOOKKCCKKOOOOOK..",
        "..KSOOSSOPKWCCKWPOOOOK..",
        "..KSOOOOOOCCPKCCOOOOOK..",
        "..KSSOOOOOCCKKCCCOOOOK..",
        "..KSSOOOOCCCCCCCCCCOOK..",
        "...KSSOOCCCCCCCCCCCOOK..",
        "...KSSOOCCCCCCCCCCCOK...",
        "....KSSSOOCCCCCCCCOK....",
        ".....KKSSOOCCCCCCKK.....",
        ".......KKKKKKKKKK.......",
        "........................",
        "........................",
        "........................"
    ]

    # Frame 6: Berguling B (fase putar 90 derajat agar terlihat menggelinding cepat!)
    var roll2_rows: Array[String] = [
        "........................",
        "........................",
        ".......KKKKKKKKKK.......",
        ".....KKCCCCCCCCSSKK.....",
        "....KCCCCCCCCCOOSSSK....",
        "...KCCCCCCCCCCOOSSSOOK..",
        "..KCCCCCCCCCCOOOOSSOOOK.",
        "..KCCOOCCCCOOOOOOSSOOOK.",
        "..KOOOOCCOOOOOOOOOOOOOK.",
        "..KOOOOOOOOOSSOOSOOOOOK.",
        "..KOOOOOOOSSOOOOSOOOOOK.",
        "...KOOOOOSOOOOOOOLWOOOK.",
        "...KSOOOOOOOOOOOLWOOOK..",
        "....KSSOOOOOOOOOOOOOK...",
        ".....KKSSOOOOOOOOOKK....",
        ".......KKKKKKKKKK.......",
        "........................",
        "........................",
        "........................"
    ]

    # Frame 7: Tertangkap / Cemberut Lucu (mata berkaca-kaca saat ditukar ikan biru!)
    var sulky_rows: Array[String] = [
        "........KKK.....KKK.....",
        ".......KOPK....KOPK.....",
        "......KOPOKKKKKKOPOK....",
        ".....KSOOOSSOOOOOLWOK...",
        "....KSSOOOOSOOOOLWOOOK..",
        "....KSOOOOOOOOOOOOOOOK..",
        "...KSSOOOOOOKKCCKKOOOK..",
        ".KKKSOOOOOPPKTCCKTPPK...",
        "KWWKSSOOOOOOCCPKCCOOOK..",
        "KOOKSSOOOOOOCCKKCCOOOK..",
        "KSSKSSSOOOCCPPCCPPCOK...",
        ".KKKSSSOOCCCCCCCCCCOK...",
        "...KSOSSOOCCCCCCCCCOK...",
        "...KSOSSOOCCCCCCCCCOK...",
        "...KSOOOOOOCCCCCCCCOK...",
        "....KSOOOOOOCCCCCCOK....",
        "....KKBOOOOKBBKOOOKK....",
        ".....KBBVVKKBBKKBBK.....",
        "......KKKK..KK..KK......"
    ]

    return {
        "idle": build_texture(idle_rows, cm),
        "run1": build_texture(run1_rows, cm),
        "run2": build_texture(run2_rows, cm),
        "jump": build_texture(jump_rows, cm),
        "roll1": build_texture(roll1_rows, cm),
        "roll2": build_texture(roll2_rows, cm),
        "sulky": build_texture(sulky_rows, cm)
    }

static func make_fish_textures() -> Dictionary:
    # 1. Ikan Merah Mahal (Sockeye Salmon Atas: badan merah melengkung, tutul cyan, kepala & sirip hijau!)
    var red_cm := {
        "W": Color("#FFFFFF"),
        "D": Color("#0D4F24"),
        "G": Color("#1E9E45"),
        "Y": Color("#CDE62A"),
        "R": Color("#EE3316"),
        "H": Color("#FF7426"),
        "C": Color("#5EE4EA"),
        "K": Color("#132028")
    }
    var red_rows: Array[String] = [
        "..........WWWWWW............",
        "........WWDRRRRDWW..........",
        "....WWWWDRHRRCRHRDWWW.......",
        "..WWDDWWDRRCRRRCRRRRDWW.....",
        ".WWDYGDDRHRRRRHRRRHHRDWWWW..",
        ".WWYGGDRRRRRHRRRRHRRRDGGGDW.",
        "..WGGDRRHRRRRRHRRRRRRGGKWGDW",
        "..WGGDRRRRRHRRRRRRHRDGGGGGDW",
        ".WWYGGDYYYYYYYYYYYYDDGGDWDDW",
        ".WWDYGDWWDDYYYYDDWWDDGDWWWW.",
        "..WWDDWW..WDGGDW..WWWW......",
        "....WWWW...WWWW............."
    ]

    # 2. Ikan Biru Murah (Sockeye Biru Bawah: badan biru perak ramping bertutul cyan)
    var blue_cm := {
        "W": Color("#FFFFFF"),
        "D": Color("#26384A"),
        "B": Color("#6A87A3"),
        "L": Color("#AEC8DC"),
        "C": Color("#5EE4EA"),
        "K": Color("#132028")
    }
    var blue_rows: Array[String] = [
        "............WWWWW...........",
        "..WWWW....WWDBBBDWW.........",
        ".WWDDWWWWWDDDBCCBBDDWWW.....",
        ".WDBBDDDBBBCBBCBBCBBBDDWW...",
        "..WDBBDBBBBBBBBBBBBBBKWBDW..",
        "..WDBBDBBLLLLLLLLLLLBBBBDW..",
        ".WDBBDDLLLLLLLLLLLLLBBDDW...",
        ".WWDDWWWWWDDLLLLLDDDWWWW....",
        "..WWWW.....WDBBDWW..........",
        "............WWWW............"
    ]

    return {
        "red": build_texture(red_rows, red_cm),
        "blue": build_texture(blue_rows, blue_cm)
    }
