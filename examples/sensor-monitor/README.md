# Sensor Monitor

![The dashboard: two sensors, one in breach, counts and recent measurements](assets/preview.png)

Sensors that measure, judge and remember — and two applications that compute nothing.

## The experiment this example exists for

1. Open the dashboard and note the measurement count.
2. Close the page. Wait two minutes.
3. Open it again.

The count has grown. The kiln's value has moved, some of the measurements are marked as breaches, and
the alerts have increased. Nothing was running in the browser to do any of that.

That is the difference between an active entity and a record in a database: the entity kept working
while nothing watched it.

## What it demonstrates

- **Autonomous execution** — each sensor carries `_private.schedule` and generates a measurement every
  five (resp. seven) seconds, whether or not anything is open.
- **Time series** — the last 200 measurements live on the entity, each with its time.
- **Judgement at the moment of measurement** — a measurement is marked `breach` when it is taken, and
  keeps that mark. Lower the threshold tomorrow and yesterday's measurements do not change.
- **Two representations, one source** — the dashboard and the history view read the same entities; the
  history view draws them, the dashboard counts them. Neither knows what a threshold means.

## Run it

```bash
bash provision/provision.sh
bash tests/check.sh
```

Mount both applications and open `/sensor-dashboard/` and `/sensor-history/`.

## Inside

```
app/          the dashboard: value, threshold, counts, recent measurements
app-history/  the analysis view: the series as a chart, and the last twelve measurements
provision/        two sensors, their thresholds and their schedules
```

The simulation is one line of arithmetic — a deterministic walk from a seed held on the entity. The
values are invented; the entity, its schedule, its history and its judgement are not.

## Why this is the example to read second

Notes shows that information can outlive an application. This shows that *activity* can too: the
sensor is not a row that something else updates, it is the thing that updates itself.
