# Changelog

All notable changes to `try` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Each release's section is used verbatim as its GitHub release notes, so
write entries for users of `try`, not for its developers.

## [Unreleased]

### Added

- `make install` honors `DESTDIR` and installs bash completions.
- Debian source packaging suitable for submission to Debian.

### Changed

- Ubuntu PPA builds now target jammy (22.04), noble (24.04) and resolute
  (26.04); focal (20.04) is no longer built.
- Release tarballs from `make dist` are reproducible and include this
  changelog.
- Releases are published by CI from a tag, gated on the `release`
  environment, with notes taken from this changelog.

## [0.2.1] - 2026-09-15

### Added

- `-t PATH` writes an ordered log of the command's file effects to `PATH`
  (uses `strace`; parsed by the new `try-parse-trace` helper).
- `-i PATH` hides `PATH` inside the sandbox.
- `-I PATTERN` only summarizes and commits paths that match `PATTERN`.
- Interactive selection of which effects to commit.
- Materializing a stack of sandboxes into a new sandbox.
- Support for FIFOs and sockets in sandboxes.
- Support for `/dev/fd` and `/dev/pts`, so process substitution works.
- Commands run in the user's shell (`$TRY_SHELL`, `$SHELL` or the login
  shell) rather than always `/bin/sh`.
- `-L dir1:dir2:...` merges multiple lower directories.
- `-x` runs the command without network access.
- C utilities `try-summary` and `try-commit`, used when available instead
  of the shell fallbacks.
- `./configure` based build (`./configure && make && make install`).
- Nix package (`package.nix`, `shell.nix`).
- `.deb` and `.rpm` packages attached to GitHub releases, and an Ubuntu PPA.

### Changed

- **Breaking:** the old `-i` (ignore paths) option is now `-E PATTERN`.
- **Breaking:** `-D DIR` is now `-N DIR`.
- `try commit` is interactive by default.
- The environment inside `try` more closely matches the host's.
- Hardened the C utilities and build flags.
- Fewer temporary files, with descriptive names.
- Less noise in `dmesg` and when running unprivileged.

### Fixed

- Top-level directory modes and symlinks are preserved.
- `/tmp` works when it is itself on an overlay (e.g., in Docker).
- Spurious output when appending effects to an existing sandbox.
- `make` with `--disable-utils`.

## [0.2.0] - 2023-07-24

### Added

- `-i` flag to ignore paths.
- Support for nested mounts.
- Style guide, linting and tests in Vagrant.

### Changed

- `try` is a POSIX shell script (`/bin/sh`), not a `bash` script.
- `try`-internal variables are hidden from the command being run.
- Better support for `unionfs`.
- Interactive improvements.

### Fixed

- Issues with `userxattr`.

## [0.1.0] - 2023-06-25

Initial release.

[Unreleased]: https://github.com/binpash/try/compare/v0.2.1...HEAD
[0.2.1]: https://github.com/binpash/try/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/binpash/try/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/binpash/try/releases/tag/v0.1.0
