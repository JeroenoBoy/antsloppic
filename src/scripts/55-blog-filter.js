/* Blog: category filter (deep-linkable as blog.html#<category>) */
(() => {
  const list = document.querySelector(".blog-list");
  if (!list) return;
  const chips = [...document.querySelectorAll(".blog-filter .chip")];
  const rows = [...list.querySelectorAll("li[data-cat]")];
  const lead = document.querySelector(".blog-lead");
  const empty = document.querySelector(".blog-empty");
  const set = (cat, push) => {
    if (!chips.some((c) => c.dataset.cat === cat)) cat = "all";
    chips.forEach((c) => c.setAttribute("aria-pressed", String(c.dataset.cat === cat)));
    let n = 0;
    rows.forEach((r) => { const ok = cat === "all" || r.dataset.cat === cat; r.hidden = !ok; if (ok) n++; });
    if (lead) lead.hidden = !(cat === "all" || lead.dataset.cat === cat);
    if (empty) empty.hidden = n > 0 || (lead && !lead.hidden);
    if (push) history.replaceState(null, "", cat === "all" ? location.pathname : "#" + cat);
  };
  chips.forEach((c) => c.addEventListener("click", () => set(c.dataset.cat, true)));
  set(location.hash.slice(1) || "all");
})();
