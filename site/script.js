// Texts come from T, written in the page by make-site.sh.
const fill = (text, values) => text.replace(/\{(\w+)\}/g, (_, k) => values[k]);
// The only place with the address of the repository.
const REPO = "alkekengi/duolight";
const $ = (id) => document.getElementById(id), root = document.documentElement;
for (const a of document.querySelectorAll("[data-repo]")) a.href = `https://github.com/${REPO}${a.dataset.repo}`;
const downloads = document.querySelectorAll(".download");
if (matchMedia("(hover: none) and (pointer: coarse)").matches) {   // a phone cannot open a Mac app: pass the page on to the Mac
  for (const a of downloads) {
    a.textContent = T.send;
    a.onclick = async (e) => {
      e.preventDefault();
      const url = location.href.split("#")[0];
      try { if (navigator.share) return await navigator.share({ title: document.title, url }); } catch { return; }   // closed without choosing
      try { await navigator.clipboard.writeText(url); a.textContent = T.copied; setTimeout(() => a.textContent = T.send, 1600); } catch {}
    };
  }
} else downloads[0].onclick = () => $("install").scrollIntoView();   // what to do next is written there
$("brew").textContent = `brew tap ${REPO} https://github.com/${REPO}\nbrew install --cask ${REPO}/duolight`;
const label = (text) => $("copy").textContent = text;
$("copy").onclick = async () => {
  try { await navigator.clipboard.writeText($("brew").textContent); label(T.copied); }
  catch { getSelection().selectAllChildren($("brew")); label(T.selected); }
  setTimeout(() => label(T.copy), 1600);
};
// The calendar shows this month, with today marked. Weeks start on Sunday in Hebrew, on Monday elsewhere.
const now = new Date(), year = now.getFullYear(), month = now.getMonth();
const blank = (new Date(year, month, 1).getDay() - (root.lang === "he" ? 0 : 1) + 7) % 7;
const monthName = now.toLocaleDateString([root.lang, "it"], { month: "long" });   // browsers do not know Neapolitan
$("month-name").textContent = monthName[0].toLocaleUpperCase() + monthName.slice(1);
$("month").classList.toggle("long", blank + new Date(year, month + 1, 0).getDate() > 35);   // six weeks
$("month").innerHTML = T.week.map((d) => `<span class="head">${d}</span>`).join("") + "<span></span>".repeat(blank)
  + Array.from({ length: new Date(year, month + 1, 0).getDate() }, (_, i) => `<span${i + 1 === now.getDate() ? ' class="today"' : ""}>${i + 1}</span>`).join("");

// The same rules as the app: windows follow the "system" (the lamp) unless they were given an appearance of their own.
const windows = [...document.querySelectorAll(".window")], chosen = new Map(), PAUSE = 300;
const system = () => root.dataset.lamp === "off" ? "dark" : "light";
const look = (w) => chosen.get(w) ?? system();
const draw = () => windows.forEach((w) => w.classList.toggle("dark", look(w) === "dark"));
const say = (text) => $("say").textContent = text;

function set(w, value) {
  value ? chosen.set(w, value) : chosen.delete(w);   // none: like the system
  draw(); hidePanel(); value = look(w);
  const other = windows.find((x) => x !== w);
  say(fill(look(other) === value ? T.both : T.one, { app: w.dataset.name, value: T[value], other: other.dataset.name, otherValue: T[look(other)] }));
}

// Going back to how the lamp is means following it again.
const toggle = (w) => { const next = look(w) === "dark" ? "light" : "dark"; set(w, next === system() ? "" : next); };

let panel;
function hidePanel() {
  const back = panel?.contains(document.activeElement) && panel.parentElement;
  panel?.remove(); panel = null; if (back) back.focus();
}
function showPanel(w) {
  hidePanel();
  panel = document.createElement("div");
  panel.className = "panel";
  panel.innerHTML = '<svg aria-hidden="true"><use href="#mark"/></svg>' + [["light", T.lightButton], ["dark", T.darkButton], ["", T.autoButton]].map(([v, name]) =>
    `<button data-v="${v}" aria-pressed="${(chosen.get(w) ?? "") === v}">${name}</button>`).join("");
  panel.onpointerdown = (e) => e.stopPropagation();
  panel.onclick = (e) => { const v = e.target.dataset?.v; if (v !== undefined) set(w, v); };
  w.append(panel);
  const r = panel.getBoundingClientRect();   // never past the edges of a phone
  panel.style.marginLeft = `${Math.max(6 - r.left, 0) + Math.min(root.clientWidth - 6 - r.right, 0)}px`;
  say(T.panel);
}

let dragging = null, moved = false, last = null, released = -1e9, presses = 0, timer;
const dots = (n) => [...$("space").querySelectorAll("i")].forEach((d, i) => d.classList.toggle("on", i < n));
function press(w) {
  clearTimeout(timer);
  dots(++presses);
  if (presses === 3) { presses = 0; toggle(w); timer = setTimeout(() => dots(0), 500); return; }
  timer = setTimeout(() => { if (presses === 1) showPanel(w); presses = 0; dots(0); }, PAUSE);
}

let front = 2;
for (const w of windows) {
  let x = 0, y = 0;
  w.move = (nx, ny) => { x = nx; y = ny; w.style.transform = `translate(${x}px, ${y}px)`; };
  let wide = innerWidth;
  addEventListener("resize", () => { if (innerWidth !== wide) { wide = innerWidth; w.move(0, 0); } });
  w.onmousedown = (e) => e.preventDefault();   // the mouse does not leave the focus behind: only Tab does
  w.onpointerdown = (e) => {
    if (e.button) return;
    const start = { x: e.clientX - x, y: e.clientY - y }, area = $("scene").getBoundingClientRect(), box = w.getBoundingClientRect();
    const min = { x: x + area.left - box.left, y: y + area.top - box.top }, max = { x: x + area.right - box.right, y: y + area.bottom - box.bottom };
    hidePanel(); last = dragging = w; moved = false; w.style.zIndex = ++front; w.classList.add("held"); w.setPointerCapture(e.pointerId);
    w.onpointermove = (m) => {
      moved ||= Math.hypot(m.clientX - e.clientX, m.clientY - e.clientY) > 3;
      w.move(Math.min(max.x, Math.max(min.x, m.clientX - start.x)), Math.min(max.y, Math.max(min.y, m.clientY - start.y)));
    };
    w.onpointerup = w.onpointercancel = () => { dragging = null; released = performance.now(); w.classList.remove("held"); w.onpointermove = w.onpointerup = w.onpointercancel = null; };
  };
}

// The space bar is only caught while a window is held, by mouse or by keyboard focus. Otherwise it scrolls, as always.
addEventListener("keydown", (e) => {
  if (e.key === "Escape") return hidePanel();
  const w = dragging ?? (windows.includes(document.activeElement) && document.activeElement.matches(":focus-visible") ? document.activeElement : null);
  if (e.code !== "Space") return;
  if (!w) {   // too late: do not throw the page down, say what was missing
    if (performance.now() - released < 2500 && !document.activeElement.matches("a, button")) { e.preventDefault(); released = performance.now(); say(T.late); }
    return;
  }
  e.preventDefault();
  if (dragging && !moved) return say(T.move);   // like the app: a window that stays still is not being dragged
  $("space").classList.add("down");
  if (!e.repeat) press(w);
});
addEventListener("keyup", (e) => { if (e.code === "Space") $("space").classList.remove("down"); });
// Without a keyboard: touch a window, then tap the key.
$("space").onclick = () => press(dragging ?? last ?? windows[0]);

function pull() {
  root.dataset.lamp = system() === "light" ? "off" : "on";
  try { localStorage.setItem("lamp", root.dataset.lamp); } catch {}
  draw(); hidePanel();
  const kept = [...chosen.keys()].map((w) => w.dataset.name);
  say(fill(kept.length ? T.kept : T.all, { value: T[system()], names: kept.join(T.and) }));
}
const sight = new IntersectionObserver((seen) => { for (const s of seen) s.target.classList.toggle("away", !s.isIntersecting); });
for (const s of document.querySelectorAll(".room, .answers, .controls, footer")) sight.observe(s);
// The cord follows the hand, and clicks at the bottom.
for (const cord of document.querySelectorAll(".cord")) {
const lamp = cord.parentElement.querySelector(".lamp"), stretch = (v) => lamp.style.setProperty("--pull", `${v}px`);
cord.onpointerdown = (e) => {
  if (e.button) return;
  const from = e.clientY, unit = 670 / lamp.getBoundingClientRect().width; let most = 0;
  cord.setPointerCapture(e.pointerId); lamp.classList.add("pulling");
  cord.onpointermove = (m) => { const v = Math.min(74, Math.max(0, (m.clientY - from) * unit)); most = Math.max(most, v); stretch(v); };
  cord.onpointerup = cord.onpointercancel = (u) => {
    cord.onpointermove = cord.onpointerup = cord.onpointercancel = null;
    if (most < 8) { stretch(60); lamp.getBoundingClientRect(); }
    lamp.classList.remove("pulling"); setTimeout(() => stretch(0), most < 8 ? 90 : 0);
    if (u.type === "pointerup" && (most < 8 || most > 34)) pull();
  };
};
cord.onclick = (e) => { if (e.detail === 0) { stretch(60); setTimeout(() => stretch(0), 120); pull(); } };   // from the keyboard
}

// Nobody guesses a gesture: the page does it once, then it is your turn. Touching anything stops it.
async function demo() {
  const w = $("notes"), hand = $("hand"), scene = $("scene"); narrow = innerWidth <= 900; let stop = false;
  const quit = () => { stop = true; }, wait = (ms) => new Promise((ok, no) => setTimeout(() => stop ? no() : ok(), ms));
  for (const t of ["pointerdown", "keydown"]) addEventListener(t, quit, { once: true, capture: true });
  const glide = (ms, draw) => new Promise((ok, no) => { const t0 = performance.now(); (function f(t) { if (stop) return no(); const k = Math.min(1, Math.max(0, (t - t0) / ms)); draw(k * k * (3 - 2 * k)); k < 1 ? requestAnimationFrame(f) : ok(); })(t0); });
  try {
    say(T.watch); await wait(900);
    const a = scene.getBoundingClientRect(), b = w.getBoundingClientRect(), to = { x: b.left - a.left + b.width * .62, y: b.top - a.top + 18 }, from = { x: a.width / 2, y: to.y + 190 };
    const at = (x, y) => hand.style.transform = `translate(${x}px, ${y}px)`; at(from.x, from.y); hand.style.opacity = 1;
    await glide(850, (k) => at(from.x + (to.x - from.x) * k, from.y + (to.y - from.y) * k)); await wait(160);
    w.classList.add("held"); w.style.zIndex = ++front;
    const go = (k) => { const dx = (narrow ? 22 : -34) * k, dy = (narrow ? -14 : 26) * Math.sin(k * 2.2); w.move(dx, dy); at(to.x + dx, to.y + dy); };
    await glide(700, go); say(T.holding);
    for (let i = 1; i <= 3; i++) { await wait(260); $("space").classList.add("down"); dots(i); await wait(110); $("space").classList.remove("down"); }
    toggle(w);
    await wait(2400); w.classList.remove("held"); hand.style.opacity = 0; dots(0);
    say(TRY);
  } catch { say(TRY); dots(0); }
  hand.style.opacity = 0; $("space").classList.remove("down"); if (!dragging) w.classList.remove("held");
  $("say").setAttribute("aria-live", "polite");
}
const TRY = matchMedia("(hover: none)").matches ? T.tryTouch : T.try;
if (!matchMedia("(prefers-reduced-motion: reduce)").matches) new IntersectionObserver((seen, eye) => { if (seen[0].isIntersecting) { eye.disconnect(); $("say").setAttribute("aria-live", "off"); demo(); } }, { threshold: 1 }).observe($("space"));
draw();
