# TrapKit

The code the Trap projects share, so a fix or a feature made for one reaches the
others: [TrapPort] and [TrapAuras] today. It is for the WoW Forever client (Lua
5.1, interface 16001).

Nothing here is installed on its own. Each project copies the kit in at a pinned
commit and ships it inside itself.

## What is in it

Nothing yet: the tooling comes first.

## Working on it

`make test` runs the tests, `make lint` runs luacheck, `make docs` formats the
Markdown. All of it runs in a Podman container without network (`make image`
builds it the first time). See `AGENTS.md` for how changes are made.

[TrapAuras]: https://github.com/trap0xcc/auras
[TrapPort]: https://github.com/trap0xcc/portals
