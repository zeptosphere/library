# Anatomy

The three objects the [Morpheus chapters](https://zeptosphere.org/build/morpheus/) use as examples, plus the two they depend on. No application, no interface: install it, open Iris, and look at what is there.

| Object | What it shows |
|---|---|
| `urn:example:note:welcome` | a plain object: identity, information, and nothing executable |
| `urn:example:methods:notes` | shared behaviour, held in an object of its own |
| `urn:example:project:one` | relationships to two tasks, and `to_text` referenced from the methods object |
| `urn:example:sensor:kiln` | a hook of its own, a schedule, and a reading history the object maintains |

## Run it

```bash
bash provision/provision.sh
```

Then, against the same server:

```bash
# what the project looks like, private section included
curl -s "http://127.0.0.1:5070/objects/urn:example:project:one?full=1" -H "X-API-Key: dev-key-123"

# its rendering, produced by behaviour held in another object
curl -s "http://127.0.0.1:5070/objects/urn:example:project:one/render" -H "X-API-Key: dev-key-123"
# → {"rendered_by": "to_text", "text": "Example project", …}

# the monitor, measuring because it was asked
curl -s -X POST "http://127.0.0.1:5070/objects/urn:example:sensor:kiln/hooks/measure" -H "X-API-Key: dev-key-123"
# → {"reading": 149, "status": "ok"}
```

In Iris the monitor will measure on its own every five seconds, provided the server was started with background threads (`start_background: true`, which the Quickstart sets).

## Reset and remove

`provision/reset.sh` restores these six objects and deletes nothing else. `provision/remove.sh` deletes exactly the identities in `entities.txt`, so the example can be taken out of a space that holds other things.

## What it does not show

There is no application here. If you want to see this information through an interface, install [Notes](../notes/) or [Projects](../projects/) — they read the same kind of objects — or open Iris and look at the JSON directly, which for this example is the point.
