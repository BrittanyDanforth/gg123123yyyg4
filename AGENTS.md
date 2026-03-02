# AGENTS.md

## Overview

This is a **Roblox game** (BitLife-style life simulator) written entirely in **Luau** (Roblox's Lua dialect). It follows a client-server architecture with server modules under `LifeServer/` and screen/UI modules as extensionless files at the repository root.

## Cursor Cloud specific instructions

### Platform constraint

This codebase **cannot be built or run outside of Roblox Studio**. All scripts depend on Roblox engine globals (`game:GetService(...)`, `workspace`, `Players`, `ReplicatedStorage`, etc.) that do not exist outside the Roblox runtime. There is no web server, CLI entrypoint, Docker setup, or traditional build system.

### Rust toolchain gotcha

The base VM ships with an older Rust (e.g. 1.83). The latest `selene`/`stylua` depend on crates requiring Rust edition 2024, so the update script runs `rustup default stable` first. If you see `feature 'edition2024' is required` errors, ensure `rustup default stable` has been run.

### Available dev tools

The following tools are installed and available for static analysis (installed via `cargo install`; the update script keeps them current):

| Tool | Command | Purpose |
|------|---------|---------|
| **selene** | `selene LifeServer/` or `selene LifeBackend.lua` | Luau linter configured for Roblox (`selene.toml` + `roblox.yml` std lib) |
| **stylua** | `stylua --check <file>` | Luau code formatter with `--check` for CI-style validation |

### Linting

- `selene LifeServer/` — lint all server-side modules (exits 1 on warnings/errors; 0 parse errors expected)
- `selene LifeBackend.lua` — lint the main backend script (~40k lines, takes ~12s)
- Extensionless Lua files at the repo root (e.g. `ActivitiesScreen`, `LifeClient`, `Minigames`) are valid Luau but selene may not pick them up automatically without a `.lua` extension. You can lint them individually: `selene --allow-generated <filename>` or copy them to a `.lua` extension for analysis.

### Formatting

- `stylua --check LifeServer/` — check formatting across server modules
- `stylua LifeServer/` — auto-format in place
- `stylua` cannot parse `LifeBackend.lua` due to Luau numeric literal separators (`1_000_000_000`); use `stylua` only on `LifeServer/` modules

### Tests

- `bash verify_superhero_fixes.sh` — runs a grep-based verification of superhero path fixes (the only automated test in the repo)
- There are no unit test frameworks; the codebase relies on Roblox Studio playtesting

### File conventions

- `.lua` files — standard Luau source (modules under `LifeServer/Modules/`)
- Extensionless files at repo root (`ActivitiesScreen`, `LifeClient`, etc.) — Luau ModuleScript sources (screens and client code)
- `LifeServer/Modules/LifeEvents/Catalog/` — extensionless event definition files (also Luau)
- `.md` files — documentation and audit reports
- `core` — ELF core dump artifact (not part of the codebase; can be ignored)

### Key files

- `LifeBackend.lua` — main server script (~40k lines): data persistence, leaderboards, game orchestration
- `LifeClient` — main client script (~11k lines): UI and player interaction
- `LifeServer/Modules/LifeEvents/init.lua` — event engine core (~10k lines)
- `LifeServer/Modules/LifeState.lua` — player state management
