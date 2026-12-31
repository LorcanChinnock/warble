# Warble website

The marketing site at [warble.lorcanwashere.com](https://warble.lorcanwashere.com): a static [Astro](https://astro.build) site served by Cloudflare Workers static assets. It ships no analytics, cookies or third-party requests.

```sh
cd site
npm install
npm run dev       # http://localhost:4321
npm run build     # static site in dist/
npm run preview   # build, then serve dist/ with wrangler, _redirects and _headers included
```

- The user guide is `src/guide/`, one Markdown file per page at `/docs/<slug>/`, in file name order (`src/lib/guide.ts`). Front matter gives each page its `title`, `summary` and `group`, `aliases` lists a renamed page's old slugs, which `astro.config.mjs` redirects, and `anchors` lists old section ids whose content moved there, for old `/docs/#…` links. GitHub alerts (`> [!TIP]`, `> [!NOTE]`, `> [!WARNING]`) become callouts, numbered lists become steps, and `<kbd>` becomes a key cap. Screenshots stay in `../docs/media/`, which the repo README uses too; `/docs/` redirects to the first page. `/changelog/` renders `CHANGELOG.md`, so they never drift from the repo.
- After the build, [Pagefind](https://pagefind.app) indexes the guide's pages into `dist/pagefind/` (the `search()` hook in `astro.config.mjs`). The search box in the guide's sidebar loads that static index in the browser, so it works on the built site (`npm run preview`) but not under `npm run dev`. Pagefind runs WebAssembly, which is why the Content-Security-Policy in `public/_headers` allows `'wasm-unsafe-eval'`.
- The version shown on the site comes from `.release-please-manifest.json`, read at build time (`src/lib/release.ts`).
- The look is "Close up": a real Mac, real footage of Warble and not much else. [`DESIGN.md`](DESIGN.md) has the colours, type and rules, and [`PRODUCT.md`](../PRODUCT.md) says who the site is for. Light and dark follow the system. The font, Onest, is in `public/fonts` with its licence, since the Content-Security-Policy allows only `'self'`. The tokens are at the top of `src/styles/global.css`.
- The home page's player and clips are recordings in `src/footage`, over pictures in `src/art`. [`studio/`](studio/README.md) records and renders both.
- `npm run media` turns the 2× recordings in `docs/media` (`scrub.mp4` and `volume.mp4`) into the looping videos and posters in `public/media/` (needs ffmpeg, and `cwebp` if your ffmpeg can't write WebP). The guide plays each GIF it shows as that clip, since the clip stays sharp on a Retina screen, and the build stops if a GIF has no poster. `npm run icons` redraws the app icon from `src/art/walls/dusk.webp`, for the app, `docs/icon.png` and the favicons, `npm run og` the social cards and `npm run press` the press kit's pictures and film in `src/press` (both need Chrome and ffmpeg). Run them after changing those files and commit the output.

## Deploying

Cloudflare builds and deploys the site itself: the `warble-site` Worker has its GitHub integration (Workers Builds) watching `main`, so every push builds `site/` and deploys it, with no GitHub Actions minutes and nothing in the repository. The settings live in the Cloudflare dashboard, under the Worker's Settings › Builds:

- Root directory `site` (the build also reads `../docs/media`, `../CHANGELOG.md` and `../.release-please-manifest.json`), production branch `main`
- Build watch paths `site/*`, `docs/*` and `CHANGELOG.md`, so a change to the app alone doesn't build the site (a manual build ignores them)
- Build command `npm run build`, deploy command `npx wrangler deploy`
- Optional build variable `GITHUB_TOKEN`, a read-only token, so `src/lib/release.ts` doesn't hit GitHub's anonymous rate limit on shared build IPs

Each push that builds the site shows a "Workers Builds: warble-site" check on its commit on GitHub, which links to the build log. A merged site change is live in a minute or two, so the guide and changelog describe `main`, which can be ahead of the version people can install. The version shown comes from `.release-please-manifest.json` in the commit being built, with its date from `CHANGELOG.md`, so the build after a release PR merges shows the new version straight away. For the few minutes the release workflow takes to publish, the site can name a version that `install.sh` doesn't download yet.

`lorcanwashere.com` and `lorcanchinnock.com` must both be zones on the same Cloudflare account; a deploy creates the `warble` custom domain and DNS record on each. The old `warble.lorcanchinnock.com` stays in `wrangler.jsonc` because links in installed copies and old install commands use it. A Redirect Rule on the `lorcanchinnock.com` zone, set up in the Cloudflare dashboard, sends it to the same path on `warble.lorcanwashere.com` with a 301. To deploy by hand: `npx wrangler login`, then `npm run deploy`, which deploys your working copy and, like Cloudflare's build, keeps the last week's replaced files.
