// Activity finder — the view of what the finder created.
//
// Nothing here decides anything. The discovery, the de-duplication and the score on each activity were
// done by the finder's hook when it found the thing; this page reads the result and writes only what
// belongs to the person: their interests, and their mark on an activity.

const DEV_KEY = "dev-key-123";
const FINDER = "urn:dev:library:finder:activities";
const READER = "urn:dev:library:profile:reader";

const el = (id) => document.getElementById(id);
const ui = { state: el("state"), interests: el("interests"), found: el("found"), count: el("count"),
             lastRun: el("lastRun"), filters: el("filters"), form: el("add-interest"), input: el("interest") };
const say = (t, bad) => { ui.state.textContent = t || ""; ui.state.style.color = bad ? "var(--bad)" : "var(--ink-soft)"; };
const esc = (t) => String(t === undefined || t === null ? "" : t)
  .replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

async function api(path, options) {
  const res = await fetch(path, {
    ...(options || {}),
    headers: { "Content-Type": "application/json", "X-API-Key": DEV_KEY, ...((options && options.headers) || {}) },
    credentials: "same-origin",
  });
  const text = await res.text();
  const data = text ? JSON.parse(text) : {};
  if (!res.ok) throw new Error(data.msg || ("HTTP " + res.status));
  return data;
}

let finder = null, reader = null, activities = [], filter = "all";

function interests() { return ((reader && reader.interests) || []).map((t) => String(t).toLowerCase()); }
function marks() { return (reader && reader.marked) || {}; }

async function load() {
  const [f, r, a] = await Promise.all([
    api("/objects/" + encodeURIComponent(FINDER) + "?full=1"),
    api("/objects/" + encodeURIComponent(READER) + "?full=1"),
    api("/objects?type=Activity&full=1"),
  ]);
  finder = f; reader = r;
  activities = (a["@graph"] || [])
    .filter((o) => o.category === "activity-finder")
    .sort((x, y) => (y.score || 0) - (x.score || 0) || String(x.starts || "").localeCompare(String(y.starts || "")));
  draw();
}

function draw() {
  say("");
  ui.interests.innerHTML = "";
  if (!interests().length) {
    ui.interests.innerHTML = '<span class="hint">no interests yet — the finder will keep everything</span>';
  }
  for (const tag of interests()) {
    const chip = document.createElement("span");
    chip.className = "chip";
    chip.innerHTML = `${esc(tag)} <button type="button" title="remove">×</button>`;
    chip.querySelector("button").onclick = () => writeInterests(interests().filter((t) => t !== tag));
    ui.interests.appendChild(chip);
  }
  ui.interests.querySelectorAll;
  const list = activities.filter((a) => {
    if (filter === "good") return (a.score || 0) > 0;
    if (filter === "none") return (a.score || 0) === 0;
    if (filter === "marked") return !!marks()[a["@id"]];
    return true;
  });
  ui.count.textContent = `${activities.length} found · ${list.length} shown`;
  ui.lastRun.textContent = finder && finder.lastRun ? "last look " + finder.lastRun.replace("T", " ").slice(0, 16) : "not looked yet";
  ui.found.innerHTML = "";
  if (!list.length) {
    ui.found.innerHTML = '<p class="hint">Nothing yet. Press “look now”, or wait for the schedule.</p>';
    return;
  }
  for (const a of list) {
    const mark = marks()[a["@id"]];
    const card = document.createElement("article");
    card.className = "item" + (mark === "no" ? " dim" : "");
    const when = String(a.starts || "").replace("T", " ").slice(0, 16);
    card.innerHTML = `
      <div class="meta">${esc(a.town)} · ${esc(when)} · ${esc(a.cost)}</div>
      <h3>${esc(a.title)}</h3>
      <p>${esc(a.summary)}</p>
      <div class="row">
        <span class="score${(a.score || 0) > 0 ? " hit" : ""}">${a.score || 0} match${(a.score || 0) === 1 ? "" : "es"}</span>
        <span class="tags">${(a.tags || []).map((t) => `<span class="tag${(a.matched || []).indexOf(t) >= 0 ? " on" : ""}">${esc(t)}</span>`).join("")}</span>
        <span class="spacer"></span>
        <button type="button" data-mark="yes">interested</button>
        <button type="button" data-mark="no">not for me</button>
      </div>`;
    card.querySelector('[data-mark="yes"]').onclick = () => mark(a, mark === "yes" ? null : "yes");
    card.querySelector('[data-mark="no"]').onclick = () => mark(a, mark === "no" ? null : "no");
    ui.found.appendChild(card);
  }
}

async function writeInterests(list) {
  try {
    reader.interests = list;
    await api("/objects/" + encodeURIComponent(READER), { method: "PUT", body: JSON.stringify(reader) });
    await load();
    say("interests saved — the next look will use them");
  } catch (err) { say(err.message, true); }
}

async function mark(activity, value) {
  try {
    const next = { ...(reader.marked || {}) };
    if (value) next[activity["@id"]] = value; else delete next[activity["@id"]];
    reader.marked = next;
    await api("/objects/" + encodeURIComponent(READER), { method: "PUT", body: JSON.stringify(reader) });
    const copy = { ...activity, status: value === "yes" ? "interested" : value === "no" ? "dismissed" : "new" };
    await api("/objects/" + encodeURIComponent(activity["@id"]), { method: "PUT", body: JSON.stringify(copy) });
    await load();
  } catch (err) { say(err.message, true); }
}

async function runHook(name) {
  try {
    say(name === "onTick" ? "looking…" : "rescoring…");
    const result = await api("/objects/" + encodeURIComponent(FINDER) + "/hooks/" + name, { method: "POST", body: "{}" });
    await load();
    const detail = name === "onTick"
      ? `${result.new} new, ${result.kept} matching of ${result.polls} looks`
      : `${result.rescored} rescored`;
    say(detail);
  } catch (err) { say(err.message, true); }
}

ui.form.onsubmit = (event) => {
  event.preventDefault();
  const value = ui.input.value.trim().toLowerCase();
  if (!value) return;
  ui.input.value = "";
  if (interests().indexOf(value) === -1) writeInterests(interests().concat([value]));
};
el("look").onclick = () => runHook("onTick");
el("rescore").onclick = () => runHook("rescore");
el("reload").onclick = () => load().catch((err) => say(err.message, true));
ui.filters.onclick = (event) => {
  const button = event.target.closest("button[data-filter]");
  if (!button) return;
  filter = button.dataset.filter;
  ui.filters.querySelectorAll("button").forEach((b) => b.classList.toggle("on", b === button));
  draw();
};

load().catch((err) => say(err.message, true));
setInterval(() => { if (!document.hidden) load().catch(() => {}); }, 15000);
