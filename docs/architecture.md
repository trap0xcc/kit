# Architecture

## Platform

- WoW Forever client, build 1.60.1 (71346), interface 16001: a Classic-era game
  with modern secret-value and taint rules. Lua 5.1.
- Two kinds of host: a plain addon (TrapPort), and an aura library (TrapAuras'
  `Trap - Library`, inside ForeverAuras' sandbox).

## Tooling

- `make lint` checks `lib/` and `addon/` with the debug blocks taken out
  (`tools/strip.lua`, as a project's release build does), at 140 columns (the
  trap UI bundle was written to that width); tools and tests at 120.
