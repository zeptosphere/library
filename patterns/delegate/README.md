# Delegate

Scoped authority, declared on the entity.

An entity carries an access rule: who may read it, who may write it. The demonstration creates one
with two readers and one writer, then asks the same question as four different participants.

```bash
BASE=http://127.0.0.1:5070 bash patterns/delegate/demo.sh
```

Expected: `200 · 200 · 200 · 403 · 401 · 403` — the writer reads, the delegated reader reads, a
stranger is refused, anonymous is refused, and the delegated reader cannot write.

## Why this one is a script, not a provisioning definition

An entity with an access rule cannot be written again by a provisioner that has only a key. That is
the rule doing its job, so the creation is shown explicitly, with an actor named.
