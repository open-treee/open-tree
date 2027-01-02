# Open Tree

A private, self-hosted family tree with photos. You keep the data: one SQLite file and a folder of uploads on your own computer or server.

## What it does

- **Tree** you can drag and zoom, with several marriages per person, adopted children and possible relatives to review. Double-click a person to edit them, ⌘ + double-click to open their page.
- **Person page** with editable facts, photos, video, texts, audio and documents.
- **Documents** (PDF, scans, Word, Excel, CSV and text files) of a person, of a family or on their own, one by one or a whole folder as a group. Each has its own page and link.
- **Photos and albums** with people marked on them, comments, likes and a back side you can turn over.
- **Face matching** in the browser: mark a person once, then confirm them on other photos. Pictures are not sent to any outside service.
- **Search** with ⌘P for families and people by first, last and maiden name, in Cyrillic and Latin, and for documents by title and description.
- **GEDCOM** import and export, a list of changes, and merging of duplicates.

## Run it

You need Ruby 3.3.5, Node.js 20 or newer and SQLite.

```bash
git clone https://github.com/open-treee/open-tree.git
cd open-tree
(cd back-end && bin/setup)
(cd front-end && npm ci)
```

`bin/setup` creates the database, adds an invented demo family and prints the password of the first admin user. To choose your own, set `ADMIN_EMAIL` and `ADMIN_PASSWORD` before you run it.

Start both parts with [Foreman](https://github.com/ddollar/foreman):

```bash
foreman start
```

Or in two terminals:

```bash
(cd back-end && bin/rails server -p 3000)
```

```bash
(cd front-end && npm run dev)
```

Open the tree at http://localhost:5173 and the admin pages at http://localhost:3000. Both use the same sign-in.

## Your data

Everything private is in `back-end/storage`: `development.sqlite3` and the uploaded files. Git ignores that folder, so your family never ends up in this repository. Back it up yourself. If you want its history, make it a private git repository of its own; `bin/diff` then shows database changes as SQL.

The database holds personal data of living people, including face descriptors. Ask them, and keep the server closed to strangers.

## Optional settings

Put these in `.env` in the project root. Foreman reads it.

| Variable | What for |
|---|---|
| `APIFY_API_TOKEN` | Instagram profile search |
| `INSTAGRAM_DISCOVERY_CHROME_PROFILE` | Chrome profile folder for finding candidates on Instagram |
| `BROWSER_PATH` | Chrome, if it is not found by itself |

Reading public pages of Facebook, Instagram and Odnoklassniki may be limited by their terms. Check them before you use those features.

## Tests

```bash
(cd back-end && bundle exec rspec)
```

```bash
(cd front-end && npm test && npm run lint && npm run build)
```

## Structure

| Folder | What is inside |
|---|---|
| `back-end` | Rails 7.1 API and the ActiveAdmin pages |
| `front-end` | React and Vite app |

The phone apps and browser extensions are in separate repositories that are not public yet.

## Licence

Open Tree's original code is under the [MIT License](LICENSE).

`front-end/public/face-models` comes from [@vladmandic/face-api](https://github.com/vladmandic/face-api) and retains its upstream MIT license in [`front-end/public/face-models/LICENSE`](front-end/public/face-models/LICENSE).
