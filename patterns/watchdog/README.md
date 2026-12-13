# Watchdog

Failure detection on a schedule.

An entity that watches another every fifteen seconds: it reads the watched entity, compares its
progress with what it saw last time, and raises or clears an alarm on itself.

## What it shows

A watchdog is just another entity with a schedule and a relationship. Point it at anything by
changing one field. The alarm is state on the watchdog, so it is visible to any participant — the
thing being watched does not need to know it is being watched.
