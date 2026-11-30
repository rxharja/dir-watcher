# dir-watcher

A small Linux daemon that watches directories and organizes them according to
rules you define in a TOML file. For example:

- move PDFs from `~/Downloads` to `~/Documents`
- delete `:Zone.Identifier` files

dir-watcher applies the rules as files arrive. It uses inotify, waits until a
directory has been quiet for a few seconds before acting, and never overwrites
a file unless a rule tells it to.

## Install

### Fedora (RPM)

Packages for Fedora are in the
[rxharja/dir-watcher](https://copr.fedorainfracloud.org/coprs/rxharja/dir-watcher/)
COPR repository.

1. Enable the repository:
   ```sh
   sudo dnf copr enable rxharja/dir-watcher
   ```
2. Install the package:
   ```sh
   sudo dnf install dir-watcher
   ```
3. Do the steps in [First run](#first-run).

**NOTE:** `dnf upgrade` installs new versions from the repository.

To build the RPM yourself:

1. Get the source code. Refer to [Build from source](#build-from-source), steps 1 and 2.
2. Build the RPM:
   ```sh
   make rpm VERSION=0.1.0
   ```
3. Install the RPM:
   ```sh
   sudo dnf install ./dist/RPMS/x86_64/dir-watcher-0.1.0-1.*.x86_64.rpm
   ```

The package installs these files:

- `/usr/bin/dir-watcher`
- `/usr/lib/systemd/user/dir-watcher.service` (a user service, disabled by default)
- `/usr/lib/systemd/user-preset/90-dir-watcher.preset` (keeps the service disabled on install)

### Build from source

You need Linux, `gcc`, `make` and `git`.

1. Clone the repository with its submodules:
   ```sh
   git clone --recursive https://github.com/rxharja/dir-watcher.git
   ```

   **NOTE:** You must use `--recursive`. The TOML parser
   ([tomlc17](https://github.com/cktan/tomlc17)) is a git submodule.
2. Go into the directory:
   ```sh
   cd dir-watcher
   ```
3. Build the program:
   ```sh
   make
   ```
   The binary is at `./dir-watcher`.
4. Install the program:
   ```sh
   sudo make install
   ```
   The default location is `/usr/local`.

Other make targets:

| Command | What it does |
|---|---|
| `make` | release build (`-O2`) in `build/release/` |
| `make BUILD=debug` | debug build with AddressSanitizer and UBSan in `build/debug/` |
| `make test` | builds and runs the unit tests |
| `make install PREFIX=/usr DESTDIR=...` | staged install, for packagers |
| `make archive VERSION=x.y.z` | source tarball, including the submodule, in `dist/` (the tag must be on `HEAD`) |
| `make rpm VERSION=x.y.z` | the tarball plus `rpmbuild`; output in `dist/` |

Your own `CFLAGS` and `LDFLAGS` are honoured and applied last.

## First run

1. Run the program:
   ```sh
   dir-watcher
   ```
2. If no configuration file exists, dir-watcher creates an example file at
   `~/.config/dir-watcher/config.toml`. Then it shows the path and stops.

   **NOTE:** If you set `$XDG_CONFIG_HOME`, the file is at
   `$XDG_CONFIG_HOME/dir-watcher/config.toml`.
3. Examine the example configuration file.
4. Change the rules for your directories. Refer to [Configuration](#configuration).
5. Set `dry_run = false`.

   **NOTE:** The example file has `dry_run = true`. In dry-run mode,
   dir-watcher writes the actions to the log, but it does not change files.
6. Run the program again. dir-watcher starts to monitor the directories.
7. To stop the program, push Ctrl+C.

## Run as a service

The package installs a systemd user service. The installation does not enable
the service for any user. Each user must enable it.

1. Enable and start the service:
   ```sh
   systemctl --user enable --now dir-watcher
   ```
2. Make sure that the service is active:
   ```sh
   systemctl --user status dir-watcher
   ```
3. To see the log, run:
   ```sh
   journalctl --user -fu dir-watcher
   ```
4. After you change the configuration file, restart the service:
   ```sh
   systemctl --user restart dir-watcher
   ```

**NOTE:** The service does not run for root or for system accounts.

## Configuration

```toml
version = 1

# log what would happen, but don't touch any files
dry_run = false

# global exclude: these files are never touched in any watched directory
exclude = ["*.part", "*.crdownload"]

# a global rule: applies in every watched directory
[[rule]]
action = "delete"
match = ["*:Zone.Identifier"]

[[watch]]
path = "~/Downloads"
settle_seconds = 5          # optional, default 2

  # a rule that only applies to this watch
  [[watch.rule]]
  action = "move"
  destination = "~/Documents"
  match = ["*.pdf", "*.docx", "*.odt"]
  exclude = ["invoice-*.pdf"]
  conflict = "replace"       # optional, default "rename"

  [[watch.rule]]
  action = "move"
  destination = "~/archives"
  match = ["*.zip", "*.tar.gz"]
```

### Keys

| Key | Where | Meaning |
|---|---|---|
| `version` | top level | config format version; must be `1` |
| `dry_run` | top level | `true` logs actions without performing them |
| `exclude` | top level, `[[watch]]`, rule | glob patterns to skip (see [How a file is matched](#how-a-file-is-matched)) |
| `path` | `[[watch]]` | directory to watch; `~` is expanded |
| `settle_seconds` | `[[watch]]` | how long the directory must be quiet before rules run (default `2`) |
| `action` | rule | `"move"` or `"delete"` (required) |
| `match` | rule | glob patterns the file name must match |
| `destination` | rule | target directory for `move`, created if it doesn't exist |
| `conflict` | rule | what to do if the destination already has a file with that name: `"rename"` (default) adds a number, e.g. `report (1).pdf`, `"skip"` leaves the file where it is, `"replace"` overwrites |

Patterns are shell-style globs (`*`, `?`, `[abc]`) matched against the file
name only, not the full path.

### How a file is matched

When a file lands in a watched directory, dir-watcher checks it in this order
and stops at the first decision:

1. **Global `exclude`**: if it matches, the file is ignored.
2. **The watch's `exclude`**: if it matches, the file is ignored.
3. **The watch's own rules**, in order: the first rule whose `match` fits
   and whose `exclude` doesn't is applied.
4. **Global rules**, in order, the same way.

If nothing matches, the file is left alone.

A rule's `exclude` only stops *that* rule; the file can still be caught by a
later one. A watch-level or global `exclude` stops everything.

## Logging

Logs go to stderr. In a terminal, each line is prefixed with its level. Under
systemd, each line carries a journal priority, so `journalctl -p warning`
shows only warnings and errors.

There are four levels: `error`, `warn`, `info` (default) and `debug`.

To set the log level for one run, set `DIR_WATCHER_LOG`:

```sh
DIR_WATCHER_LOG=debug dir-watcher
```

To set the log level for the service:

1. Open an override file for the service:
   ```sh
   systemctl --user edit dir-watcher
   ```
2. Add these lines:
   ```ini
   [Service]
   Environment=DIR_WATCHER_LOG=debug
   ```
3. Save the file and close the editor.
4. Restart the service:
   ```sh
   systemctl --user restart dir-watcher
   ```

## License

MIT. See [LICENSE.md](LICENSE.md).
