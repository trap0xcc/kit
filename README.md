# TrapKit

The code the Trap projects share, so a fix or a feature made for one reaches the
others: [TrapPort] and [TrapAuras] today. It is for the WoW Forever client (Lua
5.1, interface 16001).

Nothing here is installed on its own. Each project copies the kit in at a pinned
commit and ships it inside itself.

## What is in it

- `addon/shim.lua`: lets kit modules load as plain addon files (`ns.module`,
  `ns.require`).

## Taking it into a project

Each module in `lib/` is a file that returns `{ name, dependencies, init }`. An
aura library loads them as they are. An addon lists `addon/shim.lua` first in
its TOC, and its build turns each module's first `return {` into
`local _, ns = ...` and `ns.module {`, so the file registers itself; then
`ns.require("name")` starts a module the first time it is asked for.

## Working on it

`make test` runs the tests, `make lint` runs luacheck, `make docs` formats the
Markdown. All of it runs in a Podman container without network (`make image`
builds it the first time). See `AGENTS.md` for how changes are made.

[TrapAuras]: https://github.com/trap0xcc/auras
[TrapPort]: https://github.com/trap0xcc/portals
