extends Node

var current_level: int = 1
var max_level: int = 2
var best_distance: int = 0
var loading_done: bool = false
var skip_title_once: bool = false
var sprite_cache: Dictionary = {}

var cat_skin_index: int = 0

var cat_skins: Array[Dictionary] = [
    {
        "name": "Oren Gembul",
        "base": Color("#FF9408"),
        "spot": Color("#D62246"),
        "stripe": Color("#E85D04"),
        "belly": Color("#FFF8D6"),
        "cheek": Color("#FF3B7F"),
        "nose": Color("#FF3B7F"),
        "under": Color("#8AB4F8"),
        "tint": Color("#FFFFFF")
    },
    {
        "name": "Moka Latte",
        "base": Color("#D49B6A"),
        "spot": Color("#7F4324"),
        "stripe": Color("#A86438"),
        "belly": Color("#FFF6E8"),
        "cheek": Color("#FF758F"),
        "nose": Color("#E05A76"),
        "under": Color("#A3B8D9"),
        "tint": Color("#DEC4B0")
    },
    {
        "name": "Abu Mochi",
        "base": Color("#9FB1C7"),
        "spot": Color("#4C5C78"),
        "stripe": Color("#6F83A0"),
        "belly": Color("#F5F9FF"),
        "cheek": Color("#FF70A6"),
        "nose": Color("#FF70A6"),
        "under": Color("#B8B8F3"),
        "tint": Color("#C2D2E8")
    },
    {
        "name": "Putih Salju",
        "base": Color("#F5EFE6"),
        "spot": Color("#C2B8AD"),
        "stripe": Color("#D9CFC3"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#FF85A1"),
        "nose": Color("#FF85A1"),
        "under": Color("#A5C8FF"),
        "tint": Color("#FFF8F0")
    },
    {
        "name": "Belang Tiga",
        "base": Color("#FFF6E5"),
        "spot": Color("#3A2529"),
        "stripe": Color("#FF8C24"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#FF5C8A"),
        "nose": Color("#FF5C8A"),
        "under": Color("#9AB8F5"),
        "tint": Color("#FFE8C8")
    },
    {
        "name": "Stroberi Pink",
        "base": Color("#FF9EBB"),
        "spot": Color("#D6336C"),
        "stripe": Color("#F06595"),
        "belly": Color("#FFF0F6"),
        "cheek": Color("#FF2A6D"),
        "nose": Color("#FF2A6D"),
        "under": Color("#B197FC"),
        "tint": Color("#FFC2D9")
    }
]

func get_cat_palette() -> Dictionary:
    var idx: int = clampi(cat_skin_index, 0, cat_skins.size() - 1)
    return cat_skins[idx]

func get_level_title(lvl: int) -> String:
    if lvl == 1:
        return "LEVEL 1: Pasar Ikan Tamimaru"
    return "LEVEL 2: Jalan Pasar Minato"

func get_level_story(lvl: int) -> Array:
    if lvl == 1:
        return [
            {
                "speaker": "Donat (12 kg)",
                "mood": "hungry",
                "text": "Kak Rina mengajakku jalan ke Pasar Ikan Tamimaru, tapi hanya mau membelikanku Ikan Asin murah!"
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "sneaky",
                "text": "Padahal di rak atas ada Ikan Salmon merah super mahal yang warnanya berkilau menggiurkan sekali!"
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "happy",
                "text": "Aku mau melompat mencuri Ikan Salmon itu lalu kabur! Jangan sampai tertangkap warga atau nanti ditukar Ikan Asin!"
            }
        ]
    return [
        {
            "speaker": "Donat (12 kg)",
            "mood": "happy",
            "text": "Berhasil lolos ke Jalan Pasar Minato! Di depan kedai ada stok Ikan Salmon yang lebih besar lagi!"
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "hungry",
            "text": "Hati-hati! Pak Pedagang, warga pasar, dan Kak Rina kali ini berlari lebih semangat mengejar kita!"
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "sneaky",
            "text": "Lompat dua kali dengan Panah Atas, berguling di bawah mobil dan plang oranye dengan Spasi atau Panah Bawah!"
        }
    ]
