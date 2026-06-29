# Fix: Pages stay in Arabic when switching language

## Goal

When the user toggles AR ↔ EN, **every** page (UI + meta tags) reflects the chosen language. Currently many `head()` blocks and JSX strings are hardcoded Arabic.

## Approach

Two parallel tracks, executed in this order:

### Track 1 — Foundation (do first, blocks everything else)

1. **Create `src/lib/meta-dict.ts`** — copy verbatim from upload. Exports `metaTags(key, url?, ogImage?)` and `metaStr(key, field)`, reads `document.documentElement.lang` at call time.
2. **Extend `src/contexts/LanguageContext.tsx`** — append the ~200 new keys from `new-dict-keys.ts` into the existing `dict` object, before the closing `};`. Skip any that already exist (dedupe to avoid duplicate-key TS errors).

### Track 2 — head() meta refactor (20 route files)

For each route below, replace the hardcoded `meta:` array with `...metaTags(key, SITE_URL + path, SITE_URL + "/og-image.png")` and keep `links: [{ rel: "canonical", ... }]` only on leaf public pages (per project SEO rules).

Public: `__root.tsx`, `index.tsx`, `about.tsx`, `pricing.tsx`, `jobs.index.tsx`, `jobs.submit.tsx`, `jobs.$id.tsx`, `articles.index.tsx`, `articles.$slug.tsx`, `contact.tsx`, `login.tsx`, `register.tsx`, `forgot-password.tsx`, `reset-password.tsx`, `payment.success.tsx`, `privacy.tsx`, `terms.tsx`, `refund.tsx`, `shipping.tsx`, `unsubscribe.tsx`, `error.tsx`.

Authenticated (noindex preserved): `admin.tsx`, `admin.comments.tsx`, `applications.tsx`, `company.tsx`, `company.$id.tsx`, `cover-letters.tsx`, `cv.$id.tsx`, `cv-audit.tsx`, `dashboard.tsx`, `notifications.tsx`, `profile.tsx`, `testimonial.new.tsx`, `tools.cover-letter.tsx`, `tools.job-match.tsx`.

For dynamic routes (`jobs.$id`, `articles.$slug`, `company.$id`, `cv.$id`): keep any loader-driven dynamic title override; `metaTags()` provides the static fallback.

### Track 3 — JSX string replacement (priority order from spec)

**High priority** — full pages with no `t()` at all:
- `payment.success.tsx` — add `useLang`, swap `pay.success.*` keys, dynamic `dir`/`lang`.
- `unsubscribe.tsx` — same, `unsub.*` keys.
- `_authenticated/tools.cover-letter.tsx` — ~50 strings, `cl.*` keys.
- `_authenticated/tools.job-match.tsx` — ~45 strings, `jm.*` keys.

**Medium priority** — policy pages (long bodies, many headings/paragraphs):
- `privacy.tsx` (`priv.*`), `terms.tsx` (`terms.*`), `refund.tsx` (`ref.*`), `shipping.tsx` (`ship.*`).

**Targeted fixes** — small string swaps:
- `_authenticated/profile.tsx` — Pro badge + upgrade.
- `_authenticated/cv-audit.tsx` — quota-reached copy.
- `_authenticated/cv.new.tsx` — template card copy (leave demo data alone).
- `_authenticated/cover-letter.$id.tsx` — download button + error toasts.

**Components**:
- `cv/CVEditor.tsx`, `cv/AIBulletGenerator.tsx`, `cv/AISkillSuggester.tsx`, `cv/PhotoUploader.tsx`, `cv/SectionForms.tsx`, `admin/ArticleEditor.tsx`, `_authenticated/admin.articles.tsx`.

### Track 4 — Verify

- Build passes (no duplicate dict keys, no missing `metaTags` keys).
- Manual smoke: toggle language on home / pricing / privacy / payment.success / tools.cover-letter — confirm both `<title>` and visible copy flip.

## Explicit non-goals (per spec)

- Do **not** touch CV PDF templates (`ClassicTwoColumn.tsx`, `ModernSingleColumn.tsx`) — they have their own i18n.
- Do **not** translate demo/sample data in `cv.new.tsx` (lines ~20-51) or `HeroCvDeck.tsx`.
- Do **not** change Arabic database keys in `jobs.index.tsx` / `jobs.submit.tsx` select options — those are DB enum values, not display text.

## Risks / things I'll watch for

- **Duplicate keys** in `LanguageContext.dict` — I'll dedupe against existing keys before inserting.
- **Canonical dedupe** — per project SEO rules, canonical only on leaf public routes, never on `__root.tsx`.
- **`og:image` placement** — only on leaf routes; will not add to `__root.tsx`.
- **Dynamic routes** — must preserve loader-data-driven titles (article, job, company, cv); `metaTags()` is only a fallback.
- **SSR**: `document.documentElement.lang` is unavailable during prerender. `meta-dict.ts` will default to Arabic on the server (matches `__root.tsx`'s `lang="ar"` default) and rehydrate on the client — acceptable since language is a client-stored preference.

## Size estimate

Roughly 35 file writes/edits. I'll batch them aggressively in parallel groups (foundation first, then routes, then components).

**Approve and I'll execute the four tracks in order.**
