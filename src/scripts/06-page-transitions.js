/* Page transition fallback for browsers without cross-document view transitions
   (see 21-page-transitions.css). Fades the page out before following an internal
   link; the next page fades itself in. Only active when <html> has .vt-fallback. */
(() => {
  const root = document.documentElement;
  if (!root.classList.contains("vt-fallback")) return;
  const OUT_MS = 140;

  document.addEventListener("click", (e) => {
    if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    const a = e.target.closest("a[href]");
    if (!a || a.target || a.hasAttribute("download") || a.hasAttribute("data-order")) return;
    const url = new URL(a.href, location.href);
    if (url.origin !== location.origin) return;
    if (/\.[a-z0-9]+$/i.test(url.pathname) && !url.pathname.endsWith(".html")) return; // files, feeds
    if (url.pathname === location.pathname && url.search === location.search) return; // same page, hash only
    e.preventDefault();
    root.classList.add("is-leaving");
    setTimeout(() => { location.href = url.href; }, OUT_MS);
    setTimeout(() => root.classList.remove("is-leaving"), 3000); // navigation cancelled or slow
  });

  // Back/forward cache restores the page as it was left: faded out.
  window.addEventListener("pageshow", (e) => { if (e.persisted) root.classList.remove("is-leaving"); });
})();
