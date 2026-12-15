# Architecture

## Platform

- WoW Forever client, build 1.60.1 (71346), interface 16001: a Classic-era game
  with modern secret-value and taint rules. Lua 5.1.
- Two kinds of host: a plain addon (TrapPort), whose files share one namespace
  (`ns`) and register modules through `addon/shim.lua`; and an aura library
  (TrapAuras' `Trap - Library`), which loads each module's table itself inside
  ForeverAuras' sandbox.

## Modules

- A module is `return { name, dependencies, init }`. `init(require)` runs once,
  the first time something asks for the module, and returns its table. It gets
  nothing from its host but `require`: a host gives what the kit needs as
  modules of its own (its `brand`, its `setting-list`).
- One copy per project: each project ships its own copy of the kit, so its
  modules are its own (TrapPort's settings window and TrapAuras' are two
  windows, with two saved tables). Nothing is shared between projects in the
  game.

## Tooling

- `make lint` checks `lib/` and `addon/` with the debug blocks taken out
  (`tools/strip.lua`, as a project's release build does), at 140 columns (the
  trap UI bundle was written to that width); tools and tests at 120.
