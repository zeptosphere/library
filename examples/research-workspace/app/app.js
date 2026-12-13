// Research workspace — the board.
//
// The application creates questions and attaches evidence to hypotheses. It does not write findings:
// those are made by the agent's hook, on the workspace entity, and arrive here as entities that can be
// cited. The grade on a hypothesis comes from its own hook too, not from this page.

const DEV_KEY = "dev-key-123";
const WORKSPACE = "urn:dev:library:research:workspace";

const el = (id) => document.getElementById(id);
const ui = { state: el("state"), questions: el("questions"), findings: el("findings"), hypotheses: el("hypotheses"),
             qcount: el("qcount"), fcount: el("fcount"), hcount: el("hcount"), agent: el("agent"), last: el("last"),
             form: el("new-question"), title: el("qtitle"), tags: el("qtags") };
const say = (t, bad) => { ui.state.textContent = t || ""; ui.state.style.color = bad ? "var(--bad)" : "var(--ink-soft)"; };
const esc = (t) => String(t === undefined || t === null ? "" : t)
  .replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const slugOf = (text) => String(text).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 48);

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

let workspace = null, agent = null, questions = [], findings = [], hypotheses = [], refs = [];

async function load() {
  const [w, a, q, f, h, r] = await Promise.all([
    api("/objects/" + encodeURIComponent(WORKSPACE) + "?full=1"),
    api("/objects/urn:dev:library:agent:reader?full=1"),
    api("/objects?type=Question&full=1"),
    api("/objects?type=Finding&full=1"),
    api("/objects?type=Hypothesis&full=1"),
    api("/objects?type=Reference"),
  ]);
  workspace = w; agent = a;
  questions = (q["@graph"] || []).filter((o) => o.category === "research-workspace");
  findings = (f["@graph"] || []).filter((o) => o.category === "research-workspace");
  hypotheses = (h["@graph"] || []).filter((o) => o.category === "research-workspace");
  refs = r["@graph"] || [];
  draw();
}

const byId = (list, id) => list.find((x) => x["@id"] === id);

function draw() {
  say("");
  ui.qcount.textContent = questions.length + " open";
  ui.fcount.textContent = findings.length + " findings";
  ui.hcount.textContent = hypotheses.length + " to grade";
  ui.agent.textContent = agent ? `${agent.title} · ${agent.runs || 0} runs · ${agent.method}` : "";
  ui.last.textContent = workspace && workspace.lastRun ? "last run " + workspace.lastRun.replace("T", " ").slice(0, 16) : "not run yet";

  ui.questions.innerHTML = "";
  for (const q of questions) {
    const answered = (q.findings || []).length > 0;
    const card = document.createElement("article");
    card.className = "card" + (answered ? " answered" : "");
    card.innerHTML = `
      <div class="meta">${esc(q.status || "open")} · ${(q.tags || []).map((t) => `<span class="tag">${esc(t)}</span>`).join(" ")}</div>
      <h3>${esc(q.title)}</h3>
      <div class="row">
        <button type="button" data-ask="1">${answered ? "ask again" : "ask the agent"}</button>
        <span class="hint">${answered ? (q.findings || []).length + " finding(s)" : "nothing yet"}</span>
      </div>`;
    card.querySelector("[data-ask]").onclick = () => ask(q);
    ui.questions.appendChild(card);
  }
  if (!questions.length) ui.questions.innerHTML = '<p class="hint">No questions yet.</p>';

  ui.findings.innerHTML = "";
  for (const f of findings) {
    const cites = (f.cites || []).map((id) => byId(refs, id)).filter(Boolean);
    const card = document.createElement("article");
    card.className = "card";
    card.innerHTML = `
      <div class="meta">by ${esc((f.by || "").split(":").pop())} · ${esc(f.madeAt || "")} · ${esc(f.confidence || "")}</div>
      <h3>${esc(f.title)}</h3>
      <p>${esc(f.claim)}</p>
      <ul class="cites">${cites.map((c) => `<li>${esc(c.title)} — <span class="url">${esc(c.url)}</span></li>`).join("")}</ul>
      <div class="row">
        <span class="hint">attach to a hypothesis:</span>
        ${hypotheses.map((h) => `<button type="button" data-h="${esc(h["@id"])}" data-side="for">for · ${esc(h.slug)}</button><button type="button" data-h="${esc(h["@id"])}" data-side="against">against · ${esc(h.slug)}</button>`).join("")}
      </div>`;
    card.querySelectorAll("[data-side]").forEach((button) => {
      button.onclick = () => attach(button.dataset.h, f["@id"], button.dataset.side);
    });
    ui.findings.appendChild(card);
  }
  if (!findings.length) ui.findings.innerHTML = '<p class="hint">No findings yet — ask a question.</p>';

  ui.hypotheses.innerHTML = "";
  for (const h of hypotheses) {
    const g = h.grade || { for: (h.for || []).length, against: (h.against || []).length };
    const card = document.createElement("article");
    card.className = "card hyp " + (h.status || "open");
    card.innerHTML = `
      <div class="meta">${esc(h.status || "open")} · ${g.for || 0} for · ${g.against || 0} against</div>
      <h3>${esc(h.title)}</h3>
      <p>${esc(h.statement)}</p>
      <div class="row"><button type="button" data-grade="1">grade it again</button></div>`;
    card.querySelector("[data-grade]").onclick = () => grade(h);
    ui.hypotheses.appendChild(card);
  }
  if (!hypotheses.length) ui.hypotheses.innerHTML = '<p class="hint">No hypotheses yet.</p>';
}

async function ask(question) {
  try {
    say("asking…");
    const result = await api("/objects/" + encodeURIComponent(WORKSPACE) + "/hooks/ask",
                             { method: "POST", body: JSON.stringify({ question: question["@id"] }) });
    await load();
    say(result.answered ? `answered, citing ${(result.cites || []).length} reference(s)` : (result.reason || "no answer"));
  } catch (err) { say(err.message, true); }
}

async function attach(hypothesisId, findingId, side) {
  try {
    const hypothesis = byId(hypotheses, hypothesisId);
    const key = side === "against" ? "against" : "for";
    const list = (hypothesis[key] || []).slice();
    if (list.indexOf(findingId) === -1) list.push(findingId);
    hypothesis[key] = list;
    await api("/objects/" + encodeURIComponent(hypothesisId), { method: "PUT", body: JSON.stringify(hypothesis) });
    await api("/objects/" + encodeURIComponent(WORKSPACE) + "/hooks/grade",
              { method: "POST", body: JSON.stringify({ hypothesis: hypothesisId }) });
    await load();
    say("attached, and the hypothesis graded itself");
  } catch (err) { say(err.message, true); }
}

async function grade(hypothesis) {
  try {
    await api("/objects/" + encodeURIComponent(WORKSPACE) + "/hooks/grade",
              { method: "POST", body: JSON.stringify({ hypothesis: hypothesis["@id"] }) });
    await load();
    say("graded");
  } catch (err) { say(err.message, true); }
}

ui.form.onsubmit = async (event) => {
  event.preventDefault();
  const title = ui.title.value.trim();
  if (!title) return;
  const tags = ui.tags.value.split(",").map((t) => t.trim().toLowerCase()).filter(Boolean);
  const slug = "q-" + slugOf(title);
  const identity = "urn:dev:library:question:" + slug;
  const question = {
    "@context": "https://sodea.org/context/1", "@id": identity, "@type": "Question",
    "category": "research-workspace", "slug": slug, "title": title,
    "asked": new Date().toISOString().slice(0, 10), "tags": tags, "status": "open", "findings": [],
  };
  try {
    await api("/objects/" + encodeURIComponent(identity), { method: "PUT", body: JSON.stringify(question) });
    workspace.questions = (workspace.questions || []).concat([identity]);
    await api("/objects/" + encodeURIComponent(WORKSPACE), { method: "PUT", body: JSON.stringify(workspace) });
    ui.title.value = ""; ui.tags.value = "";
    await load();
    say("question added");
  } catch (err) { say(err.message, true); }
};

el("reload").onclick = () => load().catch((err) => say(err.message, true));

load().catch((err) => say(err.message, true));
