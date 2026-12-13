# The Library

Reproducible digital environments, not code samples.

Each entry is a package: the entities it declares, the Proteus scripts that create them, an application
that uses them, and a check that says what it claims. Install one into any entity space — the
Quickstart's, or your own — and it works.

The tool that deploys these packages was called the Mixer and its scripts were `.mix` files. It is now
**Proteus**, its scripts are `.proteus`, and a package keeps them in `proteus/`. Every package here has
been converted; `provision.sh`, `reset.sh` and `remove.sh` are unchanged in what they do.

**v0.3** contains eight applications, three ecosystems and one package with no application at all.
v0.1 was about information that endures; v0.2 was about entities that *act* — a feed that polls, a
market that moves, a sensor that measures, judges and keeps its history without anyone watching. v0.3 is
about entities that *decide and create*: a finder that mints an entity for everything it discovers, an
agent that writes findings rather than answers, and an ecosystem that joins the two.

## What is here

```
examples/     complete applications
  notes/               persistent notes, tags, history
  mind-map/            entities as a graph, including ones another application created
  projects/            activities, dependencies, deadlines, progress computed by the entity
  news-monitor/        feeds that poll, filter, de-duplicate and accumulate
  portfolio-monitor/   instruments that move, a portfolio that values itself, a monitor with a condition
  sensor-monitor/      sensors that measure and judge on a schedule — two applications that compute nothing
  activity-finder/     a finder that creates an entity for each discovery and scores it at the moment it is found
  research-workspace/  questions, findings, hypotheses, and an agent that is an entity and leaves its work behind
  anatomy/             no application: the six objects the Morpheus chapters use, with a check that asks about them
ecosystems/   several applications over one collection of entities
  personal-workspace/     notes, mind map, projects in one space
  monitoring-environment/ a board over the three monitors
  intelligent-environment/ an activity becomes a question, and the question acquires findings
patterns/     one capability each, exercised by a test
  counter  calculator  clock  observer  aggregator
  validator  watchdog  connector  factory  delegate
components/   reusable classes, methods and objects (empty in v0.1)
```

## Run them

**Do not clone this repository to `~/library`.** On macOS the filesystem is case-insensitive, so
`~/library` *is* `~/Library` — the system folder — and `git clone` will refuse with *"destination path
already exists and is not an empty directory"*. Use a path of your own:

```bash
mkdir -p ~/dev && cd ~/dev && git clone https://github.com/zeptosphere/library.git
```

Two scripts, against a Quickstart you already have:

```bash
# 1. point the server at the applications (patches config.json's mounts, touches nothing else)
bash tools/mount.sh                 # or: bash tools/mount.sh /path/to/quickstart

# 2. restart it, because mounts are read at start
cd ~/quickstart && ./scripts/stop && ./scripts/start

# 3. create the entities of every example and ecosystem, in dependency order
cd - && bash tools/provision.sh

# 4. check them
bash tests/run.sh
```

Then open `/notes/`, `/mindmap/?type=Topic`, `/projects/`, `/sensor-dashboard/`, `/sensor-history/`,
`/news/`, `/portfolio/`, `/board/`.

## Run one

If you would rather take them one at a time, the Quickstart provides what you need:
`~/quickstart/vendor/provisioning/proteus/proteus.js`, server at `http://127.0.0.1:5070`.

```bash
export BASE=http://127.0.0.1:5070
export KEY=dev-key-123
export PROTEUS=$HOME/quickstart/vendor/provisioning/proteus/proteus.js

bash examples/notes/proteus/provision.sh      # create the entities
bash examples/notes/tests/check.sh          # ask the space what it claims
```

The application is a static page: serve `examples/notes/app/` from the server (a `mounts` entry in
the config) or from any static host, and point it at the space. With a Quickstart, add to
`config/config.json`:

```json
"mounts": {
  "notes":   "/path/to/library/examples/notes/app",
  "mindmap": "/path/to/library/examples/mind-map/app",
  "projects": "/path/to/library/examples/projects/app"
}
```

and open `/notes/`, `/mindmap/?type=Topic`, `/projects/`.

## What each one demonstrates

| Example | Demonstrates |
| --- | --- |
| **Notes** | identity, persistence, history, application independence |
| **Mind Map** | relationships, discovery, an alternative representation of entities authored elsewhere |
| **Projects** | emergent structure, a class as an entity, aggregation, interdependent behaviour |
| **News Monitor** | autonomous activity, scheduling, an external source, accumulation |
| **Portfolio Monitor** | calculated state, scheduled prices, a condition carried by an entity |
| **Sensor Monitor** | measurement, judgement at the moment of measurement, time series — two views |
| **Personal workspace** | three applications over one collection of entities, with no synchronisation between them |
| **Monitoring environment** | one board over three monitors, none of which it decides |

The rule that shapes all three is in [CONVENTIONS.md](CONVENTIONS.md): the domain logic lives in the
entities, not in the application. A progress figure, a blocked activity, a note's history — all of
them survive deleting the application.

## Patterns

Ten single-capability entities, each with a hook, a `.proteus` file and a test:

```bash
bash tests/patterns.sh      # provisions all ten and checks what each returns
```

They exist for readers who want the smallest possible demonstration of one thing — a scheduled
entity, a calculation across related entities, an entity reacting to an event — and for Guided
Discovery and conformance work later.

## Privacy and credentials

Nothing here needs an account, an API key beyond the development key of a local server, or an
external service. Where an example would normally reach the outside world — the connector pattern,
a news feed later — it works against a local or recorded source, and only the source is simulated:
the entities, methods, persistence and execution are real.

## What is not here yet

- **v0.3**: Activity Finder and Research Workspace, and the intelligent ecosystem.
- **Then**: multi-server examples, federation, ONE Record and multi-party governance.
- Multi-server examples, federation, ONE Record and multi-party governance.
- A licence: until one is recorded, this repository is private and nothing here may be redistributed.

The coverage that v0.1 does reach is stated in each example's README, and tested by its `check.sh`.
