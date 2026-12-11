# Theme tokens

Material 3. One accent colour generates the whole `ColorScheme` (`lib/theme/app_theme.dart`), for light and dark. Widgets read colours with `context.colors.<token>`.

Raw colour values are allowed only in `lib/theme/`; `test/no_hardcoded_colors_test.dart` fails otherwise.

## Colour tokens

Always use a background token together with its `on…` partner, so contrast holds in every accent and theme.

| Background | Text / icon on it | Used for |
|---|---|---|
| `surface` | `onSurface` | Screen background, app bar, body text |
| `surface` | `onSurfaceVariant` | Secondary text |
| `surfaceContainer` | `onSurface` | Cards |
| `primary` | `onPrimary` | Main buttons, Quran header, next-prayer card, audio player |
| `primaryContainer` | `onPrimaryContainer` | Highlights, avatars, "last read" |
| `error` | `onError` | Errors |
| `errorContainer` | `onErrorContainer` | Offline banner |
| `outlineVariant` | — | Borders and dividers |

Colours that come from bundled content (Hadith categories and books, `#RRGGBB`) go through `AppPalette.fromContent`, which lightens them on dark backgrounds.

When a header is filled with `primary`, set the status bar icon style from its brightness (see `quran_screen.dart`): `primary` is light in the dark theme.

## Accent presets

| Preset | Seed |
|---|---|
| green (default) | `#2E7D32` |
| teal | `#00796B` |
| blue | `#1565C0` |
| purple | `#6A3FB5` |
| amber | `#B77900` |

To add one: add it to `AccentPreset` in `lib/theme/app_palette.dart` and add its `accent_<name>` key to `en.dart`, `bn.dart` and `ar.dart`.

## Fonts (bundled, SIL Open Font License)

| Constant | Family | Used for |
|---|---|---|
| `AppFonts.quran` | Amiri | Quran and Arabic religious text; Arabic interface |
| `AppFonts.bangla` | Hind Siliguri | Bangla interface |
| `AppFonts.latin` | Poppins | English interface |

Each language has its own primary font with the other two as fallback, so mixed Arabic, Bangla and English text renders in one line.

## Theme settings

| Setting | Values | Stored as (`preferencesBox`) |
|---|---|---|
| Theme | System, Light, Dark | `themeMode` |
| Accent | presets above | `accent` |
| Text size | 85%–160%, multiplied with the system size, total limited to 0.8–2.0 | `textScale` |
| Arabic text size | 85%–160% | `arabicScale` |
| Bold text | on / off | `boldText` |
| Reduce motion | on / off | `reduceMotion` |
