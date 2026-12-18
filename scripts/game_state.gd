extends Node

var current_level: int = 1
var max_level: int = 2
var loading_done: bool = false
var skip_title_once: bool = false

func get_level_title(lvl: int) -> String:
    if lvl == 1:
        return "LEVEL 1: Misi Tengah Malam"
    return "LEVEL 2: Dapur Siaga Penuh"

func get_level_story(lvl: int) -> Array:
    if lvl == 1:
        return [
            {
                "speaker": "Donat (12 kg)",
                "mood": "hungry",
                "text": "Pukul 02.00 dini hari... Perutku keroncongan hebat! Majikan tega mengganti makananku dengan pelet diet hambar."
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "sneaky",
                "text": "Tapi hidungku mencium aroma salmon panggang segar di dalam kulkas dapur! Saatnya beraksi diam-diam."
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "happy",
                "text": "Kalau CCTV menyorot, aku tinggal menyamar jadi bantal sofa. Bentuk badanku kan bulat sempurna!"
            }
        ]
    return [
        {
            "speaker": "Donat (12 kg)",
            "mood": "happy",
            "text": "Nyamm! Salmon tadi enak sekali... tapi perut bundarku jelas masih muat satu potong terakhir!"
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "hungry",
            "text": "Waduh! Majikan curiga, CCTV ditambah, bebek karet makin banyak, dan Robot Vakum melaju lebih kencang."
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "sneaky",
            "text": "Tidak masalah! Demi potongan salmon pamungkas, kucing gembul ini tidak akan pernah menyerah!"
        }
    ]
