extends Node

var current_level: int = 1
var max_level: int = 2
var best_distance: int = 0
var loading_done: bool = false
var skip_title_once: bool = false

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
                "text": "Kak Rina membawaku jalan-jalan ke pasar kota, tapi malah melarangku jajan karena aku sedang diet!"
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "sneaky",
                "text": "Lihat di depan sana! Ada lapak ikan segar dengan potongan salmon super besar yang tidak dijaga ketat."
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "happy",
                "text": "Aku mau curi salmon itu dulu lalu lari sekuat tenaga melewati atap tenda pasar! Jangan sampai tertangkap Kak Rina!"
            }
        ]
    return [
        {
            "speaker": "Donat (12 kg)",
            "mood": "happy",
            "text": "Hore! Aku lolos sampai ke Pasar Induk Kota! Lapak salmon di sini jauh lebih besar dan harum sekali."
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "hungry",
            "text": "Waduh, pedagang pasar dan Kak Rina kali ini berlari lebih kencang! Jalanan juga penuh peti dan papan gantung."
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "sneaky",
            "text": "Curi salmonnya, lompat dua kali melewati genangan air, dan guling di bawah papan. Ayo pecahkan rekor jarak!"
        }
    ]
