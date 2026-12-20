# Personal workspace

![The map showing a note, an activity and a project from one space](assets/preview.png)

Three applications, one collection of entities. Install the three examples first, then this.

## What it demonstrates

The point of an ecosystem is not that applications talk to each other. It is that they do not have
to: there is one copy of each entity, and each application looks at it directly.

This ecosystem adds four topics that *represent* entities the other examples created — a note, an
activity, a project. The map shows them by reference, so editing the note in Notes changes what the
map displays, with no synchronisation and no second copy.

## Run it

```bash
bash ../../examples/notes/provision/provision.sh
bash ../../examples/mind-map/provision/provision.sh
bash ../../examples/projects/provision/provision.sh
bash provision/provision.sh
bash tests/check.sh
```

Then open `/mindmap/?type=Topic` and select *A note, seen from the map*.

## What is shared, and what is not

Shared: the entities. Not shared: anything about how they are displayed. The map knows nothing about
notes; it knows about topics, and a topic can point at something else.
