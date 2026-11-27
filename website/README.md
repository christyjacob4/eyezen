# Eyezen website

The marketing site for [Eyezen](https://github.com/christyjacob4/eyezen), a free menu bar app for macOS 26 that handles break reminders, guided eye exercises and private activity insights.

Built with Next.js 16 (App Router), React 19, Tailwind CSS 4, Motion and Huge Icons. Fonts are Geist and Geist Mono.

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

The workflow needs the repository secrets `CLOUDFLARE_API_TOKEN` (the "Edit Cloudflare Workers" token template) and `CLOUDFLARE_ACCOUNT_ID`, and the repository variable `SITE_URL`, the production URL, so Open Graph URLs are absolute. `public/_headers` sets the social image's content type and caches hashed build files.

## TypeScript 7

The project uses TypeScript 7, the native compiler, which has no JavaScript API:

- `next.config.ts` sets `experimental.useTypeScriptCli`, so `next build` type-checks with the project's `tsc`.
- typescript-eslint still needs the TypeScript 6 API. `.pnpmfile.cjs` gives the typescript-eslint packages the official `@typescript/typescript6` compatibility build, so linting keeps working while everything else uses TypeScript 7. Remove that hook once typescript-eslint supports TypeScript 7.

## Layout

- `app/`: root layout (fonts, metadata, theme script), page, icons, Open Graph image
- `components/sections/`: one file per page section
- `components/replicas/`: HTML and CSS replicas of the app UI (menu bar popover, break overlay, dashboard, Focus Card, rhythm ribbon, heatmap, eye-rest ring, insight cards). They use the sample day in `lib/sample-data.ts`.
- `components/motion/`: scroll-triggered chart motion. Charts animate with plain CSS keyframes (the `m-*` classes in `app/globals.css`) once a `<Reveal>` comes into view, so screen recorders and HTML-to-video tools can pause and seek them. Without JavaScript or with reduced motion, everything renders complete.
- `components/ui/`: shared primitives (button, accordion, icon, section blocks)
- `lib/`: site constants, exercise definitions, formatting helpers
