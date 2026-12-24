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

For the Group 404 AduanKu Docker setup (including Windows), see
[the setup guide](docs/install/aduanku-setup.md).


We've been working hard to make the FixMyStreet Platform easy to install and
re-use in other countries - please see our site at <https://fixmystreet.org/>
for help and documentation in installing the FixMyStreet Platform.

For development, if you have Vagrant installed, you can clone the repo and run
'vagrant up'. We use [Scripts to Rule Them All](https://githubengineering.com/scripts-to-rule-them-all/)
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

## AduanKu (Baiki cobrand)

This fork runs **AduanKu**, a Malaysian deployment of FixMyStreet. In the code it is the `baiki` cobrand.

### Where it lives

| What | Path |
| --- | --- |
| Cobrand module | `perllib/FixMyStreet/Cobrand/Baiki.pm` |
| Templates (almost all AduanKu behaviour) | `templates/web/baiki/` |
| Styles and images | `web/cobrands/baiki/` |
| Malay translation | `locale/ms_MY.UTF-8/` |

The Baiki templates override the core templates in `templates/web/base/`. When a Baiki template exists, the core version is ignored, so it can fall behind without anyone noticing.

### History and known risk

- The Baiki templates were written in 2013–14 by one developer. The core was upgraded to mySociety v2.6 in August 2019, but the templates were not updated to match.
- As a result, the report form lost submitted reports without any error, and some pages loaded JS files that return 404. The fixes are in pull requests [#10](https://github.com/DMK041218/fixmystreet/pull/10) (report form) and [#11](https://github.com/DMK041218/fixmystreet/pull/11) (missing JS files).
- About seven years of upstream fixes since v2.6 have not been merged. Upstream tracking is in `UPSTREAM.md`.

### Before you change a Baiki or core template

1. If you change a file in `templates/web/base/`, check whether `templates/web/baiki/` has a file with the same name, and update it too.
2. Run the drift check: `python3 bin/check-baiki-drift` (exit code 0 means no drift).
3. Run the AduanKu test: `prove -l t/cobrand/baiki.t`
4. Both also run on every pull request through GitHub Actions. Do not merge while either is red.

### Maintainers

| Area | Maintainer | GitHub |
| --- | --- | --- |
| Repository owner, reviews and merges | Dong Mingkang | @DMK041218 |
| Report form | Saiket Das | @saiket-das |
| Header and photo templates | Heng Wen Yang | @WenYang-Heng |
| Automated test | Aqil Amani bin Misni | @Aqilamani |
| Drift check | Queh Qian Yu | @Qy-sestud |
| Upstream tracking | Aznur anak Jitwil @ Jikuil |  |
| Issue template and contributing guide | Aimaan Junaaid bin Mohamed Arsad |  |
| Overall checking, this README | Ajwad bin Mohd Tahrir | @AjwadTahrir |

To report an AduanKu problem, open an issue with the **AduanKu bug** template.
### Maintenance work (WIF3005, Dec 2026)

| Task | Owner | Pull request | Status |
| --- | --- | --- | --- |
| Fix the report form (CSRF token, latitude/longitude) | Saiket Das | [#10](https://github.com/DMK041218/fixmystreet/pull/10) | Open |
| Fix missing JS files (header, photo viewer) | Heng Wen Yang | [#11](https://github.com/DMK041218/fixmystreet/pull/11) | Merged |
| Automated test: Baiki report is saved | Aqil Amani bin Misni | [#9](https://github.com/DMK041218/fixmystreet/pull/9) | Open |
| Drift check (GitHub Actions) | Queh Qian Yu | [#12](https://github.com/DMK041218/fixmystreet/pull/12) | Open |
| Upstream tracking (`UPSTREAM.md`) | Aznur anak Jitwil @ Jikuil | – | Not started |
| Issue template and contributing guide | Aimaan Junaaid bin Mohamed Arsad | – | Not started |
| CODEOWNERS and branch protection | Dong Mingkang | – | Not started |
| README AduanKu and Maintainers section | Ajwad bin Mohd Tahrir | [0037a5b](https://github.com/DMK041218/fixmystreet/commit/0037a5bf862b709e0366e210eb6ae37a8e1399cb) | Done |
