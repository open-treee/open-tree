# Back-end

Setup is described in the [main README](../README.md).

## Database

Create a new database with `bin/setup` or `bin/rails db:prepare`. They load `db/schema.rb`. Do not run every migration on an empty database: the oldest ones were written for PostgreSQL.

Update an existing database with `ANNOTATERB_SKIP_ON_DB_TASKS=1 bin/rails db:migrate`.

## Instagram discovery

1. From `back-end`, run `ANNOTATERB_SKIP_ON_DB_TASKS=1 bin/rails db:migrate`.
2. Open Chrome with a dedicated user data directory. On macOS, for example:

   ```sh
   '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' \
     --user-data-dir="$HOME/.open-tree-instagram-chrome" https://www.instagram.com/
   ```

3. Sign in to Instagram in that window and quit that Chrome instance.
4. Set `INSTAGRAM_DISCOVERY_CHROME_PROFILE` to the absolute path you passed to `--user-data-dir`. If you use Foreman, put it in the project root `.env` and restart Foreman. Set `BROWSER_PATH` if Ferrum needs a custom Chrome executable.
5. In ActiveAdmin, open **Pending People** and click **Discover from Instagram**. Refresh the page to see candidates as the job saves them. Use the batch menu or open an individual candidate to approve or reject them. Fill in any missing first name or gender before approving.

Discovery runs in the Rails server's Active Job queue. Keep the server running until the scan finishes. Progress and browser failures are recorded in the Rails log. Restarting a scan keeps the candidates saved by the previous run.

## Tree management screens

After pulling, run `ANNOTATERB_SKIP_ON_DB_TASKS=1 bin/rails db:migrate` to update your database.

- **Tree overview** shows what is missing in the tree (parents, gender, birth dates) with links to each list.
- **Surnames** lists family names, joining male and female forms (Громов and Громова). Open one to see who carries
  it, who was born with it and married into another name, who is connected to them, and the possible relatives
  to review.
- **Possible relatives** lists suggested fathers, mothers and siblings with their reasons. Nothing changes in the
  tree until you accept one; a rejected pair is never suggested again. The same suggestions appear on a person's
  page and in the person panel of the front-end.
- **Background jobs** shows every Active Job run, its status, error and activity log. Pages with unfinished jobs
  reload themselves.

Suggestions come from `RecomputeRelativeSuggestionsJob`. Start it from **Possible relatives**, **Background jobs**
or a surname page. Jobs run in the Rails server's Active Job queue, so a job that was running when the server
stopped stays "running" on the Background jobs page.
