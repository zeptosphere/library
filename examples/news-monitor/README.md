# News Monitor

![The news monitor: two feeds and the articles they kept](assets/preview.png)

Feed entities that poll on their own schedule, keep what matches their word, skip what they have
already seen, and create an article entity for each new item.

## What it demonstrates

- **Autonomous activity** — nothing triggers a poll; the feed carries a schedule.
- **External information** — the entity reads a URL through `http_get`, which the server injects.
- **Filtering and de-duplication** — `accepted` and `rejected` are counted, and a second poll of the
  same source adds nothing.
- **Accumulation** — the articles are entities of their own, not rows in the feed.

## Run it

```bash
bash provision/provision.sh     # needs the fixture served at /feed/ — see below
bash tests/check.sh
```

The source is a **recorded** feed: `assets/sample-feed.json`, served by the same server. Only the
source is simulated; the polling, the filtering, the de-duplication and the articles are real.

The fixture must be reachable at `/feed/sample-feed.json`. The provisioner substitutes `__BASE__` in
the script with the server's address, so the package works on any port. Mount `assets/` at `feed`:

```json
"mounts": { "news": "/path/to/examples/news-monitor/app", "feed": "/path/to/examples/news-monitor/assets" }
```

To follow a real feed instead, change `url` on the entity and provision again — the script owns that
field, so it is repaired rather than preserved.

## What the check proves

- the feed polled itself and kept the items that matched, counting those it rejected;
- a second poll added no articles: the same items were already seen;
- articles exist as entities of type `Article`, each with its source and its feed.
