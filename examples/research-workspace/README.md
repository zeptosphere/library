# Research Workspace

An environment in which a person and an agent accumulate findings, references, hypotheses and questions — and in which every one of those is an entity that the other can find.

## What it demonstrates

- **Persistent intelligence** — an agent's output is not a chat message. It is a `Finding` with an identity, an author, citations and a date, which survives the session that produced it.
- **Agent independence** — the agent is an entity (`urn:dev:library:agent:reader`) with its own counts. A finding records who made it, so a second agent can be added without changing anything else.
- **Emergent structure** — the workspace, the shelf, the questions and the hypotheses were not designed together; the links between them were made by the objects as work happened.
- **Grading by the object** — a hypothesis works out its own status from the evidence attached to it. The application does not compute it.

## Run it

```bash
bash provision/provision.sh
bash tests/check.sh          # 11 checks
```

Then, against the same server:

```bash
# the agent answers a seeded question, and writes a finding that cites a reference
curl -s -X POST http://127.0.0.1:5070/objects/urn:dev:library:research:workspace/hooks/ask \
  -H "X-API-Key: dev-key-123" -H "Content-Type: application/json" \
  -d '{"question":"urn:dev:library:question:q-identity-outlives"}'
# → {"answered":true,"cites":["urn:dev:library:reference:ref-persistence"],"finding":"…-1","matched":2}

# ask again: it refuses, and says why
# → {"answered":false,"reason":"already answered","finding":"…-1"}
```

## The agent is a rule

The reading agent scores the shelf by tag overlap and takes the best match. That is deliberate: it makes the *structure* the interesting part, and it means the example runs with no key, no account and no network.

Swapping the rule for a language model changes one hook body. The workspace, the citation model, the entity types and the checks stay as they are — which is the claim this example is making.

## What it does not do

- No embeddings, no search index, no ranking beyond tag overlap.
- No automatic extraction from documents: references are entities someone added.
- The agent writes one finding per question and then stops. A real workspace would let several agents contribute; the model supports it (authors are identities) but this example does not demonstrate it.
