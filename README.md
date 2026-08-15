# Season In Tooltip

A [Fields of Mistria](https://www.fieldsofmistria.com/) mod that adds the growing/active season(s) to item tooltips for crops, bugs, and fish.

This repository is the source for the mod as installed under `mods/season_in_tooltip` it can be placed here and then you can use the [Mods of Mistria Installer](https://github.com/Garethp/Mods-of-Mistria-Installer) to install it into the game.

## What it does

When you hover an item tooltip in-game, the mod appends a row of season icons (spring/summer/fall/winter) showing when that crop, bug, or fish is available

Each category can be toggled independently via mod config (`show_on_crops`, `show_on_bugs`, `show_on_fish`), all enabled by default.

> [!Important]
> A crop/forigable/seed Season are currently pulled from the **description** of the item within the fiddle .toml, this makes them kind of **fragile** and possible issues may arise when tooltip descriptions are changed or updated.

## How it works

- Hooks `item.display_description` to cache each item's rendered description (used for crop season parsing).
- Hooks `ui.menu_opened` to detect when an item tooltip popup spawns, then decorates it by growing the tooltip and drawing season icons anchored to the bottom of the tooltip backplate.
- Results are memoized per item id to avoid repeated lookups.


## Requirements

- [Mods of Mistria Installer](https://github.com/Garethp/Mods-of-Mistria-Installer)
