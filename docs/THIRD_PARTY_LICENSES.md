# Third-party assets

## Flag images (`assets/flags/*.png`)

The country/region flag images were generated from **flag-icons** by Panayiotis
Lipiridis, rasterized to PNG for reliable cross-platform (web/mobile) rendering.

- Project: https://github.com/lipis/flag-icons
- License: MIT

```
The MIT License (MIT)

Copyright (c) 2013 Panayiotis Lipiridis

Permission is hereby granted, free of charge, to any person obtaining a copy of
this software and associated documentation files (the "Software"), to deal in
the Software without restriction, including without limitation the rights to
use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS
FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```

## App typeface (`assets/fonts/plex/`)

**IBM Plex Sans Arabic** and **IBM Plex Sans** by IBM, the app's typeface in
the interface, PDF reports and printables (Light, Regular, Medium, SemiBold,
Bold), bundled so text looks the same with no internet. Unmodified files from
the official repository; they already carry the Arabic presentation forms the
PDF library asks for.

- Source: https://github.com/IBM/plex
- License: SIL Open Font License 1.1: `assets/fonts/OFL-IBMPlex.txt` (also
  shown in the app's licenses page). "Plex" is a Reserved Font Name; the files
  are not modified or renamed.

## Inter (`assets/google_fonts/Inter-*.ttf`)

Inter (Regular, Medium, SemiBold) is used by the brand lockup and as a last
fallback for rare letters; `google_fonts` loads it from the app before trying
to download. Exact Google Fonts files. SIL Open Font License 1.1:
`assets/google_fonts/OFL-Inter.txt` (also shown in the app's licenses page).

## Urdu font (`assets/fonts/NotoNaskhArabic-*.ttf`)

**Noto Naskh Arabic** by the Noto Project, used for Urdu text in the app and
in exported PDFs (written in the Naskh style). Regular and Bold instances of
the Google Fonts variable font, subset to the Arabic script (Arabic and Urdu).

- Source: https://fonts.google.com/noto/specimen/Noto+Naskh+Arabic
- License: SIL Open Font License 1.1: `assets/google_fonts/OFL-NotoNaskhArabic.txt`
  (also shown in the app's licenses page).
Copyright 2022 The Noto Project Authors (https://github.com/notofonts/arabic)

## Greeting letters (`assets/fonts/ruqaa/ArefRuqaa-Greetings.ttf`)

**Aref Ruqaa** Bold by the Aref Ruqaa Project, subset to the letters of the
two Arabic greetings on the Ramadan and Eid cards.

- Source: https://github.com/alif-type/aref-ruqaa
- License: SIL Open Font License 1.1: `assets/fonts/ruqaa/OFL-ArefRuqaa.txt`
  (also shown in the app's licenses page).
Copyright 2015-2021 The Aref Ruqaa Project Authors, Reserved Font Name EURM10

## Trip item icons (in `assets/fonts/icons/SbIcons.ttf`)

The SmartTrip item icons (plane, bed, utensils, bus, ticket, gift,
shield-check, tag, plane-takeoff, plane-landing, luggage, smartphone-nfc) are **Lucide** icons, their strokes turned into outlines
by `tool/build_icon_font.py`.

- Source: https://lucide.dev (lucide-static 0.460.0)
- License: ISC — `assets/fonts/LICENSE-Lucide.txt` (also shown in the app's
  licenses page).
Copyright (c) Lucide Contributors 2022; portions Cole Bemis 2013-2022 (Feather, MIT).
