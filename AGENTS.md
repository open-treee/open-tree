## Description

Rails back-end in `back-end`, React front-end in `front-end`.

This repository is meant to be public. The database and uploaded files are private data in `back-end/storage`. Git ignores that folder here, and it can be a separate private git repository with its own commits.

Never put real people into code, tests, docs or commit messages: no names, dates, photos or profile links from the database. Invent them.

## Database changes

After you stop the Rails server with `Ctrl-C`, SQLite can leave changes in the WAL file, `back-end/storage/development.sqlite3-wal`. `bin/diff` moves them into the database file and shows the changes as SQL, if `back-end/storage` is a git repository. Commit them there, not here.

To move the changes without a diff, run `sqlite3 back-end/storage/development.sqlite3 'PRAGMA wal_checkpoint(TRUNCATE);'`.

# Style guide

- Define a class without a body in one line: `InvalidRelationship = Class.new(StandardError)` instead of `class InvalidRelationship < StandardError; end`
