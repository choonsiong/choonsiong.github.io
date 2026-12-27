# app.choonsiong.com

The landing page for the apps I build and run, served from GitHub Pages
at <https://app.choonsiong.com>.

## What's on it

The page lists each app with a short description and a link to where it runs:

| App | Where | Source |
|---|---|---|
| HideIt | <https://app.choonsiong.com/hideit/> | private |
| Flashcards | <https://flashcards.choonsiong.com> | private |
| Tasks | <https://tasks.choonsiong.com> | private |
| Spending | <https://spending.choonsiong.com> | private |
| Docs | <https://docs.choonsiong.com> | private |
| Spentence | <https://spentence.choonsiong.com> | private |
| MenuStats | <https://app.choonsiong.com/menustats/> | private |

HideIt is a static site published to this same Pages host from its own
repository, which is why it lives under `/hideit/`. MenuStats is a Mac app:
its download page and the DMG itself are in `menustats/` here (see "The
MenuStats page" below). Spentence is an iPhone app on the App Store, with a
website of its own. The other four are self-hosted services. Those five only
link out from here.

Below the apps, an Activity section shows my GitHub contribution calendar
for the last year, and a Stack section shows how much of my code is in
each language, as a ring you can spin (see "The data branch" below).

## How it's built

The landing page is three files and no build step:

- `index.html` holds the content. The app cards are plain `<article>` blocks
  in the `#apps` section; add, edit or remove them there.
- `style.css` holds the layout and theme.
- `main.js` draws the background scene and the Stack ring with three.js.
  Everything that is not 3D (nav, reveal-on-scroll, card glow, the
  contribution calendar, the language list) runs even where WebGL is
  unavailable; there the ring gives way to a thin segmented bar.

Everything the page loads comes from this site: three.js (from its npm
package) and the Inter and Space Grotesk fonts are kept in `vendor/` rather
than fetched from a CDN. A Content Security Policy in `index.html` holds the
page to that, allowing only GitHub as a second host, for the data files
below.

### The MenuStats page

`menustats/` is the download page for a Mac app whose source is in its own
repository: `index.html`, a `page.css` that adds to the shared `style.css`,
the icon and the DMG. It has no scripts.

To publish a new version, run `./publish.sh` on the version's tag in the app's
repository. It builds the DMG and opens a pull request here that replaces the
old one and updates the download link, version, size, release date and
checksum in `menustats/index.html`. Before merging it, edit the rest of the
page if the version changes what the app does, needs or sends.

To do it by hand, make the same changes in one pull request, with the checksum
from `shasum -a 256 menustats/*.dmg`.

### The data branch

The Activity section draws `contributions.json`: a day per entry, with its
count and GitHub's 0–4 level. The Stack section draws `languages.json`:
bytes of source per language, as GitHub detects them, summed over every
repository I own (forks excluded), with the number of repositories each
appears in. Both are only available through GitHub's GraphQL API, which
needs a token, so the browser can't fetch them from GitHub directly.
Instead `.github/workflows/data.yml` runs `.github/scripts/contributions.sh`
and `.github/scripts/languages.sh` once a day (and on demand from the
Actions tab) and commits the files to the `data` branch, which holds
nothing else. The page reads them from
`https://raw.githubusercontent.com/choonsiong/choonsiong.github.io/data/`,
so refreshing them touches neither `main` nor the releases. If a file can't
be loaded, its section shows a link to GitHub instead.

The workflow's own token sees public repositories only. To count private
ones as well, add a secret `DATA_TOKEN` to the repository's `data`
environment, holding a fine-grained personal access token with access to
all repositories, just the Metadata permission (read, the minimum) and an
expiry date; only runs from `main` can read it there. The page publishes
totals per language, never repository names. To produce the files locally
with `gh` and `jq` installed: `.github/scripts/contributions.sh choonsiong` and
`.github/scripts/languages.sh choonsiong` (both outputs are git-ignored,
and the page served from localhost reads them before the published ones).

The schedule needs no attention, with one caveat: GitHub pauses scheduled
workflows in a public repository after 60 days without commits and sends
an email when it does. If the calendar or the languages stop refreshing,
"Enable workflow" on the Data workflow in the Actions tab starts them
again.

`CNAME` and `.nojekyll` only matter if Pages is ever set back to deploying
from the branch: the custom domain is set in the repository's Pages settings.

## Run it locally

Any static file server works. ES modules don't load from `file://`, so open
the page over HTTP. Bind it to loopback, so the rest of your network can't
browse the checkout:

```bash
python3 -m http.server 8000 --bind 127.0.0.1
# then open http://localhost:8000
```

## Deploying and releases

Pushing to `main` deploys the site: `.github/workflows/pages.yml` publishes
the files `.github/scripts/site.sh` lists, and nothing else from the
repository. A new file the page needs has to be added to that list.

Changes reach `main` through pull requests. After each merge, `main` is
tagged with the next version: minor (`v0.1.0` → `v0.2.0`) when a `feat/`
branch was merged, otherwise patch (`v0.1.0` → `v0.1.1`). Pushing a
`vX.Y.Z` tag runs `.github/workflows/release.yml`, which publishes the
"vX.Y.Z release" GitHub release with notes generated from the merged pull
requests. It refuses tags that aren't on `main`. A release doesn't deploy
anything; the push to `main` already did.

## License

[MIT](./LICENSE)
