/* Pricing: billing period */
(() => {
  const radios = [...document.querySelectorAll(".billing [role=radio]")];
  if (!radios.length) return;
  const label = { month: "/ month", year: "/ year", mars: "/ Martian year" };
  const key = { month: "m", year: "y", mars: "mars" };
  const set = (r) => {
    radios.forEach((x) => { x.setAttribute("aria-checked", String(x === r)); x.tabIndex = x === r ? 0 : -1; });
    const p = r.dataset.period;
    document.querySelectorAll(".amt[data-m]").forEach((a) => { a.textContent = "€" + Number(a.dataset[key[p]]).toLocaleString("en-US"); });
    document.querySelectorAll("[data-per]").forEach((s) => { s.textContent = label[p]; });
  };
  radios.forEach((r, i) => {
    r.tabIndex = i === 0 ? 0 : -1;
    r.addEventListener("click", () => set(r));
    r.addEventListener("keydown", (e) => {
      const d = e.key === "ArrowRight" || e.key === "ArrowDown" ? 1 : e.key === "ArrowLeft" || e.key === "ArrowUp" ? -1 : 0;
      if (!d) return;
      e.preventDefault();
      const n = radios[(i + d + radios.length) % radios.length];
      set(n); n.focus();
    });
  });
})();
