/* Clean URLs. Pages live at /, /products/, /blog/<slug>/ and so on.
   Netlify and Cloudflare Pages redirect /index and old .html URLs via _redirects;
   this is the fallback for every other host:
   - the home page reached as /index.html quietly fixes the address bar;
   - the 404 page, reached at /index or an old /<page>.html URL, forwards to the clean URL. */
(() => {
  if (location.protocol === "file:") return;
  const path = location.pathname;
  const clean = path.replace(/\/index(?:\.html)?$/, "/").replace(/\.html$/, "/");
  if (clean === path) return;
  if (document.querySelector(".not-found")) {
    location.replace(clean + location.search + location.hash);
  } else if (history.replaceState) {
    history.replaceState(null, "", clean + location.search + location.hash);
  }
})();
