# The intelligent environment

An ecosystem of three entities rather than an application: what the finder found, what the researcher asked, and what the agent answered — joined by a hub that holds only identities.

## What it demonstrates

- **Shared entities** — nothing is copied between the two examples. The hub stores `@id` values and reads the objects behind them.
- **A chain across applications** — an activity becomes a question, and the question acquires findings, without either application knowing about the other.
- **Promotion is idempotent** — promoting the same activity twice says *already on the board* and creates nothing.
- **A board that reports state it does not own** — the status hook counts chains and answered questions by reading the objects, not by keeping its own tally.

## Run it

It needs the two examples it joins:

```bash
bash examples/activity-finder/provision/provision.sh
bash examples/research-workspace/provision/provision.sh
bash ecosystems/intelligent-environment/provision/provision.sh
bash ecosystems/intelligent-environment/tests/check.sh       # 8 checks
```

Then promote an activity:

```bash
curl -s -X POST http://127.0.0.1:5070/objects/urn:dev:library:hub:intelligent/hooks/promote \
  -H "X-API-Key: dev-key-123" -H "Content-Type: application/json" \
  -d '{"activity":"urn:dev:library:event:night-walk-lune"}'
# → {"promoted":true,"question":"urn:dev:library:question:q-night-walk-lune"}
```

The question now appears in the research workspace, tagged with the activity's tags, and the agent can answer it there. Answer it, reload this page, and the third column fills in.

## What it does not do

- No scheduling: promotion happens when someone asks for it. An automatic "promote anything above a score" would be a one-line change to the hub's schedule, and a different argument about consent.
- No synchronisation: if an activity is deleted, the chain keeps a reference to something that is gone. The board shows the identity, which is honest, and nothing repairs it.
