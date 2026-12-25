#!/usr/bin/env python3
"""Collects everything App Store Connect needs for this version in one folder outside the repository.
Usage: make-folder.py [framed screenshots folder]   Safe to run again: it only writes its own files."""
import os, re, shutil, sys
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(H, '../../..')
OUT = os.path.normpath(os.path.join(ROOT, '..', 'INTUITION++ 2.3 審査提出'))
LOC = [('ja', '日本語'), ('en', '英語 (アメリカ)'), ('zh-Hant', '中国語 (繁体字)'), ('zh-Hans', '中国語 (簡体字)'), ('ru', 'ロシア語'), ('zh-HK', '参考 広東語 (香港)')]
FIELD = [('App name', '1 名前'), ('Subtitle', '2 サブタイトル'), ('Promotional text', '3 プロモーション用テキスト'), ('Description', '4 概要'),
         ('Keywords', '5 キーワード'), ("What's New in 2.3", '6 このバージョンの最新情報')]
def write(p, t):
    os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'w', encoding='utf-8').write(t.strip() + '\n')
pics = 0
for i, (l, n) in enumerate(LOC, 1):
    d = f'{OUT}/{i} {n}'; t = open(f'{H}/{l}.md', encoding='utf-8').read()
    for f, name in FIELD:
        write(f'{d}/文章/{name}.txt', re.search(r'^## ' + re.escape(f) + r'(?: \(.*?\))?\n\n(.*?)(?=\n## |\Z)', t, re.S | re.M)[1])
    if len(sys.argv) > 1 and os.path.isdir(f'{sys.argv[1]}/{l}'):
        os.makedirs(f'{d}/画像 6.9インチ', exist_ok=True)
        for f in sorted(os.listdir(f'{sys.argv[1]}/{l}')):
            im = Image.open(f'{sys.argv[1]}/{l}/{f}').convert('RGB'); assert im.size == (1320, 2868), f
            im.save(f'{d}/画像 6.9インチ/{f[:-4]}.jpg', quality=93); pics += 1
            os.makedirs(f'{d}/画像 6.3インチ', exist_ok=True)   # the size App Store Connect asks for
            im.resize((1206, 2622), Image.LANCZOS).save(f'{d}/画像 6.3インチ/{f[:-4]}.jpg', quality=93)
rel = open(f'{H}/release-2.3.md', encoding='utf-8').read()
write(f'{OUT}/共通/審査メモ (App Review).txt', re.search(r'## App Review notes\n\n(.*?)\n## ', rel, re.S)[1])
write(f'{OUT}/共通/順位表の設定.txt', 'Game Center → ランキング → 繰り返し (毎日)\nランキングID: intuition.daily.first\n並び順: 高い順 / 整数\n\n' + re.search(r'\| Locale \| Leaderboard.*?(?=\n\n)', rel, re.S)[0])
shutil.copy(f'{ROOT}/BoomOrBonus/Assets.xcassets/AppIcon.appiconset/IntuitionIcon.png', f'{OUT}/共通/アイコン 1024.png')
write(f'{OUT}/最初に読む.txt', '''INTUITION++ 2.3 (ビルド5) 審査提出用

中身
・1〜6: 言語ごとの文章と画像 (登録に使うのは6.3インチ、1206×2622)。6 の香港向けは参考用 (2.2 の提出資料は 1〜5 の言語)
・共通: 審査メモ、順位表の設定、アイコン

アップロード (Xcode)
1. BoomOrBonus-next フォルダの BoomOrBonus.xcworkspace を開く (BoomOrBonus フォルダは古いコードなので使わない)
2. Settings → Accounts に Apple ID を追加
3. 上の端末名を「Any iOS Device」にして、Product → Archive
4. Distribute App → App Store Connect → Upload

友だち用ページ: https://changch223.github.io/intuition/ (公開済み)
''')
print(OUT, 'pictures', pics)
