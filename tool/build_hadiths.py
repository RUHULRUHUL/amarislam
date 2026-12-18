"""Downloads hadiths from HadeethEnc for publishing to Firestore.

    python tool/build_hadiths.py <download-dir> <output.json> [per-category]

Text is republished unchanged, sahih or hasan only, with its grade and source.
Publish the result with firebase_rules_test/publish_hadiths.mjs.
"""
import json
import sys
from pathlib import Path

from build_content import hadith_items

# id, HadeethEnc category numbers, titles
CATEGORIES = [
    ('character', [282], 'Good character', 'উত্তম চরিত্র', 'محاسن الأخلاق'),
    ('faults', [283], 'Faults to avoid', 'যা থেকে বিরত থাকতে হবে', 'مساوئ الأخلاق'),
    ('speech', [287], 'Speech and silence', 'কথা ও নীরবতা', 'الكلام والصمت'),
    ('parents', [273], 'Parents', 'পিতামাতা', 'بر الوالدين'),
    ('greeting', [286], 'Greeting and visiting', 'সালাম ও সাক্ষাৎ', 'السلام والاستئذان'),
]


def main(downloads, output, per_category=6):
    downloads = Path(downloads)
    downloads.mkdir(parents=True, exist_ok=True)
    titles = {c[0]: {'en': c[2], 'bn': c[3], 'ar': c[4]} for c in CATEGORIES}
    items = list(hadith_items(downloads, CATEGORIES, 'hadeeth', limit=per_category))
    for item in items:
        item['categoryTitle'] = titles[item['category']]
    Path(output).write_text(json.dumps(items, ensure_ascii=False, indent=1), encoding='utf-8')
    print('wrote', len(items), 'hadiths')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], *map(int, sys.argv[3:4]))
