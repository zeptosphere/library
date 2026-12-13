// Portfolio — a table, and one call to the entity that does the work.
//
// `revalue` belongs to the portfolio entity: it loads each holding, each holding's instrument, and
// computes value, profit and drift onto itself and the holdings. The monitor entity then compares the
// drift with its own limit. Nothing here calculates a position.

const DEV_KEY = "dev-key-123";
const PORTFOLIO = "urn:dev:library:portfolio:main";
const MONITOR = "urn:dev:library:monitor:drift";

const el = (id) => document.getElementById(id);
const ui = { state: el("state"), value: el("value"), pnl: el("pnl"), drift: el("drift"),
             computed: el("computed"), monitor: el("monitor"), limit: el("limit"), alerts: el("alerts"),
             rows: el("rows"), footValue: el("foot-value"), footCost: el("foot-cost"),
             footPnl: el("foot-pnl"), server: el("server") };

const say = (t, bad) => { ui.state.textContent = t || ""; ui.state.style.color = bad ? "var(--bad)" : "var(--ink-soft)"; };
const money = (v) => (typeof v === "number" ? v.toLocaleString("en-GB", { minimumFractionDigits: 2, maximumFractionDigits: 2 }) : "—");
const pct = (v) => (typeof v === "number" ? v.toFixed(2) + "%" : "—");

async function api(method, path, body) {
  const headers = { "Content-Type": "application/ld+json" };
  if (DEV_KEY) headers["X-API-Key"] = DEV_KEY;
  const res = await fetch(path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body), credentials: "same-origin" });
  const text = await res.text();
  const data = text ? JSON.parse(text) : {};
  if (!res.ok) throw new Error(data.msg || ("HTTP " + res.status));
  return data;
}

async function refresh() {
  const [portfolio, monitor, holdings] = await Promise.all([
    api("GET", "/objects/" + encodeURIComponent(PORTFOLIO)),
    api("GET", "/objects/" + encodeURIComponent(MONITOR)),
    api("GET", "/objects?type=Holding&full=1"),
  ]);
  draw(portfolio, monitor, holdings["@graph"] || []);
}

function draw(p, m, holdings) {
  ui.value.textContent = money(p.value);
  ui.pnl.textContent = money(p.pnl);
  ui.pnl.className = "total " + (p.pnl >= 0 ? "up" : "down");
  ui.drift.textContent = pct(p.driftPct);
  ui.computed.textContent = p.computedAt || "—";
  ui.monitor.textContent = m.status === "breach" ? "in breach" : "within limit";
  ui.monitor.className = "pill " + (m.status === "breach" ? "breach" : "ok");
  ui.limit.textContent = pct(m.limit);
  ui.alerts.textContent = m.alerts || 0;

  const byId = {};
  for (const h of holdings) byId[h["@id"]] = h;
  ui.rows.innerHTML = "";
  for (const id of p.holdings || []) {
    const h = byId[id];
    if (!h) continue;
    const tr = document.createElement("tr");
    const pnlClass = (h.pnl || 0) >= 0 ? "pos" : "neg";
    tr.innerHTML = `
      <td>${h.title || id}</td>
      <td class="num">${h.quantity ?? "—"}</td>
      <td class="num">${money(h.price)}</td>
      <td class="num">${money(h.value)}</td>
      <td class="num">${money(h.costBasis)}</td>
      <td class="num ${pnlClass}">${money(h.pnl)} (${pct(h.pnlPct)})</td>`;
    ui.rows.appendChild(tr);
  }
  ui.footValue.textContent = money(p.value);
  ui.footCost.textContent = money(p.cost);
  ui.footPnl.textContent = money(p.pnl);
}

async function revalue() {
  try {
    say("revaluing");
    await api("POST", `/objects/${encodeURIComponent(PORTFOLIO)}/hooks/revalue`, {});
    await refresh();
    say("");
  } catch (err) { say(err.message, true); }
}

el("revalue").addEventListener("click", revalue);
ui.server.textContent = location.host;

refresh().then(revalue).catch((e) => say(e.message, true));
setInterval(() => refresh().catch(() => {}), 5000);
