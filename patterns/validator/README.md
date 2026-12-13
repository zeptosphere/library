# Validator

A class is an entity, and it can check others.

`urn:dev:pattern:class:person` declares the fields a Person must have and carries a `check` hook
that loads a subject and reports violations.

```
curl -X POST .../objects/urn:dev:pattern:class:person/hooks/check \
     -H 'X-API-Key: dev-key-123' -H 'Content-Type: application/json' \
     -d '{"id": "urn:dev:pattern:person:incomplete"}'
```

→ `{"ok": false, "violations": ["missing email"]}`

## What it shows

A structural contract can live in the space with an identity and a version of its own, rather than
in a schema file that no participant can see or reference.
