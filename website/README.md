# Eyezen website

The marketing site for [Eyezen](https://github.com/christyjacob4/eyezen), a free menu bar app for macOS 26 that handles break reminders, guided eye exercises and private activity insights.

Built with Next.js 16 (App Router), React 19, Tailwind CSS 4, Motion and Huge Icons. Fonts are Geist and Geist Mono.

## Develop

pnpm is pinned through `packageManager` in `package.json`. If pnpm isn't installed, prefix the commands with `npx -y pnpm@12.21.0`.

```bash
pnpm install
pnpm dev      # http://localhost:3000
pnpm lint
pnpm build && pnpm start
```

Set `NEXT_PUBLIC_SITE_URL` (for example `https://eyezen.example`) in production so Open Graph URLs are absolute. On Vercel it falls back to the production domain.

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
