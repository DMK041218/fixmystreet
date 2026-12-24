# Dong setup validation

Date: 13 December 2026 (Asia/Shanghai).
Host: macOS / Apple Silicon, Colima Linux VM with amd64 emulation.
Client: Docker 29.8.2, standalone Docker Compose 5.6.0.
Baseline: `8788bc8ab15383ab29b35532ec3e950d68098e29`.

| Check | Result |
| --- | --- |
| HTTPS commonlib retrieval | PASS: GitHub mirror fetched the unchanged Gitlink `311a29848f6326152a292c2ab6c9adfcd3efee38`. |
| Compose validation | PASS: `docker-compose config --quiet`. |
| Script validation | PASS: `bash -n docker/entrypoint.sh`; runtime entry chain has LF line endings. |
| Dependency locks | PASS: external images have SHA-256 digests; all services explicitly select `linux/amd64`. |
| Host path independence | PASS: no bind mounts in the default Compose stack. |
| Image build | PASS: application and nginx images built from repository source. nginx locks the amd64 manifest specifically. |
| Source identity | PASS: SHA-256 bytes of `perllib/FixMyStreet.pm`, `cpanfile.snapshot`, `commonlib/perllib/mySociety/Config.pm` and Baiki `base.css` match the host checkout and application image. |
| Dependency environment | PASS: Perl 5.24.1, Catalyst 5.90124 and FormHandler 0.40068 loaded inside the application image. |
| Fresh database initialization | PASS: empty database initialized to schema `0067`; application role and development administrator created. |
| Database connectivity | PASS: query against `problem` succeeds through the application account. |
| Startup health | PASS: application and PostgreSQL health checks pass; web/cache services start. |
| Homepage through nginx | PASS: HTTP 200 and AduanKu branding. |
| Sign-in route through nginx | PASS: `/auth` returns HTTP 200. |
| Static assets through nginx | PASS: `/cobrands/baiki/layout.css` returns HTTP 200. |
| Container recreation | PASS: after `down` and `up -d --wait`, the probe row remains `404` and `/auth` returns HTTP 200. |
| Git whitespace | PASS: `git diff --check`. |

## Repeatability check

A disposable `setup_probe` table contains the integer `404`. Run `docker compose
down` without `--volumes`, recreate the stack, then query the row. This tests
persistence beyond a process restart, along with idempotent database/user setup.
The CI workflow repeats this procedure in a fresh disposable project. Its final
cleanup removes only that CI project's volumes.

## Limitations and handover

- Windows checkout checks are automated; actual Docker Desktop startup on
  Windows has not been performed on this Mac. Do not report it as passed.
- This is a development-stack smoke check, not an acceptance test of Baiki
  report submission, Malaysian council routing, or every upstream feature.
- Legacy Baiki CSS is retained from Git because its Compass source requires a
  separate toolchain repair. This change does not rewrite the report form or
  its legacy asset links.
- The independent W12 clean-machine test and future maintenance PR review/merge
  remain group integration activities. Older impact-analysis-only PRs were
  identified and left unchanged.
- The original Mac checkout, its private local configuration and volumes are
  separate from this `aduanku` Compose project and were not edited.
