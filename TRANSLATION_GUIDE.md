# Translation Guide

Sorot ships exactly two interface languages: **Bahasa Indonesia** (`id`)
and **English** (`en`). No other locales are bundled, offered in the
language picker, or accepted from stored settings. A stored choice in any
other language migrates to Bahasa Indonesia on the next launch.

## Locale Files

All locale files live under:

- `src/i18n/locales/id/` (Bahasa Indonesia, the language fresh installs
  start in)
- `src/i18n/locales/en/` (English, also the fallback for missing keys)

The supported list is declared in `src/i18n/config.ts`
(`SUPPORTED_LOCALES = ["id", "en"]`). Both pickers (the launch bar menu
and the editor settings) render from that list, so adding a language
would mean updating the config, the bundles in
`src/contexts/I18nContext.tsx`, the picker labels, and this guide
together. Do not add locale folders that are not wired up there.

Each locale has the same namespace files:

- `common.json`
- `launch.json`
- `editor.json`
- `timeline.json`
- `settings.json`
- `dialogs.json`
- `shortcuts.json`

English (`en`) is the source of truth for key structure and the message
fallback. Fresh installs start in Indonesian (`id`); a stored
`sorot.locale` choice of `id` or `en` wins, then a legacy
`recordly.locale` choice of `id` or `en`. Anything else becomes `id` and
is written back to `sorot.locale`.

Note: caption (speech-to-text) language options in the editor are a
separate list for transcribing audio. They are not interface locales and
are not governed by this guide.

## Key Rules

- Keep the same key paths across both locales.
- Do not rename existing keys unless coordinated with code changes.
- Add new keys to `en` first, then mirror into `id`.
- Prefer descriptive, stable keys. Example: `app.editorTitle`.
- Interpolation is supported with `{{name}}` style placeholders.

## How Translation Is Read

- Keys with a namespace prefix like `settings.export.title` use that
  namespace.
- Keys without a namespace default to `common`.
- Missing translations fall back to English, then to the provided
  fallback string, then to the key.

## Validate Locale Structure

Run:

```bash
npm run i18n:check
```

This checks for:

- Missing namespace files
- Missing keys compared to `en`
- Extra keys not present in `en`

## Contributor Workflow

1. Pull latest `main`.
2. Update `en/<namespace>.json` with new keys if needed.
3. Add matching keys to the `id` files.
4. Run `npm run i18n:check`.
5. Run the app locally (`npm run dev`) and spot-check UI text in both
   languages.
6. Open a PR with a short summary of changed namespaces.
