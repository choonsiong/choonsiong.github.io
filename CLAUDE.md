# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

The landing page for app.choonsiong.com, on GitHub Pages. No build step, no
package manager, no tests, no linter. Every push to `main` runs
`.github/workflows/pages.yml`, which publishes only the files
`.github/scripts/site.sh` lists (`index.html`, `style.css`, `main.js`,
`vendor/`, `menustats/`): **a new file the page needs must be added to `FILES`
there**, or it will be missing from the live site. Repository files such as
this one are not published. The workflow does nothing unless the Pages source
is "GitHub Actions" (Settings → Pages). The custom domain is set in those
settings; `CNAME` and `.nojekyll` only matter if the source is set back to
deploying from the branch.

## Commands

```bash
# Run locally. ES modules don't load from file://, so serve over HTTP, and
# bind to loopback: the default listens on every interface, which would
# offer .git/ and the git-ignored folders to the local network.
python3 -m http.server 8000 --bind 127.0.0.1   # then open http://localhost:8000

# Preview exactly what the Pages workflow will publish.
.github/scripts/site.sh /tmp/site && python3 -m http.server 8000 --bind 127.0.0.1 -d /tmp/site

# Regenerate the data files locally (needs gh, authenticated, and jq). Both
# are git-ignored; the workflow is what publishes them. Served from
# localhost, the page reads these local copies before the published ones.
.github/scripts/contributions.sh choonsiong
.github/scripts/languages.sh choonsiong

# Run the data workflow on demand instead of waiting for the daily schedule.
gh workflow run data.yml --ref main
```

Verification is visual: open the page over HTTP and check the section you
changed, at desktop width and a phone width.

## Architecture

Three source files for the landing page, each with one job, plus vendored
dependencies and a page for one app:

- `index.html` is all the content. Sections are numbered in their `.kicker`
  (01 Apps, 02 Activity, 03 Stack, 04 About); insert a section and renumber
  the ones after it. App cards are plain `<article class="card">` blocks in
  `#apps`. A `<meta>` Content Security Policy at the top of `<head>` lets the
  page load scripts, styles and fonts from its own origin only and connect
  only to itself and `raw.githubusercontent.com`. Anything new from another
  origin (a CDN, an embed, an image host) must be added there or the
  browser blocks it. Keep it strict and prefer vendoring over a new origin:
  HideIt is served from this same origin.
- `vendor/` holds third-party files served from this origin instead of a
  CDN. `vendor/three/` is `three.module.js` and `three.core.js` from the npm
  package (`main.js` imports the first, which imports the second). To
  upgrade, take both from the npm tarball, check the tarball against the
  registry's `dist.integrity`, and bump the About `.stack` list.
  `vendor/fonts/` is Inter and Space Grotesk as Google Fonts serves them
  (variable woff2, Latin and Latin Extended), declared at the top of
  `style.css`, with their OFL licences.
- `style.css` holds the theme as CSS custom properties in `:root` (`--accent`
  teal, `--accent-2` violet, `--bg`, `--line`, …). New UI should use those
  tokens, not new colours. `--lang-1` to `--lang-8` and `--lang-other` are
  the Stack ring's categorical palette, assigned to languages largest-first
  in that fixed order (it was checked for colour-vision separation; reorder
  or recolour only with that check redone). `.reveal` elements are hidden
  until `main.js` adds `.in` on scroll, so anything you add with `.reveal`
  only appears if it is observed; content inserted later inside an
  already-observed `.reveal` element is fine.
- `main.js` is one ES module with two halves. The top half is page behaviour
  that must work without WebGL: nav shading, reveal-on-scroll, the card
  cursor glow (`--mx`/`--my`), the contribution heatmap, and the Stack
  section's language list (`loadLanguages`, with the `stack` object holding
  which language is hovered or pinned). The bottom half builds the three.js
  scene (wireframe icosahedron, glassy core, two rings, a shader particle
  field) on the fixed `#scene` canvas; the camera follows the cursor and
  pulls back with scroll. If `WebGLRenderer` throws, `body` gets `.no-webgl`
  and the canvas is hidden; under `prefers-reduced-motion` it renders a
  single frame; the loop pauses when the tab is hidden. Keep new non-3D
  behaviour in the top half so it runs on the fallback path.
  `mountStackRing` at the end draws the Stack ring on its own canvas
  (`#stack-canvas`) with a second renderer: one extruded arc per language,
  hover or a row lifts it, a click pins it, a drag spins it. It renders only
  while the section is on screen and follows the same `stack` state as the
  list. Without WebGL the list shows a thin segmented bar (`.stack-strip`)
  instead.
- `menustats/` is the download page for the MenuStats Mac app, with the
  notarized DMG it offers. It uses `../style.css` for the theme and
  `page.css` for what only it needs, so a change to a shared class affects
  both pages. It loads no JavaScript and its Content Security Policy allows
  none: don't use `.reveal` there, because nothing would reveal it. New
  versions come from `publish.sh` in the private `menustats` repository, which
  opens a pull request here on an `enhance/menustats-X.Y.Z` branch. It finds
  the download link, the version line under it, and the Version, Released and
  SHA-256 rows by their exact markup, and stops if one is missing: **if you
  change those lines, change `publish.sh` to match.** Every build has a
  different checksum, even of the same version, so the DMG and its checksum
  always change together.

### The data branch

The Activity and Stack sections are the only parts with data outside this
branch. Both come from GitHub's GraphQL API, which needs a token, so the
browser can't fetch them. Instead:

1. `.github/workflows/data.yml` runs daily (02:17 UTC) and on
   `workflow_dispatch`, calling two scripts that use `gh api graphql` and
   `jq`: `.github/scripts/contributions.sh` writes `contributions.json`
   (`{login, total, days: [[date, count, level 0-4], …]}`, oldest first) and
   `.github/scripts/languages.sh` writes `languages.json` (`{login, repos,
   total, languages: [{name, color, bytes, repos}, …]}`, largest first,
   summed over every owned non-fork repository the token can see; totals
   only, never repository names).
2. The workflow commits those files to the orphan `data` branch, which holds
   nothing else, and only when they changed. **Do not delete the `data`
   branch** and do not make the workflow push to `main`: the `protected-main`
   ruleset rejects direct pushes, which is why the branch exists.
3. `main.js` fetches them from
   `raw.githubusercontent.com/choonsiong/choonsiong.github.io/data/…`
   (CORS-enabled, cached five minutes) through `fetchData`, which on
   localhost tries the git-ignored local copies first. The calendar grid:
   weeks are Sunday-first columns, the first week padded with `.cell.pad`;
   a month label goes on the column where the month starts, the later month
   winning a shared column. The languages: the eight largest get a colour
   each, the rest fold into "Other". On any failure a section hides its
   figures and shows a link to GitHub.

The workflow's own token sees the public profile and public repositories
only, so by default the language totals cover public code. For the private
repositories too, the workflow uses a secret `DATA_TOKEN`: a fine-grained
personal access token with access to all repositories, only the mandatory
Metadata (read) permission, which is what language statistics need, and an
expiry date. Keep it in the `data` environment, not as a repository secret:
the job runs in that environment, which admits runs from `main` only, and
only the two fetch steps see the token. The workflow prefers it when
present. It also covers the calendar if GitHub ever refuses the default
token for that. If the token expires or is revoked, the fetch steps fail
and the job stops before committing, so the page keeps the last data it
had: look for a failed Data run in the Actions tab (GitHub also emails
before a token expires). Only a missing secret makes the totals fall back
to public repositories.

Rulesets stop the `data` branch from being deleted or force-pushed and the
`v*` tags from being deleted or moved; the workflow's push is a fast-forward,
so it needs no bypass.

GitHub disables scheduled workflows in a public repository after 60 days
without commits and emails the owner. If the Activity or Stack section goes
stale with no error on the page, check the Actions tab for a disabled Data
workflow first; "Enable workflow" restarts it. A manual run
(`gh workflow run data.yml --ref main`) is only needed for an immediate
refresh or to try a script change.

## Workflow and releases

Changes reach `main` only through pull requests (ruleset, no bypass). Pushing
to `main` deploys. After each merge `main` is tagged `vX.Y.Z` (minor for a
`feat/` branch, patch otherwise) and `.github/workflows/release.yml` turns the
tag into a GitHub release with generated notes; it refuses tags not on
`main`. A release is a record, not a deploy. `claude.yml` and
`claude-code-review.yml` run Claude on `@claude` mentions and on pull
requests, only for the repository owner and only on issues and pull
requests the owner opened, so nobody else's text reaches an agent that can
push. Their `additional_permissions` block makes the action ask for a
token without the app's permission to change workflows; keep it.

Every action in `.github/workflows/` is pinned to a full commit SHA with its
version in a comment, and the repository requires that. Dependabot
(`.github/dependabot.yml`) proposes updates on `dependabot/…` branches,
which are exempt from the branch-prefix rule like `claude/…` ones; judge
the version bump by what they change. New workflows need a `permissions:`
block: the default token is read-only. `.github/SECURITY.md` points
reporters to GitHub's private vulnerability reporting.

`claude-export/` holds exported chat transcripts and is git-ignored; nothing
in it is used by the site.
