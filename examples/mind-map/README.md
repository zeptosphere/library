# Mind Map

![The map, with topics and their links](assets/preview.png)

A map of topics, not of places: each topic carries an `x` and a `y` of its own, so the arrangement is
data rather than something each reader's screen decides.

## What it demonstrates

- **Relationships** — parents and children are identities held on the entities, not rows in a link
  table.
- **Discovery** — the map draws whatever it finds of a type; nothing is registered in advance.
- **Alternative representation** — a topic can *represent* an entity another application created.
  Open the personal workspace ecosystem and a node shows a note or an activity, fetched live from the
  entity that authored it. There is no copy.

## Run it

```bash
bash provision/provision.sh
bash tests/check.sh
```

Mount `app/` and open `/mindmap/?type=Topic`. The `type` query is deliberate: point it at `Note` and
the map draws the notes instead — the same entities, a different view.

## Representing another application's entity

A topic with a `represents` field is drawn as a reference, and its panel shows that entity: its
title, its body, and which type authored it. Editing stays where the information was written. This is
the smallest honest way to show that two applications can share a collection of entities without
either one owning the other's copy.
