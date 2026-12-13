---
layout: page
title: Docker
---

# AduanKu / FixMyStreet with Docker

<p class="lead">
  Docker and Docker Compose are the recommended way to run AduanKu and the
  FixMyStreet Platform locally, replacing legacy manual FastCGI setups with a
  reproducible multi-container stack.
</p>

This is the recommended option among the [ways to install FixMyStreet]({{ "/install/" | relative_url }}).

## Prerequisites

Before starting, ensure the following tools are installed and running on your machine:

- **Git** (with submodule support)
- **Docker Engine** (or **Docker Desktop** on Windows/macOS)
- **Docker Compose v2** (`docker compose` plugin)
- Free local TCP port **`8000`** (used by the `nginx` container)
- Internet access on first run to pull Docker images (`nginx:1.15.3`, `fixmystreet/fixmystreet:stable`, `fixmystreet/postgres:9.6-en_GB`, `memcached:1.5.10`) and initialise Git submodules

Verify your Docker installation:

```bash
docker --version
docker compose version
```

## 1. Clone the Repository

Clone the AduanKu repository and enter the project directory:

```bash
git clone https://github.com/DMK041218/fixmystreet.git
cd fixmystreet
```

## 2. Initialise Git Submodules

FixMyStreet relies on Git submodules declared in `.gitmodules` (`commonlib` and `docs/theme`). Initialise and fetch them:

```bash
git submodule update --init --recursive
```

> **Note:** `.gitmodules` currently points `commonlib` to `git://git.mysociety.org/commonlib`. If your network blocks the unauthenticated `git://` protocol (port 9418), see the troubleshooting section below.

## 3. Environment Configuration

The Docker stack reads its configuration from two files already included in the repository:

- **`docker-compose.yml`**: Defines the four services (`nginx`, `fixmystreet`, `postgres`, `memcached`) and environment variables for the application and database containers:
  - `POSTGRES_PASSWORD` (default: `password`)
  - `FMS_DB_HOST` (`postgres.svc`), `FMS_DB_NAME` (`fixmystreet`), `FMS_DB_USER` (`fms`), `FMS_DB_PASS` (`fms`)
  - `FMS_ROOT` (`/var/www/fixmystreet/fixmystreet`)
  - `SUPERUSER_EMAIL` (`superuser@example.org`) and `SUPERUSER_PASSWORD` (`5up3r53cr3t`)
- **`conf/general.yml-docker`**: Mounted into the `fixmystreet` container at `/var/www/fixmystreet/fixmystreet/conf/general.yml`. Key settings include:
  - `BASE_URL`: `'http://localhost:8000'`
  - `FMS_DB_HOST`: `'postgres.svc'` and `MEMCACHED_HOST`: `'memcached.svc'`
  - `using_frontend_proxy`: `1` (required because Nginx proxies requests from a separate container)
  - `MAP_TYPE`: `'OSM'` (OpenStreetMap default)
  - `ALLOWED_COBRANDS`: Add `baiki` (e.g., `- baiki: 'localhost'`) if you want `localhost` to serve the AduanKu (`baiki`) cobrand by default.
- **`conf/nginx.conf-docker`**: Mounted into the `nginx` container at `/etc/nginx/conf.d/default.conf`, forwarding application requests to `http://fixmystreet.svc:9000` and `/mapit` to `https://mapit.mysociety.org/`.

## 4. Build and Start Containers

Build any local image definitions and start the full stack:

```bash
docker compose up --build
```

To run the stack in the background (detached mode):

```bash
docker compose up --build -d
```

On first startup, `bin/docker.preinit` inside the `fixmystreet` container automatically:

1. Waits until PostgreSQL (`postgres.svc`) is ready.
2. Creates the `fms` PostgreSQL role and `fixmystreet` database if they do not exist.
3. Links any mounted cobrand directory via `bin/docker-cobrand`.
4. Runs `script/update` (database schema migrations, CSS, and translations) and `bin/update-all-reports`.
5. Creates the initial superuser account from `SUPERUSER_EMAIL` and `SUPERUSER_PASSWORD`.

## 5. Access the Application

Once the containers are running and `fixmystreet` finishes initialisation:

- **Application**: <http://localhost:8000>
- **Admin interface**: <http://localhost:8000/admin> (sign in using `SUPERUSER_EMAIL` and `SUPERUSER_PASSWORD` from `docker-compose.yml`)

Check running container status and logs at any time:

```bash
docker compose ps
docker compose logs -f fixmystreet
```

## 6. Stopping and Restarting Containers

- **Stop containers (preserving database volume `fixmystreet-pgdata`)**:

  ```bash
  docker compose down
  ```

- **Restart containers without rebuilding**:

  ```bash
  docker compose restart
  ```

- **Rebuild and start fresh** (keeps database volume):

  ```bash
  docker compose up --build
  ```

- **Stop and remove all containers and database volumes** (destructive — wipes local PostgreSQL data):

  ```bash
  docker compose down -v
  ```

## Layering the AduanKu (`baiki`) or Custom Cobrand

To mount a cobrand repository or directory into the `fixmystreet` container, create a `docker-compose.override.yml` file in the repository root alongside `docker-compose.yml`:

```yaml
version: '3'

services:
  fixmystreet:
    volumes:
      - ./conf/general.yml-docker:/var/www/fixmystreet/fixmystreet/conf/general.yml
      - /path/to/my-cobrand-repo:/var/www/fixmystreet/cobrand
```

`bin/docker-cobrand` will symlink `perllib/FixMyStreet/Cobrand`, `templates/web`, `templates/email`, `web/cobrands`, and `conf` from `/var/www/fixmystreet/cobrand` into the container on startup.

## Database Configuration

The default stack uses `fixmystreet/postgres:9.6-en_GB` (localised for `en_GB`) with data persisted in the `fixmystreet-pgdata` Docker volume.

To use an external PostgreSQL database instead, update the `FMS_DB_*` values in both `docker-compose.yml` and `conf/general.yml-docker`, and remove `POSTGRES_PASSWORD` from the `fixmystreet` service environment.

## Troubleshooting Common Errors

### Port 8000 is already in use

If `nginx` fails to bind port `8000`, either stop the process using port `8000` or change the host port mapping in `docker-compose.yml` (for example, `"8080:80"`) and update `BASE_URL` in `conf/general.yml-docker` and `proxy_set_header Host` in `conf/nginx.conf-docker` accordingly.

### `502 Bad Gateway` immediately after `docker compose up`

The `fixmystreet` container runs database initialisation, schema updates, and report generation via `bin/docker.preinit` before listening on port `9000`. Wait 30–60 seconds and check progress with:

```bash
docker compose logs -f fixmystreet
```

### `git submodule update --init --recursive` fails on `commonlib`

The `commonlib` submodule in `.gitmodules` uses `git://git.mysociety.org/commonlib`, which can fail on networks blocking port `9418` or if the legacy `git://` endpoint is unavailable. Override it temporarily with HTTPS:

```bash
git config submodule.commonlib.url https://github.com/mysociety/commonlib.git
git submodule update --init --recursive
```

### Docker daemon is not running

If you see `error during connect` or `Cannot connect to the Docker daemon`, start Docker Desktop (Windows/macOS) or the `docker` service (`sudo systemctl start docker` on Linux) and re-run `docker compose up --build`.

### Database credentials or schema mismatch after config changes

If `POSTGRES_PASSWORD` or `FMS_DB_*` values were changed after the first run, the existing `fixmystreet-pgdata` volume retains the original credentials. Reset the local volume (warning: deletes local database data):

```bash
docker compose down -v
docker compose up --build
```

### Windows line endings (`CRLF`) or symlink warnings

On Windows, Git may flag Linux symlinks in `locale/`, `t/browser`, or `web/jslib` as modified. Do not commit those unmodified symlink entries; stage only the specific files you changed.
