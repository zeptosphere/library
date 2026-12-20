# Projects

![A project with six activities, two blocked](assets/preview.png)

A lightweight project application: activities, dependencies, deadlines, status and progress.

## What it demonstrates

- **Emergent structure** — a project starts as a name and a list of activities; the structure
  develops as activities are added, linked and finished.
- **A class as an entity** — `urn:dev:library:class:activity` declares what an Activity must have and
  which statuses exist, and carries a hook that checks one against it. The contract is an entity, so
  it has an identity and a version like everything else.
- **Aggregation and interdependent behaviour** — the project's `recompute` hook loads its own
  activities, marks each one blocked or ready from its dependencies, counts the finished ones and
  saves the result on itself.

## The design rule, visible in the code

`app.js` never decides whether an activity is blocked, or what the progress of the project is. It
calls `POST /objects/<project>/hooks/recompute` and draws what came back. Delete the application: the
answers are still there, and a second application gets them by calling the same hook.

That is the whole point of packaging this example. A conventional project tracker would hold all of
this in its own code, and a second interface would have to repeat it.

## Run it

```bash
bash provision/provision.sh
bash tests/check.sh
```

Mount `app/` and open `/projects/`. The check verifies that progress is computed from the activities,
that a dependency blocks its dependant, and that the class refuses an incomplete activity.
