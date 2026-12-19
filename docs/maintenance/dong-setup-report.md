# Dong: dependency management and setup maintenance

**Project:** AduanKu (Group 404), `DMK041218/fixmystreet`
**Student:** DONG MINGKANNG, 22121729
**Plan:** characteristic 5, W10-W11 implementation; W10-W12 integration review
**Baseline:** `8788bc8ab15383ab29b35532ec3e950d68098e29`
**Prepared:** 13 December 2026

## Problem and maintenance classification

The repository fetched commonlib through `git://`, depended on host-sensitive
setup steps, and used a mutable `stable` application image. Its Dockerfile ran a
remote `master` installer instead of building the checked-out application. These
choices could fetch different code/dependencies across machines and made a
Windows setup difficult to reproduce.

Changing the transport and repairing the Docker path are **corrective**
maintenance. Making setup work through a Linux container environment on Windows
and fixing the dependency baseline are **adaptive** maintenance. Automated setup
checks are **preventive** maintenance.

## Delivered changes

1. **HTTPS submodule:** point commonlib to the mySociety GitHub mirror while
   keeping its recorded commit unchanged. Existing clones can synchronize their
   stored URL with `git submodule sync --recursive`.
2. **Repository-based images:** remove the remote install script. Use a verified,
   immutable Perl/native-library image as the dependency layer, remove its old
   application code, and copy this repository into the application image. Build
   nginx assets from the same source. Startup does not update Git or CPAN.
3. **Fixed dependencies:** pin the dependency image, PostgreSQL, nginx and
   memcached by SHA-256 digest. Retain the existing Git submodule revision and
   Perl snapshot. The dependency-image path and source/Carton path are documented
   separately; the old snapshot is not claimed to match the image's module tree.
4. **Windows setup:** enforce LF for Linux entry scripts, restore executable
   permissions inside the image, avoid host bind mounts, explicitly select amd64,
   and document WSL 2, Linux-container mode, paths and common failures.
5. **Repeatable startup:** wait for a healthy database, initialize the development
   schema/account, then start the checked-out application as the `fms` user.
   Named volumes preserve database records and uploads across container rebuilds.
6. **Team handover:** add a dedicated setup guide linked from the README and
   upstream Docker page, plus Linux runtime and Windows checkout CI jobs.

## Demonstration

From a recursive clone, run:

```sh
docker compose up --build -d --wait --wait-timeout 600
docker compose ps
```

Open <http://localhost:8000>, then `/auth`. Check the Baiki stylesheet at
`/cobrands/baiki/layout.css`. Stop and start the stack to demonstrate data
persistence. The setup guide provides the development login and diagnostic
commands. This is a fresh local environment, not a database migration.

## Scope and remaining group work

- PostgreSQL remains at 9.6 pending Aimaan's separate upgrade and migration test.
- nginx and memcached retain their existing versions pending Aznur's upgrade;
  their current bytes are locked, not described as secure/current versions.
- Baiki's checked-in CSS is retained because its old Compass source is not
  compatible with the core Sass compiler. Report-form drift and broken legacy
  asset references remain Ajwad's corrective-maintenance task.
- Actual Windows Docker Desktop startup and Queh Qian Yu's independent W12
  clean-machine test must be recorded separately from Linux container tests.
- UK/Zurich/KiitC optional Perl features remain excluded by the source installer.
  Removing their dependencies from a rebuilt image is deferred to avoid breaking
  other cobrands during this setup change.

## PR integration status

On 13 December 2026, the six existing open PRs (#1-#6) only added files under
`docs/impact-analysis/`. Their titles describe earlier change requests, but they
do not implement the December maintenance-plan tasks. No maintenance-plan PRs
were available for integration at the initial check. Those existing PRs are not
marked as implemented features or merged as part of this setup change.

For each forthcoming maintenance PR, Dong should check the diff against its
assigned scope, relevant tests and docs, then integrate compatible changes.
In particular, the database upgrade needs export/restore evidence; nginx and
memcached updates must replace both the version and digest lock. Login/report
changes require application tests and cannot be accepted from a clean Git merge
status alone. PR review/merge remains ongoing until the group's W12 submissions.

## Validation evidence

See the pull request's checks and the recorded local verification results in
`dong-setup-validation.md`. Commands and expected behaviour are documented in
[the setup guide](../install/aduanku-setup.md).
