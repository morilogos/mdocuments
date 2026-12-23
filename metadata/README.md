# Google Play store listing

`metadata/android/` is the only source of the Play store listing. Do not edit
the listing in Play Console: the next sync overwrites it.

```
metadata/android/
  images/icon.png                  512×512 PNG, ≤ 1 MB, every language
  images/featureGraphic.png        1024×500 PNG without alpha, every language
  <language>/title.txt             ≤ 30 characters
  <language>/short_description.txt ≤ 80 characters
  <language>/full_description.txt  ≤ 4000 characters, Play's <b> and • allowed
  <language>/images/phoneScreenshots/NN_name.png
                                   2–8 PNG without alpha, sides 320–3840 px,
                                   at most 2:1, sorted by file name
```

Languages are `en-US` and `ru-RU`. Play has no Uzbek store listing, so Uzbek
users see the English one; the app itself still speaks Uzbek.

## How it reaches Play

- Every pull request that touches `metadata/` runs
  `python3 .github/scripts/play_listing.py check`: lengths, sizes, alpha,
  screenshot count.
- A push to `main` that changes `metadata/android/` runs the
  **Play store listing** workflow in the `production` environment. It compares
  each text and image with Play (images by SHA-256) and uploads only what
  differs, so an unchanged listing never goes to review.
- If a release is in review, the commit is refused: run the workflow again
  from the Actions tab once the review is over.
- With managed publishing on, the changes are saved and wait for
  **Send for review** in Play Console.

Check locally: `python3 .github/scripts/play_listing.py check`.
Preview a sync without sending anything:
`PLAY_SERVICE_ACCOUNT_JSON=… python3 .github/scripts/play_listing.py sync --dry-run`.

## Copy rules

Describe only what the app does today, checked against the code and the l10n
strings. Text search, selection and highlights work wherever a document has a
text layer: scans without recognized text can be read but not searched, so the
copy says "text" features, not "every document".

Privacy wording must match `web/privacy-policy/src/locales/` and
`DATA_SAFETY.md`: documents never leave the device; the Library tab and the
"open selected text in…" actions are the only network use.

## Screenshots

Taken on the emulator at 720×1440 (density 320) with a demo library of
public-domain books and the status bar in demo mode, once per language with
the app in that language.

## Set in Play Console only

The API cannot change these, so they stay manual:

- Category: Books & Reference.
- Tags: pdf reader, djvu reader, docx viewer, document reader, ebook reader,
  free books, offline reader, document organizer.
- Content rating, data safety (`DATA_SAFETY.md`), ads, target audience.
