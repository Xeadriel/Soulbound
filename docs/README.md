# Soulbound — project docs

Soulbound is a two-player co-op, top-down action adventure in the style of the 2D Zelda games, made in Godot 4.4 (GDScript). Two hunters of the Hunter Order clear dungeons full of Severed, the monsters that the dead become in a world without a god of death.

## Contents

See [co-op networking](architecture/networking.md) and [checkpoint saves](design/saving.md) for the online branch.

| File | What's in it |
|---|---|
| [story.md](story.md) | World, lore, the Severed (the rare human-like Severed, soul personalities), the chalice, the Hunter Order, ending ideas |
| [design/players.md](design/players.md) | The two player characters, combat, blocking, controls, sprite sheet layout |
| [design/enemies.md](design/enemies.md) | Regular enemies: goblin, goblin wizard, elite wizard, ideas |
| [design/bosses.md](design/bosses.md) | Miniboss (Death High Priest) and the end boss draft |
| [design/items.md](design/items.md) | Whip, bottle, chalice and the item idea pool |
| [design/death-world.md](design/death-world.md) | Linear death-god temple, deeper spawns with successive deaths, chalice-driven enemy scaling and optional quests |
| [design/death-temple.md](design/death-temple.md) | Linear temple sketch and authored 36-room rebuild: distinct architectural spaces, at least five-times floor area and depth previews |
| [design/death-temple-room-guide.md](design/death-temple-room-guide.md) | Room-by-room design intent, dimensions, spatial sections and rendered examples |
| [design/dungeon-1.md](design/dungeon-1.md) | The first dungeon (jungle goblin dungeon / tutorial) |
| [design/ui.md](design/ui.md) | Pause menu, inventory, quick slots, dungeon map |
| [open-questions.md](open-questions.md) | Everything still undecided, in one place |
| [lighting-toolkit.md](lighting-toolkit.md) | Indoor masks, reusable light presets, automatic shadows, placement and rendering limits |
| [archive/old-concepts-de.md](archive/old-concepts-de.md) | Earlier, abandoned game concepts (German) |

Concept sketches are in [images/](images/).

## World scene structure

**Status:** Decided

The game uses one persistent world map. Buildings, dungeons and other areas occupy different positions in that world; travelling between them moves the existing hunters and snaps their shared camera instead of replacing the world scene. Jungle and death-temple tiles are painted in the **same existing `TileMap` node** in [World.tscn](../Scenes/World/Maps/World.tscn), with one shared navigation region. The `DeathTemple` branch holds supporting rooms, doors, NPC, spawn markers and encounter logic; it has no separate tilemap and no runtime dependency on `DeathTemple.tscn`. Separate map scenes can remain authoring sources or isolated prototypes. Automatic death/revival travel and future area destinations remain separate work.

## Sprite frame standard

**Status:** Decided

All sprites in the game use **64 × 64 pixel cells**. This applies project-wide, including players, enemies, bosses, world objects, items, effects, and UI sprites. Static sprites use one cell; sprite sheets use a 64 × 64 grid, with each animation frame occupying one cell. Frame dimensions describe the source artwork; scene scale determines its displayed size.

New and reworked artwork must follow this standard. Existing assets with different cell dimensions need migration. The players' current 128 × 128 cells are one such outstanding migration; their current implementation is described in [players.md](design/players.md#sprite-sheet). This documentation decision does not resize existing assets by itself.

## How to write these docs

- **Status tags.** Every section says how settled it is:
  - **Decided**: agreed on; build it this way.
  - **Draft**: a worked-out proposal, still up for discussion.
  - **Idea**: brainstorming, nothing agreed.
  - **Open**: a question that needs a decision (also listed in [open-questions.md](open-questions.md)).
- **"Built" notes** say what already exists in the game, with links to the code. When design and code disagree, the note says so.
- **Use the names from the code** in backticks (`MiniBossDeathHighPriest`, `GameSession`), so design and code are easy to match.
- **Write it out.** Sketches are welcome, but the important content should also be in text (or a Mermaid diagram), so it is searchable and editable.
- **Keep ideas apart from decisions.** Brainstorm lists stay in their own sections; when something gets decided, move it and note why in one line.

These docs replace the old Word/text files in `Misc/` (`design.docx`, `Design.txt`, `Theme & Story.docx`, `Hauptidee - OLD.docx`). Their content was moved here as-is, only reorganized; the originals are in the git history.
