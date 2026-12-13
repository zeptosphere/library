# Aggregator

A calculation across related entities.

A parent entity holds the identities of three line items and sums them when asked.

```
curl -X POST .../objects/urn:dev:pattern:aggregate/hooks/total ...
```

→ `{"total": 1650.0, "counted": 3, "missing": []}`

## What it shows

The parent computes over its own relationships. The children do not know they are aggregated, and the
total is not copied into a fourth place where it could go stale. A missing child is reported rather
than silently counted as zero.
