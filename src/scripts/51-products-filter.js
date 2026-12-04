/* Products: search + category filter */
(() => {
  const q = document.getElementById("q");
  if (!q) return;
  const chips = [...document.querySelectorAll(".chip")];
  const groups = [...document.querySelectorAll(".cat-group")];
  const count = document.getElementById("count");
  const rest = document.getElementById("rest");
  const empty = document.getElementById("empty");
  const emptyQ = document.getElementById("empty-q");
  let cat = "all";

  const apply = () => {
    const term = q.value.trim().toLowerCase();
    let shown = 0;
    groups.forEach((g) => {
      const inCat = cat === "all" || g.dataset.group === cat;
      let n = 0;
      g.querySelectorAll(".svc").forEach((s) => {
        const ok = inCat && (!term || s.textContent.toLowerCase().includes(term));
        s.hidden = !ok;
        if (ok) n++;
      });
      g.hidden = n === 0;
      shown += n;
    });
    count.textContent = shown;
    rest.textContent = (1412 - shown).toLocaleString("en-US");
    empty.hidden = shown !== 0;
    emptyQ.textContent = term ? `“${q.value.trim()}”` : "that";
  };

  q.addEventListener("input", apply);
  chips.forEach((c) => c.addEventListener("click", () => {
    cat = c.dataset.cat;
    chips.forEach((x) => x.setAttribute("aria-pressed", String(x === c)));
    apply();
  }));
  document.getElementById("clear").addEventListener("click", () => {
    q.value = ""; cat = "all";
    chips.forEach((x) => x.setAttribute("aria-pressed", String(x.dataset.cat === "all")));
    apply(); q.focus();
  });
  const fromHash = location.hash.slice(1);
  if (fromHash && chips.some((c) => c.dataset.cat === fromHash)) {
    chips.find((c) => c.dataset.cat === fromHash).click();
  }
})();
