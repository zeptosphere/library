# Portfolio Monitor

![The portfolio: value, profit, drift and a monitor in breach](assets/preview.png)

Instruments that move their own prices, a portfolio that values itself, and a monitor that carries a
condition.

## What it demonstrates

- **Calculated state** — the portfolio computes value, cost, profit and drift, and stores them on
  itself; each holding carries its own value and profit.
- **Scheduled external data** — the market entity moves every instrument's price every ten seconds. The
  prices are simulated; the schedule and the arithmetic are not.
- **Stakeholder-specific conditions** — the monitor holds `subject`, `condition` and `limit` as fields.
  Point it at a different subject or change the limit, and it applies the new one on its next tick.

## Run it

```bash
bash provision/provision.sh
bash tests/check.sh
```

Mount the application and open `/portfolio/`. The page calls one hook — `revalue` — and draws the
answer.

## Where the intelligence sits

| | |
| --- | --- |
| the price of an instrument | the instrument, moved by the market on a schedule |
| the value of a holding | the portfolio's `revalue`, written onto the holding |
| the drift of the portfolio | the portfolio's `revalue` |
| whether the drift is a problem | the monitor, against its own limit |
| the table | the application |

The application does none of the first five.
