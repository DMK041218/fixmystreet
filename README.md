# AduanKu (Malaysian Fork of FixMyStreet Platform)

AduanKu is a Malaysian civic issue reporting platform developed by [Sinar Project](http://sinarproject.org/) and [Transparency International Malaysia (TI-M)](http://www.transparency.org.my/), built as a fork of mySociety's open-source [FixMyStreet Platform](https://fixmystreet.org/). It enables residents in Malaysia to report local street and municipal problems (such as potholes, broken street lights, or waste issues) by pinning a location on a map, routing reports to the relevant local authority, and tracking updates publicly.

---

## Relationship with FixMyStreet & the Baiki Layer

AduanKu runs on the upstream **FixMyStreet Platform v2.6** Perl/Catalyst monolith (`app.psgi`, `perllib/FixMyStreet/`). Rather than rewriting the core application, AduanKu extends FixMyStreet through its pluggable cobrand and report-sender architecture using the **`baiki`** cobrand moniker:

- **Cobrand module (`FixMyStreet::Cobrand::Baiki`)**: Discovered automatically by `FixMyStreet::Cobrand` via `Module::Pluggable` when `baiki` is configured in `ALLOWED_COBRANDS`. It inherits from `FixMyStreet::Cobrand::Default`, sets `site_title` to `AduanKu`, and disables automated post-report questionnaires (`send_questionnaires` returns `0`).
- **Report sender (`FixMyStreet::SendReport::Baiki`)**: Discovered by `FixMyStreet::SendReport` via `Module::Pluggable`. It extends `FixMyStreet::SendReport::Email` to extract a report tracking ID from the report URL, respect `STAGING_SITE` / `SEND_REPORTS_ON_STAGING` safety checks, and dispatch council report emails using AduanKu's templates via `FixMyStreet::App->send_email_cron`.
- **Templates & static assets**: Catalyst's template search path and cobrand asset loader resolve files under `templates/web/baiki/`, `templates/email/baiki/`, and `web/cobrands/baiki/` before falling back to the upstream default templates.

### AduanKu-Specific Directories and Files

| Path | Purpose |
| :--- | :--- |
| `perllib/FixMyStreet/Cobrand/Baiki.pm` | AduanKu cobrand class (`site_title => 'AduanKu'`, disables questionnaires). |
| `perllib/FixMyStreet/SendReport/Baiki.pm` | Custom email report sender extending `FixMyStreet::SendReport::Email` with tracking ID extraction. |
| `templates/web/baiki/` | AduanKu web templates (header, footer with Sinar Project / TI-M / ISIF Asia attribution, EN/Bahasa Malaysia language switcher, English & Malay FAQs `faq-en-gb.html` / `faq-ms.html`, contact and report pages). |
| `templates/email/baiki/` | AduanKu-branded email templates (`submit.txt`, `site-name.txt`, confirmation and alert emails) including tracking IDs and photo download links. |
| `web/cobrands/baiki/` | Cobrand stylesheets (`base.scss`, `layout.scss`, `_colours.scss`, compiled CSS), Compass `config.rb`, and logo sprites (`images/sprite.png`). |
| `locale/ms.UTF-8/` & `locale/ms_MY.UTF-8/` | Bahasa Malaysia localisation files. |

### Key Differences from Upstream FixMyStreet Core

1. **Malaysian Branding & Attribution**: Replaces UK/mySociety branding with AduanKu branding, logo sprites, and Sinar Project / TI-M / ISIF Asia partner credits.
2. **Bilingual Navigation & FAQs**: Includes an English / Bahasa Malaysia switcher in `templates/web/baiki/footer.html` and paired FAQ templates (`faq-en-gb.html` and `faq-ms.html`).
3. **Customised Council Report Emails**: `FixMyStreet::SendReport::Baiki` and `templates/email/baiki/submit.txt` include report tracking IDs, direct photo download URLs, and AduanKu contact links (`aduanku@sinarproject.org`).
4. **Questionnaires Disabled**: `FixMyStreet::Cobrand::Baiki` overrides `send_questionnaires` to return `0`.
5. **Non-Invasive Customisation**: Core Catalyst controllers, database schema (`db/schema.sql`), and upstream cobrand fallback behaviour remain intact.

---

## Architecture

The diagram below reflects the current Dockerised runtime architecture defined in `docker-compose.yml`, `conf/nginx.conf-docker`, and `conf/general.yml-docker`:

```mermaid
flowchart TB
    User["Browser / User<br/>(http://localhost:8000)"]

    subgraph Docker["Docker Compose Stack (docker-compose.yml)"]
        direction TB

        subgraph NginxContainer["nginx container (nginx:1.15.3 | alias: nginx.svc | port 8000:80)"]
            Nginx["Nginx Reverse Proxy<br/>(conf/nginx.conf-docker)"]
        end

        subgraph AppContainer["fixmystreet container (fixmystreet/fixmystreet:stable | alias: fixmystreet.svc | port 9000)"]
            Preinit["Startup Init<br/>(bin/docker.preinit &amp; bin/docker-cobrand)"]
            Core["FixMyStreet / Catalyst Monolith<br/>(app.psgi, FixMyStreet::App,<br/>FixMyStreet::Cobrand, FixMyStreet::SendReport)"]
            Baiki["AduanKu / Baiki Layer<br/>(Cobrand::Baiki, SendReport::Baiki,<br/>templates/web/baiki, templates/email/baiki,<br/>web/cobrands/baiki)"]
            Config["Config Mount<br/>(conf/general.yml-docker)"]
            Preinit --> Core
            Config --> Core
            Core <--> Baiki
        end

        subgraph DBContainer["postgres container (fixmystreet/postgres:9.6-en_GB | alias: postgres.svc:5432)"]
            Postgres[("PostgreSQL 9.6<br/>Volume: fixmystreet-pgdata")]
        end

        subgraph CacheContainer["memcached container (memcached:1.5.10 | alias: memcached.svc)"]
            Memcached[("Memcached")]
        end
    end

    MapIt["MapIt API<br/>(mapit.mysociety.org)"]
    OSM["OpenStreetMap<br/>(Map Tiles &amp; Default Geocoder)"]
    SMTP["SMTP Server<br/>(SMTP_SMARTHOST)"]

    User -->|"HTTP :8000"| Nginx
    Nginx -->|"proxy_pass / (@catalyst) :9000"| Core
    Nginx -->|"proxy_pass /mapit"| MapIt
    Core -->|"DBI / DBIC (port 5432)"| Postgres
    Core -->|"Session &amp; Page Cache"| Memcached
    Core -.->|"Geocoding / Tiles"| OSM
    Baiki -.->|"Council Report Emails"| SMTP
```

---

## Running with Docker (Quick Start)

Docker and Docker Compose are the recommended way to run AduanKu locally. For full prerequisites, configuration, and troubleshooting, see [docs/install/docker.md](docs/install/docker.md).

```bash
git clone https://github.com/DMK041218/fixmystreet.git
cd fixmystreet
git submodule update --init --recursive
docker compose up --build
```

Once the containers finish starting, open <http://localhost:8000> in your browser.

### Important Configuration and Dependencies

- **`docker-compose.yml`**: Orchestrates four services — `nginx` (`nginx:1.15.3`), `fixmystreet` (`fixmystreet/fixmystreet:stable`), `postgres` (`fixmystreet/postgres:9.6-en_GB`), and `memcached` (`memcached:1.5.10`) — with persistent database storage in the `fixmystreet-pgdata` volume.
- **`conf/general.yml-docker`**: Mounted into the `fixmystreet` container as `conf/general.yml`. Controls database credentials (`FMS_DB_*`), `BASE_URL` (`http://localhost:8000`), `MEMCACHED_HOST` (`memcached.svc`), `MAP_TYPE` (`OSM`), `MAPIT_URL`, `LANGUAGES`, `STAGING_SITE`, and `ALLOWED_COBRANDS` (add `baiki` to activate the AduanKu cobrand).
- **`conf/nginx.conf-docker`**: Mounted into the `nginx` container to proxy application requests to `http://fixmystreet.svc:9000` and `/mapit` requests to `https://mapit.mysociety.org/`.
- **`bin/docker.preinit`**: Runs on `fixmystreet` container startup to wait for PostgreSQL, create the `fms` database user and `fixmystreet` database if absent, run `bin/docker-cobrand`, execute `script/update` and `bin/update-all-reports`, and create the default superuser (`SUPERUSER_EMAIL` / `SUPERUSER_PASSWORD` in `docker-compose.yml`).
- **Git Submodules (`.gitmodules`)**: Requires `commonlib` (shared mySociety Perl utilities) and `docs/theme` (documentation theme).

---

# Welcome to FixMyStreet Platform

FixMyStreet Platform is an open source project to help people run websites for
reporting common street problems such as potholes and broken street lights to
the appropriate authority.

Users locate problems using a combination of address and sticking a pin
in a map without worrying about the correct authority to report it to.
FixMyStreet then works out the correct authority using the problem location and
type and sends a report, by email or using a web service such as Open311.
Reported problems are visible to everyone so they can see if something has
already been reported and leave updates. Users can also subscribe to email or
RSS alerts of problems in their area.

It was created in 2007 by [mySociety](https://www.mysociety.org/) for reporting
problems to UK councils and has been copied around the world. The FixMyStreet
Platform is now at version 2.6; see CHANGELOG.md for a version history.

## Installation

For running AduanKu locally with Docker, follow the [Docker Installation Guide](docs/install/docker.md).

For upstream FixMyStreet Platform deployment options (AMI, Vagrant, install scripts), see <https://fixmystreet.org/> or the guides in `docs/install/`. We use [Scripts to Rule Them All](https://githubengineering.com/scripts-to-rule-them-all/)
so `script/update` will update your checkout, `script/server` will run a dev
server, and `script/test` will run the tests.

## Contribution Guidelines

Whilst many contributions come as part of people setting up their own
installation for their area, we of course welcome stand-alone contributions as
well. The [*Suitable for
Volunteers*](https://github.com/mysociety/fixmystreet/labels/Suitable%20for%20Volunteers)
label in our GitHub issues hopefully labels some potential tasks that might be
suitable for that situation, though please do search through the other issues
to see if what you're after has been suggested or discussed - or feel free to
add your own issue if not.

## Mobile apps

We've extracted all of the mobile apps from this repository into the
[fixmystreet-mobile repository](https://github.com/mysociety/fixmystreet-mobile).

## Acknowledgements

Thanks to [Browserstack](https://www.browserstack.com/) who let us use their
web-based cross-browser testing tools for this project.

## Examples

* <https://www.fixmystreet.com/>
* <http://www.fiksgatami.no/>
* <http://fixmystreet.ie/>
* <https://www.zueriwieneu.ch/>
