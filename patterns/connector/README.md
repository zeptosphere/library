# Connector

An entity that reaches an external service.

A hook calls `http_get(url)`, which the server injects, and records the size and a snippet of what
came back.

```
curl -X POST .../objects/urn:dev:pattern:connector/hooks/poll \
     -H 'X-API-Key: dev-key-123' -H 'Content-Type: application/json' \
     -d '{"url": "https://example.org"}'
```

## What it shows

The network call is made by the entity, within its own authority, and the result is recorded as state
of the entity. A hook cannot import a client — `http_get` is the one door — which keeps the surface of
what an entity may do small and visible.

Only the body is returned. A status code is not exposed, so a connector that needs one should be
pointed at a JSON endpoint that reports it.
