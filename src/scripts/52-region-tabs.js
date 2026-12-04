/* Regions: tabs, with deep links */
(() => {
  const ex = document.querySelector(".explorer");
  if (!ex) return;
  const tabs = [...ex.querySelectorAll('[role="tab"]')];
  const panels = tabs.map((t) => document.getElementById(t.getAttribute("aria-controls")));
  ex.classList.add("is-tabbed");
  const select = (i, focus) => {
    tabs.forEach((t, j) => {
      const on = i === j;
      t.setAttribute("aria-selected", String(on));
      t.tabIndex = on ? 0 : -1;
      panels[j].hidden = !on;
    });
    if (focus) tabs[i].focus();
  };
  tabs.forEach((t, i) => {
    t.addEventListener("click", () => {
      select(i);
      history.replaceState(null, "", "#" + panels[i].id);
    });
    t.addEventListener("keydown", (e) => {
      const k = e.key;
      let n = null;
      if (k === "ArrowDown" || k === "ArrowRight") n = (i + 1) % tabs.length;
      if (k === "ArrowUp" || k === "ArrowLeft") n = (i - 1 + tabs.length) % tabs.length;
      if (k === "Home") n = 0;
      if (k === "End") n = tabs.length - 1;
      if (n !== null) { e.preventDefault(); select(n, true); }
    });
  });
  const fromHash = () => {
    const i = panels.findIndex((p) => "#" + p.id === location.hash);
    select(i >= 0 ? i : 0);
    if (i >= 0) ex.scrollIntoView({ block: "start" });
  };
  fromHash();
  window.addEventListener("hashchange", fromHash);
})();
