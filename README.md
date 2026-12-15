# Talk template

A template for a talk: a [letterbox](https://github.com/EmilHvitfeldt/quarto-revealjs-letterbox)
reveal.js deck, set up for the slides hub (<https://slides.mitchelloharawild.com/>)
with the [`slides-hub`](https://github.com/mitchelloharawild/slides/tree/extension) extension.

## Starting a talk

1. Create the talk repo from this template (`talk-<topic>-<event>`).
2. In `index.qmd`, fill in the front matter: `pagetitle`, `date`,
   `description`, the `citation:` block (event, place, kind of talk), and
   `slides-hub: slug:`, the deck's folder on the hub. Replace `preview.png`
   with a screenshot of the title slide (it is the listing's thumbnail).
3. Add the deck to the hub once, in the hub repo:
   `python3 scripts/sync.py add mitchelloharawild/<talk repo>`.

## Writing

- `quarto preview` while writing.
- Code results are frozen (`execute: freeze: auto`) into `_freeze/`: commit
  `_freeze/` with the slides. The hub renders the deck from it and never runs
  the code.
- Files the deck uses must be **committed**: untracked files are not
  published to the hub. Link to a file from a slide (`[data](data/x.csv)`)
  to publish it for the audience; `background-iframe`, `background-video`
  and `background-image` files are picked up by the `slides-hub` filter.
  No `project.resources` is needed.
- Tracked files the deck doesn't need (large data only code reads) can be
  left out of the hub's copy with `slides-hub: exclude:` in `_quarto.yml`.

## Unsplash credits

Photo credits for Unsplash images are optional and separate:
`quarto add mitchelloharawild/quarto-unsplash-credits`, then add `unsplash-credits`
to `filters:` and put `::: {.unsplash-credits}` / `:::` on the credits slide.
Name the image files as Unsplash downloads them
(`<name>-<id>-unsplash.jpg`). The filter reads the committed `unsplash.yml`
(the cache of photo metadata; never fetches). To fill it in before every
render, add

```yaml
project:
  pre-render: _extensions/mitchelloharawild/unsplash-credits/unsplash-fetch.ts
```

and render with `UNSPLASH_ACCESS` set to your Unsplash access key; only
photos missing from `unsplash.yml` are fetched. Commit `unsplash.yml`.

## Publishing

Commit, then:

```sh
quarto run _extensions/mitchelloharawild/slides-hub/publish.ts
```

This renders and publishes to the repo's `gh-pages` branch
(`quarto publish gh-pages --no-browser`), then tells the hub with your `gh` login. If
`gh` isn't installed or signed in, the hub picks the deck up within the hour.
No workflow or secret is needed in this repo.

To update the extension: `quarto update extension mitchelloharawild/slides@extension`.

To serve a deck on the hub without listing it, set `listed: false` under
`slides-hub:`.
