# Neovim Markdown live-preview plugins — comparison against requirements

Research date: 2026-11-13. All claims cited to primary sources (plugin READMEs, source files, GitHub API).

## Requirements

1. **Mermaid/flowchart rendering** in the preview (critical)
2. **Live update** while typing (no manual refresh)
3. **Real browser tab** (not an nvim float), no dead-tab stacking, reuses/focuses the tab
4. **Self-contained**: no external server daemon to manage manually, no port conflicts on restart
5. **Maturity/maintenance** (recent activity, open bug count on core features)

## Requirements checklist

| Option | 1. Mermaid | 2. Live update | 3. Browser tab, no stacking | 4. Self-contained | 5. Maturity |
| --- | --- | --- | --- | --- | --- |
| `iamcco/markdown-preview.nvim` | ✓ (README feature list + `maid` option) | ✓ (auto-refresh as you edit) | partial (opens browser tab; tab reuse only via opt-in `mkdp_combine_preview = 1`) | ✓ (bundled prebuilt server; random port by default) | ✗ last push 2024-07-23, last release 2022, 264 open issues |
| `toppair/peek.nvim` | ✓ (`client/src/mermaid.ts` calls `mermaid.render`) | ✓ (`live update`, `update_on_change`) | ✗ default is a `webview` window, not a browser tab; with `app='browser'` each open spawns a new server + new tab, no reuse | partial (random port, but requires Deno and spawns a deno process per preview) | ✗ last push 2024-08-20, 40 open issues |
| `selimacerbas/mdkite.nvim` (ex `markdown-preview.nvim`, ex `mdkite`) | ✓✓ first-class: mermaid 11 ESM, per-block error chips, zoom/pan overlay, `.mmd` files | ✓ SSE push on `TextChanged`/`TextChangedI`/`InsertLeave`/`BufWritePost`, morphdom DOM diff | ✓ takeover mode reuses one tab and one port (8421); token-in-`sessionStorage` logic exists specifically for tab reuse | ✓ pure-Lua HTTP server (kitehost.nvim), no npm/node; stale lock auto-takeover | ✓ pushed 2026-10-22, release v2.1.0 2026-10-02, 13 open issues (mostly feature requests) |
| `brianhuster/live-preview.nvim` (current baseline) | partial (mermaid vendored + wired in template, but open bug #312 "Mermaid diagrams not rendered" and #338 "Upgrade Mermaid version") | ✓ live as you type for Markdown | partial (real browser tab; fixed default port 5500, no tab-reuse mechanism found) | ✓ pure-Lua server (but port conflicts possible — PR #371 for `port=0` still open) | ✓ pushed 2026-10-25, but 39 open issues incl. core-feature bugs |
| `OXY2DEV/markview.nvim` (noted, not padded in) | — | — | ✗ renders in an nvim buffer/split, not a browser tab → fails req 3 by design | — | active, but wrong paradigm for this use case |

## Option details

### `iamcco/markdown-preview.nvim`

- **Mermaid**: Listed as a main feature ("[Mermaid](https://github.com/knsv/mermaid)") with a `mermaid` fenced-block example, and configurable via `g:mkdp_preview_options` key `'maid': {}` ("maid: mermaid options"). Source: https://github.com/iamcco/markdown-preview.nvim/blob/master/README.md
- **Live update**: README: "Fast asynchronous updates"; refresh happens "as you edit or move the cursor" (default `mkdp_refresh_slow = 0`). Source: README (same URL).
- **Browser tab**: Opens in a real browser (`g:mkdp_browser`, `mkdp_browserfunc`). Tab reuse exists but is **opt-in**: `g:mkdp_combine_preview` ("if enable it will reuse previous opened preview window…"), default 0. Source: README. I could not verify tab-stacking behavior directly in the client code (the browser client ships prebuilt in the release tarball); flagging as unverified.
- **Self-contained**: Ships a prebuilt server (`mkdp#util#install()`) started by the plugin itself; `g:mkdp_port = ''` → "empty for random" port, so restarts don't collide. No daemon to manage manually. Source: README.
- **Maturity**: GitHub API: `pushed_at: 2024-07-23T03:45:01Z` (no commits for ~2 years as of 2026-11), latest release **v0.0.10 published 2022-05-13**, `open_issues_count: 264`. Sources: https://api.github.com/repos/iamcco/markdown-preview.nvim , https://api.github.com/repos/iamcco/markdown-preview.nvim/releases/latest
- **Verdict**: The most battle-tested feature set, but effectively unmaintained for 2+ years. A known-stale dependency.

### `toppair/peek.nvim`

- **Mermaid**: Verified in source: `client/src/mermaid.ts` imports the mermaid types, calls `mermaid.initialize({ startOnLoad: false, theme: …, flowchart: { htmlLabels: false } })` and `mermaid.render(id, definition, container)`. README lists "Mermaid diagrams" as a feature. Sources: https://github.com/toppair/peek.nvim/blob/master/client/src/mermaid.ts , https://github.com/toppair/peek.nvim/blob/master/README.md . Caveat: `flowchart.htmlLabels: false` changes flowchart label rendering vs. GitHub; open feature request #89 for diagram zoom/fullscreen (https://github.com/toppair/peek.nvim/issues/89).
- **Live update**: README: "live update", `update_on_change = true`, with throttling for large files. Source: README.
- **Browser tab**: **Default `app = 'webview'` opens a webview_deno window, not a browser tab** — fails req 3 as configured by default. With `app = 'browser'` (or a specific browser command) it uses the default browser. Source: README `app` option section. In browser mode, each `peek.open()` starts a fresh server on a fresh random port and calls `open(url)` once (https://github.com/toppair/peek.nvim/blob/master/app/src/main.ts) — so reopening stacks a new tab and closing the preview leaves the old tab dead (the server exits 2 s after the WebSocket closes; the browser tab does not). No reuse mechanism found in source.
- **Self-contained**: Server uses `Deno.serve({ port: 0, … })` → OS-assigned random port, no conflicts (https://github.com/toppair/peek.nvim/blob/master/app/src/main.ts). But it requires **Deno** at install/build time (`build = "deno task --quiet build:fast"`) and spawns a deno process per preview session. Partial.
- **Maturity**: GitHub API: `pushed_at: 2024-08-20T10:22:05Z` (no commits for ~2 years), `open_issues_count: 40`, 876 stars. Source: https://api.github.com/repos/toppair/peek.nvim
- **Verdict**: Solid design but stalled; default presentation (webview) misses the "real browser tab" requirement, and browser mode stacks tabs.

### `selimacerbas/mdkite.nvim` (formerly `markdown-preview.nvim` on the same account, before that `mermaid-playground.nvim`)

Repository renamed: `https://github.com/selimacerbas/markdown-preview.nvim` now redirects to `https://github.com/selimacerbas/mdkite.nvim` (observed via GitHub API redirect; README has an "Upgrading from markdown-preview.nvim" section confirming v2.0.0 is the rename point). Source: https://github.com/selimacerbas/mdkite.nvim/blob/main/README.md

- **Mermaid (first-class)**: README: "Mermaid diagrams render inline as interactive SVGs (click to expand, zoom, pan, export)"; per-diagram error handling (one invalid block doesn't kill the page); `.mmd`/`.mermaid` files fully supported; optional Rust renderer (`mermaid-rs-renderer`, ~400× faster). Verified in source: `assets/index.html` imports `mermaid@11` ESM from jsdelivr, has a dedicated fence renderer for `mermaid` blocks (`data-mermaid-source`, `mermaid-block` styling, fullscreen overlay with zoom/pan/export), `mermaid.initialize(...)` re-run on theme toggle, and `renderMermaidBlock()` with last-good-render fallback. Sources: https://github.com/selimacerbas/mdkite.nvim/blob/main/README.md , https://github.com/selimacerbas/mdkite.nvim/blob/main/assets/index.html
- **Live update**: README: "Instant updates via Server-Sent Events (no polling)"; `auto_refresh_events = { "InsertLeave", "TextChanged", "TextChangedI", "BufWritePost" }` with `debounce_ms = 300`; updates use morphdom DOM diffing so scroll/state survive. Sources: README; `assets/index.html` (SSE + morphdom code).
- **Browser tab behavior**: README: "The first start opens your browser. Subsequent updates reuse the same tab." Takeover mode (default) = one shared workspace, one server on fixed port 8421, one browser tab across all Neovim instances. The client even handles re-auth on tab reuse (`sessionStorage` token, referencing issue #31 in `assets/index.html`). Source: README + `assets/index.html`.
- **Self-contained**: Pure-Lua HTTP server via dependency `selimacerbas/kitehost.nvim` ("no npm, no Node.js"); stale lock file from a crash is detected and the dead server taken over automatically (README Troubleshooting: "Stale lock file"). Caveats: browser-side libraries (mermaid, markdown-it, KaTeX, highlight.js, morphdom) load from CDN — **internet access required to render**, vendoring planned in issue #27; port 8421 is fixed in takeover mode (changeable via `port` config, and the README documents the "Port conflict" remedy). Sources: README; issue #27 https://github.com/selimacerbas/mdkite.nvim/issues/27
- **Maturity**: GitHub API: `pushed_at: 2026-10-22T00:34:12Z`, latest release **v2.1.0 published 2026-10-02**, `open_issues_count: 13` (checked list: feature requests, docs, image-path edge cases — no open "mermaid doesn't render" or "doesn't update" bugs), 247 stars, requires Neovim 0.10+. Sources: https://api.github.com/repos/selimacerbas/mdkite.nvim , https://api.github.com/repos/selimacerbas/mdkite.nvim/releases/latest , https://api.github.com/repos/selimacerbas/mdkite.nvim/issues?state=open
- **Verdict**: The only option that explicitly satisfies req 1, 2, 3, and 4 as documented *and* is actively maintained.

### `brianhuster/live-preview.nvim` (current baseline)

- **Mermaid (partial)**: Mermaid is vendored and wired: `static/mermaid/mermaid.min.js` (2.5 MB) + `static/mermaid/main.js`, included in the HTML template (`lua/livepreview/template.lua` loads both), and a `tests/mermaid-test.md` exists. However there are **open core bugs**: #312 "bug: Mermaid diagrams not rendered" (https://github.com/brianhuster/live-preview.nvim/issues/312), #338 "feature: Upgrade Mermaid version." (https://github.com/brianhuster/live-preview.nvim/issues/338), and PR #378 "keep mermaid in sync with the other deps" (https://github.com/brianhuster/live-preview.nvim/pull/378). This matches the user's "buggy for markdown" impression.
- **Live update**: README: "Preview Markdown, AsciiDoc and SVG files without the need to save the file" (live as you type for Markdown). Source: README.
- **Browser tab**: Opens in a real browser tab. No tab-reuse mechanism found in README/doc/source; the README's "Important Notice" ("clear the cache of the browser after updating") hints at stale-tab pain. Also the default config pins `port = 5500` (`lua/livepreview/config.lua`), and open PR #371 "feat: support port=0 for auto-assign free port" (https://github.com/brianhuster/live-preview.nvim/pull/387 sibling list: https://github.com/brianhuster/live-preview.nvim/pull/371) shows **fixed-port restart conflicts are a known gap**. Flagging: I did not find an explicit bug report about stacked tabs; the absence of a reuse mechanism is inferred from README/doc/source absence — unverified beyond that.
- **Self-contained**: Fully — backend "fully written in Lua and Neovim's built-in functions", "No external dependencies or runtime like NodeJS or Python are required" (README). But the fixed default port (5500) means a restart can collide if the old server lingers.
- **Maturity**: Active: GitHub API `pushed_at: 2026-10-25T02:26:44Z`, 449 stars, `open_issues_count: 39`. Source: https://api.github.com/repos/brianhuster/live-preview.nvim
- **Verdict**: Active and dependency-free, but the user already finds it buggy for markdown, and the open mermaid bugs (#312, #338) plus fixed-port gap corroborate that.

### Brief note on other options

- **`OXY2DEV/markview.nvim`** — high-quality in-buffer/inline markdown (and mermaid) rendering, but it renders inside Neovim buffers/splits, not in a browser tab. Fails req 3 by design; not considered further.
- No denops-based candidate surfaced that clearly beats mdkite on all five requirements; not added to avoid padding.

## Recommendation

**`selimacerbas/mdkite.nvim`** is the best fit for all requirements:

1. **Mermaid** is its headline feature (mermaid 11, per-block error isolation, zoom/pan/export overlay, `.mmd` support, optional Rust renderer) — verified in `assets/index.html`, not just the README.
2. **Live update** via SSE + morphdom (no polling, no flicker, scroll preserved).
3. **Browser tab**: takeover mode deliberately reuses one tab and one port; the client has explicit tab-reuse/session handling.
4. **Self-contained**: pure-Lua server (kitehost.nvim), no Node/npm/Deno, stale-lock auto-recovery.
5. **Actively maintained** as of Oct 2026 with a low issue count and no open core-feature regressions.

Acceptable caveats: browser-side libraries come from CDNs (internet required; vendoring tracked in #27), takeover port is fixed at 8421 (configurable), and the project is young (~1 year, 247 stars) with a single maintainer.

**Fallback**: keep `live-preview.nvim` if staying with a very active, dependency-free plugin is preferred, but expect the documented mermaid bugs (#312, #338) to persist until those are fixed. Avoid `iamcco` and `peek` for a *new* setup — both unmaintained for ~2 years; `iamcco` is still the largest feature set (PlantUML, Chart.js, etc.) if those matter more than maintenance, and `peek` is fine if a webview window (not a browser tab) is acceptable.
