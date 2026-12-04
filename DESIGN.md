---
name: Antsloppic
mode: persuade (home, products, regions, pricing), read (policy)
---

# Antsloppic design system

A deadpan parody of an AI-lab website: calm ivory paper, serif headlines, research-lab prose, applied to an absurd "sovereign cloud for everything". The calm look is what makes the jokes land, so it stays sincere and never winks.

## Colour (assets/site.css `:root`)

| Token | Value | Role |
|---|---|---|
| `--ivory` | `#faf9f5` | Page ground |
| `--paper` | `#f0eee6` | Alternate section ground, quote blocks |
| `--ink` | `#141413` | Text, primary buttons, rules above lists |
| `--ink-2` | `#3d3d3a` | Secondary text |
| `--muted` | `#5e5d59` | Meta text, dates, prices |
| `--line` / `--line-strong` | `#dedbd0` / `#c9c5b8` | Hairlines and outlines |
| `--clay` | `#d97757` | The one accent: hero tile, belief band, link underlines, selection |
| `--clay-deep` | `#9c4526` | Accent as text on light grounds (AA) |
| `--slate` | `#1f1e1d` | Footer, Clod console |
| Illustration tiles | olive `#788c5d`, sky `#6a9bcc`, heather `#cbcadb`, cactus `#bcd1ca`, kraft `#d4a27f`, manilla `#ebdbbc`, oat `#e3dacc` | Flat tile grounds and region/ASL accents only |

Strategy: restrained. Neutrals carry the page, and clay owns whole regions twice per page at most (the hero illustration and the belief band).

## Type

- Display and headings: **Source Serif 4** (self-hosted variable), weight 400, tracking −0.02 to −0.03em, `text-wrap: balance`.
- UI and body: **Hanken Grotesk** (variable).
- Mono: **JetBrains Mono**, only for region codes, prices, latencies and other measurements.
- Scale: `.display` clamp(2.6rem → 5.25rem), `.h2` clamp(2rem → 3.25rem), `.h3` clamp(1.4rem → 1.75rem), `.lede` clamp(1.125rem → 1.3125rem). Policy prose is serif, 1.1875rem / 1.65, 68ch max.

## Components

- **Buttons**: 8px radius, 44px minimum height. Primary is ink on ivory; `--ghost` is an outline; `--light` sits on dark grounds.
- **Lists over cards**: the catalog, regions, news, add-ons and commitments are ruled rows (an ink top rule, hairlines between rows), not card grids.
- **Illustration tiles**: 16px radius, a flat colour ground, single-weight 3px ink line drawings with flat fills. The ant is the recurring character.
- **Order flow**: every `[data-order]` link is a real link to the rickroll URL that opens in a new tab. With JS, a modal walks through five "provisioning across six jurisdictions" steps, then opens the tab; if a popup blocker stops it, the modal shows an "Open your order" link.
- **Stateful controls**: catalog search plus category chips (`aria-pressed`), region tabs (vertical tablist that becomes a horizontal strip on mobile, deep-linkable by hash), billing radio group (month / year / Martian year), FAQ `<details>`.

## Motion

One authored moment per page at most: the Clod console's reply staggers in (blur, rise, fade) on home. Region panels fade in on switch. Between pages, a cross-document View Transition fades the old page out (140ms) and the new one in with a 10px rise (320ms, `--ease-out`). The header stays still, and a post's illustration tile morphs between the blog lead and the post header. CSS, in `src/styles/21-page-transitions.css`. Browsers without cross-document view transitions (Firefox, older Safari) get a fallback with the same timing: an inline head script sets `.vt-fallback` before first paint, the page content fades in on load, and `src/scripts/06-page-transitions.js` fades it out before following an internal link. The header stays still; only the illustration morph is Chrome/Safari-only. Everything respects `prefers-reduced-motion`.

## Voice

Deadpan corporate. Calm, earnest lab prose describing absurd facts. Jokes target cloud marketing and corporate doublespeak, never people or nationalities. No flags, regime emblems or real Anthropic assets.

## Blog

- `/blog/`: a featured lead post (illustration tile beside the headline), then ruled rows (date, category, title and excerpt), filterable by category chips and deep-linkable as `/blog/#<category>`.
- `/blog/<slug>/`: title, lede, then a meta line (category · date · author). The optional illustration tile sits beside the header. The body is serif prose at 68ch with clay list markers, ruled sans tables, and three related posts on a paper band at the end.

## Source and build

The site is built from `src/` into `dist/` with `perl tools/build.pl`; README.md has the layout and AGENTS.md the template details. Styles are one file per concern in `src/styles/` (tokens in `10-tokens.css`) and are bundled into a single `site.css`. Edit `src/`, never `dist/`.

Clod instance names are deliberately misspelled everywhere: Hiaku, Sonet, Opsu, Magnum Opsu.
