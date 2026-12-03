"""data/ klasöründeki npc_XX.json ve radio_TX.json dosyalarını üretir.

İçerikleri düzenlemek için bu dosyayı güncelleyip tekrar çalıştır:
    python tools/gen_data.py

Not: Oyun çalışırken JSON'ları elle de düzenleyebilirsin; bu betik yalnızca
başlangıç verisini üretmek için.
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")

NPCS = [
    {
        "id": "npc_01",
        "name": "Bilet Gişesi",
        "zone": "entrance",
        "is_red_herring": False,
        "dialogue": [
            "Hoş geldin dedektif. Bu sabah her şey normaldi...",
            "Bilet kayıtlarına bakmamı istersen, önce bir el at.",
        ],
        "minigame": "res://minigames/matching.tscn",
        "clue": "Sabah 9'dan önce 12 kişi girmiş; çıkışta kimse piton taşımamış.",
        "minigame_data": {
            "prompt": "Bilet numaralarını türleriyle eşleştir.",
            "pairs": [["A-104", "Aile"], ["B-207", "Öğrenci"], ["C-315", "Grup"]],
        },
    },
    {
        "id": "npc_02",
        "name": "Dondurmacı",
        "zone": "entrance",
        "is_red_herring": True,
        "dialogue": [
            "Piton mı? Ben onu kafede gördüm, yemin ederim!",
            "Kanıt mı? Önce doğru siparişi hazırla, ondan sonra konuşuruz.",
        ],
        "minigame": "res://minigames/quiz.tscn",
        "clue": "Yılan kafeye gitti, orada bir masanın altında saklanıyor.",
        "minigame_data": {
            "question": "3 külah (25 TL) ve 1 su (10 TL) alan müşteri kaç TL öder?",
            "options": ["75 TL", "85 TL", "95 TL", "65 TL"],
            "correct": 1,
        },
    },
    {
        "id": "npc_03",
        "name": "Simitçi",
        "zone": "cafe",
        "is_red_herring": False,
        "dialogue": [
            "Sabah bir çocuk koşarak geçti, elinde bir şey vardı.",
            "Para üstünü doğru verirsen, ne gördüğünü anlatırım.",
        ],
        "minigame": "res://minigames/quiz.tscn",
        "clue": "Bir çocuk sabah sürüngenler tarafına koşarken bir şey görmüş.",
        "minigame_data": {
            "question": "Simit 8 TL. Müşteri 50 TL verdi. Para üstü kaç TL?",
            "options": ["38 TL", "40 TL", "42 TL", "48 TL"],
            "correct": 2,
        },
    },
    {
        "id": "npc_04",
        "name": "Çocuk",
        "zone": "cafe",
        "is_red_herring": False,
        "dialogue": [
            "Ben yılanı gördüm! Ama annem inanmıyor.",
            "Kartları eşleştirirsen sana tam nerede olduğunu söylerim.",
        ],
        "minigame": "res://minigames/matching.tscn",
        "clue": "Yılan çalıların arkasında kayboldu, sonra uzun bir iz bıraktı.",
        "minigame_data": {
            "prompt": "Hafıza kartlarını eşleştir.",
            "pairs": [["Piton", "Sürüngen"], ["Kafes", "Kilit"], ["Sera", "Sıcak"]],
        },
    },
    {
        "id": "npc_05",
        "name": "Turist Fotoğrafçı",
        "zone": "animals",
        "is_red_herring": True,
        "dialogue": [
            "Bu karelerden birinde bir iz var, ama emin değilim.",
            "Farkı bulursan sana hangi fotoğraf olduğunu söylerim.",
        ],
        "minigame": "res://minigames/click_find.tscn",
        "clue": "Eski bir deri izi var; yılan kuzeye, kaya havuzuna gitmiş olmalı.",
        "minigame_data": {
            "prompt": "Fotoğraftaki kırık çiti bul.",
            "target": [0.72, 0.41],
            "image_hint": "kafesler, çit, kaya havuzu, gölge",
        },
    },
    {
        "id": "npc_06",
        "name": "Yaşlı Bakıcı",
        "zone": "animals",
        "is_red_herring": False,
        "dialogue": [
            "Zeytin'i çocukluğundan beri tanırım.",
            "Yardım edersen sana iz hakkında bir şey söylerim.",
        ],
        "minigame": "res://minigames/matching.tscn",
        "clue": "İz arka bahçeye doğru gidiyor; toprak orada hâlâ nemli.",
        "minigame_data": {
            "prompt": "İz listesindeki indeksleri zeminlerle eşleştir.",
            "pairs": [["izler[0]", "kum"], ["izler[1]", "çamur"], ["izler[2]", "sera"]],
            "python": "izler = [\"kum\", \"çamur\", \"sera\"]\nprint(len(izler))",
        },
    },
    {
        "id": "npc_07",
        "name": "Kafe Garsonu",
        "zone": "cafe",
        "is_red_herring": True,
        "dialogue": [
            "Yılan mutfağa girdi, tabaklar devrildi!",
            "Sipariş döngüsünü çözersen detay veririm.",
        ],
        "minigame": "res://minigames/quiz.tscn",
        "clue": "Piton mutfağa girdi, buzdolabının arkasında saklanıyor.",
        "minigame_data": {
            "question": "for i in range(3): print(i) — ekrana ne yazar?",
            "options": ["1 2 3", "0 1 2", "0 1 2 3", "3"],
            "correct": 1,
            "python": "for i in range(3):\n    print(i)",
        },
    },
    {
        "id": "npc_08",
        "name": "Güvenlik Amiri",
        "zone": "animals",
        "is_red_herring": False,
        "dialogue": [
            "Kamera kaydına baktım ama kod kısmı bulanık.",
            "Çıktıyı doğru tahmin et, kaydı birlikte izleyelim.",
        ],
        "minigame": "res://minigames/quiz.tscn",
        "clue": "Kamera kaydında gölge sera yönüne gidiyor; saat 09:12.",
        "minigame_data": {
            "question": "x = 5\\ny = x * 2\\nprint(y) — çıktı nedir?",
            "options": ["5", "7", "10", "25"],
            "correct": 2,
            "python": "x = 5\ny = x * 2\nprint(y)",
        },
    },
    {
        "id": "npc_09",
        "name": "Bahçıvan",
        "zone": "backyard",
        "is_red_herring": False,
        "dialogue": [
            "Bu sabah çalıların biri yerinden oynamış.",
            "Hangisi olduğunu bulursan sana yönünü söylerim.",
        ],
        "minigame": "res://minigames/click_find.tscn",
        "clue": "Sarsılan çalı sera yolunun tam üstünde; oradan geçmiş.",
        "minigame_data": {
            "prompt": "Sarsılmış çalıyı işaretle.",
            "target": [0.34, 0.62],
            "image_hint": "çalılar, sera kapısı, taş yol",
        },
    },
    {
        "id": "npc_10",
        "name": "Hediyelik Eşya Satıcısı",
        "zone": "entrance",
        "is_red_herring": True,
        "dialogue": [
            "Yılan havuzda yüzüyordu, kendi gözümle gördüm!",
            "Önce benimle pazarlık yap, sonra anlatırım.",
        ],
        "minigame": "res://minigames/quiz.tscn",
        "clue": "Piton havuza düştü, orada yüzüyor.",
        "minigame_data": {
            "question": "200 TL'lik ürüne %25 indirim yapılırsa fiyat kaç TL olur?",
            "options": ["125 TL", "150 TL", "160 TL", "175 TL"],
            "correct": 1,
        },
    },
    {
        "id": "npc_11",
        "name": "Sokak Sanatçısı",
        "zone": "backyard",
        "is_red_herring": False,
        "dialogue": [
            "Şüpheli görünen biri vardı, ama sanatçıyım; yanılabilirim.",
            "Doğru soruyu seçersen gerçekten ne gördüğümü anlatırım.",
        ],
        "minigame": "res://minigames/choice.tscn",
        "clue": "Uzun paltolu biri sabah arka bahçede dolaşıyordu, elinde kamera vardı.",
        "minigame_data": {
            "prompt": "Onu en iyi hangi soruyla tarif ettirebilirsin?",
            "options": [
                "Ne renk ayakkabı giyiyordu?",
                "Elinde ne vardı?",
                "Kaç yaşındaydı?",
            ],
            "correct": 1,
        },
    },
    {
        "id": "npc_12",
        "name": "Şüpheli Ziyaretçi",
        "zone": "backyard",
        "is_red_herring": False,
        "dialogue": [
            "Bana şüpheli diyorlar, oysa sadece fotoğrafçıyım.",
            "Bana inanıp inanmadığını söyle, sana bir şey göstereceğim.",
        ],
        "minigame": "res://minigames/choice.tscn",
        "clue": "Kilit ipucu: sera sıcak ve nemli; piton kesinlikle orada uyuyor.",
        "minigame_data": {
            "prompt": "Adamın ifadesindeki tek tutarsızlığı yakala.",
            "options": [
                "Sabah 9'da girişteydi.",
                "Yılanı hiç görmedi.",
                "Seraya hiç girmedi, ama sera kapısı hâlâ ıslak.",
            ],
            "correct": 2,
        },
    },
]

RADIO = [
    {
        "id": "radio_T1",
        "speaker": "Şef",
        "role": "Merkez",
        "trigger": "game_start",
        "messages": [
            "Dedektif, Zeytin bu sabah 09:00'da kayboldu.",
            "Ekip bölgelere dağıldı. Defterini aç, ipuçlarını yaz.",
            "5 sağlam ipucu bulmadan arka bahçe kapısı açılmaz.",
        ],
    },
    {
        "id": "radio_T2",
        "speaker": "İzci",
        "role": "İz takibi",
        "trigger": "clue_3",
        "messages": [
            "Toprakta taze bir iz var... galiba güneye gidiyor.",
            "Yok yok, yanlış okumuşum. Doğuya bak.",
        ],
    },
    {
        "id": "radio_T3",
        "speaker": "Veteriner",
        "role": "Davranış",
        "trigger": "clue_2",
        "messages": [
            "Pitonlar sıcak ve nemli yerleri seçer.",
            "Serayı kontrol etmeni öneririm.",
        ],
    },
    {
        "id": "radio_T4",
        "speaker": "Güvenlik",
        "role": "Kamera",
        "trigger": "clue_4",
        "messages": [
            "Kamera kaydında 09:12'de bir gölge var.",
            "Gölge sürüngenler tarafından çıkıp kuzeye dönüyor.",
        ],
    },
    {
        "id": "radio_T5",
        "speaker": "Bakıcı",
        "role": "Alışkanlık",
        "trigger": "clue_5",
        "messages": [
            "Zeytin öğleden sonraları hep uyur.",
            "Sıcak bir köşe bulduysa, kımıldatmadan yatar.",
        ],
    },
    {
        "id": "radio_T6",
        "speaker": "Stajyer",
        "role": "Stajyer",
        "trigger": "clue_6",
        "messages": [
            "Şey... kafesin kilidiyle oynuyordum, ama kapattım.",
            "Galiba kapattım. Tam kapatmamış olabilirim.",
            "Seranın kilidi de bozuktu, yani... oraya girebilir mi?",
        ],
    },
]


def write_json(name, obj):
    path = os.path.join(DATA, name)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(obj, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    return path


def main():
    os.makedirs(DATA, exist_ok=True)
    for npc in NPCS:
        write_json(npc["id"] + ".json", npc)
    for radio in RADIO:
        write_json(radio["id"] + ".json", radio)

    index = {
        "npcs": [{"id": n["id"], "name": n["name"], "zone": n["zone"],
                  "red_herring": n["is_red_herring"]} for n in NPCS],
        "radio": [{"id": r["id"], "speaker": r["speaker"]} for r in RADIO],
        "zones": {
            "entrance": ["npc_01", "npc_02", "npc_10"],
            "cafe": ["npc_03", "npc_04", "npc_07"],
            "animals": ["npc_05", "npc_06", "npc_08"],
            "backyard": ["npc_09", "npc_11", "npc_12"],
        },
    }
    write_json("index.json", index)
    print(f"{len(NPCS)} NPC + {len(RADIO)} telsiz + index.json yazıldı -> {DATA}")


if __name__ == "__main__":
    main()
