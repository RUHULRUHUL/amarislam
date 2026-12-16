# Content rights register — v0

"Unknown" means nothing in the repository records the source or licence. The owner must confirm each before release.

| Item | Where | Source | Licence | Action |
|---|---|---|---|---|
| Quran Arabic text | `assets/quran/*.json` | Tanzil Project, Uthmani 1.1 (tanzil.net) | CC BY 3.0; no changes allowed; credit, link and notice required | Done: shown in Quran sources and licences, notice in `assets/quran/LICENSE-tanzil.txt` |
| Bangla translation | `assets/quran/*.json` | Rowwad Translation Center, via QuranEnc.com, v1.1.4 | Republish unchanged, name publisher and source, state version | Keep up to date with new versions. QuranEnc states no commercial terms: ask before monetising |
| English translation | `assets/quran/*.json` | Saheeh International (listed as Noor International Center), via QuranEnc.com, v1.1.2 | Same QuranEnc terms | Same as above |
| Duas from hadith (74) | `content/duas.json` | HadeethEnc.com API, Arabic, Bangla, English, with grade | Republish unchanged, name the source, state the version, keep up to date, no inappropriate ads (their terms page). The API gives no version number, so the retrieval date is recorded | Scholar review. Confirm the terms before release |
| Quran duas (16) | `content/duas.json` (verse numbers only) | Text from `assets/quran/` | As the Quran rows above. Titles were written for this app | Review titles |
| Six Kalimas | `content/kalimas.json` | English and Bangla Wikipedia, revision links per item | CC BY-SA 4.0 | Scholar review; supply Bangla meaning for 3 and 4 |
| 99 Names | `content/names.json` | Bangla and English Wikipedia, revision links per item | CC BY-SA 4.0 | Scholar review; supply English meaning for 84 |
| Salah, Wudu, Ghusl step text | `content/{salah,wudu,ghusl}.json`, from `tool/guides.json` | Written for this app from HadeethEnc hadiths, Quran verses and Bangla/English Wikipedia (revision links per page) | Our text; quoted hadith Arabic under HadeethEnc terms; Wikipedia CC BY-SA 4.0 | **Scholar review of every page**, including translations and transliterations |
| Hajj and Umrah text | `content/hajj.json`, from `tool/guides.json` | Written for this app from Quran, HadeethEnc and English Wikipedia (revision links per page) | Our text; HadeethEnc terms; Wikipedia CC BY-SA 4.0 | **Scholar review**; add the Hanafi fard/wajib list from an approved source |
| Manners, Daily Quotes | `content/manners.json`, `content/quotes.json` | HadeethEnc.com (sahih/hasan only) | Republished unchanged, source named | Scholar review |
| Zikir library | `content/zikir.json`, from `tool/guides.json` | Written for this app from HadeethEnc hadiths | Our text; quoted hadith Arabic under HadeethEnc terms | Scholar review |
| *Review status (all rows above)* | | | | Approved by owner decision on 2026-12-12 without scholar review; reviewer field records this |
| Prayer position figures | drawn in `features/content/prayer_pose.dart` | Made for this app | – | Reviewer to confirm the postures |
| Surah metadata | `assets/json/surahs.json` | Unknown | Unknown | Confirm |
| Hadith texts (22) | `assets/json/useful_hadiths.json` | References given per item | Translation licence unknown; no grade field | Scholar review |
| Hadith book list | `assets/json/hadith_books.json` | Unknown | – | Counts do not match bundled content |
| Recitation (Alafasy) | streamed from `cdn.islamic.network`, cached on the user's phone | Al Quran Cloud / Islamic Network | Download for personal and educational use; asks apps to cache; reciters may ask commercial products to remove audio. Bundling not expressly allowed | Nothing bundled. Revisit before monetising |
| Fonts: Amiri, Poppins, Hind Siliguri | `assets/fonts/` (bundled since Phase 2) | Google Fonts repository | SIL Open Font License, texts in `assets/fonts/` | None |
| `splash_screen.png` | `assets/images/` | Shows a "WALLSNAPY" watermark | **No evidence of rights** | **Replace** |
| `mosjid.jpg`, `header_quran.png` | `assets/images/` | Unknown | Unknown | Confirm or replace |
| `logo.png`, `noImage.png`, icons | `assets/images/`, `assets/icons/` | Unknown (copied from a QR app) | Unknown | Confirm or replace |

Bangladesh district names and coordinates in `assets/json/cities.json`: github.com/nuhil/bangladesh-geocode, MIT License, Copyright (c) 2014 Nuhil Mehdy. Arabic names were written for this app.

Arabic alphabet in `assets/json/arabic_letters.json`: the 28 letters and their transliterations are standard reference; the Bangla names were written for this app. Not revealed text, so no scholar review.
