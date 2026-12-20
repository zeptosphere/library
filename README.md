# The Zeptosphere Library

Explore working examples of digital entities that persist, interact and act independently of the applications you use to view them.

Start with **Research Workspace**. Ask a question and a reading agent creates a finding with its own identity, author and citation. Close the page, reopen it and the finding is still there. Another application can retrieve it by its identifier.

[Run one example](#run-one-example) · [Install everything](#install-everything) · [Browse the Library](#browse-the-library) · [Troubleshooting](#troubleshooting)

Provisioning is plain JSON applied by `tools/provision.py` with the Python standard library. A package keeps its definitions in `provision/`; the former Proteus tool is retired. `provision.sh`, `reset.sh` and `remove.sh` keep their roles.

## Before you start

Use an installed [Zeptosphere Quickstart](https://github.com/zeptosphere/quickstart) on your Mac or Linux machine. The commands below assume its default local server at `http://127.0.0.1:5070` and the development key. You need Git, Bash, curl and Python 3.10+.

The examples use the local development server. Keep the development key and example applications on a trusted local machine. The Research Workspace agent matches tags against local references and needs no AI account.

### Get the Library

If you already have the Library, **skip the clone**. Otherwise, run this once from any directory.

```bash
mkdir -p "$HOME/dev" &&
git clone https://github.com/zeptosphere/library.git "$HOME/dev/library"
```

On a case-insensitive macOS volume, `~/library` resolves to the existing `~/Library` system directory. Using `~/dev/library` avoids that collision.

### Set the paths

Run this block in each new terminal session. It assumes that `library` and `quickstart` are neighbours under `~/dev`. If yours are elsewhere, change the first two lines. For example, use `QS="$HOME/quickstart"` if Quickstart is directly in your home directory.

```bash
LIB="$HOME/dev/library"
QS="$HOME/dev/quickstart"
export BASE="http://127.0.0.1:5070"
export KEY="dev-key-123"
cd "$LIB" && ls tools/mount.sh "$QS/config/config.json"
```

Check that both files are listed before continuing. **Run all remaining commands from the Library root**, where you can see `examples/`, `ecosystems/` and `tools/`.

### Connect the applications to Quickstart

Run this once for a new installation, or again after moving the Library or adding application routes. Restarting briefly interrupts the local server.

```bash
bash tools/mount.sh "$QS" &&
(cd "$QS" && ./scripts/stop && ./scripts/start) &&
curl -fsS "$BASE/health/ready"
```

The mount script adds or updates **all available Library routes** in Quickstart’s `config/config.json`, including `/notes/` and `/research/`. Existing routes with the same names will point to the Library copies. Morpheus reads these paths at startup. The parentheses keep your terminal in the Library root.

**Mounting** makes the pages available. **Provisioning** creates or updates the entities those pages use. Choose one of the following options.

## Run one example

### Research Workspace

```bash
bash examples/research-workspace/provision/provision.sh
```

Open [Research Workspace](http://127.0.0.1:5070/research/).

1. Choose an open question and select **ask the agent**.
2. Read the new finding and check which reference the agent cited.
3. Select **ask again**. The agent recognises that the question already has an answer.
4. Reload the page. The finding and its links persist.

The supplied agent scores references by overlapping tags. It records one finding per question. The workspace also provides a hook that grades a hypothesis from the evidence attached to it.

### Notes

For a simpler first example, create the three sample notes and check their contents.

```bash
bash examples/notes/provision/provision.sh &&
bash examples/notes/tests/check.sh
```

Expect `4 passed · 0 failed`. Open [Notes](http://127.0.0.1:5070/notes/).

For another example, substitute its directory name in `bash examples/notes/provision/provision.sh`. You can provision additional packages without restarting the server if their routes are already mounted.

## Install everything

After completing the setup above, run this single command from the Library root.

```bash
bash tools/provision.sh
```

It provisions the examples, then the ecosystems that depend on them, followed by the patterns. It can update existing example objects. Use a fresh Quickstart space if you want to keep your own changes to those objects.

## Browse the Library

The links below use Quickstart’s default port. If you configured another port, substitute it in the URLs and in `BASE`.

### Examples

| Package                                            | Open locally                                                 | What to explore                                              |
| -------------------------------------------------- | ------------------------------------------------------------ | ------------------------------------------------------------ |
| [Notes](examples/notes/)                           | [Notes](http://127.0.0.1:5070/notes/)                        | Identity, tags and history across edits                      |
| [Mind Map](examples/mind-map/)                     | [Map](http://127.0.0.1:5070/mindmap/?type=Topic)             | Relationships between entities created by different applications |
| [Projects](examples/projects/)                     | [Projects](http://127.0.0.1:5070/projects/)                  | How activities calculate progress and respond to dependencies |
| [News Monitor](examples/news-monitor/)             | [News](http://127.0.0.1:5070/news/)                          | A feed that polls, filters and removes duplicates            |
| [Portfolio Monitor](examples/portfolio-monitor/)   | [Portfolio](http://127.0.0.1:5070/portfolio/)                | Scheduled price changes, valuation and alerts                |
| [Sensor Monitor](examples/sensor-monitor/)         | [Dashboard](http://127.0.0.1:5070/sensor-dashboard/) · [History](http://127.0.0.1:5070/sensor-history/) | Two views of measurements and decisions made by the sensors  |
| [Activity Finder](examples/activity-finder/)       | [Finder](http://127.0.0.1:5070/finder/)                      | Each discovery becomes an entity with a score                |
| [Research Workspace](examples/research-workspace/) | [Research](http://127.0.0.1:5070/research/)                  | Questions, evidence, citations and findings written by an agent |
| [Anatomy](examples/anatomy/)                       | No browser application                                       | Inspect the six objects used in the Morpheus chapters        |

### Ecosystems

An ecosystem brings several packages together in one space. Use [Install everything](#install-everything) to provision their dependencies in order.

| Ecosystem                                                    | Open locally                                                 | What to explore                                              |
| ------------------------------------------------------------ | ------------------------------------------------------------ | ------------------------------------------------------------ |
| [Personal Workspace](ecosystems/personal-workspace/)         | [Notes](http://127.0.0.1:5070/notes/) · [Map](http://127.0.0.1:5070/mindmap/?type=Topic) · [Projects](http://127.0.0.1:5070/projects/) | Three applications working with the same entities            |
| [Monitoring Environment](ecosystems/monitoring-environment/) | [Board](http://127.0.0.1:5070/board/)                        | One board brings together the three monitors                 |
| [Intelligent Environment](ecosystems/intelligent-environment/) | [Chain](http://127.0.0.1:5070/chain/)                        | Follow an activity as it becomes a question and acquires findings |

### Patterns

The [patterns](patterns/) isolate ten capabilities in small examples. Explore the counter, calculator, clock, observer, aggregator, validator, watchdog, connector, factory and delegate.

## Troubleshooting

| Symptom                                              | What to do                                                   |
| ---------------------------------------------------- | ------------------------------------------------------------ |
| `tools/mount.sh` or `examples/…` cannot be found     | Run `pwd` and `ls`. If you see `library` and `quickstart` side by side, run `cd library`. If you are unsure, repeat [Set the paths](#set-the-paths). |
| Quickstart or its configuration is missing           | Check `QS`. If the directory exists but the configuration is missing, run `(cd "$QS" && ./scripts/install)` and repeat setup. |
| `no server` / `python3 is needed`                    | Check that Quickstart is running and that `python3` is on `PATH`. |
| `no server`                                          | Start Quickstart with `(cd "$QS" && ./scripts/start)`. Check the reported port against `BASE`. |
| Provisioning succeeded but the browser shows **404** | Repeat [Connect the applications](#connect-the-applications-to-quickstart). Look for the route name in the mount output and restart the same Quickstart instance. The entities are already there. |
| The page opens but the example data is missing       | Provision that package and check that the browser and `BASE` use the same server. |

## Tests and resets

> [!WARNING]
> **Use a disposable space for the full suite.** The tests change stored data. The Research Workspace check deletes findings linked to workspace questions, reopens those questions and clears evidence on a sample hypothesis. The full suite also resets the Notes example.

To provision and test the ten patterns alone, run the following.

```bash
bash tests/patterns.sh
```

To provision and exercise the complete Library, including the patterns and cross-application checks, run the following.

```bash
bash tests/run.sh
```

## How packages work

The domain logic lives in the entities. A project calculates progress and a sensor judges a measurement. The applications present those results and let people interact with them.

Each package declares its entities in `entities.txt`. Its `provision/` directory contains `setup.json` and the deployment scripts; `tools/provision.py` applies the JSON with Python's standard library. The former Proteus tool is retired.

| Script within a package | Effect                                                       |
| ----------------------- | ------------------------------------------------------------ |
| `provision/provision.sh` | Create or update the package’s entities                     |
| `provision/reset.sh`     | Delete the declared entities and provision them again       |
| `provision/remove.sh`    | Delete the declared entities                                |
| `tests/check.sh`        | Exercise the example’s claims. Check for data changes before running. |

See [CONVENTIONS.md](CONVENTIONS.md) for identity, dependencies, behaviour and package structure.

## Project status

Version 0.3 includes eight application examples, Anatomy, three ecosystems and ten patterns. Multi-server interaction, federation, ONE Record and multi-party governance are future topics.

No licence file is included yet, so redistribution terms are not granted.
