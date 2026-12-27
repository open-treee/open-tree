# Security

Please do not open a public issue for a security problem. Use **Security → Report a vulnerability** on GitHub, and leave real family data out of the report.

Before you put Open Tree on the internet:

- Create the database with `bin/setup` or `bin/rails db:prepare`, and choose a strong admin password.
- Use HTTPS.
- Keep `back-end/storage`, `.env` and `config/master.key` out of public places.
