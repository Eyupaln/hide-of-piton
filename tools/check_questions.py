"""NPC sorularının cevaplarını gerçek Python'da çalıştırarak doğrular.

Çalıştır:  python tools/check_questions.py
Bir soruyu değiştirdikten sonra mutlaka çalıştır: yanlış "doğru cevap" öğrenciye
yanlış şey öğretir.

Her soru "check" alanına göre denetlenir:
  output       kod çalıştırılır; çıktı, doğru şıkla aynı olmalı ve başka hiçbir şıkla
               aynı olmamalı (boşluk/satır sonu farkı önemsizdir).
  blank        koddaki ____ doğru şıkla doldurulur; "expect" çıktısını vermeli.
               Yanlış şıklar ise hata vermeli ya da farklı çıktı vermeli.
               İsteğe bağlı: "stdin" (input() için), "after" (sonra çalışacak kod).
  choice_runs  şıkların kendisi koddur; yalnızca doğru şık "expect" çıktısını vermeli.
  none         kavram sorusu, çalıştırılmaz.
Eşleştirme (matching): her sol değerin tipi sağdaki adla aynı olmalı.
"""

import contextlib
import io
import json
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def norm(s: str) -> str:
    return " ".join(str(s).split())


def run(code: str, stdin: str = "") -> tuple[bool, str]:
    """Kodu ayrı bir klasörde çalıştırır. (hatasız mı, çıktı)"""
    out = io.StringIO()
    old_in, old_cwd = sys.stdin, os.getcwd()
    with tempfile.TemporaryDirectory() as tmp:
        os.chdir(tmp)
        sys.stdin = io.StringIO(stdin + "\n")
        try:
            with contextlib.redirect_stdout(out):
                # input() istem metnini çıktıya karıştırmasın (kullanıcının yazdığı gibi)
                env = {"__name__": "__main__", "input": lambda _p="": sys.stdin.readline().rstrip()}
                exec(compile(code, "<soru>", "exec"), env)
            ok = True
        except SystemExit:
            ok = True
        except BaseException:  # noqa: BLE001 - öğrenci kodu her şeyi atabilir
            ok = False
        finally:
            sys.stdin = old_in
            os.chdir(old_cwd)
    return ok, out.getvalue()


def check_question(where: str, q: dict) -> list[str]:
    errs = []
    opts = q.get("options", [])
    c = int(q.get("correct", 0))
    kind = q.get("check", "output")
    if not 0 <= c < len(opts):
        return [f"{where}: correct={c} şık dışında"]
    for key in ("hint", "explain"):
        if not q.get(key):
            errs.append(f"{where}: '{key}' boş")
    code = q.get("python", "")
    stdin = q.get("stdin", "")
    after = q.get("after", "")

    if kind == "output":
        ok, out = run(code, stdin)
        if not ok:
            return errs + [f"{where}: kod hata verdi"]
        if norm(out) != norm(opts[c]):
            errs.append(f"{where}: çıktı {norm(out)!r}, doğru şık {opts[c]!r}")
        for i, o in enumerate(opts):
            if i != c and norm(o) == norm(out):
                errs.append(f"{where}: yanlış şık {o!r} da doğru çıkıyor")
    elif kind == "blank":
        def filled(opt: str) -> str:
            return code.replace("____", opt) + ("\n" + after if after else "")
        ok, out = run(filled(opts[c]), stdin)
        if not ok or norm(out) != norm(q.get("expect", "")):
            errs.append(f"{where}: doğru şıkla çıktı {norm(out)!r} (beklenen {q.get('expect')!r})")
        for i, o in enumerate(opts):
            if i == c:
                continue
            ok2, out2 = run(filled(o), stdin)
            if ok2 and norm(out2) == norm(q.get("expect", "")):
                errs.append(f"{where}: yanlış şık {o!r} da çalışıyor")
    elif kind == "choice_runs":
        for i, o in enumerate(opts):
            ok, out = run(o, stdin)
            good = ok and norm(out) == norm(q.get("expect", ""))
            if i == c and not good:
                errs.append(f"{where}: doğru şık {o!r} beklenen çıktıyı vermiyor")
            if i != c and good:
                errs.append(f"{where}: yanlış şık {o!r} da çalışıyor")
    elif kind != "none":
        errs.append(f"{where}: bilinmeyen check {kind!r}")
    return errs


def check_matching(where: str, mg: dict) -> list[str]:
    errs = []
    for left, right in mg.get("pairs", []):
        try:
            got = type(eval(left)).__name__
        except Exception:  # noqa: BLE001
            got = "?"
        if got != right:
            errs.append(f"{where}: {left} -> {right} değil, {got}")
    return errs


def main() -> int:
    errs = []
    total = 0
    for path in sorted((ROOT / "data").glob("npc_*.json")):
        d = json.loads(path.read_text(encoding="utf-8"))
        mg = d.get("minigame_data", {})
        if "pairs" in mg:
            errs += check_matching(path.name, mg)
            total += len(mg["pairs"])
        for i, q in enumerate(mg.get("questions", [])):
            errs += check_question(f"{path.name} soru {i + 1}", q)
            total += 1
    for e in errs:
        print("HATA", e)
    print(f"{total} soru/eşleşme kontrol edildi, {len(errs)} hata")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
