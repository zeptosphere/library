// The intelligent environment — the board that joins the two examples.
//
// It reads three kinds of entity from the same space: what the finder created, the questions the hub
// promoted, and the findings the agent wrote. It writes one thing only — the promotion, which is the
// hub's hook and not this page's opinion.

const DEV_KEY = "dev-key-123";
const HUB = "urn:dev:library:hub:intelligent";

const el = (id) => document.getElementById(id);
const ui = { state: el("state"), candidates: el("candidates"), chains: el("chains"), summary: el("summary"),
             viewed: el("viewed"), ccount: el("candidate-count"), chcount: el("chain-count") };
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

let hub = null, activities = [], questions = [], findings = [];

async function load() {
  const [h, a, q, f] = await Promise.all([
    api("/objects/" + encodeURIComponent(HUB) + "?full=1"),
    api("/objects?type=Activity&full=1"),
    api("/objects?type=Question"),
    api("/objects?type=Finding"),
  ]);
  hub = h;
  activities = (a["@graph"] || []).filter((x) => x.category === "activity-finder");
  questions = q["@graph"] || [];
  findings = f["@graph"] || [];
  draw();
}

const find = (list, id) => list.find((x) => x["@id"] === id);

function draw() {
  const chains = hub.chains || [];
  const onBoard = new Set(chains.map((c) => c.activity));
  // candidates: activities the reader kept, or that score at all
  const candidates = activities
    .filter((a) => (a.score || 0) > 0 && !onBoard.has(a["@id"]))
    .sort((x, y) => (y.score || 0) - (x.score || 0));
  ui.ccount.textContent = candidates.length + " waiting";
  ui.candidates.innerHTML = "";
  if (!candidates.length) {
    ui.candidates.innerHTML = '<p class="hint">Nothing waiting. Install and run the Activity finder, and mark an interest or two.</p>';
  }
  for (const a of candidates) {
    const card = document.createElement("article");
    card.className = "card";
    card.innerHTML = `
      <div class="meta">${esc(a.town)} · ${esc(String(a.starts || "").slice(0, 10))} · ${a.score || 0} match(es)</div>
      <h3>${esc(a.title)}</h3>
      <p>${esc(a.summary)}</p>
      <div class="row"><button type="button" data-promote="1">ask a question about it</button></div>`;
    card.querySelector("[data-promote]").onclick = () => promote(a);
    ui.candidates.appendChild(card);
  }

  ui.chcount.textContent = chains.length + " chain(s)";
  ui.chains.innerHTML = "";
  if (!chains.length) {
    ui.chains.innerHTML = '<p class="hint">No chain yet. Promote an activity, then run the research agent on the question it creates.</p>';
  }
  for (const chain of chains) {
    const activity = find(activities, chain.activity);
    const question = find(questions, chain.question);
    const answers = question ? findings.filter((f) => (question.findings || []).indexOf(f["@id"]) >= 0) : [];
    const card = document.createElement("article");
    card.className = "chain";
    card.innerHTML = `
      <div class="step"><span class="label">found</span><div>${activity ? esc(activity.title) : esc(chain.activity)}</div></div>
      <div class="arrow">→</div>
      <div class="step"><span class="label">asked</span><div>${question ? esc(question.title) : esc(chain.question)}</div></div>
      <div class="arrow">→</div>
      <div class="step"><span class="label">answered</span><div>${answers.length ? answers.map((f) => esc(f.title)).join("<br>") : '<span class="hint">not yet — run the agent in the research workspace</span>'}</div></div>`;
    ui.chains.appendChild(card);
  }

  const answered = chains.filter((c) => {
    const q = find(questions, c.question);
    return q && (q.findings || []).length > 0;
  }).length;
  ui.summary.textContent = `${chains.length} chain(s) · ${answered} answered · ${findings.length} finding(s) in the space`;
  ui.viewed.textContent = hub.viewedAt ? "checked " + hub.viewedAt.replace("T", " ").slice(0, 16) : "";
}

async function promote(activity) {
  try {
    say("promoting…");
    const result = await api("/objects/" + encodeURIComponent(HUB) + "/hooks/promote",
                             { method: "POST", body: JSON.stringify({ activity: activity["@id"] }) });
    await load();
    say(result.promoted ? "question created: " + result.question : (result.reason || "nothing to do"));
  } catch (err) { say(err.message, true); }
}

el("reload").onclick = () => load().catch((err) => say(err.message, true));

load().catch((err) => say(err.message, true));
setInterval(() => { if (!document.hidden) load().catch(() => {}); }, 20000);
