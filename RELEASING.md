# Releasing try

Releases are cut by pushing a `vX.Y.Z` tag. CI (`.github/workflows/test.yaml`)
then builds and tests everything, waits for approval on the `release`
environment, publishes the GitHub release, and uploads to the Ubuntu PPA.

## Cutting a release

1. Make sure the `[Unreleased]` section of `CHANGELOG.md` describes what
   users will notice. It becomes the release notes verbatim.

2. On a branch, bump the version and date the changelog:

   ```sh
   scripts/bump_version.sh X.Y.Z
   ```

   This updates `try`, `docs/try.1.md`, `utils/version.h`, `configure.ac`,
   `package.nix` and `CHANGELOG.md`, then checks them with
   `scripts/check_version.sh`.

   If the release will go to Debian, also add a `debian/changelog` entry
   (see [Debian](#debian)). The PPA doesn't need one.

3. Open a PR, get it reviewed, and merge it.

4. Tag the merge commit on `main` with a signed tag and push it (see
   [Signing key](#signing-key)):

   ```sh
   git switch main && git pull
   git tag -s vX.Y.Z -m "try X.Y.Z"
   git push origin vX.Y.Z
   ```

   Only admins can create `vX.Y.Z` tags (the `release-tags` ruleset).

5. Watch the workflow run for the tag. Once all checks pass, the `release`
   job waits for a reviewer to approve the deployment (from the run page,
   "Review deployments"). After approval it:
   - creates the GitHub release `vX.Y.Z` with the notes from
     `CHANGELOG.md`, attaching the tarball, `.deb`, `.rpm` and `SHA256SUMS`;
   - then `publish-ppa` (on the `ppa-release` environment) signs and uploads
     source packages to the PPA, one per Ubuntu series.

6. Check that the release page looks right and that the Launchpad builds
   succeed.

7. Sign the release tarball and attach the signature:

   ```sh
   gh release download vX.Y.Z --pattern 'try-X.Y.Z.tgz' --pattern SHA256SUMS
   sha256sum --check --ignore-missing SHA256SUMS
   gpg --armor --detach-sign try-X.Y.Z.tgz
   gpg --verify try-X.Y.Z.tgz.asc try-X.Y.Z.tgz
   gh release upload vX.Y.Z try-X.Y.Z.tgz.asc
   ```

   Your signature says you vouch for what CI built, so look before you
   sign. `make dist` is reproducible, so a `make dist` of the tag on your
   machine should give the same bytes if your pandoc is the version
   pinned in the workflow; if it differs, compare the unpacked contents.
   Debian's `uscan` checks this signature (see [Debian](#debian)).

If anything fails before approval, fix it on `main`, delete the tag
(`git push --delete origin vX.Y.Z; git tag -d vX.Y.Z`), and tag again.
If the `release` job fails partway, re-running it picks up the draft it
left behind; it refuses to touch a release that's already published.

## One-time setup

### The `release` environment

In the repository's Settings → Environments, create `release` with:

- **Required reviewers:** the maintainers who may approve a release.
- **Deployment branches and tags:** "Selected branches and tags", with a
  tag rule `v*`, so that nothing but a version tag can deploy.

The job only needs the built-in `GITHUB_TOKEN`; it has no secrets.

### The `ppa-release` environment

`publish-ppa` uploads to the Launchpad PPA named by the `PPA_TARGET`
variable (`ppa:atlas-brown/try`). It uses these secrets and variables:

| Name | Kind | What |
| --- | --- | --- |
| `PPA_GPG_PRIVATE_KEY` | secret | key that signs uploads; registered on Launchpad |
| `PPA_GPG_PASSPHRASE` | secret | its passphrase |
| `PPA_SSH_KEY` | secret | SSH key for SFTP upload; registered on Launchpad |
| `PPA_TARGET` | variable | `ppa:OWNER/NAME` |
| `PPA_LOGIN` | variable | Launchpad user that owns the SSH key |

The Launchpad team `atlas-brown`, which owns the PPA, currently has a
single member, and the keys above belong to that member's account. Add
more maintainers to the team so the PPA doesn't depend on one person.

### Signing key

Releases and release tags are signed by one of these keys:

| Maintainer | Fingerprint |
| --- | --- |
| Michael Greenberg | `B2E2 7724 697A 3A1B 82B4  104A 6ADA BAD9 B9E1 9C87` |

To check a release, fetch the key (e.g. `gpg --recv-keys` with the
fingerprint, from keys.openpgp.org), confirm the fingerprint matches this
table, and run `gpg --verify try-X.Y.Z.tgz.asc try-X.Y.Z.tgz`.

Whoever tags and signs releases needs an OpenPGP key, listed above:

1. Create one, if you don't have one, using the email address you commit
   with:

   ```sh
   gpg --quick-generate-key "Your Name <you@example.org>" ed25519 sign 2y
   ```

   gpg also writes a revocation certificate to
   `~/.gnupg/openpgp-revocs.d/`. Keep a backup of the key and that
   certificate somewhere safe and offline.

2. Tell git to sign with it:

   ```sh
   git config --global user.signingkey <KEY_FINGERPRINT>
   ```

3. Add the public key (`gpg --armor --export <KEY_FINGERPRINT>`) to your
   GitHub account (Settings → SSH and GPG keys), so GitHub shows signed
   tags as verified, and publish it on <https://keys.openpgp.org>, so
   others can fetch it.

4. Add it to `packaging/debian/upstream/signing-key.asc`, the keys
   Debian's `uscan` accepts for release tarballs, and to the table above.
   That file may hold several maintainers' keys; anyone who signs
   releases must be in it. Append a minimal export:

   ```sh
   gpg --armor --export --export-options export-minimal <KEY_FINGERPRINT> \
       >> packaging/debian/upstream/signing-key.asc
   ```

### Branch protection

Require the `ci-ok` status check on `main` (Settings → Rules, or branch
protection → "Require status checks to pass"). `ci-ok` succeeds only if
every job that runs on pull requests succeeded, so it is the only check
you need to list. When you add a job that runs on PRs, add it to
`ci-ok`'s `needs`.

### The `latest` pre-release

Every push to `main` that passes the tests replaces the `latest`
pre-release with fresh builds. It needs no setup.

## Debian

`packaging/debian` is Debian source packaging meant for Debian proper as
well as the PPA. CI checks it on every PR (`debian-package`: a build on
Debian testing, plus `lintian --pedantic`). See `packaging/debian/README`
for how the pieces fit together.

### Getting try into Debian

The first upload goes through mentors.debian.net and a sponsor:

1. **The ITP** (Intent To Package) is
   [#1157784](https://bugs.debian.org/1157784), and the first
   `debian/changelog` entry closes it.
2. **Release upstream** as above, including the tarball signature (step
   7), so the `.orig.tar.gz` is the GitHub release tarball. `uscan`
   fetches it via `debian/watch` and checks its signature against
   `debian/upstream/signing-key.asc`.
3. **Build in a clean unstable chroot** and check the result:

   ```sh
   uscan --download-current-version     # fetches try_X.Y.Z.orig.tar.gz
   # in the unpacked tarball, with packaging/debian copied to debian/:
   dch -r -D unstable                   # finalize the changelog entry
   sbuild -d unstable
   lintian --pedantic -I ../try_*.changes
   autopkgtest ../try_*.changes -- qemu --boot=efi ~/.cache/autopkgtest/unstable-amd64.img
   ```

   The upstream test suite runs as an autopkgtest. It needs a VM
   (`isolation-machine`) because try needs unprivileged user namespaces
   and overlayfs. Build the VM image once, without root (it needs
   `systemd-boot-efi` and `uidmap` installed); it boots with EFI, hence
   `--boot=efi` above:

   ```sh
   mmdebstrap-autopkgtest-build-qemu --boot=efi unstable ~/.cache/autopkgtest/unstable-amd64.img
   ```

   `trace_flag.sh` runs as a separate autopkgtest marked `flaky` (#256),
   so when it fails `autopkgtest` exits 2 rather than 4.
4. **Upload to mentors** with `dput mentors ../try_*_source.changes` (see
   <https://mentors.debian.net/intro-maintainers/>).
5. **File an RFS** (Request For Sponsorship) bug against
   `sponsorship-requests`. mentors.debian.net generates a template.

Things a sponsor is likely to ask about, which aren't done yet:

- **Where the packaging lives.** Debian maintainers usually keep it in a
  git repository on salsa.debian.org and add `Vcs-Git`/`Vcs-Browser` to
  `debian/control`. It can stay here, but say so in the RFS.
- **debhelper compat 14.** Lintian suggests it at the pedantic level. We
  stay on 13 because jammy and noble don't have debhelper with compat 14.
