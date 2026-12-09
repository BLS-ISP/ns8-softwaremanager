# Contributing to NS8-SoftwareManager

Thank you for contributing to **NS8-SoftwareManager**! This guide summarizes the repository layout, NethServer 8 compliance invariants, and local verification suites required before opening a Pull Request.

---

## 1. Prerequisites

- **Python 3.12+** (FastAPI backend & NS8 compliance test suites in `server/`)
- **Node.js 20+** (Vue 3 Admin SPA in `web/`, Vue 3 Software Center UI in `agent/crates/swm-center/ui/`, and Vue 2 NS8 Cockpit UI in `ui/`)
- **Rust 1.85+ (`stable`)** (Cross-platform endpoint agent & Software Center in `agent/`)
- **Podman** (or Docker) for building rootless NS8 container images (`build-images.sh`)

---

## 2. Mandatory Project Invariants

1. **Pure LF (`\n`) Line Endings:**
   All files in the repository **except** Windows PowerShell `.ps1` scripts (`.gitattributes`: `*.ps1 text eol=crlf`) must use pure Unix LF (`\n`) line endings. CRLF (`\r\n`) breaks Linux shebangs inside `imageroot/` and systemd/launchd service files and will fail CI.
2. **Embedded UI Build Order (`swm-center`):**
   `agent/crates/swm-center/build.rs` embeds `agent/crates/swm-center/ui/dist` into the `swm-center` binary at compile time. Always run `npm --prefix agent/crates/swm-center/ui run build` **before** running `cargo test` or `cargo build`.
3. **NethServer 8 Module & Cockpit UI Rules (`imageroot/` & `ui/`):**
   - Never add a custom `imageroot/actions/get-status` action (NS8 core provides it).
   - Always call `agent.dump_env()` immediately after `agent.set_env(...)` in Python action scripts.
   - Inside `ui/`, use pure NS8 `/cluster-admin/css/core.css` — never import `carbon-components.min.css`, never offset `.app-side-nav` by `top: 3rem`, keep `ui/src/assets/module_default_logo.png` (`>= 128x128` PNG emitted to `dist/img/*logo*png`), and maintain matching keys across `ui/public/i18n/{en,de}/translation.json`.

---

## 3. Running All Verification Suites Locally

Every Pull Request must pass all four verification commands cleanly:

```bash
# 1. FastAPI backend + NS8 imageroot + NS8 Cockpit UI compliance checks:
python -m pytest server/tests -v

# 2. Standalone Admin Web Console (Vitest + vue-tsc + Vite bundle):
npm --prefix web test -- --run
npm --prefix web run build

# 3. NS8 Cluster-Admin Cockpit UI (Vue 2 + emitted dist/img/*logo*png):
npm --prefix ui run build

# 4. Embedded Software Center UI + Cargo workspace unit & E2E suites:
npm --prefix agent/crates/swm-center/ui test -- --run
npm --prefix agent/crates/swm-center/ui run build
cargo test --manifest-path agent/Cargo.toml --workspace
```

---

## 4. Commit & Release Conventions

- Follow [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `test:`, `chore:`) and document user-visible changes in `CHANGELOG.md`.
- Release tags use clean Semantic Versioning (`1.2.1`) so `NethServer/ns8-apps` and `ns8-nethforge` match `repodata.json` tags and GitHub Releases 1:1.
