# Eyezen website

The marketing site for [Eyezen](https://github.com/christyjacob4/eyezen), a free menu bar app for macOS 26 that handles break reminders, guided eye exercises and private activity insights.

Built with Next.js 16 (App Router), React 19, Tailwind CSS 4, Motion and Huge Icons. Headlines are Newsreader and text is Mona Sans; Geist and Geist Mono are the app's own, for the product screens and code.

## Develop

pnpm is pinned through `packageManager` in `package.json`. If pnpm isn't installed, prefix the commands with `npx -y pnpm@12.21.0`.

```bash
pnpm install
pnpm dev      # http://localhost:3000
pnpm lint
pnpm build    # static export to out/
pnpm start    # serves out/ with Cloudflare's local runtime, http://localhost:8787
```

The "Buy Eyezen Pro" buttons link to `NEXT_PUBLIC_EYEZEN_CHECKOUT_URL`, read at build time. Without it, `pnpm dev` uses the Dodo Payments test checkout and a production build shows the buttons as "Available soon".

## Deploy

GitHub Actions builds the site and uploads the static files to Cloudflare, which only hosts them: a Worker with no script that serves `out/` (`wrangler.jsonc`). See `.github/workflows/website.yml`.

- A push to `main` deploys to production.
- A push to any other branch deploys a Preview with a stable URL, posted on the branch's pull request. Deleting the branch deletes the Preview.

The workflow needs the repository secrets `CLOUDFLARE_API_TOKEN` (the "Edit Cloudflare Workers" token template) and `CLOUDFLARE_ACCOUNT_ID`, and the repository variable `SITE_URL`, the production URL, so Open Graph URLs are absolute. `public/_headers` caches hashed build files.

## TypeScript 7

The project uses TypeScript 7, the native compiler, which has no JavaScript API:

- `next.config.ts` sets `experimental.useTypeScriptCli`, so `next build` type-checks with the project's `tsc`.
- typescript-eslint still needs the TypeScript 6 API. `.pnpmfile.cjs` gives the typescript-eslint packages the official `@typescript/typescript6` compatibility build, so linting keeps working while everything else uses TypeScript 7. Remove that hook once typescript-eslint supports TypeScript 7.

## Look

Flat blocks of seven inks (`--ink`, `--cream`, `--sky`, `--pale`, `--leaf`, `--leaf-deep` and `--sun` in `app/globals.css`), the same in light and dark mode, and pictures made of round dots.

The pictures are drawn by the scripts in `art/`. Each object is a small 3D scene, lit and then turned into rows of dots, one character per dot, in `lib/dots/pictures/`:

```bash
node art/build.mjs                  # redraws every picture
node art/social.mjs social.html     # the picture for shared links; screenshot it at 1200 by 630 into app/opengraph-image.png
```

`components/dots/` turns rows into SVG. The hero is a canvas: `lib/dots/screens.ts` draws a scrolling screen, and `lib/dots/views.ts` turns it into the sea, fireflies and mountains in turn. With reduced motion it holds still on the sea.

## Layout

- `app/`: root layout (fonts, metadata), the homepage, `/pro`, `/research`, icons and the social image. `/brand` is a page of logo, colour and type options; nothing links to it
- `components/home/`: the nav, the footer and one file per homepage section, shared with `/pro` and `/research`
- `components/dots/`: dot pictures and their motion
- `components/replicas/`: HTML and CSS replicas of the app UI (menu bar panel, break screen, dashboard, Your Year, share sheet). They use the sample day in `lib/sample-data.ts` and the app's own text face inside `ProductScope`. `app-dots.tsx` has their charts
- `lib/calm/`: the break screens (`ideas.ts` lists them), the exercise guides and their sounds, the same as in the app. Each scene is a function of the grid and the time, and `eyezen/UI/Break/Scenes` has the same function in Swift: change one and change the other. `Config/sounds` makes the sounds
- `components/motion/`: scroll-triggered chart motion for the replicas. Charts animate with plain CSS keyframes (the `m-*` classes in `app/globals.css`) once a `<Reveal>` comes into view. Without JavaScript or with reduced motion, everything renders complete
- `lib/`: site constants, questions, studies, exercise definitions, the running demo (`use-eyezen-demo.ts`), formatting helpers
