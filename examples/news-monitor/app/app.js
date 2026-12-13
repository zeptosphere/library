// News monitor — a view of what the feed entities collected.
//
// The filtering, the de-duplication and the creation of articles all happen in the feed's own hook.
// This page reads the result: one card per feed, and the articles it kept.

const DEV_KEY = "dev-key-123";

const el = (id) => document.getElementById(id);
const ui = { state: el("state"), feeds: el("feeds"), articles: el("articles"), server: el("server"), count: el("count") };
const say = (t, bad) => { ui.state.textContent = t || ""; ui.state.style.color = bad ? "var(--bad)" : "var(--ink-soft)"; };
const esc = (t) => String(t === undefined || t === null ? "" : t)
  .replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

async function api(path) {
  const res = await fetch(path, { headers: DEV_KEY ? { "X-API-Key": DEV_KEY } : {}, credentials: "same-origin" });
  const text = await res.text();
  const data = text ? JSON.parse(text) : {};
  if (!res.ok) throw new Error(data.msg || ("HTTP " + res.status));
  return data;
}

let feeds = [];
let articles = [];

async function load() {
  const [f, a] = await Promise.all([
    api("/objects?type=Feed&full=1"),
    api("/objects?type=Article&full=1"),
  ]);
  feeds = (f["@graph"] || []).sort((x, y) => String(x.title).localeCompare(String(y.title)));
  articles = (a["@graph"] || []).sort((x, y) => String(y.captured || "").localeCompare(String(x.captured || "")));
  draw();
}

function draw() {
  ui.count.textContent = `${articles.length} articles`;
  ui.feeds.innerHTML = "";
  for (const f of feeds) {
    const card = document.createElement("article");
    card.className = "feed";
    card.innerHTML = `
      <h2>${esc(f.title)}</h2>
      <div class="rule">matching <b>“${esc(f.filter)}”</b> · polled every ${esc(f.interval)}</div>
      <div class="stats">
        <span><b>${f.accepted || 0}</b> kept</span>
        <span><b>${f.rejected || 0}</b> filtered out</span>
        <span><b>${f.polls || 0}</b> polls</span>
      </div>
      <div class="stamp">${f.lastPoll ? "last poll " + esc(f.lastPoll) : "not polled yet"}${f.lastError ? " · error: " + esc(f.lastError) : ""}</div>`;
    ui.feeds.appendChild(card);
  }

  ui.articles.innerHTML = "";
  for (const a of articles) {
    const row = document.createElement("article");
    row.className = "article";
    row.innerHTML = `
      <div class="meta">${esc(a.source)} · ${esc(a.published || a.captured || "")}${(a.tags || []).map((t) => ` · ${esc(t)}`).join("")}</div>
      <h3>${a.link ? `<a href="${esc(a.link)}" target="_blank" rel="noopener">${esc(a.title)}</a>` : esc(a.title)}</h3>
      <p>${esc(a.summary)}</p>`;
    ui.articles.appendChild(row);
  }
}

el("reload").addEventListener("click", () => load().catch((e) => say(e.message, true)));
ui.server.textContent = location.host;
load().catch((e) => say(e.message, true));
setInterval(() => load().catch(() => {}), 5000);
