/* Clean URLs: /, /products, /blog/<slug>; no .html, no trailing slash.
   Cloudflare Pages and Netlify redirect /index, .html and trailing-slash URLs via
   _redirects; this is the fallback for every other host:
   - a real page reached at an unclean URL (/index.html, /products.html,
     /products/) quietly fixes the address bar;
   - the 404 page, reached at an unclean URL, forwards to the clean one. */
(() => {
  if (location.protocol === "file:") return;
  const path = location.pathname;
  const clean = path
    .replace(/\/index(?:\.html)?$/, "/")
    .replace(/\.html$/, "")
    .replace(/(.)\/+$/, "$1");
  if (clean === path) return;
  if (document.querySelector(".not-found")) {
    location.replace(clean + location.search + location.hash);
  } else if (history.replaceState) {
    history.replaceState(null, "", clean + location.search + location.hash);
  }
})();
