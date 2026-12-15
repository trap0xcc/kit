# TrapKit: guidance for agents

TrapKit is the Lua code the Trap projects share: TrapPort (an addon that sells
mage portals) and TrapAuras (a pack of auras for ForeverAuras), and those to
come. It runs on the WoW Forever client (Lua 5.1). What it offers and how a
project takes it in is in `README.md`; how it is built and where it departs from
the platform is in `docs/architecture.md`.

- Keep it simple: plain Lua tables, the Makefile only orchestrates Podman,
  existing platform APIs. No framework, package manager or code for hypothetical
  edge cases. Do not invent game or library APIs; when one does not behave as
  needed, take the simplest safe alternative and record the deviation in
  `docs/architecture.md`.
- Kit code knows no project. A name, a colour, a chat line or a setting of one
  project comes from that project (its `brand` and `setting-list` modules, or a
  hook it sets); a feature only one project needs stays in that project.
- Every module in `lib/` is
  `return { name =, dependencies =, init = function(require) ... end }`, so it
  loads both as an addon file (through `addon/shim.lua`) and in an aura's
  library. A module never reaches for its host (an addon's `ns`, an aura's
  `aura_env`).
- Never run anything against live game data. Projects copy the kit in at a
  pinned commit (`vendor/trapkit/`); a change reaches a player only when a
  project takes it in, in a commit of its own.
- Tooling runs in rootless Podman without network (`make image` once). Make
  never loads `.env` files; the environment comes from direnv and a gitignored
  `.env.local`.
- Work on branches named for what they change with a number prefix for review
  order (`10-tooling`), started from `rebase-target`. Only the owner moves
  `rebase-target` (they land with `dvm`). Keep every branch ready for
  `git merge --ff-only`: rebased, history rewritten into clean logical commits,
  no backup branches.
- Commits follow the Linux kernel's style: subject `area: imperative summary`
  (about 60 characters, no full stop); body at 72 columns saying what was wrong
  or missing and why this fixes it, then what stays unverified in the client
  when it lands. No Co-Authored-By trailer. Each commit passes `make test` and
  `make lint` on its own and carries its docs.
- Before every commit: stage by name, read `git diff --cached`, then commit.
  Never `git add -A`.
- Tests are Lua with mocks of the game API (`tests/mock.lua`, which projects
  copy in too); extend the mocks. Say which you have: source review, mocks or
  verification in the client (in which project).
- Shipped code passes `make lint` (luacheck): no unused locals or arguments once
  debug code is out. Do not add `-- luacheck:` comments. A global the code reads
  or writes is listed in `tools/lint-globals.lua`, added on purpose after
  checking it exists in the client.
- Debug-only code goes between `--@debug@` and `--@end-debug@` lines; a
  project's release build removes it. Every click handler logs its press first,
  in such a block.
- A setting a player can change lives in the project's one settings list, named
  for what it is, with a default that is a function of the character and calls
  no game function.
- Markdown: 80 columns, link targets as reference definitions at the bottom,
  short table cells. Run `make docs` after editing any `.md` file.
- Network access for this VM: append `HOST<TAB>reason` to
  `/tmp/devvm-allow-requests` and ask the owner to run `dvm allow`.
