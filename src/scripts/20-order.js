/* Order flow.
   Every [data-order] link is a real link to the order fulfilment endpoint,
   so it still works with JavaScript off (the build adds target="_blank").
   With JS, we first show the customer how seriously we take provisioning,
   then open fulfilment in a new tab. The walkthrough stays under ~4s so the
   click still counts as a user gesture and popup blockers let the tab through;
   if one is blocked anyway, the dialog offers a link instead. */

(() => {
  const FULFILMENT = "https://www.youtube.com/watch?v=dQw4w9WgXcQ";
  const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  const steps = [
    ["Checking sovereignty in 6 jurisdictions", "eu · us · cn · ru · kp · mars"],
    ["Notifying the relevant ministries", "5 of 6 replied"],
    ["Waiting for Mars to acknowledge", "skipped (22 min)"],
    ["Reserving capacity in kp-juche-1", "approved"],
    ["Order confirmed", ""],
  ];

  const dialog = document.createElement("dialog");
  dialog.className = "order-dialog";
  dialog.setAttribute("aria-labelledby", "order-title");
  dialog.innerHTML = `
    <div class="order-inner">
      <h2 id="order-title">Provisioning your order</h2>
      <p class="order-item"></p>
      <ol class="order-steps">
        ${steps.map(([s, t]) => `<li><span class="dot" aria-hidden="true"></span><span>${s}</span><span class="t">${t}</span></li>`).join("")}
      </ol>
      <div class="order-foot">
        <span data-note>Do not close this window. Or do; we are sovereign either way.</span>
        <a class="btn btn--sm" data-open target="_blank" rel="noopener" hidden>Open your order</a>
        <button type="button" data-cancel>Cancel</button>
      </div>
    </div>`;
  document.body.appendChild(dialog);

  const itemEl = dialog.querySelector(".order-item");
  const lis = [...dialog.querySelectorAll(".order-steps li")];
  const openLink = dialog.querySelector("[data-open]");
  const note = dialog.querySelector("[data-note]");
  let timers = [];

  const reset = () => {
    timers.forEach(clearTimeout);
    timers = [];
    lis.forEach((li) => li.classList.remove("is-active", "is-done"));
    openLink.hidden = true;
    note.textContent = "Do not close this window. Or do; we are sovereign either way.";
  };

  dialog.querySelector("[data-cancel]").addEventListener("click", () => {
    reset();
    dialog.close();
  });
  dialog.addEventListener("close", reset);
  openLink.addEventListener("click", () => dialog.close());

  const fulfil = (href) => {
    const tab = window.open(href, "_blank");
    if (tab) {
      tab.opener = null;
      dialog.close();
      return;
    }
    // Popup blocked: hand the customer a real link to click.
    note.textContent = "Your order is ready in a new tab.";
    openLink.href = href;
    openLink.hidden = false;
    openLink.focus();
  };

  const order = (item, href) => {
    reset();
    itemEl.textContent = item ? `Item: ${item}` : "Item: everything";
    if (typeof dialog.showModal !== "function") {
      fulfil(href);
      return;
    }
    dialog.showModal();
    const stepMs = reduced ? 350 : 650;
    lis.forEach((li, i) => {
      timers.push(setTimeout(() => {
        if (i > 0) { lis[i - 1].classList.remove("is-active"); lis[i - 1].classList.add("is-done"); }
        li.classList.add(i === lis.length - 1 ? "is-done" : "is-active");
      }, i * stepMs));
    });
    timers.push(setTimeout(() => fulfil(href), lis.length * stepMs + 250));
  };

  document.addEventListener("click", (e) => {
    const a = e.target.closest("[data-order]");
    if (!a) return;
    if (e.metaKey || e.ctrlKey || e.shiftKey || e.button !== 0) return; // let the browser handle modified clicks
    e.preventDefault();
    order(a.dataset.order, a.getAttribute("href") || FULFILMENT);
  });

  /* Make sure every order link points at fulfilment, even if someone forgot */
  document.querySelectorAll("[data-order]").forEach((a) => {
    if (a.tagName !== "A") return;
    if (!a.getAttribute("href")) a.setAttribute("href", FULFILMENT);
    a.target = "_blank";
    a.rel = "noopener";
  });
})();
