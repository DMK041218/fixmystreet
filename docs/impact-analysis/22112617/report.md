# CR: Limit each user to 5 new reports per 24 hours on AduanKu

**Branch:** `assignment_QUEH_QIAN_YU` → `master`
**Cobrand:** Baiki (AduanKu), Sinar fork of mySociety FixMyStreet

---

## Part A: Impact Analysis in the Maintenance Process

### A1. Describe and classify the CR

**The CR.** On the AduanKu (Baiki) cobrand, a user who has already submitted 5 reports in the past 24 hours should not be able to submit another one. Instead, the new-report form should show the message *"You have reached the limit of 5 reports per day. Please try again tomorrow."* Council staff and superusers are exempt. This is a self-written CR and has no issue link. The motivation is that AduanKu is open to the public, and right now nothing stops one person (or a script) from flooding the site with spam or duplicate reports.

**Classification: Perfective** (ISO/IEC 14764).
Nothing in the current system is broken. Submitting many reports works exactly as it was designed to, so this isn't corrective, and there's no latent fault waiting to happen, so it isn't preventive either. The CR adds a new business rule in response to a new user and operator requirement (spam control). ISO/IEC 14764 describes that as an enhancement to a delivered product, which is the definition of perfective maintenance. The system's environment (Perl version, database, platform) doesn't change, so it isn't adaptive.

### A2. Position impact analysis in the maintenance process

Impact analysis happens in the **Analysis** phase of IEEE 1219, which ISO/IEC 14764 calls **Problem and Modification Analysis**. It comes after the modification request has been identified, classified and prioritised, and before any design or coding starts.

- **Input it receives:** the validated modification request (this CR), the current source code of the Sinar FixMyStreet fork, whatever documentation exists (the POD comments inside the Perl modules, the README, the git history), and the existing test suite under `t/`.
- **Decision it supports:** whether this CR should be approved for implementation, and how it should be done. For this CR, the analysis has to tell the team which files change, whether the change leaks into other features (for example the contact/enquiry form, which uses the same validation step), how much retesting is needed, and whether the risk is acceptable. Its outputs (the impact sets, effort estimate and risk rating in Part B) feed straight into the Design phase and the test plan.

### A3. Define the impact sets

| Set | Definition (in my own words) | What it contains for this CR |
|---|---|---|
| **SIS** (Starting Impact Set) | The first guess at what must change: the components I expect to edit, found by reading the CR and the code before any deep tracing. | `Cobrand/Baiki.pm`, `DB/ResultSet/Problem.pm`, `Controller/Report/New.pm` (`check_for_errors`), `templates/web/baiki/report/new/fill_in_details_form.html`, and the Malay `.po` locale file. |
| **CIS** (Candidate Impact Set) | The SIS plus everything that depends on it, found by following calls, data and history outward. These are the items that *might* be affected. | The SIS plus `Cobrand/Default.pm::report_check_for_errors`, `DB/Result/User.pm` (`problems`, permission methods), the `problem` table's `user_id`/`created` columns, `report_new`, `report_new_ajax`, `Contact/Enquiry.pm`, `Report/Update.pm`, and the related test files (full table in B3). |
| **AIS** (Actual Impact Set) | What really ends up changed once the change is implemented. You only know it for sure after the work is done. | Expected: `Baiki.pm`, `ResultSet/Problem.pm`, the Baiki form template, the `.po` file, and new tests in `t/`. `New.pm` may drop out (see B4). |
| **FPIS** (False Positive Impact Set) | Items in the CIS that turn out not to be affected. The analysis over-estimated them. | `Controller/Report/Update.pm::check_for_errors`: it has the same name, but it validates *updates* on a separate code path. |
| **DIS** (Discovered Impact Set) | Items that are affected but were missed by the CIS and only show up later, during implementation or testing. | Possible: `report_import` (`/import` endpoint) and Open311/email-created reports, which create reports *without* going through `check_for_errors`, so the limit could be bypassed. |

### A4. Traceability versus dependency analysis

**Traceability analysis** follows links between artefacts at *different* levels: from a requirement to the design documents that describe it, then to the code and tests that implement it. It only works when those documents and links actually exist.

**Dependency analysis** works inside the code itself. It follows calls, data use, inheritance and configuration from one component to the next to see what depends on what.

**For this CR I mainly rely on dependency analysis.** The Sinar fork of FixMyStreet has no requirements specification, design document or traceability matrix for the AduanKu cobrand. The only "documentation" is the POD comments in the Perl modules, a general README and the git history. With nothing to trace from, the code is the only reliable source of truth. So I traced calls (who calls `report_check_for_errors`), data (where `problem.user_id` and `problem.created` are written and read) and co-change history (which files usually change together with `New.pm`).

---

## Part B: Performing the Impact Analysis

### B1. Identify the SIS

| # | Component | File path | How I found it |
|---|---|---|---|
| 1 | `FixMyStreet::Cobrand::Baiki` (would get a new `report_check_for_errors` override and a `report_rate_limit` setting) | `perllib/FixMyStreet/Cobrand/Baiki.pm` | Read the cobrand list in `perllib/FixMyStreet/Cobrand/`. Baiki is the AduanKu cobrand (`site_title` returns `'AduanKu'`). Cobrand-specific rules belong here, following the existing pattern in `Rutland.pm` and `Bromley.pm` (`report_validation`). |
| 2 | `FixMyStreet::DB::ResultSet::Problem` (would get a new method that counts a user's reports in the last N hours) | `perllib/FixMyStreet/DB/ResultSet/Problem.pm` | Keyword search for existing count queries. This ResultSet already holds similar methods (`recent`, `number_comments` at line 88, `summary_count`), so a count-per-user query belongs here. |
| 3 | `check_for_errors` in the new-report controller | `perllib/FixMyStreet/App/Controller/Report/New.pm` (line 1125) | Traced from the UI: the form posts to `report_new`, which calls `check_for_errors` (line 117), which collects errors from `$c->cobrand->report_check_for_errors` (line 1130). |
| 4 | Baiki new-report form template | `templates/web/baiki/report/new/fill_in_details_form.html` | Traced from the UI inward. This is the form a user sees, and it already displays `field_errors`. The new error message has to appear here. |
| 5 | Malay translation | `locale/ms.UTF-8/LC_MESSAGES/FixMyStreet.po` | AduanKu users read Malay, and every user-facing message goes through `_()` / `loc()`, so the new message needs a translation. Found by searching for the existing message "Please enter some details". |

![B1 baiki pm](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B1_baiki_pm.png?raw=true)

*File: `docs/impact-analysis/22112617/B1_baiki_pm.png`: Baiki.pm open in VS Code*

![B1 rutland pattern](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B1_rutland_pattern.png?raw=true)

*File: `docs/impact-analysis/22112617/B1_rutland_pattern.png`: Rutland.pm `report_validation`, the pattern to follow*

![B1 new pm 1125](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B1_new_pm_1125.png?raw=true)

*File: `docs/impact-analysis/22112617/B1_new_pm_1125.png`: New.pm `check_for_errors`, lines 1125–1130*

### B2. Dependency analysis with tools

#### Tool 1: `git grep` (static text-based search)

Command:
```
git grep -n "check_for_errors"
git grep -n "report_check_for_errors"
```
![B2 gitgrep check for errors](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B2_gitgrep_check_for_errors.png?raw=true)

*File: `docs/impact-analysis/22112617/B2_gitgrep_check_for_errors.png`*

**What it shows:**
- `Controller/Report/New.pm:117` (`report_new`) and `:150` (`report_new_ajax`, used by the mobile app) both forward to `check_for_errors`, so both entry points pick up the new rule.
- `Controller/Report/New.pm:1130` is the single place that calls `$c->cobrand->report_check_for_errors`. That's the hook the Baiki override plugs into.
- `Cobrand/Default.pm:1038` is the parent `report_check_for_errors`, which the Baiki override must still call so the normal title, detail and name checks keep working. It in turn calls `Problem->check_for_errors` and `User->check_for_errors`.
- `Controller/Contact/Enquiry.pm:59` **also** forwards to `/report/new/check_for_errors`. That's an unexpected dependency: the contact form's general enquiries reuse the report validation.
- `Controller/Report/Update.pm:343` has its own `check_for_errors`. Same name, different method (a candidate false positive).

#### Tool 2: Data dependency on the `problem` table

The new rule *reads* `problem.user_id` and `problem.created`, so I traced where these are written and how they're linked to a user.

Commands:
```
git grep -n "\"problems\"" perllib/FixMyStreet/DB/Result/User.pm
git grep -n "\"created\"" perllib/FixMyStreet/DB/Result/Problem.pm
git grep -n "state" perllib/FixMyStreet/App/Controller/Report/New.pm
```
![B2 data user problems](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B2_data_user_problems.png?raw=true)

*File: `docs/impact-analysis/22112617/B2_data_user_problems.png`: User.pm line ~106, `has_many "problems"` on `foreign.user_id`*

![B2 data states](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B2_data_states.png?raw=true)

*File: `docs/impact-analysis/22112617/B2_data_states.png`*

**What it shows:**
- `User.pm` defines `has_many "problems"` joined on `foreign.user_id = self.id`, so counting a user's recent reports can go through `$user->problems`.
- `problem.created` is set by the database when the row is inserted, so it's a reliable "submitted at" time.
- In `New.pm`, a report is first saved in `unconfirmed` state (or `partial` for imports) and only becomes `confirmed` later in `process_confirmation` (~line 1246). **That's a design decision the CR has to make:** do unconfirmed reports count toward the 5? If they don't, a spammer can submit unlimited unconfirmed reports.
- General enquiries from `Contact/Enquiry.pm` are saved as `non_public` Problem rows (line 48), so they would also be *counted*, not just checked.

#### Tool 3: Version history (co-change)

Command:
```powershell
git log --format= --name-only --full-diff -- perllib/FixMyStreet/App/Controller/Report/New.pm | Where-Object { $_ } | Group-Object | Sort-Object Count -Descending | Select-Object -First 12 Count, Name
```
(`--full-diff` makes git list every file in each commit that touched `New.pm`, not just `New.pm` itself.)

![B2 co-change output for New.pm](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B2_cochange_new_pm.png?raw=true)

*File: `docs/impact-analysis/22112617/B2_cochange_new_pm.png`*

**What it shows:** across the 280 commits that touched `New.pm`, the file that most often changed with it is `t/app/controller/report_new.t` (53 times), followed by `Cobrand/Default.pm` (29) and `DB/Result/Problem.pm` and the default new-report form template `templates/web/default/report/new/fill_in_details.html` (19 each). The Baiki template overrides that default one, so a change to the form usually means checking both. That fits the CIS: changes to the report-submission flow nearly always need test updates, and they often go hand in hand with the cobrand hook and the Problem model. So `report_new.t` goes in as "modify", and `Default.pm` and `Problem.pm` as "retest".

There's one interesting mismatch, though. `Controller/Report/Update.pm` co-changed 36 times, but the call analysis in Tool 1 shows it never calls the code this CR touches. Co-change shows that two files are *edited together* (often in large refactors or features that cover both reports and updates), not that one *depends on* the other. That's why I still treat `Update.pm` as a false positive.

#### Tool 4: AI coding assistant (supporting tool only)

**Prompt used:**
> "In the Sinar fork of FixMyStreet, which controllers and methods call `report_check_for_errors` or forward to `/report/new/check_for_errors`, and which code paths create Problem rows without going through it?"

![B2 ai prompt and answer](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B2_ai_prompt_and_answer.png?raw=true)

*File: `docs/impact-analysis/22112617/B2_ai_prompt_and_answer.png`: the prompt plus the start of the AI's answer*

**What the AI reported:**
- `report_check_for_errors` has exactly **one** caller: `check_for_errors` in `Report/New.pm` (lines 1125–1130). Baiki doesn't override it, so today it only gets the Default checks.
- Three routes forward to `check_for_errors`: `/report/new` (`report_new`, line 117), `/report/new/mobile` (`report_new_ajax`, line 150) and `/contact/enquiry/submit` (`Enquiry.pm`, line 59). All three only call `save_user_and_report` after the check passes.
- `Report/Update.pm` line 33 calls a *different* `check_for_errors` that validates Comment rows. That agrees with my false-positive finding.
- Code paths that create Problem rows **without** the check: `/import` (`report_import`, `New.pm` lines 313–419, inserts with `state => 'partial'`), the Open311 fetch job (`Open311/GetServiceRequests.pm`, `create_problems`, lines 163–194), the ZeroTB script `bin/zerotb/import_clinic_list.pl` (line 45), and the fixture/test helpers (`DB/Factories.pm::create_problem`, `TestMech.pm::create_problems_for_body`).

**How I verified it:** I checked every claim with `git grep -n` and by opening the file at the line given.

| AI claim | Checked how | Result |
|---|---|---|
| Single caller of `report_check_for_errors` at `New.pm:1130` | `git grep -n "report_check_for_errors"` | ✅ Confirmed |
| Three routes forward to `check_for_errors` (117, 150, `Enquiry.pm:59`) | `git grep -n "check_for_errors"` | ✅ Confirmed |
| `save_user_and_report` is only called after the check | `git grep -n "save_user_and_report"`: `New.pm:118`, `New.pm:157`, `Enquiry.pm:60` | ✅ Confirmed (each comes right after the check) |
| `/import` inserts with `state => 'partial'` and skips the check | Opened `New.pm` 313–419 | ✅ Confirmed |
| Open311 fetch inserts Problems directly | `git grep -n "insert" perllib/Open311/GetServiceRequests.pm`: lines 163 and 194 | ✅ Confirmed |
| ZeroTB script creates Problems directly | Opened `bin/zerotb/import_clinic_list.pl:45` | ✅ Confirmed (not relevant to Baiki) |
| `TestMech.pm::create_problems_for_body` at line 690 | `git grep -n "sub create_problems_for_body"` | ⚠️ Method exists, but the line number in my checkout is different, so the AI gave a slightly wrong line number |

Items first suggested by the AI are marked **(AI)** in the CIS table and in B4.

### B3. Build the CIS with ripple levels

| Component | Dependency type | Ripple level | How found | Action |
|---|---|---|---|---|
| `Cobrand/Baiki.pm` | n/a (SIS) | 0 | Reading cobrands | **Modify** |
| `DB/ResultSet/Problem.pm` (new count method) | n/a (SIS) | 0 | Keyword search | **Modify** |
| `Controller/Report/New.pm::check_for_errors` | n/a (SIS) | 0 | UI → code trace | **Modify** (may become retest only, see B4) |
| `baiki/report/new/fill_in_details_form.html` | n/a (SIS) | 0 | UI → code trace | **Modify** |
| `locale/ms.UTF-8/.../FixMyStreet.po` | n/a (SIS) | 0 | Keyword search | **Modify** |
| `Cobrand/Default.pm::report_check_for_errors` | Inheritance + call (Baiki's override chains to it) | 1 | git grep | Retest only |
| `DB/Result/User.pm` (`problems`, `belongs_to_body`, `has_body_permission_to`) | Call + data (count + staff exemption) | 1 | Data dependency trace | Retest only |
| `problem` table (`user_id`, `created`, `state`) | Data | 1 | Data dependency trace | Retest only |
| `DB/Result/Problem.pm::check_for_errors` | Call (called by Default.pm) | 2 | git grep | Retest only |
| `Report/New.pm::report_new` (line 117) | Call | 2 | git grep | Retest only |
| `Report/New.pm::report_new_ajax` (line 150, mobile app) | Call | 2 | git grep | Retest only |
| `Contact/Enquiry.pm::submit` (line 59) | Call + data (enquiries are Problem rows) | 2 | git grep | Retest only |
| `Report/Update.pm::check_for_errors` | Name match only | 2 | git grep | Retest only (**likely false positive**) |
| `t/app/controller/report_new.t` | Co-change | 2 | git log | Modify (add rate-limit tests) |
| `t/app/controller/report_new_mobile.t` | Co-change | 2 | git log | Retest only |
| `web/js/validation_rules.js` | Configuration (client-side rules) | 1 | git grep `detail` | No change (JS can't count reports) |
| `Report/New.pm::save_user_and_report` (line 1335) | Call (runs only after the check passes) | 2 | AI, verified with git grep **(AI)** | Retest only |
| `Open311/GetServiceRequests.pm::create_problems` | Data (inserts Problem rows, bypasses the check) | 2 | AI, verified with git grep **(AI)** | Retest only (decide whether fetched reports count toward the limit) |

![B3 ripple graph](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B3_ripple_graph.png?raw=true)

*File: `docs/impact-analysis/22112617/B3_ripple_graph.png`*

*The graph reads left to right: SIS (level 0, red) → level 1 (orange) → level 2 (blue). Each arrow is labelled with its dependency type. The dashed grey box is the false positive, the dotted red box is the possible DIS, and **(AI)** marks AI-suggested items that I verified with git grep.*

### B4. Check your estimate

**Hand-traced path, SIS → level 2:**

1. `Cobrand/Baiki.pm`: the new `report_check_for_errors($c)` override would count the user's recent reports and add `$errors{rate_limit}`.
2. That method is called from `Controller/Report/New.pm` line 1130:
   `my %field_errors = $c->cobrand->report_check_for_errors( $c );`
   inside `sub check_for_errors : Private` (line 1125). Because `$c->cobrand` is Baiki on AduanKu, Perl's method resolution runs Baiki's version first.
3. `check_for_errors` is reached from `Controller/Contact/Enquiry.pm` line 59:
   `$c->go('index', [ 1 ]) unless $c->forward('/report/new/check_for_errors');`

So a user who hits the 5-report limit would **also be blocked from sending a general enquiry**. Because enquiries are saved as Problem rows (`non_public`, line 48), they would also use up the user's daily quota. That isn't obvious from the CR at all, and the implementation should exclude enquiries (`non_public`) from both the check and the count.

![B4 trace 1 baiki](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B4_trace_1_baiki.png?raw=true)

*File: `docs/impact-analysis/22112617/B4_trace_1_baiki.png`: step 1, Baiki.pm*

![B4 trace 2 new pm 1130](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B4_trace_2_new_pm_1130.png?raw=true)

*File: `docs/impact-analysis/22112617/B4_trace_2_new_pm_1130.png`: step 2, New.pm lines 1118–1135*

![B4 trace 3 enquiry 59](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B4_trace_3_enquiry_59.png?raw=true)

*File: `docs/impact-analysis/22112617/B4_trace_3_enquiry_59.png`: step 3, Enquiry.pm lines 38–62*

**Likely false positive:** `Controller/Report/Update.pm::check_for_errors` (line 343). `git grep` matched it because it has the same name, but it's a separate method that validates updates (comments) through `Comment->check_for_errors`. It never calls `report_check_for_errors`, so the rate limit can't affect it.

![B4 false positive update](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B4_false_positive_update.png?raw=true)

*File: `docs/impact-analysis/22112617/B4_false_positive_update.png`: Update.pm lines 336–367*

A second, softer one: `Report/New.pm::check_for_errors` itself is in the SIS, but the trace shows it *already* calls the cobrand hook. If the whole rule sits inside the Baiki override, `New.pm` may not need editing at all. It would move from "modify" to "retest only", which is exactly why the SIS and the AIS can differ.

**Possible DIS (missed items):**
- `report_import` (`New.pm` line 313, the `/import` endpoint) builds and saves reports with its own error checks and **never calls `check_for_errors`**, so imported reports would bypass the limit.

  ![B4 dis report import 1](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B4_dis_report_import_1.png?raw=true)

  *File: `docs/impact-analysis/22112617/B4_dis_report_import_1.png`: New.pm line 313, `sub report_import : Path('/import')`*

  ![B4 dis report import 2](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B4_dis_report_import_2.png?raw=true)

  *File: `docs/impact-analysis/22112617/B4_dis_report_import_2.png`: New.pm lines ~400–420, `state => 'partial'` and `$report->insert();`*

- **(AI)** The Open311 fetch job (`Open311/GetServiceRequests.pm`, lines 163–194) inserts Problem rows directly with no validation. Fetched reports would never be blocked, but if they're linked to a user they could still *count* toward that user's daily limit.

  ![B4 dis open311](https://github.com/DMK041218/fixmystreet/blob/assignment_QUEH_QIAN_YU/docs/impact-analysis/22112617/B4_dis_open311.png?raw=true)

  *File: `docs/impact-analysis/22112617/B4_dis_open311.png`: `git grep -n "insert" perllib/Open311/GetServiceRequests.pm`*

- **(AI)** Scripts and fixtures such as `bin/zerotb/import_clinic_list.pl` and `DB/Factories.pm::create_problem` also create Problems directly. They don't run on the live Baiki site, but they could make tests that count reports misleading.
- Configuration: the limit of 5 might later need to be a config value (`general.yml`) and not hard-coded in Baiki.pm, which would add a config file to the AIS.

### B5. Effort, risk and tool reflection

**Size of change:**
- **Modify:** about 5 components (Baiki.pm, ResultSet/Problem.pm, Baiki form template, ms `.po`, report_new.t), plus possibly New.pm
- **Retest only:** about 8 components (Default.pm path, User.pm, Problem.pm check, report_new, report_new_ajax, Enquiry.pm, report_new_mobile.t, contact tests)

**Risk: Medium.**
The code change itself is small and follows an existing pattern (`report_validation` in Rutland/Bromley). But it sits right on the **main report-submission path**, so a bug could stop genuine residents from reporting problems at all. On top of that, two side effects are easy to miss: enquiries being blocked and counted (Enquiry.pm), and the `/import` bypass. The unconfirmed-report question also needs a decision before coding.

**Tool reflection:**

| Tool | Strength | Limitation |
|---|---|---|
| `git grep` | Fast, needs no setup, and searches the whole repo including templates and tests. It found the Enquiry.pm dependency in seconds. | Pure text matching. It can't tell a real caller from a method that just shares the name, which is how `Update.pm` ended up as a false positive. It also misses calls built dynamically through Catalyst `forward` strings with different spelling. |
| Data dependency trace | Showed *how* the rule would count reports (`User → problems`, `created`, `state`) and surfaced the unconfirmed-report and enquiry-counting issues. | Manual and slow. It depends on me knowing which columns to search for, and it doesn't show the SQL that DBIx::Class actually generates at runtime. |
| `git log` co-change | Uses real project history to show what usually changes together (tests and templates with New.pm). | Only as good as the history. A shallow clone or big merge commits can hide or inflate links, and co-change doesn't prove a real dependency. |
| *(AI assistant, if used)* | Quickly suggests candidate paths across a large unfamiliar Perl codebase. | Can invent or misplace line numbers, so every item had to be checked by hand. |