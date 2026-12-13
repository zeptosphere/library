# Factory

Programmatic creation of new entities.

A `mint` hook creates another entity with an identity of its own, saves it, and records what it
made.

```
curl -X POST .../objects/urn:dev:pattern:factory/hooks/mint \
     -H 'X-API-Key: dev-key-123' -H 'Content-Type: application/json' -d '{"name": "second"}'
```

→ `{"created": "urn:dev:pattern:minted:second"}`

## What it shows

An entity can bring another into existence. The new entity is not owned by the caller, has no
lifetime tied to it, and remains when the factory changes or the caller is long gone.
