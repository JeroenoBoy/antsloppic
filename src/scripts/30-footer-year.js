/* Footer year (we are not sure what year it is on Mars). */
(() => {
  document.querySelectorAll("[data-year]").forEach((el) => { el.textContent = new Date().getFullYear(); });
})();
