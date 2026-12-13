# Calculator

A computed property, calculated where the data is.

Invoice lines with quantities and prices, and a `total` hook that computes and stores the total.

```
curl -X POST .../objects/urn:dev:pattern:calculator/hooks/total \
     -H 'X-API-Key: dev-key-123' -H 'Content-Type: application/json' -d '{}'
```

→ `{"total": 285.5, "lines": 2, "currency": "EUR"}`

## What it shows

Every caller gets the same arithmetic. Change an item with a `PUT` and ask again: no client needs to
know the formula, which is the difference between a shared entity and a shared spreadsheet.
