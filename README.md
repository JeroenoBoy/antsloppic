# Antsloppic

The sovereign cloud for everything, everywhere, under everyone. A satirical static site in the style of an AI lab's website. Every order button is a rickroll.

## Build

```sh
perl tools/build.pl
```

This writes the finished site to `dist/`. Only core Perl is needed. Links are root-absolute, so view it through a server: `python3 tools/serve.py` (serves `dist/` on http://localhost:8000 with the same redirects and 404 page as production) or `nix run .#dev`. `dist/` is not committed; rebuild after a checkout or a change.

With Nix:

```sh
nix run              # build and serve on http://localhost:8000 (nix run . -- 9000 for another port)
nix run .#dev        # serve your working copy, open the browser, rebuild on save
nix build            # built site in ./result
nix develop          # shell with perl and python3
nix flake check      # build and run the site checks
nix run .#og         # re-render social preview cards and icons (Linux; needs Chromium)
```

## Layout

```
src/
  pages/        one file per top-level page  -> /<name>
  posts/        one file per blog post       -> /blog/<slug>
  templates/    layout.html, post.html, partials/ (header, footer, list rows…)
  styles/       CSS, concatenated in filename order -> dist/assets/site.css
  scripts/      JS, one feature per file, in filename order -> dist/assets/site.js
  assets/       fonts, logo, illustrations, og/ cards, icons/, copied as is -> dist/assets/
tools/build.pl  the builder
tools/og.pl     renders src/assets/og/*.png and icons/*.png with headless Chromium
tools/serve.py  local server that behaves like production (redirects, 404)
PRODUCT.md      what this is, who it's for, tone rules
DESIGN.md       tokens, type, components, motion
AGENTS.md       working notes for coding agents
```

## Adding a blog post

Create `src/posts/<slug>.html`:

```html
<!--TITLE: Our headline-->
<!--CAT: Announcements-->
<!--DATE: 2026-12-24-->
<!--AUTHOR: The Antsloppic Team-->
<!--LEDE: One-sentence summary shown under the title and on the blog index.-->
<!--TILE: assets/ill/tile-rocket.svg|sky|Alt text for the illustration-->
<p>Body HTML…</p>
```

`TILE` is optional. Rebuild, then run `nix run .#og` (or `perl tools/og.pl`) to give the post its own preview card; until then it uses the default card. The post shows up on the blog index, in the category filter and in related links on its own.

## URLs

URLs have no `.html` and no trailing slash: `/`, `/products`, `/blog`, `/blog/firewalls`. Pages are written as `dist/products.html`, `dist/blog/firewalls.html` and so on, which Cloudflare Pages serves at the clean address. In sources, keep linking to source files (`products.html`, `blog/firewalls.html`); the build rewrites them. `/index`, `/index.html`, `.html` addresses and trailing-slash addresses (`/products/`) redirect to the clean URL: through `dist/_redirects` on Netlify and Cloudflare Pages, and through a small script on the 404 page everywhere else.

## SEO

The domain is set once, as `$SITE` in `tools/build.pl` (`https://antsloppic.com`). Every build writes:

- a canonical URL, robots meta, Open Graph and Twitter card tags on every page
- JSON-LD: Organization and WebSite everywhere, BreadcrumbList on inner pages, BlogPosting on posts, Blog on the blog index, FAQPage on pricing (read from its `<details>` FAQ)
- `sitemap.xml`, `robots.txt`, `feed.xml` (RSS with full post content) and `site.webmanifest`
- `404.html`, marked `noindex`; all links are root-absolute, so it works at any path

Preview cards live in `src/assets/og/` (1200×630, one per post plus `default.png`) and app icons in `src/assets/icons/`. They are committed, because the normal build has no browser.

## Caching

Every file in `dist/assets/` gets a content hash in its name, for example `site.b8267400a7.css`, and every reference to it is rewritten. A changed file gets a new URL, so visitors never get a stale copy, while unchanged files keep their names and stay cached. The build also writes `dist/_headers`, which tells Netlify or Cloudflare Pages to cache `/assets/*` for a year. On another host, set `Cache-Control: public, max-age=31536000, immutable` for `/assets/` yourself.

## Build checks

The build fails on:
- a broken internal link, or an absolute site URL pointing at a missing file
- a rickroll link without `data-order`
- a correctly spelled Clod model name (they are Hiaku, Sonet, Opsu and Magnum Opsu)
- an unfilled `{{placeholder}}`
- a page without exactly one `<h1>`
- an image without `alt`
- a missing canonical link
- a duplicate title or description

It warns about titles over 65 characters and descriptions outside 70 to 165 characters.

## License

[GPL-3.0](LICENSE). You may use, change and share this code freely, in all six jurisdictions, subject to whichever of them is in charge of the building. Mars has not been consulted.
