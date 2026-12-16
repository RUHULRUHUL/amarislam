"""Builds the learning content files.

    python -I -X utf8 tool/build_content.py <download folder> <repo root>
    python -I -X utf8 tool/build_content.py --publish <repo root>
    python -I -X utf8 tool/build_content.py --ramadan <download folder> <repo root>

The first form downloads (only what the folder does not already hold) and
writes `content/`, every item marked "pending". Review decisions already in
`content/` are kept as long as the item's text has not changed.

The second form copies only approved items to `assets/content/`, which is what
release builds contain. Run it after changing a review status.

Sources: HadeethEnc.com (republished unchanged, source named), Wikipedia
(CC BY-SA 4.0). The Wudu, Ghusl and Salah steps come from `tool/guides.json`. Quran duas hold only a verse range; the app shows its own
verified Quran text.
"""
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import date
from pathlib import Path

AGENT = 'content-builder/1.0 (offline app content build)'

# id, HadeethEnc category numbers, titles
HADITH_CATEGORIES = [
    ('morning_evening', [301], 'Morning and evening', 'সকাল ও সন্ধ্যা', 'أذكار الصباح والمساء'),
    ('dhikr', [302], 'Daily dhikr', 'প্রতিদিনের যিকির', 'الذكر المطلق'),
    ('home_mosque', [303, 305, 306], 'Home and mosque', 'ঘর ও মসজিদ', 'المنزل والمسجد'),
    ('occasions', [308], 'Food, sleep, travel', 'খাওয়া, ঘুম, সফর', 'الطعام والنوم والسفر'),
    ('hardship', [307], 'In difficulty', 'বিপদের সময়', 'عند الشدة'),
    ('general', [313], 'Duas of the Prophet', 'নবীজির দোয়া', 'الأدعية المأثورة'),
]

# surah, first ayah, last ayah, titles (written for this app, to be reviewed)
QURAN_DUAS = [
    (2, 127, 127, 'Acceptance of our deeds', 'আমল কবুলের দোয়া', 'طلب قبول العمل'),
    (2, 201, 201, 'Good in this life and the next', 'দুনিয়া ও আখিরাতের কল্যাণ', 'خير الدنيا والآخرة'),
    (2, 286, 286, 'Not to be burdened beyond strength', 'সাধ্যাতীত বোঝা না চাপানোর দোয়া', 'رفع الحرج'),
    (3, 8, 8, 'A heart that stays guided', 'হিদায়াতে অটল থাকার দোয়া', 'الثبات على الهداية'),
    (3, 16, 16, 'Forgiveness and safety from the Fire', 'ক্ষমা ও জাহান্নাম থেকে মুক্তি', 'المغفرة والوقاية من النار'),
    (7, 23, 23, 'Repentance of Adam', 'আদম (আ.)-এর তওবা', 'توبة آدم عليه السلام'),
    (14, 40, 41, 'Prayer for oneself and parents', 'নিজের ও পিতামাতার জন্য দোয়া', 'الدعاء للنفس والوالدين'),
    (17, 24, 24, 'Mercy for parents', 'পিতামাতার প্রতি রহমতের দোয়া', 'الرحمة للوالدين'),
    (18, 10, 10, 'Mercy and right guidance', 'রহমত ও সঠিক পথের দোয়া', 'الرحمة والرشد'),
    (20, 25, 28, 'Ease and clear speech', 'কাজ সহজ ও কথা স্পষ্ট করার দোয়া', 'تيسير الأمر'),
    (20, 114, 114, 'More knowledge', 'জ্ঞান বৃদ্ধির দোয়া', 'زيادة العلم'),
    (21, 87, 87, 'Dua of Yunus in distress', 'বিপদে ইউনুস (আ.)-এর দোয়া', 'دعاء يونس عليه السلام'),
    (23, 118, 118, 'Forgiveness and mercy', 'ক্ষমা ও রহমতের দোয়া', 'المغفرة والرحمة'),
    (25, 74, 74, 'A family that brings joy', 'চোখ জুড়ানো পরিবারের দোয়া', 'قرة الأعين'),
    (28, 24, 24, 'When in need', 'অভাবের সময় দোয়া', 'عند الحاجة'),
    (59, 10, 10, 'Forgiveness for those before us', 'পূর্ববর্তী মুমিনদের জন্য ক্ষমা', 'الدعاء للسابقين'),
]

# Bangla Wikipedia's meanings for these two do not match their Arabic.
KALIMA_BAD_BANGLA = {3, 4}
KALIMA_NAMES = [
    ('Kalima Tayyibah', 'কালিমা তাইয়্যিবা', 'الكلمة الطيبة'),
    ('Kalima Shahadah', 'কালিমা শাহাদাত', 'كلمة الشهادة'),
    ('Kalima Tamjid', 'কালিমা তামজিদ', 'كلمة التمجيد'),
    ('Kalima Tawhid', 'কালিমা তাওহিদ', 'كلمة التوحيد'),
    ('Kalima Istighfar', 'কালিমা ইস্তিগফার', 'كلمة الاستغفار'),
    ('Kalima Radd al-Kufr', 'কালিমা রদ্দে কুফর', 'كلمة رد الكفر'),
]


def fetch(url, file):
    """Downloads JSON once; later runs read the saved copy."""
    if not file.exists():
        request = urllib.request.Request(url, headers={'User-Agent': AGENT})
        for attempt in range(5):
            try:
                with urllib.request.urlopen(request, timeout=60) as response:
                    file.write_bytes(response.read())
                break
            except urllib.error.HTTPError as e:
                if e.code != 429 or attempt == 4:
                    raise
                time.sleep(60)
        time.sleep(0.4)
    return json.loads(file.read_text(encoding='utf-8'))


def clean(text):
    return text.replace('\r', '').strip()


def title(en, bn, ar):
    return {'en': en, 'bn': bn, 'ar': ar}


def item(id, category, source, titles, **fields):
    return {
        'id': id,
        'category': category,
        'source': source,
        'title': titles,
        **fields,
        'reviewStatus': 'pending',
        'reviewer': None,
        'contentVersion': 1,
    }


# ---------------------------------------------------------------- duas

def quran_duas(surahs):
    for surah, first, last, en, bn, ar in QURAN_DUAS:
        name = surahs[surah - 1]['nameEnglish']
        ref = f'{surah}:{first}' + (f'-{last}' if last != first else '')
        yield item(
            f'quran-{surah}-{first}', 'quran', 'quran', title(en, bn, ar),
            quran={'surah': surah, 'from': first, 'to': last},
            references=[{
                'label': title(f'Quran {ref} ({name})', f'কুরআন {ref}', f'القرآن {ref}'),
                'url': f'https://quran.com/{surah}/{first}',
            }],
        )


# Manners (adab): HadeethEnc categories, one section each.
MANNERS_CATEGORIES = [
    ('greeting', [286], 'Greeting and visiting', 'সালাম ও সাক্ষাৎ', 'السلام والاستئذان'),
    ('speech', [287], 'Speech and silence', 'কথা ও নীরবতা', 'الكلام والصمت'),
    ('eating', [290], 'Eating and drinking', 'খাওয়া ও পান করা', 'الأكل والشرب'),
    ('parents', [273], 'Parents', 'পিতামাতা', 'بر الوالدين'),
    ('sick', [297], 'Visiting the sick', 'রোগী দেখা', 'عيادة المريض'),
    ('sleep', [293], 'Sleeping and waking', 'ঘুম ও জাগরণ', 'النوم والاستيقاظ'),
    ('dress', [298, 296, 291], 'Dress, sneezing, the road', 'পোশাক, হাঁচি, পথ', 'اللباس والعطاس والطريق'),
]

# Daily quotes: the shorter reports on character, kept to one or two lines.
QUOTE_CATEGORIES = [
    ('virtues', [282], 'Good character', 'উত্তম চরিত্র', 'محاسن الأخلاق'),
    ('warnings', [283], 'Faults to avoid', 'যা থেকে বিরত থাকতে হবে', 'مساوئ الأخلاق'),
]
# Reports about narrow rulings or unclear wording that suit no daily card.
QUOTE_SKIP = {'8914', '8945'}
QUOTE_MAX_ARABIC = 230
QUOTE_MAX_ENGLISH = 330


def hadith_duas(downloads):
    return hadith_items(downloads, HADITH_CATEGORIES, 'hadeeth')


def hadith_items(downloads, categories, prefix, short=False, limit=None):
    api = 'https://hadeethenc.com/api/v1/hadeeths'
    seen = set()
    for category, numbers, *_ in categories:
        for number in numbers:
            listing = fetch(
                f'{api}/list/?language=en&category_id={number}&page=1&per_page=100',
                downloads / f'list_{number}.json',
            )['data']
            # The source site slows downloads, so each section is capped.
            for row in listing[:limit]:
                key = row['id']
                if key in seen or (short and key in QUOTE_SKIP):
                    continue
                seen.add(key)
                try:
                    one = {
                        lang: fetch(f'{api}/one/?language={lang}&id={key}',
                                    downloads / f'h_{key}_{lang}.json')
                        for lang in ('en', 'bn', 'ar')
                    }
                except urllib.error.HTTPError as e:
                    if e.code != 404:
                        raise
                    print('skipped, no translation', key)
                    continue
                grade_ar = clean(one['en']['grade_ar'])
                # Only sound (sahih) or good (hasan) reports.
                if not ('صحيح' in grade_ar or 'حسن' in grade_ar):
                    print('skipped, grade', key, grade_ar)
                    continue
                ar = one['ar']
                arabic = clean(one['en']['hadeeth_ar'])
                text = {l: clean(one[l]['hadeeth']) for l in ('en', 'bn')}
                if not arabic or not all(text.values()):
                    print('skipped, missing text', key)
                    continue
                if short and (len(arabic) > QUOTE_MAX_ARABIC or len(text['en']) > QUOTE_MAX_ENGLISH):
                    continue
                yield item(
                    f'{prefix}-{key}', category, 'hadeethenc',
                    title(clean(one['en']['title']), clean(one['bn']['title']),
                          clean(ar['title'])),
                    arabic=arabic,
                    text=text,
                    grade=title(clean(one['en']['grade']), clean(one['bn']['grade']), grade_ar),
                    references=[{
                        'label': title(clean(one['en']['attribution']),
                                       clean(one['bn']['attribution']),
                                       clean(one['en']['attribution_ar'])),
                        'url': f'https://hadeethenc.com/en/browse/hadith/{key}',
                    }],
                )


# ---------------------------------------------------------------- Wikipedia

def wiki(lang, page, file):
    query = urllib.parse.urlencode({
        'action': 'parse', 'page': page, 'prop': 'wikitext|revid',
        'redirects': 1, 'format': 'json',
    })
    data = file
    if data.exists():
        parsed = json.loads(data.read_text(encoding='utf-8'))
    else:
        parsed = fetch(f'https://{lang}.wikipedia.org/w/api.php?{query}',
                       file.with_suffix('.raw.json'))['parse']
        data.write_text(json.dumps(parsed, ensure_ascii=False), encoding='utf-8')
    url = f'https://{lang}.wikipedia.org/w/index.php?oldid={parsed["revid"]}'
    return parsed['wikitext']['*'], url


def table_rows(text):
    start = text.index('{|')
    return text[start:text.index('\n|}', start)].split('\n|-')[1:]


def plain(cell):
    cell = re.sub(r'<ref[^>]*/>|<ref[^>]*>.*?</ref>', '', cell, flags=re.S)
    cell = re.sub(r'<[^>]+>', ' ', cell)
    cell = re.sub(r'\[\[(?:[^\]|]*\|)?([^\]]*)\]\]', r'\1', cell)
    cell = re.sub(r"'{2,}", '', cell)
    return re.sub(r'\s+', ' ', cell).strip()


def cells(row):
    row = re.sub(r'<ref[^>]*/>|<ref[^>]*>.*?</ref>', '', row, flags=re.S)
    return re.split(r'\|\||\n\s*\|', row)


def bare(arabic):
    """Letters only, to match the same name written with different marks."""
    arabic = re.sub('[^ء-يٱ ]', '', arabic)
    arabic = re.sub('[أإآٱ]', 'ا', arabic).replace(' ', '')
    arabic = arabic.replace('\u0640', '').replace('ى', 'ي')
    return arabic.removeprefix('ال')


def names(downloads):
    bn_text, bn_url = wiki('bn', 'আল্লাহর ৯৯টি নাম', downloads / 'names_bn.json')
    en_text, en_url = wiki('en', 'Names of God in Islam', downloads / 'names_en.json')

    english = {}
    for row in table_rows(en_text):
        parts = cells(row)
        for i, part in enumerate(parts):
            found = re.search(r"\{\{[Hh]uge\|'*([^'}]+)", part)
            if found and i + 2 < len(parts):
                roman = plain(parts[i + 1]).split('|')[-1].strip()
                meaning = plain(parts[i + 2].lstrip('|')).strip(' /.')
                english[bare(found[1])] = (roman, meaning)
                break

    result = []
    for row in table_rows(bn_text):
        parts = cells(row)
        for i, part in enumerate(parts):
            found = re.search(r'\{\{lang\|ar\|([^}]+)\}\}', part)
            if found and i + 3 < len(parts):
                arabic = found[1].split('|')[0].strip()
                result.append((arabic, plain(parts[i + 2]), plain(parts[i + 3])))
                break
    assert len(result) == 99, f'expected 99 names, found {len(result)}'

    missing = 0
    for n, (arabic, bn_name, bn_meaning) in enumerate(result, 1):
        roman, meaning = english.get(bare(arabic), ('', ''))
        missing += not meaning
        references = [{'label': title('Bangla Wikipedia', 'বাংলা উইকিপিডিয়া', 'ويكيبيديا البنغالية'), 'url': bn_url}]
        text = {'bn': bn_meaning}
        if meaning:
            text['en'] = meaning
            references.append({'label': title('English Wikipedia', 'ইংরেজি উইকিপিডিয়া', 'ويكيبيديا الإنجليزية'), 'url': en_url})
        yield item(
            f'name-{n}', 'names', 'wikipedia',
            title(roman or arabic, bn_name, arabic),
            arabic=arabic, text=text, references=references,
        )
    print('names without an English meaning:', missing)


def kalimas(downloads):
    en_text, en_url = wiki('en', 'Six Kalmas', downloads / 'kalima_en.json')
    bn_text, bn_url = wiki('bn', 'ছয় কালেমা', downloads / 'kalima_bn.json')

    def rows(text):
        found = []
        for row in table_rows(text):
            row = re.sub(r'\{\{Script\|Arab\|([^{}]*)\}\}', r'\1', row)
            parts = re.split(r'\n\s*\|', re.sub(r'<ref[^>]*/>|<ref[^>]*>.*?</ref>', '', row, flags=re.S))
            for i, part in enumerate(parts[1:], 1):
                # The recitation is the cell that begins with the Arabic.
                arabic = re.match(r'\s*\|?\s*\{\{[Ll]ang\|ar\|([^|{}]+)\|rtl=yes\}\}', part)
                if arabic and 'كَلِمَات' not in arabic[1] and i + 1 < len(parts):
                    found.append((arabic[1].strip(), plain(parts[i + 1].lstrip('| '))))
                    break
        assert len(found) == 6, f'expected 6 kalimas, found {len(found)}'
        return found

    for n, ((arabic, en), (_, bn)) in enumerate(zip(rows(en_text), rows(bn_text)), 1):
        text = {'en': en}
        references = [{'label': title('English Wikipedia', 'ইংরেজি উইকিপিডিয়া', 'ويكيبيديا الإنجليزية'), 'url': en_url}]
        extra = {}
        if n in KALIMA_BAD_BANGLA:
            extra['reviewNote'] = 'Bangla meaning left out: the Bangla Wikipedia text does not match this Arabic.'
        else:
            text['bn'] = bn
            references.append({'label': title('Bangla Wikipedia', 'বাংলা উইকিপিডিয়া', 'ويكيبيديا البنغالية'), 'url': bn_url})
        yield item(
            f'kalima-{n}', 'kalimas', 'wikipedia', title(*KALIMA_NAMES[n - 1]),
            arabic=arabic, text=text, references=references, **extra,
        )


# ---------------------------------------------------------------- guides
# Wudu, Ghusl and Salah. The step text is in tool/guides.json, written for this
# app from the references listed with each step.

GUIDE_PAGES = {
    # reference key -> download file name
    'w:bn:নামাজ': 'w_bn_নামাজ.json',
    'w:bn:সিজদা': 'w_bn_সিজদা.json',
    'w:en:Ruku': 'w_en_Ruku.json',
    'w:en:Wudu': 'w_en_Wudu.json',
    'w:en:Ghusl': 'w_en_Ghusl.json',
    'w:en:Hajj': 'w_en_Hajj.json',
    'w:en:Umrah': 'w_en_Umrah.json',
}
HANAFI = title('Method: Hanafi', 'পদ্ধতি: হানাফি', 'المذهب الحنفي')


def hadith(downloads, key, lang):
    return fetch(f'https://hadeethenc.com/api/v1/hadeeths/one/?language={lang}&id={key}',
                 downloads / f'h_{key}_{lang}.json')


def reference(downloads, surahs, ref):
    """Returns (reference, Arabic text of the source if it can be quoted)."""
    kind, _, rest = ref.partition(':')
    if kind == 'q':
        surah, ayah = map(int, rest.split(':'))
        name = surahs[surah - 1]['nameEnglish']
        return {'label': title(f'Quran {surah}:{ayah} ({name})', f'কুরআন {surah}:{ayah}',
                               f'القرآن {surah}:{ayah}'),
                'url': f'https://quran.com/{surah}/{ayah}'}, ''
    if kind == 'h':
        one = {'en': hadith(downloads, rest, 'en')}
        try:
            one['bn'] = hadith(downloads, rest, 'bn')
        except urllib.error.HTTPError as e:
            if e.code != 404:
                raise
            print('reference label in English only, no Bangla:', rest)
            one['bn'] = one['en']
        grade_ar = clean(one['en']['grade_ar'])
        assert 'صحيح' in grade_ar or 'حسن' in grade_ar, f'weak hadith {rest}: {grade_ar}'
        # "Agreed upon" alone does not say which hadith, so name the number.
        label = {l: f"HadeethEnc {rest}: {clean(one[l]['attribution'])} ({clean(one[l]['grade'])})"
                 for l in one}
        label['ar'] = f"HadeethEnc {rest}: {clean(one['en']['attribution_ar'])} ({grade_ar})"
        return {'label': label,
                'url': f'https://hadeethenc.com/en/browse/hadith/{rest}'}, one['en']['hadeeth_ar']
    lang, _, page = rest.partition(':')
    text, url = wiki(lang, page, downloads / GUIDE_PAGES[ref])
    names = {'bn': ('Bangla Wikipedia', 'বাংলা উইকিপিডিয়া', 'ويكيبيديا البنغالية'),
             'en': ('English Wikipedia', 'ইংরেজি উইকিপিডিয়া', 'ويكيبيديا الإنجليزية')}[lang]
    label = title(*(f'{n}: {page}' for n in names))
    return {'label': label, 'url': url}, text


def letters(text):
    """Arabic letters only, with each one's position in the original."""
    found = [(i, {'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ى': 'ي'}.get(c, c))
             for i, c in enumerate(text) if '\u0621' <= c <= '\u064a' and c != '\u0640']
    return ''.join(c for _, c in found), [i for i, _ in found]


def quote(source, start, end, where):
    """The passage from `start` to `end`, copied from the source with its marks."""
    plain_source, positions = letters(source)
    first = plain_source.find(letters(start)[0])
    assert first >= 0, f'{where}: start not in source'
    tail = letters(end)[0]
    last = plain_source.find(tail, first)
    assert last >= 0, f'{where}: end not in source'
    stop = positions[last + len(tail) - 1] + 1
    while stop < len(source) and '\u064b' <= source[stop] <= '\u065f':
        stop += 1
    return source[positions[first]:stop]


def guide(downloads, surahs, spec):
    items = []
    for step in spec['items']:
        extra = {}
        references = [reference(downloads, surahs, r)[0] for r in step['refs']]
        if 'arabic' in step:
            source, start, end = step['arabic']
            extra['arabic'] = quote(reference(downloads, surahs, source)[1], start, end, step['id'])
        if 'quran' in step:
            surah, first, last = step['quran']
            extra['quran'] = {'surah': surah, 'from': first, 'to': last}
        if 'note' in step:
            extra['note'] = {'en': step['note'][0], 'bn': step['note'][1]}
        if 'pose' in step:
            extra['pose'] = step['pose']
        items.append(item(
            step['id'], step['category'], 'guide', title(*step['title']),
            text={'en': step['en'], 'bn': step['bn']}, references=references, **extra,
        ))
    return items


# ---------------------------------------------------------------- Ramadan

# id, titles
RAMADAN_CATEGORIES = [
    ('quran', 'From the Quran', 'কুরআন থেকে', 'من القرآن'),
    ('deeds', 'Fasting and deeds', 'রোজা ও আমল', 'الصيام والأعمال'),
    ('last_ten', 'Last ten nights and Laylat al-Qadr', 'শেষ দশ রাত ও লাইলাতুল কদর', 'العشر الأواخر وليلة القدر'),
]
RAMADAN_HADITH = {
    'deeds': ['4196', '4498', '4438', '6185', '6271', '6179', '4525'],
    'last_ten': ['4540', '4202', '3755', '4944', '2754'],
}
RAMADAN_QURAN = [
    (2, 183, 185, 'The command to fast', 'রোজার বিধান', 'فرض الصيام'),
    (97, 1, 5, 'Laylat al-Qadr', 'লাইলাতুল কদর', 'ليلة القدر'),
]


def ramadan(downloads, surahs):
    for surah, first, last, en, bn, ar in RAMADAN_QURAN:
        yield item(
            f'ramadan-quran-{surah}-{first}', 'quran', 'quran', title(en, bn, ar),
            quran={'surah': surah, 'from': first, 'to': last},
            references=[reference(downloads, surahs, f'q:{surah}:{first}')[0]],
        )
    for category, keys in RAMADAN_HADITH.items():
        for key in keys:
            try:
                one = {l: hadith(downloads, key, l) for l in ('en', 'bn', 'ar')}
            except urllib.error.HTTPError as e:
                if e.code != 404:
                    raise
                print('skipped, no translation', key)
                continue
            grade_ar = clean(one['en']['grade_ar'])
            assert 'صحيح' in grade_ar or 'حسن' in grade_ar, f'weak hadith {key}: {grade_ar}'
            yield item(
                f'ramadan-{key}', category, 'hadeethenc',
                title(clean(one['en']['title']), clean(one['bn']['title']), clean(one['ar']['title'])),
                arabic=clean(one['en']['hadeeth_ar']),
                text={l: clean(one[l]['hadeeth']) for l in ('en', 'bn')},
                grade=title(clean(one['en']['grade']), clean(one['bn']['grade']), grade_ar),
                references=[reference(downloads, surahs, f'h:{key}')[0]],
            )


def build_ramadan(downloads, repo):
    """Only the Ramadan module, so the others need no downloads."""
    downloads.mkdir(parents=True, exist_ok=True)
    surahs = json.loads((repo / 'assets/json/surahs.json').read_text(encoding='utf-8'))
    today = date.today().isoformat()
    path = repo / 'content' / 'ramadan.json'
    data = {
        'categories': [{'id': c, 'title': title(*t)} for c, *t in RAMADAN_CATEGORIES],
        'sources': {
            'quran': {'name': 'Tanzil.net and QuranEnc.com', 'url': 'https://quranenc.com', 'license': 'See Quran sources'},
            'hadeethenc': {
                'name': 'HadeethEnc.com', 'url': 'https://hadeethenc.com',
                'license': 'Republished unchanged, source named', 'retrieved': today,
            },
        },
        'items': keep_reviews(list(ramadan(downloads, surahs)), path),
    }
    dump(path, {'module': 'ramadan', 'schema': 1, **data})
    print('ramadan', len(data['items']), 'items')


# ---------------------------------------------------------------- output

def keep_reviews(new_items, path):
    """An approval stays only while the text it approved is unchanged."""
    if not path.exists():
        return new_items
    old = {i['id']: i for i in json.loads(path.read_text(encoding='utf-8'))['items']}
    review = ('reviewStatus', 'reviewer', 'contentVersion')
    for new in new_items:
        before = old.get(new['id'])
        if before is None:
            continue
        same = all(before.get(k) == v for k, v in new.items() if k not in review)
        if same:
            new.update({k: before[k] for k in review})
        else:
            new['contentVersion'] = before['contentVersion'] + 1
    return new_items


def dump(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n',
                    encoding='utf-8', newline='\n')


def publish(repo):
    for path in sorted((repo / 'content').glob('*.json')):
        module = json.loads(path.read_text(encoding='utf-8'))
        module['items'] = [i for i in module['items'] if i['reviewStatus'] == 'approved']
        dump(repo / 'assets' / 'content' / path.name, module)
        print(path.name, 'approved:', len(module['items']))


def build(downloads, repo):
    downloads.mkdir(parents=True, exist_ok=True)
    surahs = json.loads((repo / 'assets/json/surahs.json').read_text(encoding='utf-8'))
    today = date.today().isoformat()
    cc = {
        'name': 'Wikipedia contributors', 'url': 'https://www.wikipedia.org',
        'license': 'CC BY-SA 4.0', 'retrieved': today,
    }
    hadeethenc = {
        'name': 'HadeethEnc.com', 'url': 'https://hadeethenc.com',
        'license': 'Republished unchanged, source named', 'retrieved': today,
    }
    modules = {
        'duas': {
            'categories': [{'id': 'quran', 'title': title('From the Quran', 'কুরআনের দোয়া', 'أدعية القرآن')}]
            + [{'id': c, 'title': title(*t)} for c, _, *t in HADITH_CATEGORIES],
            'sources': {
                'quran': {'name': 'Tanzil.net and QuranEnc.com', 'url': 'https://quranenc.com', 'license': 'See Quran sources'},
                'hadeethenc': {
                    'name': 'HadeethEnc.com', 'url': 'https://hadeethenc.com',
                    'license': 'Republished unchanged, source named', 'retrieved': today,
                },
            },
            'items': list(quran_duas(surahs)) + list(hadith_duas(downloads)),
        },
        'manners': {
            'categories': [{'id': c, 'title': title(*t)} for c, _, *t in MANNERS_CATEGORIES],
            'sources': {'hadeethenc': hadeethenc},
            'items': list(hadith_items(downloads, MANNERS_CATEGORIES, 'adab', limit=2)),
        },
        'quotes': {
            'categories': [{'id': c, 'title': title(*t)} for c, _, *t in QUOTE_CATEGORIES],
            'sources': {'hadeethenc': hadeethenc},
            'items': list(hadith_items(downloads, QUOTE_CATEGORIES, 'quote', short=True, limit=12)),
        },
        'names': {
            'categories': [{'id': 'names', 'title': title('99 Names', '৯৯টি নাম', 'الأسماء الحسنى')}],
            'sources': {'wikipedia': cc},
            'items': list(names(downloads)),
        },
        'kalimas': {
            'categories': [{'id': 'kalimas', 'title': title('Six Kalimas', 'ছয় কালিমা', 'الكلمات الست')}],
            'sources': {'wikipedia': cc},
            'items': list(kalimas(downloads)),
        },
    }
    guides = json.loads((repo / 'tool/guides.json').read_text(encoding='utf-8'))
    for name, spec in guides.items():
        modules[name] = {
            # `"method": null` makes a plain collection instead of a guide.
            'method': ({} if 'method' in spec and spec['method'] is None
                       else title(*spec['method']) if 'method' in spec else HANAFI),
            'categories': [{'id': c, 'title': title(*t)} for c, *t in spec['categories']],
            'sources': {'guide': {
                'name': 'Summary written for Amar Islam from the references above',
                'url': 'https://hadeethenc.com',
                'license': 'HadeethEnc.com; Wikipedia (CC BY-SA 4.0)',
                'retrieved': today,
            }},
            'items': guide(downloads, surahs, spec),
        }
    for name, data in modules.items():
        path = repo / 'content' / f'{name}.json'
        data['items'] = keep_reviews(data['items'], path)
        dump(path, {'module': name, 'schema': 1, **data})
        print(name, len(data['items']), 'items')
    publish(repo)


if __name__ == '__main__':
    args = sys.argv[1:]
    if len(args) == 3 and args[0] == '--ramadan':
        build_ramadan(Path(args[1]), Path(args[2]))
    elif len(args) == 2 and args[0] == '--publish':
        publish(Path(args[1]))
    elif len(args) == 2:
        build(Path(args[0]), Path(args[1]))
    else:
        sys.exit(__doc__)
