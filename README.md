# library

Reproducible digital environments: examples, ecosystems and components.

Not code samples. Each entry is a package that can be provisioned, run, and reset.

## What belongs here

- `examples/` — complete working applications with their objects, relationships and behaviour
- `ecosystems/` — larger interconnected entity spaces serving several applications and participants
- `components/` — reusable objects, classes, methods and structural contracts

Each example follows the same shape:

```
example-name/
├── README.md
├── manifest.json
├── mixer/setup.*  reset.*  remove.*
├── app/index.html  app.js  style.css
├── tests/
└── assets/preview.png
```

## State

Private, and empty apart from this note. No licence has been chosen; nothing here is published until that decision is recorded.

Two examples exist in `zs1/examples/apps/` (`notes`, `map`) and neither is packaged to this shape yet. Others are
candidates once sanitised of personal information and credentials: news monitoring, activity discovery, mind maps,
project management.
