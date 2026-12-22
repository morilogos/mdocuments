# Privacy policy page

React SPA behind https://morilogos.github.io/mdocuments/privacy-policy.html.
`.github/workflows/pages.yml` builds it with Bun and deploys `dist/` to GitHub
Pages on every push to `main` that touches this folder; pull requests only
build it. `public/index.html` is the site root.

```sh
bun install
bun run dev        # local dev server
bun run build      # type-check and build into dist/
bun run preview    # serve the built page
```

Texts live in `src/locales/{en,ru,uz}.json` (react-i18next).
The language comes from `?lang=`, then the saved choice, then the browser.
