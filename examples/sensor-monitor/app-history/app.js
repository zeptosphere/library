// Sensor history — the same entities, a different representation.
//
// It reads `measurements` from the sensor entity. Each entry carries the value, the time, and whether
// it was in breach at that moment. Nothing is recalculated here: a measurement taken at 27.9 °C stays
// "normal" even after someone lowers the threshold, because the judgement was made when it was taken.

const DEV_KEY = "dev-key-123";

const el = (id) => document.getElementById(id);
const ui = { state: el("state"), pick: el("pick"), chart: el("chart"), rows: el("rows"),
             summary: el("summary"), footer: el("footer-summary"), server: el("server") };

const say = (t, bad) => { ui.state.textContent = t || ""; ui.state.style.color = bad ? "var(--bad)" : "var(--ink-soft)"; };
const num = (v) => (typeof v === "number" ? v.toFixed(1) : "—");

let sensors = [];
let current = null;

async function api(path) {
  const res = await fetch(path, { headers: DEV_KEY ? { "X-API-Key": DEV_KEY } : {}, credentials: "same-origin" });
  const text = await res.text();
  const data = text ? JSON.parse(text) : {};
  if (!res.ok) throw new Error(data.msg || ("HTTP " + res.status));
  return data;
}

async function load() {
  const data = await api("/objects?type=Sensor&full=1");
  sensors = (data["@graph"] || []).sort((a, b) => String(a.title).localeCompare(String(b.title)));
  const keep = current && sensors.find((s) => s["@id"] === current["@id"]);
  current = keep || sensors[0] || null;
  drawPicker();
  draw();
}

function drawPicker() {
  ui.pick.innerHTML = "";
  for (const s of sensors) {
    const o = document.createElement("option");
    o.value = s["@id"];
    o.textContent = s.title;
    if (current && s["@id"] === current["@id"]) o.selected = true;
    ui.pick.appendChild(o);
  }
}

function draw() {
  if (!current) { ui.chart.innerHTML = ""; ui.rows.innerHTML = ""; return; }
  const m = current.measurements || [];
  const threshold = Number(current.threshold || 0);
  const unit = current.unit || "";

  const values = m.map((x) => x.value);
  const max = Math.max(threshold * 1.15, ...values, 1);
  const min = Math.min(threshold * 0.85, ...values, 0);
  const span = max - min || 1;
  const W = 900, H = 300, pad = 26;
  const x = (i) => pad + (i * (W - pad * 2)) / Math.max(m.length - 1, 1);
  const y = (v) => H - pad - ((v - min) / span) * (H - pad * 2);

  const parts = [];
  for (let g = 0; g <= 4; g += 1) {
    const vy = min + (span * g) / 4;
    parts.push(`<line class="axis" x1="${pad}" y1="${y(vy).toFixed(1)}" x2="${W - pad}" y2="${y(vy).toFixed(1)}"/>`);
    parts.push(`<text x="4" y="${(y(vy) + 3).toFixed(1)}">${vy.toFixed(1)}</text>`);
  }
  parts.push(`<line class="threshold" x1="${pad}" y1="${y(threshold).toFixed(1)}" x2="${W - pad}" y2="${y(threshold).toFixed(1)}"/>`);
  parts.push(`<text x="${W - pad - 120}" y="${(y(threshold) - 6).toFixed(1)}">threshold ${threshold.toFixed(1)} ${unit}</text>`);

  if (m.length > 1) {
    const d = m.map((pt, i) => `${i === 0 ? "M" : "L"}${x(i).toFixed(1)} ${y(pt.value).toFixed(1)}`).join(" ");
    parts.push(`<path class="line" d="${d}"/>`);
  }
  m.forEach((pt, i) => {
    parts.push(`<circle class="dot${pt.breach ? " breach" : ""}" cx="${x(i).toFixed(1)}" cy="${y(pt.value).toFixed(1)}" r="${pt.breach ? 3 : 1.8}"/>`);
  });
  ui.chart.innerHTML = parts.join("");

  const breaches = m.filter((pt) => pt.breach).length;
  ui.summary.textContent = `${m.length} measurements · ${breaches} in breach · threshold ${threshold.toFixed(1)} ${unit}`;
  ui.footer.textContent = `Recorded by ${current.title} (${current["@id"]}). Judged at the moment of measurement.`;

  ui.rows.innerHTML = "";
  for (const pt of m.slice(-12).reverse()) {
    const tr = document.createElement("tr");
    if (pt.breach) tr.className = "breach";
    tr.innerHTML = `<td class="time">${pt.at}</td><td class="num">${num(pt.value)} ${unit}</td><td>${pt.breach ? "breach" : "normal"}</td>`;
    ui.rows.appendChild(tr);
  }
}

ui.pick.addEventListener("change", () => {
  current = sensors.find((s) => s["@id"] === ui.pick.value) || null;
  draw();
});
ui.server.textContent = location.host;

load().catch((e) => say(e.message, true));
setInterval(() => load().catch(() => {}), 3000);
