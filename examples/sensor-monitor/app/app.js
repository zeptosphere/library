// Sensor dashboard — a view, and nothing else.
//
// Every number on this page was decided by the sensor entity: the value, whether it is in breach,
// how many measurements have been recorded and how many alerts have been raised. This file formats
// them. Removing the page changes none of them.

const DEV_KEY = "dev-key-123";   // the Quickstart's server; set "" for a server without auth

const el = (id) => document.getElementById(id);
const ui = { state: el("state"), cards: el("cards"), server: el("server"), count: el("count") };

const say = (text, bad) => {
  ui.state.textContent = text || "";
  ui.state.style.color = bad ? "var(--bad)" : "var(--ink-soft)";
};

async function api(method, path) {
  const headers = {};
  if (DEV_KEY) headers["X-API-Key"] = DEV_KEY;
  const res = await fetch(path, { method, headers, credentials: "same-origin" });
  const text = await res.text();
  const data = text ? JSON.parse(text) : {};
  if (!res.ok) throw new Error(data.msg || ("HTTP " + res.status));
  return data;
}

const num = (v, digits) => (typeof v === "number" ? v.toFixed(digits === undefined ? 1 : digits) : "—");
const esc = (t) => String(t === undefined || t === null ? "" : t)
  .replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

let sensors = [];

async function load() {
  const data = await api("GET", "/objects?type=Sensor&full=1");
  sensors = (data["@graph"] || []).sort((a, b) => String(a.title).localeCompare(String(b.title)));
  draw();
}

function draw() {
  ui.count.textContent = `${sensors.length} sensors`;
  ui.cards.innerHTML = "";
  for (const s of sensors) {
    const history = s.measurements || [];
    const recent = history.slice(-6).reverse();
    const card = document.createElement("article");
    card.className = "card" + (s.breach ? " breach" : "");
    card.innerHTML = `
      <div class="card-head">
        <h2>${esc(s.title)}</h2>
        <span class="pill ${s.breach ? "bad" : "good"}">${s.breach ? "in breach" : "normal"}</span>
      </div>
      <div class="value">${num(s.value)}<span class="unit">${esc(s.unit || "")}</span></div>
      <div class="meta">
        <span>threshold <b>${num(s.threshold)}</b> ${esc(s.unit || "")}</span>
        <span>recorded <b>${s.recorded || 0}</b></span>
        <span>alerts <b>${s.alerts || 0}</b></span>
      </div>
      <div class="spark">${recent.map((m) =>
        `<span class="${m.breach ? "on" : ""}" title="${esc(m.at)} · ${num(m.value)}">${num(m.value)}</span>`).join("")}</div>
      <p class="foot">Measured and judged by the entity. This page did not decide any of it.</p>`;
    ui.cards.appendChild(card);
  }
}

el("reload").addEventListener("click", () => load().catch((e) => say(e.message, true)));
ui.server.textContent = location.host;

load().catch((e) => say(e.message, true));
setInterval(() => load().catch(() => {}), 2000);
