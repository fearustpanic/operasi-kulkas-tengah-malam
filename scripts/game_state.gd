extends Node

var current_level: int = 1
var max_level: int = 2
var best_distance: int = 0
var loading_done: bool = false
var skip_title_once: bool = false

var cat_skin_index: int = 0

var cat_skins: Array[Dictionary] = [
    {
        "name": "Oren Tutul",
        "base": Color("#FFBE76"),
        "spot": Color("#9E5425"),
        "stripe": Color("#D97A32"),
        "belly": Color("#FFF1DF"),
        "cheek": Color("#FF9A8B"),
        "nose": Color("#E08E98")
    },
    {
        "name": "Moka Latte",
        "base": Color("#D4A373"),
        "spot": Color("#6B4226"),
        "stripe": Color("#9C6644"),
        "belly": Color("#FFF6EC"),
        "cheek": Color("#FFA5AB"),
        "nose": Color("#D9828E")
    },
    {
        "name": "Abu Mochi",
        "base": Color("#BDC9D8"),
        "spot": Color("#5B6B7F"),
        "stripe": Color("#8395AB"),
        "belly": Color("#F5F9FD"),
        "cheek": Color("#FF9EBB"),
        "nose": Color("#F08CA8")
    },
    {
        "name": "Putih Salju",
        "base": Color("#FAF6F0"),
        "spot": Color("#D8CEBF"),
        "stripe": Color("#E5DDD1"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#FFA8C5"),
        "nose": Color("#FF9EBB")
    },
    {
        "name": "Belang Tiga",
        "base": Color("#FFF7EC"),
        "spot": Color("#4A352A"),
        "stripe": Color("#FF9F4A"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#FF9EBB"),
        "nose": Color("#F28CA4")
    },
    {
        "name": "Stroberi Pink",
        "base": Color("#FFC2D1"),
        "spot": Color("#E06D8B"),
        "stripe": Color("#F288A4"),
        "belly": Color("#FFF0F5"),
        "cheek": Color("#FF758F"),
        "nose": Color("#E85D75")
    }
]

func get_cat_palette() -> Dictionary:
    var idx: int = clampi(cat_skin_index, 0, cat_skins.size() - 1)
    return cat_skins[idx]

func get_level_title(lvl: int) -> String:
    if lvl == 1:
        return "LEVEL 1: Pasar Malam Gang Kucing"
    return "LEVEL 2: Pasar Induk Kota"

func get_level_story(lvl: int) -> Array:
    if lvl == 1:
        return [
            {
                "speaker": "Donat (12 kg)",
                "mood": "hungry",
                "text": "Kak Rina membawaku ke pasar kota, tapi malah melarangku jajan karena katanya aku terlalu bulat!"
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "sneaky",
                "text": "Lihat di depan sana! Ada lapak ikan segar dengan potongan salmon super besar yang menggoda."
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "happy",
                "text": "Aku mau curi salmon itu dulu lalu lari dan berguling seperti bola bulu! Jangan sampai tertangkap Kak Rina!"
            }
        ]
    return [
        {
            "speaker": "Donat (12 kg)",
            "mood": "happy",
            "text": "Hore! Aku lolos sampai Pasar Induk Kota! Lapak salmon di sini jauh lebih besar dan harum sekali."
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "hungry",
            "text": "Waduh, Kak Rina dan pedagang pasar berlari lebih kencang! Jalanan penuh keranjang semangka, karung beras, dan lampion gantung."
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "sneaky",
            "text": "Gunakan Panah Atas untuk lompat dua kali, dan Spasi atau Panah Bawah untuk berguling jadi bola kucing!"
        }
    ]
