# Activity Finder

An entity that looks for things to do, creates an entity for everything it finds, and scores each one against the reader's interests at the moment it is found.

## What it demonstrates

- **Autonomous creation** — the finder creates `Activity` entities itself. The application does not create them, and does not need to be open.
- **De-duplication without a database** — the finder keeps a list of what it has seen; a second look creates nothing.
- **Provenance** — each activity records which finder found it, when, and why it scored what it scored (`matched` names the tags that did it).
- **Preferences as entities** — your interests belong to you, in `urn:dev:library:profile:reader`. The finder reads that object; it cannot change it.

## The score is a decision made at a time

An activity is scored when it is found. Changing your interests later does not silently rewrite history — the score on the activity stays what it was. `rescore` exists for when you *want* the past reinterpreted, and it is a deliberate operation, not something the schedule does.

That distinction is the point: an entity can hold a judgement, and holding it means not quietly revising it.

## Run it

```bash
bash provision/provision.sh
bash tests/check.sh          # 10 checks

# look now, without waiting for the schedule
curl -s -X POST http://127.0.0.1:5070/objects/urn:dev:library:finder:activities/hooks/onTick \
  -H "X-API-Key: dev-key-123" -H "Content-Type: application/json" -d '{}'
# → {"kept":5,"new":12,"polls":1,"skipped":7}
```

The catalogue is a recorded file served by the same server (`app/catalogue.json`, mounted at `/finder/`). Only the source is simulated; the discovery, the de-duplication, the entities and the scoring are real.

## What it does not do

- No web search, no scraping, no AI: the catalogue is a file.
- No ranking by novelty or proximity — the score counts matching tags, nothing more.
- No automatic actions: it never books anything, and it never marks anything on your behalf.
