# Monitoring environment

![The board: sensors, feeds and a portfolio, each judging itself](assets/preview.png)

One board over the three monitoring examples.

## What it demonstrates

- **Shared entities** — the board holds the identities of two sensors, two feeds and a portfolio, and
  reads them on its own schedule.
- **Judgement stays where it was made** — the board counts breaches; it does not decide them. A sensor
  in breach is in breach because the sensor said so.
- **A different view of the same space** — the same entities the three applications read, summarised
  for someone who wants one screen.

## Run it

```bash
bash ../../examples/sensor-monitor/provision/provision.sh
bash ../../examples/news-monitor/provision/provision.sh
bash ../../examples/portfolio-monitor/provision/provision.sh
bash provision/provision.sh
bash tests/check.sh
```

Mount the board's `app/` and open `/board/`. The links inside it go to the three examples' applications.
