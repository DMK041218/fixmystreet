---
layout: page
title: AduanKu reproducible Docker setup
---

# AduanKu reproducible Docker setup

Owner: Dong (DMK041218), Group 404. Scope: maintenance-plan characteristic 5.
This is a local development/teaching environment with example credentials, bound
only to `127.0.0.1:8000`. It is not a production deployment.

## Prerequisites and first start

Install Git and Docker Desktop with Linux containers and Compose v2.20 or later.
On Linux, Docker Engine with the Compose plugin is also suitable. No host Perl,
PostgreSQL, ImageMagick, OpenSSL headers or CPAN installation is needed.
The legacy application and PostgreSQL images are amd64; Apple Silicon and ARM
hosts need amd64 emulation enabled. The first download is several GB.

```sh
git -c core.autocrlf=false clone --recurse-submodules https://github.com/DMK041218/fixmystreet.git
cd fixmystreet
docker compose up --build -d --wait --wait-timeout 600
```

For a branch under review, add `--branch BRANCH_NAME` to the clone command.
After cloning, starting the complete stack is the single `docker compose up`
command above. Open <http://localhost:8000> and sign in at `/auth` with
`superuser@example.org` / `5up3r53cr3t`.
The Baiki cobrand is selected, so the site identifies itself as AduanKu.
External map tiles, geocoding and council data are separate integrations; this
setup does not provision Malaysian council data or repair the report form.

The application copies this checkout, compiles core CSS/translations and uses a
locked dependency image. The Baiki CSS already tracked in Git is retained: its
legacy Compass source is not compatible with the core libsass compiler. nginx serves those same compiled assets. Nothing is
bind-mounted from a Windows path, and startup does not fetch Git or CPAN updates.
The Dockerfile rejects an empty `commonlib` directory.

For an existing clone, update the stored submodule URL and fetch the recorded
commit (do not use `--remote`, which changes the selected revision):

```sh
git submodule sync --recursive
git -c core.autocrlf=false submodule update --init --recursive
```

## Windows

1. Install Docker Desktop, enable **Use the WSL 2 based engine**, and use Linux
   containers. If working inside WSL, enable integration for that distribution.
2. Prefer a clone inside the WSL Linux filesystem, such as `~/projects`, rather
   than `/mnt/c`. PowerShell with Git for Windows also supports the clone and
   Compose commands above; use a short local path rather than a network drive.
3. Use the documented `core.autocrlf=false` clone command. The main repository
   also enforces LF for Linux entry scripts and YAML via `.gitattributes`.
   Submodules have their own attributes, so keep the clone option.
4. Run Compose from the repository directory. Do not run `entrypoint.sh` directly
   in PowerShell or try to install native Perl modules on Windows. Docker builds
   restore executable permissions inside Linux.

| Symptom | Check / correction |
| --- | --- |
| Cannot connect to the Docker daemon | Start Docker Desktop and wait for the engine; run `docker version`. |
| `no matching manifest` / wrong OS | Switch Docker Desktop to Linux containers; the stack explicitly selects `linux/amd64`. |
| `/bin/bash^M`, `bad interpreter` or `$'\r'` | Re-clone with `core.autocrlf=false`; ensure the editor saves LF, then rebuild. Do not delete the database volume. |
| Missing `commonlib` or `mySociety::Config` | Run `git submodule sync --recursive` followed by the update command above. HTTPS uses port 443 instead of the blocked Git port 9418. |
| Slow clone/build in WSL | Move the checkout into the Linux filesystem. Check available RAM, disk space and Docker Desktop resources. |
| Port 8000 already allocated | Stop the conflicting local application, or use an untracked Compose override to change the published port and matching `BASE_URL` configuration. |
| `docker: unknown command: compose` | Install the Compose plugin. If using standalone `docker-compose`, substitute that executable in the commands. |
| Build cannot fetch registry images | Check Docker Desktop proxy/network settings and registry access; do not remove digest locks as a workaround. |

Windows checkout validation is automated, but actual Windows Docker Desktop
startup must still be confirmed on a Windows machine. A Linux/Apple Silicon
container smoke test is not proof of Windows runtime compatibility.

## Daily commands and persistent data

```sh
docker compose ps
docker compose logs --tail=100 fixmystreet
docker compose stop
docker compose up -d --wait --wait-timeout 600
# Stop and remove containers/network while preserving database and uploads:
docker compose down
```

The Compose project is named `aduanku`. Its database, photos, cache, logs and
report data use Docker named volumes. The database is `aduanku_fixmystreet-pgdata`,
separate from the older project. This does not migrate an existing database.
Do not use `down -v` unless you intentionally want to erase this development data.
Rebuild after changing source: `docker compose up --build -d --wait`.
CSS is compiled into both images, so it does not depend on host permissions or a
stale static-assets volume. Do not run `script/update` inside the containers:
it invokes the legacy Git/CPAN bootstrap, bypassing the image lock.

## Dependency locks and ownership

| Component | Locked version / mechanism | Upgrade owner |
| --- | --- | --- |
| Application source | Current Git checkout copied into the image | Each feature owner |
| Perl/native dependency environment | `fixmystreet/fixmystreet:v3.1` plus SHA-256 digest in Dockerfile | Dong coordinates compatibility testing |
| PostgreSQL | `fixmystreet/postgres:9.6-en_GB` plus SHA-256 digest | Aimaan: PostgreSQL upgrade |
| nginx | `nginx:1.15.3` plus SHA-256 digest in Dockerfile | Aznur: infrastructure upgrade |
| memcached | `memcached:1.5.10` plus SHA-256 digest | Aznur: infrastructure upgrade |
| commonlib | Gitlink `311a29848f6326152a292c2ab6c9adfcd3efee38`, fetched via HTTPS | Dong |
| Perl source-install dependencies | Existing `cpanfile.snapshot`; source installer already uses `carton install --deployment` | Coordinate changes with dependency image |

The v2.6 dependency image lacks modules required by this fork (including
FormHandler); the verified v3.1 image supplies these without switching this
checkout to v3.1 application code. The old image's application source is removed
before this checkout is copied. The inherited `local/` dependency tree is retained.
The Docker path uses the dependency versions sealed in the image; it does not
reinstall or claim to exactly reproduce the older `cpanfile.snapshot` contents.
Keeping both the source snapshot and image digest under version control makes
these two installation paths explicit.

These are legacy compatibility pins, not security upgrades. Supported OS,
PostgreSQL, nginx and frontend upgrades remain separate maintenance tasks.
To update an image, change its version and digest together, rebuild both targets,
run the setup smoke checks, then coordinate the integration PR with its owner.
No mutable `stable`, `latest` or remote `master` installation script is used.

`cpanfile` already separates `uk`, `zurich` and `kiitc` features, and
`bin/install_perl_modules` excludes them. `SOAP::Lite` and the KiitC spreadsheet
modules are candidates for a later clean dependency-image rebuild, not removals
from the shared source: other cobrands still use them.

## Verification and integration

The setup workflow checks a Linux build, healthy startup, HTTP routes/static CSS,
database connectivity and preservation of a probe row after removing and recreating containers.
A Windows job checks LF checkout of the executable chain and HTTPS submodule
retrieval; it does not run Linux Docker containers on a Windows hosted runner.
The independent clean-machine acceptance test belongs to Queh Qian Yu in W12.
Record the OS, Git revision, `docker compose version`, build result, page checks,
and restart result when that test is performed.

For maintenance PR review, verify the changed behaviour, relevant tests, setup
instructions, dependency locks and scope. Apply Aimaan's database migration only
with an export/restore test and a backup; never point PostgreSQL 13 directly at a
9.6 data volume. Aznur must update the nginx digest in Dockerfile and memcached
digest in Compose when upgrading those services. Aqil can link this guide from
the broader README and architecture documentation.

## References

- [Docker Desktop WSL 2 backend](https://docs.docker.com/desktop/features/wsl/)
- [Docker Compose services](https://docs.docker.com/reference/compose-file/services/)
- [Docker build best practices: pin base images](https://docs.docker.com/build/building/best-practices/#pin-base-image-versions)
