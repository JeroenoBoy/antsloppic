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
      <div class="order-log" hidden>
        <pre data-log></pre>
        <p class="order-log__src">Test results from the first live deployment of
          <a href="https://en.wikipedia.org/wiki/IP_over_Avian_Carriers" target="_blank" rel="noopener">IP over Avian Carriers</a>
          (RFC 1149), Bergen, 28 April 2001. Nine pigeons, four replies.</p>
      </div>
      <figure class="order-media" hidden>
        <img data-img width="640" height="796" alt="Wikipedia article for IP over Avian Carriers, Risks section: a photograph of a dead pigeon captioned 'An example of packet loss.'">
        <figcaption class="order-media__cap">From
          <a href="https://en.wikipedia.org/wiki/IP_over_Avian_Carriers" target="_blank" rel="noopener">IP over Avian Carriers</a>
          (RFC 1149).</figcaption>
      </figure>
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
  const stepList = dialog.querySelector(".order-steps");
  const logBox = dialog.querySelector(".order-log");
  const logPre = dialog.querySelector("[data-log]");
  const mediaBox = dialog.querySelector(".order-media");
  const mediaImg = dialog.querySelector("[data-img]");
  let timers = [];

  const reset = () => {
    timers.forEach(clearTimeout);
    timers = [];
    lis.forEach((li) => li.classList.remove("is-active", "is-done"));
    openLink.hidden = true;
    openLink.textContent = "Open your order";
    note.textContent = "Do not close this window. Or do; we are sovereign either way.";
    dialog.classList.remove("order-dialog--log");
    stepList.hidden = false;
    logBox.hidden = true;
    logPre.textContent = "";
    mediaBox.hidden = true;
    mediaImg.removeAttribute("src");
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

  /* Pigeon Direct Connect (data-order-log="ipoac" + data-order-img): play the
     2001 Bergen IPoAC ping log ending in "Package lost", then reveal the
     Wikipedia "An example of packet loss." picture before offering the
     rickroll link so there is time to see it. */
  const IPOAC = [
    ["$ ping -c 9 -i 900 10.0.3.1", "cmd"],
    ["PING 10.0.3.1 (10.0.3.1): 56 data bytes"],
    ["64 bytes from 10.0.3.1: icmp_seq=0 ttl=255 time=6165731.1 ms"],
    ["64 bytes from 10.0.3.1: icmp_seq=4 ttl=255 time=3211900.8 ms"],
    ["64 bytes from 10.0.3.1: icmp_seq=2 ttl=255 time=5124922.8 ms"],
    ["64 bytes from 10.0.3.1: icmp_seq=1 ttl=255 time=6388671.9 ms"],
    [""],
    ["--- 10.0.3.1 ping statistics ---"],
    ["9 packets transmitted, 4 packets received, 55% packet loss", "loss"],
    ["round-trip min/avg/max = 3211900.8/5222806.6/6388671.9 ms"],
    ["Package lost", "loss"],
  ];
  const showMedia = (href, src) => {
    dialog.classList.remove("order-dialog--log");
    stepList.hidden = true;
    logBox.hidden = true;
    mediaImg.src = src;
    mediaBox.hidden = false;
    note.textContent = "Package lost. Results are within SLA, which we have adjusted.";
    openLink.href = href;
    openLink.textContent = "Retry";
    openLink.hidden = false;
    openLink.focus();
  };
  const playLog = (href, imgSrc) => {
    dialog.classList.add("order-dialog--log");
    stepList.hidden = true;
    logBox.hidden = false;
    if (imgSrc) mediaImg.src = imgSrc; // preload while console runs
    note.textContent = "Running acceptance test…";
    const lineMs = reduced ? 0 : 340;
    IPOAC.forEach(([text, kind], i) => {
      timers.push(setTimeout(() => {
        const line = document.createElement("span");
        line.className = "order-log__line" + (kind ? ` order-log__line--${kind}` : "");
        line.textContent = text + "\n";
        logPre.append(line);
      }, i * lineMs));
    });
    const holdMs = reduced ? 900 : 1100;
    timers.push(setTimeout(() => {
      if (imgSrc) { showMedia(href, imgSrc); return; }
      note.textContent = "Package lost. Results are within SLA, which we have adjusted.";
      openLink.href = href;
      openLink.textContent = "Retry";
      openLink.hidden = false;
      openLink.focus();
    }, IPOAC.length * lineMs + holdMs));
  };

  const order = (item, href, log, imgSrc) => {
    reset();
    itemEl.textContent = item ? `Item: ${item}` : "Item: everything";
    if (typeof dialog.showModal !== "function") {
      fulfil(href);
      return;
    }
    dialog.showModal();
    if (log === "ipoac") { playLog(href, imgSrc); return; }
    if (imgSrc) { showMedia(href, imgSrc); return; }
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
    order(a.dataset.order, a.getAttribute("href") || FULFILMENT, a.dataset.orderLog, a.dataset.orderImg);
  });

  /* Make sure every order link points at fulfilment, even if someone forgot */
  document.querySelectorAll("[data-order]").forEach((a) => {
    if (a.tagName !== "A") return;
    if (!a.getAttribute("href")) a.setAttribute("href", FULFILMENT);
    a.target = "_blank";
    a.rel = "noopener";
  });
})();
