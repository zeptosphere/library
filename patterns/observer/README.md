# Observer

One entity reacts to an event published in the space.

The observer carries a subscription and an `onEvent` hook. Anything that publishes `Ping` reaches it,
and it knows nothing about who published.

```
curl -X POST http://127.0.0.1:5070/events -H 'X-API-Key: dev-key-123' \
     -H 'Content-Type: application/json' -d '{"eventType":"Ping","payload":{"from":"a test"}}'
```

## What it shows

The subscription belongs to the receiving entity, so a publisher needs no list of listeners. Adding
a second observer is a change to that entity only.
