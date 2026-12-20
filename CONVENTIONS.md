# Conventions

Every example in this repository has the same shape, and the same rule about where its intelligence
lives. Both exist so that an example can be moved into another environment without being rewritten,
and so that reading one teaches you how to read the next.

## The rule: the intelligence lives in the entities

An application in this Library renders and interacts. It does not hold the domain logic that belongs
to the entities, and it is not the only route to it.

| Responsibility | Where it lives |
| --- | --- |
| The quantity in a holding | the holding entity |
| The latest price of an instrument | the instrument entity |
| The market value of a position | a method on the entity |
| Progress of a project | a method on the project entity |
| Whether an activity is blocked | computed by the project, written onto the activity |
| Whether a measurement is in breach | the measurement's entity, or the sensor's |
| A chart | the application |
| A form, a list, a drag | the application |

The distinction is between *enduring domain capability* and *presentation*. A chart belongs in the
application. The number it charts usually does not.

This is what makes the examples worth reading: an engineer can delete the application and the
behaviour survives, and a second application gets it without reimplementing anything.

## The package

```
example-name/
├── README.md            what it demonstrates, how to run it, what to expect
├── manifest.json        identity, entity types, provisioning definitions, the applications
├── entities.txt         the identities this example declares — the only ones reset removes
├── provision/
│   ├── setup.json        create or update (idempotent)
│   ├── provision.sh     wrapper: runs setup.json
│   ├── reset.sh         delete the declared entities, then provision
│   └── remove.sh        delete the declared entities
├── app/
│   ├── index.html
│   ├── app.js
│   └── style.css
├── tests/
│   └── check.sh         what this example claims, asked of a running space
└── assets/
    └── preview.png
```

`tools/provision.py` creates and merges: `{"$keep": ...}` fields are written only when absent, while other
declared fields, hooks and schedules are refreshed. Removal is an API call, and it is deliberately narrow:
`entities.txt` lists what the example owns and nothing else. That is what makes an example safe to install
into a space that already holds other things.

## Slugs are space-wide

A slug must be unique across the whole space, not just within a type. Every example prefixes its
slugs with its own name — `notes-welcome`, `mindmap-library`, `projects-format` — so two examples can
be installed side by side without colliding.

## Identity

Identities are `urn:dev:library:<type>:<key>` for examples and `urn:dev:pattern:<name>` for patterns.
They are stable across re-provisioning: that is what makes an install idempotent and a reset
reproducible.

## What a hook may use

Hooks run in a sandbox: no imports, and a small set of builtins (`len`, `str`, `int`, `float`, `sum`,
`min`, `max`, `sorted`, `range`, `dict`, `list`, `bool`, `enumerate`, `isinstance`). There is no
`round` and no `abs` — a magnitude is `value if value >= 0 else -value`. `json`, `datetime_now`,
`http_get`, `publish` and `logger` are injected. For a timestamp, pass one in from the caller — the sandbox has no clock. External reads
happen through the injected `http_get(url)`, which returns the body as text.

Three consequences worth knowing before you write one:

- `save(obj)` writes the object; there is no implicit save at the end of a hook.
- A hook that raises appears in the response of the request that invoked it, and in the server log;
  it does not take the server down.
- Put comments in the README or in a field such as `note`, not between hook entries; provisioning
  definitions are strict JSON.

## Dependencies

An application here needs no framework and no build step: it is HTML, CSS and JavaScript talking to
HTTP. That is deliberate — the example should be about the entities, not about a toolchain.

## What is not here yet

Multi-server examples, federation, and ONE Record. Governance appears only as the `delegate` pattern,
which demonstrates entity-level access rules; an example of a shared ecosystem with several
independent authorities is a later release.

## Filing: how an object is named and where it appears

The object browser groups by an object's `category`, and falls back to the first segment of the slug when
there is none. A space where every entity shares one namespace and one flat set of slugs therefore
looks like a heap, which is what the first version of these examples produced.

Two rules, applied to every entity in the Library:

1. **`category` is the package.** `notes`, `mind-map`, `projects`, `news-monitor`, `portfolio-monitor`,
   `sensor-monitor`, `personal-workspace`, `monitoring-environment`, `patterns`. It is the folder.
2. **`slug` is the name inside the package.** Short, lower case, hyphenated, no prefix from the category,
   unique within the space: `welcome`, `kiln`, `ship-library`, `equity-a`.

An entity created by a hook sets both itself — the article a feed poll creates is filed under
`news-monitor`, the object a factory mints under `patterns`. A new object with neither lands in
`Uncategorized`, which is a defect, not a default.

**No run records.** Provisioning writes only the declared entities: it does not add a `Deployment` object
or any other record to the space. Every run is idempotent and comparisons against the live object decide
what, if anything, is written.
