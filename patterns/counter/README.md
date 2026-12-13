# Counter

State that changes through a method, and stays changed.

An entity with a value and two hooks: `increment` and `reset`.

```
curl -X POST http://127.0.0.1:5070/objects/urn:dev:pattern:counter/hooks/increment \
     -H 'X-API-Key: dev-key-123' -H 'Content-Type: application/json' -d '{"by": 3}'
```

→ `{"value": 3, "calls": 1}`

## What it shows

The value belongs to the entity, not to the caller and not to a session. Two participants in two
languages see the same count, and the count survives a restart. The method is the only way to change
it, so the rule about how it changes travels with the data.
