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
- As a result, the report form lost submitted reports without any error, and some pages loaded JS files that return 404. These were fixed in pull requests [#10](https://github.com/DMK041218/fixmystreet/pull/10) and [#11](https://github.com/DMK041218/fixmystreet/pull/11).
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
