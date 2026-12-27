# RG's Simple Spell Groups

Collapsible expanding buttons for mutually-exclusive buffs, stances, aspects, and tracking spells in **WoW Classic Forever** — keep your action bars clean and tidy.

## Features

- **Smart class presets out of the box** (only shows spells you actually know):
  - **Hunter:** Aspects, Tracking
  - **Paladin:** Auras, Blessings
  - **Warlock:** Demons, Armors
  - **Mage:** Armors
  - **Shaman:** Weapon Imbues
  - **Druid:** Forms
  - **Priest:** Buffs
- **Expand on hover or click:** pops out real clickable spell buttons in any direction (`UP`, `DOWN`, `LEFT`, `RIGHT`) and remembers the last cast icon on the main button.
- **Custom groups:** build your own collapsible buttons for any spells you like!
- **Draggable & lockable:** arrange anywhere on screen, saved per character.

## Commands

- `/rsg` — Open Settings (**Options → AddOns → RG's Simple Suite → Simple Spell Groups**)
- `/rsg lock` | `/rsg unlock` — Lock or unlock dragging
- `/rsg new <name> <UP|DOWN|LEFT|RIGHT> <Spell 1, Spell 2, ...>` — Create a custom expanding button
- `/rsg del <name>` — Remove a group
- `/rsg reset` — Reset groups to class defaults

## Installation

1. **Recommended:** Run **RG's Addon Sync** (`rg-addon_sync`) to install and automatically keep the full **RG's Simple Suite** up to date.
2. **Manual:** Download this repository as a ZIP, rename the folder to `rg-spell_groups`, and place it inside:
   ```
   World of Warcraft\_forever_\Interface\AddOns\
   ```
3. Restart WoW (or type `/reload` in chat).

## Part of RG's Simple Suite

Lightweight, single-purpose addons by **Resting Gryphon** that collapse neatly under **Options → AddOns → RG's Simple Suite**.

## License

MIT — Copyright (c) 2026 Resting Gryphon
