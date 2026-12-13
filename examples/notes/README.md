# Notes

![Notes, with three notes and their tags](assets/preview.png)

Persistent notes with tags and revision history. The simplest complete example in the Library, and
the one to read first.

## What it demonstrates

- **Identity** — every note is an object with an `@id` of its own; the application has no database.
- **Persistence** — close the application, reopen it, the notes are there.
- **History** — the server keeps the previous version of every change, so the history you see beside
  a note is the server's record, not something the application wrote.
- **Application independence** — the same notes can be read by any other application, which is what
  the personal workspace ecosystem does.

## Run it

```bash
bash proteus/provision.sh        # create three notes
bash tests/check.sh            # what this example claims, asked of the space
```

Serve `app/` from the server (a `mounts` entry) and open `/notes/`. `proteus/reset.sh` restores the
three notes; `proteus/remove.sh` removes only them.

## What is in the application, and what is not

The application renders a list, an editor, tags and the history panel. It holds no database and no
copy of a note: every save is a `PUT` of the whole object, and every read is a `GET`.

The only note-specific code in it is `markdown.js`, which turns the body into HTML for reading. That
is presentation, and it belongs here.

## The API it uses

| | |
| --- | --- |
| `GET /objects?type=Note` | the list |
| `PUT /objects/<@id>` | save a note (whole object) |
| `GET /objects/<@id>/history` | earlier versions |
