# Mahoraga: Adapt to Anything (Noita mod)

A Mahoraga-inspired boss (8000 HP) waits in a temple arena at the far east edge of every Noita world. He adapts to every kind of harm (even drowning). Each adaptation heals him to full and raises his health and damage by 50%, and some of them teach him new techniques: Giant Slash, Giant Napalm, Giant Nuke, Electrocute Giant Punch, Holy Shower and World Cutting Slash. Beat him for two perks: **Adapt to Anything**, and **Summon Mahoraga**, which calls your own Mahoraga (sharing your adaptations) with a key you pick in Options > Mod settings. New in 1.3: the **Escape from Mahoraga** mode (he digs his way to you from the start of the run), the **Divine Dogs** perk (white dog, then both dogs, then Totality as they kill), and new adaptations: Omega Black Hole (curses), Earthquake (impacts), energy shields (projectiles) and swimming (drowning). New in 1.4: he adapts to every curse source and to harmful materials (lava, acid...), and to your **defenses** when his attacks stop working (projectile fields, shields, protections, invisibility, evasion), learning Magma Torrent, Phantom Step and Cursed Wheel. New in 1.5: adapting works on a 5-second wheel timer (several kinds at once), a starting-reward shrine, the Wheel of Mahoraga wand for beating him in escape mode, and the Mahoraga's Slash spell. 1.5.2 adds balance sliders in Mod settings (health and damage of the arena and escape Mahoraga, and his adaptation time). New in 2.0: the **Adaptive** style (default; Classic stays in Mod settings) where he reads whatever troubles him (any spell, material, status effect, your escape, being trapped, protected targets) and grows a specific answer from 83 hand-written adaptations or an automatic one, copies your spells into his own patterns, and never grows in health or damage; plus the **Treasure of the Eight-Handled Wheel**: his arena now holds it on a pedestal, and you throw it where you want to fight him. New in 2.1 (Adaptive style): adapting takes 1 to 6 **turns of the wheel**, each healing him 50%, and every finished adaptation brings back a small growth (x1.1 health, damage and blast radius); 40 new adaptations (123 in all) that change his body (regeneration, thorns, auras, faster attacks, more projectiles, growing, trails, reflection, homing shots, wounding hits), 4 new situations (you staying above him, your allies, your teleports, your healing) and 6 new attacks: Wheel Ray, Sky Fall, Spinning Cut, Wheel Chain, Ice Lances and Sealed Wound.

- Steam Workshop: https://steamcommunity.com/sharedfiles/filedetails/?id=3820434703
- Current version: 2.1.0
- How he works (every attack, the adaptation rules, the AI inside): [docs/HOW_MAHORAGA_WORKS.md](docs/HOW_MAHORAGA_WORKS.md)

## Layout
| Folder | What it is |
|---|---|
| `mod/mahoraga/` | The mod itself. Copy it to `Noita/mods/mahoraga` and enable it in the Mods menu. |
| `sheets/` | Data for the boss, attacks, projectiles, adaptations, perk and world. |
| `tools/gen.ps1` | Generates `mod/mahoraga/files/generated/*`, the projectile/boss XMLs, perk list and translations from `sheets/`. |
| `art/` | Aseprite sources: the Lua scripts that draw Mahoraga and the Divine Dogs, and their `.aseprite` files. |
| `tools/*.cs` | Small helpers: `luacheck` (Lua syntax check with the game's lua51.dll), `wakunpack` (unpack `data/data.wak`), `makeart` (sprites), `wincap` (window capture). |
| `sheets/texts.json` | Other texts of the mod (wand and spell names). |
| `sheets/defenses.json` | The defenses Mahoraga can adapt to when his attacks stop working, and his counter to each. |
| `sheets/dogs.json` | The Divine Dogs: stats per dog; phases and escape mode numbers are in `sheets/world.json`. |
| `workshop/` | Steam Workshop metadata (`workshop.xml`, item id, preview image). |

## Building
```powershell
powershell -ExecutionPolicy Bypass -File tools\gen.ps1
```
Build a helper (32-bit, needed for lua51.dll):
```powershell
C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe /platform:x86 /out:tools\luacheck.exe tools\luacheck.cs
tools\luacheck.exe "<Noita folder>" mod\mahoraga
```
Unpack the game's data for reference (not part of this repository):
```powershell
tools\wakunpack.exe "<Noita folder>\data\data.wak" vanilla
```

## Credits
Fan-made boss inspired by Mahoraga from *Jujutsu Kaisen* by Gege Akutami; not affiliated with the series or with Nolla Games. All sprites were drawn for this mod. Sounds and effects come from the player's own copy of Noita. Code under the MIT license (`mod/mahoraga/LICENSE.txt`).
