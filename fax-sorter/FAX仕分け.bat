@echo off & chcp 65001 >nul & where py >nul 2>&1 || (echo Python wo install shimasu... & winget install -e --id Python.Python.3.12 --accept-package-agreements --accept-source-agreements & echo. & echo Owattara kono gamen wo tojite, kono file wo mou ichido double-click shite kudasai. & pause & exit /b) & (if not exist "C:\Program Files\Tesseract-OCR\tesseract.exe" winget install -e --id UB-Mannheim.TesseractOCR --accept-package-agreements --accept-source-agreements) & py -m pip install -q pypdf pypdfium2 pytesseract pillow & py -x "%~f0" & pause & exit /b
# -*- coding: utf-8 -*-
"""FAX PDF 自動仕分けツール（Windows用）
監視フォルダに届いたPDFから電話番号を読み取り、番号ごとのフォルダへ移動します。
読み取れないものは「未分類」へ。起動したままにしておけば、届くたびに自動で仕分けます。
"""
import re, shutil, sys, time, unicodedata
from pathlib import Path

# ===== 設定（ここだけ変えてください） =====
WATCH_DIR = Path(r"C:\Users\user\Desktop\FAX受信文書")      # FAXのPDFが届くフォルダ
OUT_DIR   = Path(r"C:\Users\user\Desktop\FAX仕分け済み")  # 番号ごとのフォルダを作る場所
# 番号の近くにこの言葉があれば、その番号を優先（送信元の番号）
KEYWORDS  = ["送信元", "発信元", "差出人", "FROM", "From", "TEL", "Tel", "FAX", "Fax", "ファックス"]
USE_OCR   = True      # 文字が取れない（画像だけの）PDFをOCRで読む。要 Tesseract
# 番号 → フォルダ名（ここに足せば会社名のフォルダになります。ハイフンなしで書く）
NAMES = {
    "0366726294": "サンレー",
    "0366796290": "サンレー2",
    "0979276737": "JA2",
    "0979276836": "JA",
    "0979542444": "JA耶馬溪",
    "0979270311": "さいえん",
    "0979242080": "さいえん本社",
    "0979251485": "さいえん2",
    "0979220171": "サンレー",
    "0979324444": "JA3",
}
INTERVAL  = 5         # 何秒ごとに確認するか
# =========================================

PHONE_RE = re.compile(r"(0\d{1,4})[-ー−‐\s)）(（]*(\d{1,4})[-ー−‐\s)）]*(\d{3,4})")

def pdf_text(path):
    from pypdf import PdfReader
    r = PdfReader(str(path))
    return "\n".join((p.extract_text() or "") for p in r.pages[:2])

def ocr_text(path):
    import pypdfium2 as pdfium, pytesseract
    pytesseract.pytesseract.tesseract_cmd = r"C:\Program Files\Tesseract-OCR\tesseract.exe"
    pdf = pdfium.PdfDocument(str(path))
    out = []
    for i in range(min(2, len(pdf))):
        img = pdf[i].render(scale=3).to_pil()
        out.append(pytesseract.image_to_string(img, lang="eng"))
    return "\n".join(out)

def find_number(text):
    text = unicodedata.normalize("NFKC", text)
    cands = []
    for m in PHONE_RE.finditer(text):
        num = "".join(m.groups())
        if not 10 <= len(num) <= 11:
            continue
        near = text[max(0, m.start() - 15):m.start()]
        score = 1 if any(k in near for k in KEYWORDS) else 0
        cands.append((-score, m.start(), num))
    if not cands:
        return None
    cands.sort()
    return cands[0][2]

def read_number(path):
    try:
        n = find_number(pdf_text(path))
        if n or not USE_OCR:
            return n
    except Exception as e:
        print("  文字抽出失敗:", e)
    if USE_OCR:
        try:
            return find_number(ocr_text(path))
        except Exception as e:
            print("  OCR失敗（Tesseract未導入？）:", e)
    return None

def unique(dest):
    if not dest.exists():
        return dest
    i = 1
    while True:
        d = dest.with_name(f"{dest.stem}_{i}{dest.suffix}")
        if not d.exists():
            return d
        i += 1

def is_ready(p):
    # 受信中のファイルを避ける：サイズが変化していなければ完了とみなす
    s = p.stat().st_size
    time.sleep(1)
    return s > 0 and s == p.stat().st_size

def process(p):
    num = read_number(p)
    if not num:
        print("  番号を読み取れませんでした:", p.name)
    folder = OUT_DIR / (NAMES.get(num, num) if num else "未分類")
    folder.mkdir(parents=True, exist_ok=True)
    dest = unique(folder / p.name)
    shutil.move(str(p), str(dest))
    print(f"{p.name} -> {folder.name}")

def candidates():
    for p in sorted(WATCH_DIR.rglob("*")):
        if p.is_file() and OUT_DIR not in p.parents:
            yield p

def main():
    existed = WATCH_DIR.exists()
    WATCH_DIR.mkdir(parents=True, exist_ok=True)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    once = "--once" in sys.argv
    print("見張っているフォルダ:", WATCH_DIR)
    if not existed:
        print("!! このフォルダは存在しなかったので新しく作りました。FAXの保存先が違う可能性があります。")
    last = None
    while True:
        files = list(candidates())
        names = [f.name for f in files]
        if names != last:
            print(f"[{time.strftime('%H:%M:%S')}] フォルダ内のファイル: {len(files)}個", names[:10])
            last = names
        for p in files:
            if p.suffix.lower() in (".pdf", "") :
                if is_ready(p):
                    try:
                        process(p)
                    except Exception as e:
                        print("エラー:", p.name, e)
            else:
                print("  PDF以外のためスキップ:", p.name)
        if once:
            break
        time.sleep(INTERVAL)

if __name__ == "__main__":
    main()
