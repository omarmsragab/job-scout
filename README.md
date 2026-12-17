# Job Scout

Job Scout finds jobs for you. It checks about 100 Canadian employers' career sites every day and saves every posting to a database on your computer. Then it has Claude (Anthropic's AI) score each job against your resume and shows the results on a web page, best matches first.

It also:
- tracks your applications;
- drafts tailored cover letters as Word files;
- exports a job-search log you can keep for EI reporting.

Everything runs on your own computer. Your resume and job data stay there, except that job postings and your resume are sent to Claude for scoring.

## What you need

- **A Mac.** Linux mostly works, except the automatic-update script, which uses macOS commands. Windows isn't supported.
- **Python 3.11 or newer.** Check with `python3 --version`; install from [python.org](https://www.python.org/downloads/) if needed.
- **A paid Claude plan** (Pro, Max or Team) and **Claude Code**, the command-line tool that Job Scout uses to talk to Claude. Scoring counts against your plan's usage limits. Job Scout never uses a paid API key.
- **Optional: [Ollama](https://ollama.com)** to score lower-priority jobs with a free local model. It needs about 13 GB of free memory (see "Scoring with a local model").

## Setup (about 15 minutes)

1. **Unzip this folder** wherever you keep documents, then open Terminal in it.
2. **Install Claude Code and log in:**
   ```bash
   curl -fsSL https://claude.ai/install.sh | bash
   claude
   ```
   Follow the login prompts, then type `/exit`.
3. **Install Job Scout:**
   ```bash
   ./setup.sh
   ```
   This creates a private Python environment in `.venv`, installs the packages, runs the tests,
   and copies `settings.example.yaml` to `settings.yaml` if you don't already have settings.
4. **Start the app:**
   ```bash
   ./serve.sh
   ```
   Then open **http://localhost:8000** in your browser. Leave the Terminal window open while you use it.

## Make it yours

The example settings are for a Toronto-based project manager. Setup copies them to your local
`settings.yaml`, which is not committed to Git. Change every item below before your first run.
Most of it can be done in the web app.

| # | What | Where | Why it matters |
|---|---|---|---|
| 1 | **Upload your resume** (.docx, .pdf, .txt or .md) | **Profile** page | Every job is scored against it. |
| 2 | **About you:** languages, home base, remote/hybrid preference, target roles, and optionally salary, industries, deal-breakers and notes | **Profile** page | Sent to Claude with every job, and shapes the score. |
| 3 | **Your area:** the cities you'd commute to | **Settings > General > Your area**, or `location.allowed_places` in `settings.yaml` | Jobs only in other places, with no mention of remote work, are skipped before scoring. This saves your Claude usage. |
| 4 | **Priority keywords:** your target job titles and the skills on your resume | **Settings > Priority keywords**, or `priority:` in `settings.yaml` | Decides which jobs get scored first. Jobs matching your target titles are "high" priority. |
| 5 | **Employers:** which sites to check | `sources.yaml` | Set `enabled: false` on employers you don't care about. |
| 6 | **Sample cover letter:** one you've written before, in the style you like | **Settings > Cover letter** | Turns on the "Write cover letter" button on each job page. |

**Tips:**
- The examples in `settings.yaml` (Toronto, project-manager keywords) are placeholders. Replace them; don't add to them.
- **Priority keywords:** a trailing `*` matches word stems, so `analy*` matches analyst and analytics. Case and accents are ignored.
- **Only part of an employer's jobs:** some sources filter by country or category, using `facets`, `countries` or `exclude`. See the notes at the top of `sources.yaml`.
- **Travel:** if you'd take fly-in/fly-out or rotational work, add `travel_ok: true` to those employers in `sources.yaml` (mining, energy, construction). Their remote-site jobs then aren't filtered out by location.
- **NATO** is listed but turned off. Turn it on only if you'd relocate abroad.

## First run

In a second Terminal window, in this folder:

```bash
.venv/bin/python run_daily.py
```

The first run is the long one. It may take an hour or more, and it collects a few thousand jobs. Later runs only fetch new postings.

Scoring starts after scraping. Claude scores up to `scoring.max_per_run` jobs (500 by default), high priority first. If your plan's usage limit is reached, scoring stops cleanly and picks up next time. To keep scoring until everything is done, waiting out usage limits:

```bash
./score_until_done.sh claude
```

To try it on just one employer first:

```bash
.venv/bin/python run_daily.py --source "EQ Bank"
```

## Daily use

- **Browse:** run `./serve.sh` and open http://localhost:8000.
  - **Home:** your progress, the best new matches, and jobs closing soon.
  - **Discover:** all jobs. "Apply next" ranks good matches by how worthwhile applying now is.
  - **Applications:** jobs you marked as applied, with their status.
- **Keep it updated automatically:** `./auto_update.sh` scrapes every 12 hours and scores new jobs.
  - Log: `logs/auto_update.log`.
  - Stop it with `kill $(cat logs/auto_update.lock/pid)`.
  - It stops when the Mac restarts, so start it again after a restart.
  - For a fixed daily run at 7:00 that survives restarts, use `scheduling/install.sh` instead.
- **Cover letters:** open a job and click **Write cover letter**. Claude writes it from the posting, your resume and your sample letter, and you download a Word file. Always read it before sending.
- **EI job-search record:** **Applications > Export job search log** downloads a CSV with the date, employer, position, how you applied and the status.

## How scoring works

Each job gets a fit score from 0 to 100:

| Score | Band |
|---|---|
| 85+ | strong |
| 70–84 | good |
| 55–69 | possible |
| 40–54 | stretch |
| Below 40 | poor |

Each score comes with:
- a short summary;
- strengths and gaps;
- whether French is required;
- the work mode (remote, hybrid or on-site);
- whether the location suits you.

Expect conservative scores: good real-world matches often land in the 60s and 70s.

**What gets scored, and when:**
- Every job gets a priority (high, medium or low) from your keywords.
- `scoring.priorities` in `settings.yaml` says which levels are scored. The default is high and medium. Add `low` to score everything, which uses more of your Claude plan.
- Change the scoring instructions at **Settings > Scoring prompt**, with a live preview.
- When you change your resume, profile or prompt, the app asks whether to rescore every open job or apply the change to new jobs only. Rescoring everything can use a lot of your plan.

### Scoring with a local model (optional)

To save Claude usage, lower-priority jobs can be scored by a free model running on your Mac:

1. Install [Ollama](https://ollama.com).
2. Run `ollama pull gpt-oss:20b`.
3. In `settings.yaml`, under `scoring.routing`, set `medium: local` and/or `low: local`.

The local model needs about 13 GB of free memory and is less accurate than Claude. `auto_update.sh` only runs it while macOS reports normal memory pressure.

After Claude has scored 40 or more jobs, run `.venv/bin/python tools/eval_local.py`. It compares the local model with Claude on your own jobs and prints a calibration line (score × scale + offset). Copy those numbers into `calibrate` in `settings.yaml` to put both models' scores on the same scale.

## Adding employers

- **Find the platform:** `tools/find_platform.py` tells you which job platform an employer's careers site runs on. Usage notes are at the top of the file.
- **Supported platforms:** Workday, SAP SuccessFactors, Avature, Lever, Taleo, ADP Workforce Now, UKG and GC Jobs.
  - An employer on one of these is usually a few lines in `sources.yaml`; copy a similar entry.
  - `PLATFORMS.md` lists employers that were researched but not added yet.
- **New platforms:** a new platform needs a scraper in `jobscout/scrapers/`:
  - subclass `BaseScraper`;
  - implement `list_jobs`, `fetch_detail` and optionally `is_live`;
  - add `@register("<type>")`;
  - import it in `jobscout/scrapers/__init__.py`.

## What a run does

1. **Scrape** each enabled source in `sources.yaml`. Only jobs not seen before get their full details fetched.
2. **Pre-filter:** jobs located only outside `location.allowed_places`, with no mention of remote work, are marked "excluded" and never sent to Claude. They're still visible under **Discover > Excluded**.
3. **Close stale jobs.** Jobs are never deleted, only closed:
   - **Expired:** the closing date has passed.
   - **Delisted:** missing from the employer's listing and its link is dead.
   - **Link dead:** the link failed twice in a row.
   - A listing that errors or comes back much smaller than last time closes nothing.
   - A closed job that reappears is reopened.
4. **Score** new jobs (see "How scoring works").

## Troubleshooting

| Problem | Fix |
|---|---|
| "Claude Code CLI not found" | Install Claude Code (Setup, step 2). If it's installed somewhere unusual, set `scoring.claude_cli_path` in `settings.yaml` to its full path. |
| "no resume to score against" | Upload your resume on the Profile page. |
| Scoring stops with "usage limit reached" | That's your Claude plan's limit. It resets after a few hours. `./score_until_done.sh claude` waits and retries by itself. |
| One employer shows errors | Career sites change. The others keep working. Run `.venv/bin/python run_daily.py --scrape-only --source "Name"` to see the error, or set that source to `enabled: false`. |
| Page won't load at localhost:8000 | `./serve.sh` must be running in a Terminal window. |
| "already running" from a script | A previous copy is still running, or crashed. If it isn't running, delete the `.lock` folder the message names. |
| Too many irrelevant jobs scored | Tighten your priority keywords, or remove `medium` from `scoring.priorities`. |

Run the tests with `.venv/bin/python -m pytest -q`.

## Also included

`extras/AI Context Profile - TEMPLATE.md` is a fill-in-the-blanks profile of you for any AI assistant: your experience, preferences, interview stories and writing style. Once filled in, it gives ChatGPT or Claude enough context to help with cover letters, application questions and interview prep without making things up.

## Be considerate

Job Scout pauses between requests to each site (`scraping.request_delay_seconds`). It's meant for one person's job search. Don't lower the delays or run it more often than a few times a day.
