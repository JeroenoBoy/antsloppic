# AGENTS.md

Guidance for coding agents working in this repository.

## What this is

Antsloppic is a satirical static website: a fictional "sovereign cloud for everything" presented in the look and voice of Anthropic's website. Read `PRODUCT.md` (purpose, audience, tone rules) and `DESIGN.md` (tokens, type, components, motion) before changing copy or visuals. `.impeccable/surfaces/index-html.md` holds the original design direction contract. `README.md` has the folder layout.

## Build

```sh
perl tools/build.pl
```

That is the only command. It needs only core Perl: there is no package manager, test suite or linter. The build deletes and regenerates `dist/`, then checks the output. It exits non-zero if it finds any of:

- a broken internal link
- a fulfilment link without `data-order`
- a correctly spelled Clod name
- an unfilled `{{placeholder}}`
- a page without exactly one `<h1>`
- an `<img>` without `alt`
- a missing canonical link
- a duplicate title or description

It warns about title and description lengths; keep warnings at zero. To check a change, run `nix run .#dev` (or rebuild and `python3 tools/serve.py`) and open the page; links are root-absolute, so opening the files directly from disk does not work. `dist/` is gitignored; never edit it by hand.

## Architecture

- `src/templates/layout.html` wraps every page. `{{KEY}}` inserts a value, and `{{> name}}` inserts `src/templates/partials/<name>.html`. The partials are the header, footer, arrow icon, illustration tile, blog rows, chips and related links. An unknown key fails the build.
- `src/pages/<name>.html` becomes `dist/<name>.html`, served at `/<name>`. `index.html` is served at `/`, and `404.html` is the error page. Meta lines at the top set `TITLE`, `DESC`, and an optional `CUR`. They must be shaped exactly `<!--KEY: value-->`, one per line. `CUR` names the nav item that gets `aria-current` and must be one of `products regions pricing policy blog`. `pages/blog.html` also contains `{{BLOG_LEAD}}`, `{{BLOG_CHIPS}}` and `{{BLOG_ROWS}}`, which are generated from the posts.
- `src/posts/<slug>.html` becomes `dist/blog/<slug>.html`, served at `/blog/<slug>`, through `src/templates/post.html`.
  - Posts need `TITLE`, `CAT`, `DATE` (YYYY-MM-DD), `AUTHOR` and `LEDE`. `TILE` is optional, written as `src|colour|alt`, where colour is a tile class such as `olive`, `sky` or `clay`.
  - Each post gets three related posts: the next ones by date, wrapping around.
  - Category chips come from the `CAT` values, slugified for `/blog#<category>` deep links.
  - Adding a post means adding one file.
- **URLs have no `.html` and no trailing slash.** In sources, link to the source file relative to the site root, even inside posts: `products.html`, `blog/<slug>.html`, `index.html`, `assets/ill/x.svg`. The build rewrites every internal `href`/`src` to its root-absolute public URL (`/products`, `/blog/<slug>`, `/`, `/assets/...`), and the checks fail on any internal link that is relative, ends in `.html`, has a trailing slash or points nowhere. Cloudflare Pages serves `/products` from `products.html`; `dist/blog.html` and the `dist/blog/` folder coexist, so never add a `blog/index.html`. Canonicals, sitemap, feed and JSON-LD use the same clean URLs (`url_for()` / `clean_path()`).
- `/index`, `/index.html`, every `.html` address and every trailing-slash address (`/products/`) redirect (301) to the clean URL via `dist/_redirects` (Cloudflare Pages, Netlify). On other hosts `src/scripts/05-clean-urls.js` does the same from the 404 page (`.not-found` marker) and tidies the address bar on real pages. `tools/serve.py` serves `dist/` with the same redirects and 404 page as production; `nix run` and `nix run .#dev` use it.
- Meta values are inserted mostly unescaped, so write them as HTML-safe text. Only `DESC` and tile alt text are escaped.
- `src/styles/*.css` are concatenated in filename order into `assets/site.css`:
  - `0x`: fonts
  - `1x`: tokens. The tokens live on `:root` in `10-tokens.css`.
  - `2x`: base
  - `3x`: shared components (buttons, header, sections, footer, order dialog)
  - `5x`: one file per page
- `src/scripts/*.js` are concatenated the same way into `assets/site.js`. Each file is one self-contained IIFE for one feature, and it stops early when its page's elements are absent. `20-order.js` is the rickroll.
- `src/assets/` (fonts, `ant.svg`, `ill/*.svg`, `og/*.png`, `icons/*.png`) is copied to `dist/assets/` unchanged. The build then **fingerprints every asset** (`site.css` -> `site.<10-hex content hash>.css`) and rewrites references in HTML, CSS, `feed.xml`, `sitemap.xml` and `site.webmanifest`. In sources, always write the plain name (`assets/ill/x.svg`). Do not build asset URLs in JS at runtime; the rewrite cannot see them. `dist/_headers` marks `/assets/*` immutable for Netlify and Cloudflare Pages; other hosts need the same rule in their own config.
- **SEO is generated, not hand-written.** The `{{SEO}}` slot in `layout.html` receives the canonical link, robots meta, Open Graph/Twitter tags and a JSON-LD `@graph` from `seo()` in `tools/build.pl`, which also writes `sitemap.xml`, `robots.txt`, `feed.xml` and `site.webmanifest`. The domain is `$SITE`. Pages with `<!--NOINDEX: 1-->` (only `404.html`) are left out of the sitemap and get no canonical or `og:url`. The pricing FAQPage schema is read from its `<details><summary>` markup, so keep that shape.
- Preview cards (`src/assets/og/<slug>.png`, `default.png`) and icons are rendered by `tools/og.pl` with headless Chromium (`nix run .#og`) and committed. Re-run it after adding a post or changing a post title or tile. A post without a card falls back to `default.png`.

## Rules that are easy to break

- **Every order/buy/try/subscribe action rickrolls, in a new tab.** Mark these links `<a data-order="<what is being ordered>">`.
  - The build sets their `href` to the fulfilment URL (the rickroll; `$FULFILMENT` in `tools/build.pl`) and adds `target="_blank" rel="noopener"`.
  - With JS, `20-order.js` intercepts the click and plays a fake "provisioning across six jurisdictions" modal, then opens the tab. The modal is kept under 4 seconds so the click still counts as a user gesture for popup blockers.
  - If a popup blocker stops the tab anyway, the dialog shows an "Open your order" link instead.
  - Whether the video autoplays is up to the browser and YouTube.
- The products catalog is plain HTML in `src/pages/products.html`: one `<div class="cat-group" id="<cat>" data-group="<cat>">` per category with a matching chip (`data-cat="<cat>"`), and one `<li class="svc">` per service with an Order button carrying `data-order`. The "N services shown" count is filled in by the build (`{{SVC_COUNT}}` / `{{SVC_REST}}`) and the filter script recounts on use; the fictional total stays 1,412.
- The "kitchen sink" text links to the "let that sink in" post on X. It appears in the home "Everything" paragraph and as the catalog title on the products page. The sink's Order button still rickrolls.
- "Pigeon Direct Connect" links to the Wikipedia page for IP over Avian Carriers (RFC 1149). Its Order button carries `data-order-log="ipoac"` and `data-order-img="/assets/ipoac.png"` (rewritten by fingerprinting) so the order dialog plays back the 2001 Bergen ping log ending in "Package lost", then reveals the Wikipedia "An example of packet loss." screenshot before offering the rickroll link.
- The footer credits the sister satire site slopgelost with its own light watermark, "De website is slopgelost", linking to https://slopgelost.nl. It is copied from `../slopgelost/assets/watermark-light.svg` into `src/assets/partners/`. Keep it in Dutch; do not translate it. Slopgelost credits Antsloppic as its host in return.
- Regions are fixed: EU, America, China, Russia, North Korea, Mars.
- Tone is deadpan corporate: the copy never admits it is a joke. Jokes target cloud marketing and corporate doublespeak, never people or nationalities. No flags, national/military/regime emblems, or real Anthropic logos, trademarks or fonts.
- Clod model names are deliberately misspelled everywhere: Hiaku, Sonet, Opsu, Magnum Opsu. Do not "fix" them. The build fails on the correct spellings.
- Page transitions use `@view-transition` in `21-page-transitions.css`. Illustration tiles carry `view-transition-name: art-<slug>`, and names must be unique on a page, so never render the same post's tile twice on one page. Keep the header's `site-header` name. Firefox and other browsers without cross-document support use a fallback: the inline script in `layout.html` adds `.vt-fallback` to `<html>` (only when `onpagereveal` is missing and reduced motion is off), CSS fades `main` and the footer in, and `06-page-transitions.js` adds `.is-leaving` and delays internal link navigation by 140ms. It skips links with `target`, `download` or `data-order`, other origins, files and same-page hash links, and clears itself on back/forward cache restores.
- Clay (`--clay`) is the single accent and owns at most two regions per page. Prefer ruled lists over card grids. Mono type only for codes, prices and measurements. Motion must respect `prefers-reduced-motion`.
