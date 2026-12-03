# psql on the omp broccoli profile: how to do a check of the login and how to change the password

In a session on the omp `broccoli` profile, `psql -c '…'` logs in to the Broccoli database as the read-only role. The
password is not in an environment variable or on a command line. This login has no effect on your shell or on the other
omp profiles. This runbook tells you how to do a check of the login and how to change the password.

| Item                         | Location                                                                                      |
| ---------------------------- | --------------------------------------------------------------------------------------------- |
| Login                        | KeePassXC entry `supabase-broccoli-database-login`: UserName, Password, `pghost` and `pgport` |
| Password file                | `~/.omp/profiles/broccoli/agent/pgpass`                                                       |
| Connection settings          | `~/.omp/profiles/broccoli/agent/.env`                                                         |
| Password file template       | `private_pgpass.tmpl`                                                                         |
| Connection settings template | `modify_private_dot_env`                                                                      |

The two templates are in `private_dot_omp/private_profiles/private_broccoli/private_agent/`. `just apply` writes the
password file and the connection settings with mode 600. psql does not use a password file that its group or other users
can read.

The connection settings are `PGHOST`, `PGPORT`, `PGDATABASE`, `PGUSER` and `PGPASSFILE`. `just apply` replaces these
five lines in `.env`. It does not change the other lines. The database name is always `postgres`.

omp reads `.env` only when it starts. If `just apply` changes `.env`, start the session again with `sbs` or `sbe`.

## Do a check of the login

Enter this command:

```bash
(set -a; . ~/.omp/profiles/broccoli/agent/.env; set +a; psql -w -At -c 'select current_user')
```

The command shows the read-only role. The role is the part of the UserName that is before the first dot. Because of the
`-w` option, psql does not show a password prompt. If the password file is incorrect, psql shows an error message.

## Change the password

1. Change the Password field of the KeePassXC entry.
2. Enter `just apply`.

`just apply` writes the new password to `pgpass` and to `~/.broccoli-skills.env`. Because psql reads `pgpass` each time
it logs in, it is not necessary to start the session again.

## Limits

- The password is in two files: `pgpass` and `~/.broccoli-skills.env`. `just apply` makes the two files from the
  KeePassXC entry. Change the password only in the KeePassXC entry. Do not change it in the files.
- The KeePassXC entry has the host and the port in two locations: the URL field, and the `pghost` and `pgport`
  attributes. `~/.broccoli-skills.env` uses the URL field. If you change the host or the port, change it in the two
  locations.
- omp does not show a secret in its output if the secret is in an environment variable. The password is not in an
  environment variable. If a command shows the password, it is possible that omp also shows it.
- `just apply` writes only the five connection settings. It does not write other connection options, for example
  `sslmode`. To add a connection option, add its `PG*` variable to `modify_private_dot_env` in two locations:
  - the list of names that the template replaces
  - the lines that the template writes
