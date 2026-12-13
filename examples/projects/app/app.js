// Projects — a project management application whose domain logic lives in the entities.
//
// The application renders and edits. It does not decide what "done" means, which activities are
// blocked, or what the progress of a project is: the Project entity carries a `recompute` hook
// that loads its own activities, marks each one ready or blocked, counts the finished ones and
// saves the result on itself. This file calls that hook and draws what came back.
//
// That is the point of the example. A conventional application would hold all of this in its own
// code, and a second application would have to repeat it.

const DEV_KEY = "dev-key-123";   // the Quickstart's server; set "" for a server without auth

const el = (id) => document.getElementById(id);
const ui = {
  state: el("state"), projects: el("projects"), board: el("board"), ptitle: el("ptitle"),
  bar: el("bar"), progressLabel: el("progress-label"), progressNote: el("progress-note"),
  rows: el("rows"), addrow: el("addrow"), atitle: el("atitle"), adeadline: el("adeadline"),
  empty: el("empty"), server: el("server"), positions: el("positions"),
};

let projects = [];
let activities = {};     // @id -> activity
let current = null;      // the selected project object

const say = (text, bad) => {
  ui.state.textContent = text || "";
  ui.state.style.color = bad ? "var(--bad)" : "var(--ink-soft)";
};

async function api(method, path, body) {
  const headers = { "Content-Type": "application/ld+json" };
  if (DEV_KEY && method !== undefined) headers["X-API-Key"] = DEV_KEY;
  const res = await fetch(path, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
    credentials: "same-origin",
  });
  const text = await res.text();
  const data = text ? JSON.parse(text) : {};
  if (!res.ok) throw new Error(data.msg || ("HTTP " + res.status));
  return data;
}

const graph = (d) => (d && d["@graph"]) || [];

async function load() {
  say("loading");
  const [p, a] = await Promise.all([
    api("GET", "/objects?type=Project&full=1"),
    api("GET", "/objects?type=Activity&full=1"),
  ]);
  projects = graph(p).sort((x, y) => String(x.title || "").localeCompare(String(y.title || "")));
  activities = {};
  for (const act of graph(a)) activities[act["@id"]] = act;
  say("");
  renderNav();
  if (!projects.length) {
    ui.empty.hidden = false;
    ui.board.hidden = true;
    ui.bar.style.width = "0";
    return;
  }
  ui.empty.hidden = true;
  const keep = current && projects.find((x) => x["@id"] === current["@id"]);
  await select(keep || projects[0]);
}

function renderNav() {
  ui.projects.innerHTML = "";
  for (const p of projects) {
    const b = document.createElement("button");
    b.type = "button";
    const done = (p.activities || []).filter((id) => (activities[id] || {}).status === "done").length;
    b.innerHTML = `<span>${escapeHtml(p.title || p["@id"])}</span><span class="count">${done}/${(p.activities || []).length}</span>`;
    b.setAttribute("aria-current", current && current["@id"] === p["@id"] ? "true" : "false");
    b.addEventListener("click", () => select(p));
    ui.projects.appendChild(b);
  }
}

async function select(project) {
  current = project;
  ui.empty.hidden = true;
  ui.board.hidden = false;
  renderNav();
  ui.ptitle.value = project.title || "";
  await recompute(project, { quiet: true });
}

// The one place where the project's state is decided: ask the entity.
async function recompute(project, { quiet } = {}) {
  try {
    if (!quiet) say("recomputing");
    // The hook has no clock of its own — the sandbox has no imports — so the caller supplies the
    // time it is being asked at, and the entity records it.
    const at = new Date().toISOString().slice(0, 19);
    const result = await api("POST", `/objects/${encodeURIComponent(project["@id"])}/hooks/recompute`, { at });
    // The hook returns the new progress and saves the activities' readiness.
    const fresh = await api("GET", `/objects/${encodeURIComponent(project["@id"])}?full=1`);
    const updated = Object.assign({}, project, fresh);
    projects = projects.map((p) => (p["@id"] === updated["@id"] ? updated : p));
    current = updated;
    // The hook returns only what it computed (title, status, blocked). Merge, do not replace,
    // or the deadline and the dependencies it did not mention disappear from the row.
    for (const [id, state] of Object.entries(result.activities || {})) {
      activities[id] = Object.assign({}, activities[id], state);
    }
    draw();
    say(result.blocked ? `${result.blocked} blocked` : "");
  } catch (err) {
    // A missing hook is not a broken application: it means the entity was provisioned by an older
    // script, or by something else. Say what to do rather than showing the server's message alone.
    if (/Hook 'recompute' not found/i.test(err.message)) {
      say("this project has no recompute hook — run proteus/provision.sh for this example", true);
      ui.progressNote.textContent =
        "The entity exists but carries no recompute hook, so progress cannot be computed. " +
        "Re-provision this example (cd examples/projects && bash proteus/provision.sh), or provision with --take-ownership if another script owns it.";
    } else {
      say(err.message, true);
    }
  }
}

function draw() {
  const p = current;
  const ids = (p.activities || []).filter((id) => activities[id]);
  const done = ids.filter((id) => activities[id].status === "done").length;
  const pct = p.progress === undefined ? Math.round((ids.length ? done / ids.length : 0) * 100) : Math.round(p.progress);
  ui.bar.style.width = pct + "%";
  ui.progressLabel.textContent = `${done} of ${ids.length} done · ${pct}%`;
  ui.progressNote.textContent = p.computedAt
    ? `Progress computed by the project entity at ${p.computedAt}.`
    : "Progress computed by the project entity.";

  ui.rows.innerHTML = "";
  for (const id of ids) {
    const a = activities[id];
    const tr = document.createElement("tr");
    if (a.blocked) tr.className = "blocked";
    if (a.status === "done") tr.className = "done";

    const title = document.createElement("td");
    title.className = "title";
    title.textContent = a.title || a["@id"].split(":").pop();

    const status = document.createElement("td");
    const sel = document.createElement("select");
    for (const s of ["todo", "doing", "done"]) {
      const o = document.createElement("option");
      o.value = s;
      o.textContent = s;
      if ((a.status || "todo") === s) o.selected = true;
      sel.appendChild(o);
    }
    sel.addEventListener("change", async () => {
      a.status = sel.value;
      await api("PUT", `/objects/${encodeURIComponent(id)}`, strip(a));
      await recompute(current);
    });
    status.appendChild(sel);

    const deadline = document.createElement("td");
    deadline.textContent = a.deadline || "—";
    deadline.className = "deps";

    const deps = document.createElement("td");
    deps.className = "deps";
    const multi = document.createElement("select");
    multi.multiple = true;
    multi.size = 1;
    for (const other of ids) {
      if (other === id) continue;
      const o = document.createElement("option");
      o.value = other;
      o.textContent = (activities[other].title || other.split(":").pop()).slice(0, 24);
      if ((a.dependsOn || []).includes(other)) o.selected = true;
      multi.appendChild(o);
    }
    multi.addEventListener("change", async () => {
      a.dependsOn = [...multi.selectedOptions].map((o) => o.value);
      await api("PUT", `/objects/${encodeURIComponent(id)}`, strip(a));
      await recompute(current);
    });
    deps.appendChild(multi);

    const acts = document.createElement("td");
    acts.className = "acts";
    const del = document.createElement("button");
    del.type = "button";
    del.textContent = "remove";
    del.addEventListener("click", async () => {
      await api("DELETE", `/objects/${encodeURIComponent(id)}`);
      p.activities = (p.activities || []).filter((x) => x !== id);
      await api("PUT", `/objects/${encodeURIComponent(p["@id"])}`, strip(p));
      delete activities[id];
      await recompute(current);
    });
    acts.appendChild(del);

    tr.append(title, status, deadline, deps, acts);
    ui.rows.appendChild(tr);
  }

  ui.positions.textContent = `${ids.length} activities`;
}

// PUT replaces the object whole. The private part carries the project's own hooks and its
// ownership record, so it goes back exactly as it was read: sending the object without it deletes
// the `recompute` hook, and the next call to that hook answers "not found".
function strip(obj) {
  return JSON.parse(JSON.stringify(obj));
}

ui.ptitle.addEventListener("change", async () => {
  if (!current) return;
  current.title = ui.ptitle.value;
  await api("PUT", `/objects/${encodeURIComponent(current["@id"])}`, strip(current));
  renderNav();
});

ui.addrow.addEventListener("submit", async (ev) => {
  ev.preventDefault();
  if (!current) return;
  const title = ui.atitle.value.trim();
  if (!title) return;
  const id = `urn:dev:library:activity:${Date.now().toString(36)}`;
  const activity = {
    "@context": "https://sodea.org/context/1",
    "@id": id,
    "@type": "Activity",
    title,
    status: "todo",
    deadline: ui.adeadline.value || null,
    dependsOn: [],
    project: current["@id"],
    created: new Date().toISOString().slice(0, 19),
  };
  try {
    await api("PUT", `/objects/${encodeURIComponent(id)}`, activity);
    current.activities = [...(current.activities || []), id];
    await api("PUT", `/objects/${encodeURIComponent(current["@id"])}`, strip(current));
    activities[id] = activity;
    ui.atitle.value = "";
    ui.adeadline.value = "";
    await recompute(current);
  } catch (err) {
    say(err.message, true);
  }
});

el("newproject").addEventListener("click", async () => {
  const title = prompt("Project title", "A new project");
  if (!title) return;
  const id = `urn:dev:library:project:${Date.now().toString(36)}`;
  const project = {
    "@context": "https://sodea.org/context/1",
    "@id": id,
    "@type": "Project",
    title,
    activities: [],
    status: "open",
    created: new Date().toISOString().slice(0, 19),
  };
  try {
    await api("PUT", `/objects/${encodeURIComponent(id)}`, project);
    projects.push(project);
    renderNav();
    await select(project);
  } catch (err) {
    say(err.message, true);
  }
});

el("reload").addEventListener("click", () => load());

const escapeHtml = (t) => String(t).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

ui.server.textContent = location.host;
load().catch((err) => say(err.message, true));
