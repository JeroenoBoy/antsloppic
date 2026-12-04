/* Policy: highlight current section in the table of contents */
(() => {
  const links = [...document.querySelectorAll(".toc a")];
  if (!links.length || !("IntersectionObserver" in window)) return;
  const map = new Map(links.map((a) => [a.getAttribute("href").slice(1), a]));
  const io = new IntersectionObserver((es) => {
    es.forEach((e) => {
      if (e.isIntersecting) {
        links.forEach((a) => a.classList.remove("is-current"));
        map.get(e.target.id)?.classList.add("is-current");
      }
    });
  }, { rootMargin: "-20% 0px -70% 0px" });
  map.forEach((_, id) => { const s = document.getElementById(id); if (s) io.observe(s); });
})();
