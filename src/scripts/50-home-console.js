/* Home: Clod answers, one line at a time */
(() => {
  const c = document.querySelector(".console");
  if (!c || window.matchMedia("(prefers-reduced-motion: reduce)").matches || !("IntersectionObserver" in window)) return;
  const items = [c.querySelector("[data-type]"), ...c.querySelectorAll("[data-type-list] li"), c.querySelector("[data-type-last]")].filter(Boolean);
  items.forEach((el, i) => el.style.setProperty("--i", i));
  const r = c.getBoundingClientRect();
  if (r.top < window.innerHeight * 0.85) { c.classList.add("is-armed"); requestAnimationFrame(() => requestAnimationFrame(() => c.classList.add("is-playing"))); return; }
  c.classList.add("is-armed");
  const io = new IntersectionObserver((es) => {
    if (es.some((e) => e.isIntersecting)) { c.classList.add("is-playing"); io.disconnect(); }
  }, { threshold: 0.35 });
  io.observe(c);
})();
