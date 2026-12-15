# Settings

How the kit keeps a project's settings (`lib/settings.lua`) and what the
project's `setting-list` module gives it. The window that edits them comes
later.

## Layers

A setting's value is the first one found, top to bottom:

| Layer     | Holds                            | Shared by           |
| --------- | -------------------------------- | ------------------- |
| Profile   | What the active profile sets     | Characters using it |
| Character | What this character sets         | This character      |
| Account   | What you set for every character | All characters      |
| Default   | The project's, for the character | Everyone            |

Each layer holds only the settings it sets. A project without `profiles` on its
list has the last three only.

- Profiles are account-wide and lie on top: one is made once, every character
  can use it, and what it sets beats that character's own settings. Which
  profile is active is kept per character.
- The project's own profiles (`profiles` on the list) set nothing: a default is
  given the active profile as `who.profile` and may answer for it. So they
  change only defaults, and anything set still wins. They can be emptied, not
  deleted.
- A profile can be lent for a while (`lend`): it goes on top of any lent
  already, and each gives way to the one under it when its time is up, the last
  to the profile from before them all. Picking a profile for good (`use`) ends
  every loan. Loans are kept in the saved data, so a reload or a login after the
  time is up goes back too.
- A character is known by its whole name, read from the player frame:
  `UnitName("player")` gives the first name only on WoW Forever.

## Saved data

One table, the project's saved variable (or an aura's saved data), handed to
`attach`:

```
{ account = {...}, characters = { ["First Last"] = { profile = "Name" } },
  profiles = { Name = {...} }, borrowed = {...}, window = {...},
  minimap = {...}, welcomed = true, version = "v1.2.3", applied = 1 }
```

A layer is shaped by the dotted keys: `ui.scale` is `ui = { scale = ... }`.
`place(name)` gives a table of its own in it for where something is (the window,
the minimap button, a project's panel): not a setting, and not reset with one.

## The setting list

The project's `setting-list` module returns an array of entries, in the order
the window lists them; entries of one group are adjacent.

| Field     | What it is                                                |
| --------- | --------------------------------------------------------- |
| `key`     | Where the value lives, dotted; says what it is            |
| `section` | The window's section it is listed under                   |
| `group`   | The heading it is listed under there                      |
| `name`    | Its label                                                 |
| `desc`    | What it does (shown when the label is hovered)            |
| `type`    | `toggle`, `number`, `text`, `choice`, `list` or `choices` |
| `default` | `function(who)`: the value, and optionally why            |

A default only reads `who`, never the game, so it answers the same in a test as
in the game. `who` has `class` and `race` (tokens), `level`, `faction` and
`profile`, and whatever the list's `who` adds.

On the list itself, all optional:

| Field          | What it is                                                 |
| -------------- | ---------------------------------------------------------- |
| `profiles`     | The project's own profiles; the first is a new character's |
| `firstProfile` | `function(who)`: a new character's profile instead         |
| `who`          | `function(w)`: adds the project's own fields to `who`      |
| `same`         | `function(before, after)`: whether those fields are equal  |
| `relearnOn`    | Events after which `who` is read again                     |

`who` is read again on a level-up and after each of `relearnOn`; when the level
changed, or `same` says the rest did, every watcher hears of it, as defaults may
have changed.

## Watching

`watch(name, fn)` calls `fn` after every change of a setting, a profile or a
default, one function per name. `generation` moves on with each change, so
something worked out from the settings can be kept until it does (TrapAuras'
per-aura configs).

## An installer's settings

`attach(saved, given)` takes what an installer hands over (TrapAuras' make
install, from `config.local.lua`): shaped like the saved data with an `id`,
applied once per id, known keys only; `reset` empties every layer first, and
`window` and `minimap` places are taken as given.
