# Clock

Scheduled execution: an entity that acts without being asked.

An entity with `_private.schedule` running `onTick` every ten seconds. The hook increments a
counter and saves.

## What it shows

Activity does not require an application, a session or a request. The schedule is state of the
entity, so it survives a restart — stop the server, start it again, and the count continues from
where it was rather than from zero.
