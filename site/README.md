# site

The source of the website at [lawh.extrode.com](https://lawh.extrode.com): a learner's guide to Lawh, not the
internal design notes under `docs/`.

| Path | Holds |
|---|---|
| `content/index.md` | The home page |
| `content/<NN>-<section>/<NN>-<page>.md` | One page each. The numbers only order the sidebar; `<section>-<page>.html` is the URL, `<section>.html` for a page named `index` |
| `assets/controls/` | Per-control pictures, cut from `docs/assets/screens/gallery-en.png` by `scripts/site-crops.sh` |
| `theme/` | `site.css`, `nav.js`, `head.js` and `fonts/`, copied from the jaunty docs site. Lawh's own CSS is the last section of `site.css` |
| `CNAME` | The Pages domain |

Build, check and preview:

```sh
bash scripts/site-build.sh      # dist/site/, then every internal link is checked
bash scripts/site-preview.sh    # the same, served at http://localhost:8000
```

Only Node is needed. `.github/workflows/pages.yml` runs the same build on each push to `main` that touches the site,
and deploys it.

Writing pages:

- Link to another page by its `.md` path; it becomes the `.html` one. A link to any other repo file becomes its GitHub
  URL. A link that does not resolve fails the build.
- Images are linked where they live (README screenshots stay in `docs/assets/screens/`) and copied into the site.
- Fence Bayān code as `swift`: GitHub highlights it, and the site labels it Bayān.
- An HTML block (a line starting with `<`, up to the next blank line) is copied as written; the home page uses it.
