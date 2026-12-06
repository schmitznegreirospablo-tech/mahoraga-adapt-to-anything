# How Mahoraga Works

*Mahoraga: Adapt to Anything, a Noita mod. This guide matches version 2.1.0. Sections 2 to 5 describe the Classic adaptation style; section 9 describes the Adaptive style (the default) and the summoning treasure, and section 10 what 2.1 changed in Adaptive mode.*

This guide explains everything the boss can do. It covers how his adaptation works step by step and what happens inside the code. It is written for players and for anyone who wants to suggest changes, so no programming knowledge is needed. Technical notes are marked **Under the hood**, and you can skip them.

All numbers below are the **default values**, at **0% on every balance slider**. They are for the **arena** Mahoraga **before he has adapted to anything**. Noita runs at 60 frames per second, so 60 frames = 1 second.

---

## 1. The idea in one paragraph

Mahoraga waits in a temple at the eastern edge of the world. Every time something hurts him, he "reads" what kind of harm it was: fire, explosions, slicing, drowning, curses and so on. After a short delay, his wheel turns and he becomes **immune to that kind of harm forever**. Each turn of the wheel also:

- heals him completely;
- makes him **50% stronger**: max health ×1.5 and all damage ×1.5, compounding;
- for some kinds of harm, **teaches him a new attack**.

If his attacks keep failing because of your defenses (shields, protection perks, dodging...), he studies those too. The only way to win is to use many different kinds of damage and finish him before he has adapted to all of them.

---

## 2. His base stats

| Stat | Value |
|---|---|
| Health | 8,000 HP. In parallel worlds: +50% for each world away from the main one |
| Damage taken | 50% of every kind (like Noita's own bosses). Adapted kinds: 0% |
| Air | He can drown until he adapts to drowning |
| Contact damage | 100 HP when he touches you, about every 2/3 of a second |
| Gold on death | 2,000 |
| Reward on death | Two perks: **Adapt to Anything** and **Summon Mahoraga** |
| Phase 2 | Below 50% health: cooldowns ×0.6 and he gains Wheel Pulse |

**How strong he gets.** Every adaptation multiplies his health and damage by 1.5. There are 15 kinds of harm and 5 defenses, so his wheel can turn at most 20 times.

| Adaptations | Health and damage multiplier | Max health |
|---|---|---|
| 0 | ×1 | 8,000 |
| 1 | ×1.5 | 12,000 |
| 2 | ×2.25 | 18,000 |
| 3 | ×3.4 | 27,000 |
| 5 | ×7.6 | 60,750 |
| 10 | ×57.7 | ~461,000 |
| 20 (everything) | ×3,325 | ~26.6 million |

Phase 2 depends on his *current* health. Each adaptation heals him fully, so it can put him back into phase 1.

---

## 3. Everything he can do

### 3.1 Attacks he knows from the start

| Attack | What it does | Damage per hit | Cooldown | Range |
|---|---|---|---|---|
| **Sword of Extermination** | 3 slashes in a fan aimed at you. They fly through walls and cut the ground | 175 (slicing) each | 1.5 s | 0–260 px |
| **Crushing Leap** | Leaps at you and lands with a blast plus 8 shards thrown upward | Blast 200 (explosion). Shards 62 + 75 (melee + explosion) | 3 s | 40–220 px |
| **Unstoppable Charge** | Dashes at you, leaving 12 small blasts along the way | 50 (explosion) each | 4 s | 80–400 px |
| **Wheel Pulse** *(phase 2 only)* | 2 rings of 16 golden orbs in every direction | 62 (holy) + 37 (explosion) each | 3.3 s | 0–400 px |
| **Contact** | Touching him hurts | 100 (melee) | ~0.7 s | touch |

### 3.2 Attacks he learns by adapting

Each one unlocks the moment he adapts to the kind of harm (or the defense) in the first column.

| Unlocked by | Attack | What it does | Damage per hit | Cooldown |
|---|---|---|---|---|
| Melee | **Giant Slash** | One huge slash, 4× size, carving a tunnel through the terrain | 375 (slicing) | 5 s |
| Fire | **Giant Napalm** | Lobs a giant fireball at your position, which leaves a circle of fire | 50 (fire) + 37 (explosion), plus burning | 7 s |
| Explosions | **Giant Nuke** | Glows for 1.25 s ("RUN!"), then a huge explosion centered on himself (170 px radius) | 400 (explosion) | 15 s |
| Electricity | **Electrocute Giant Punch** | A punch in front of him: everything within 80 px is shocked and stunned | 200 (electricity) + 37 (explosion) | 4 s |
| Holy | **Holy Shower** | Holy lances fall around you for **60 seconds**, 2 every 0.2 s, while he keeps using his other attacks | 100 (holy) + 25 (explosion) each | 90 s |
| Slicing | **World Cutting Slash** | 12 waves of 3 enormous white cuts at random angles around you, over 3 s. They cut through terrain | 175 (slicing) each | 10 s |
| Curses | **Omega Black Hole** | A giant black hole hangs above his head for 10 s. It pulls things in and eats terrain | Curse damage every frame near its center (very high, around 1,000 HP per second at base strength) | 25 s |
| Heavy impacts | **Earthquake** | 6 shockwaves, one every 0.5 s. The ground cracks, and everything standing within 240 px of him is hit | 187 (impact) per wave | 11 s |
| Harmful materials | **Magma Torrent** | Lobs 3 molten rocks around you, which leave lava behind | 75 (fire) + 50 (explosion) each | 8 s |
| *Defense: your evasion* | **Phantom Step** | Vanishes and reappears just behind you, then fires 3 slashes | 87 (slicing) each (half damage) | 5 s |
| *Defense: protections* | **Cursed Wheel** | 3 rings of 12 slow purple orbs | 75 (curse) + 25 (explosion) each | 7 s |

### 3.3 Passive gifts from adaptations

| Adapted to | Gift |
|---|---|
| Projectiles | Two energy shields around him, like Skoude's |
| Drowning | Swims straight at you in water, with no drag and no currents |
| Everything else | Only the immunity, plus the usual heal and ×1.5 |

### 3.4 Counters to your defenses

| Defense he studied | What changes |
|---|---|
| Projectile fields (repulsion, slowing) | Your fields can no longer push or slow his attacks |
| Energy shields | Every attack he starts empties your shields |
| Protections and immunities | Half of every attack's damage is added again as **curse** damage, which no protection perk blocks. He also learns Cursed Wheel |
| Invisibility | Heal and ×1.5 only (see "Known gaps") |
| Your evasion | Cooldowns ×0.7 and projectiles fly 30% faster. He also learns Phantom Step |

---

## 4. How adaptation works, exactly

### 4.1 Adapting to a kind of harm

1. **You hit him.** Noita tells the mod how much damage was done and gives a label for it (see 5.2).
2. **He identifies the kind of harm.** It is one of 15 kinds: projectiles, explosions, fire, electricity, ice, slicing, melee, drilling, toxic sludge, poison, curses, holy, heavy impacts, drowning and harmful materials.
3. **He fills a "notice" bar for that kind.** Every hit adds `damage ÷ his max health` to that kind's bar. Two kinds count differently:
   - Fire arrives as many tiny burn ticks, so fire counts **×0.4**.
   - Harmful materials (lava, acid...) count **×15**, because their damage comes in very small amounts.
4. **When a bar reaches 0.5% of his max health**, he notices it. At 8,000 HP that is about 40 HP of that kind. The message *"Mahoraga's wheel begins to turn: fire..."* appears, and his wheel starts spinning.
5. **A timer starts for that kind.** Harder kinds take longer:

| Adapt time | Kinds of harm |
|---|---|
| 3 s | Melee |
| 4 s | Projectiles, slicing, heavy impacts |
| 5 s | Fire, ice, drilling |
| 6 s | Explosions, electricity, poison |
| 7 s | Toxic sludge, harmful materials |
| 8 s | Drowning |
| 10 s | Curses |
| 12 s | Holy |

6. **During the timer he still takes that damage.** This is your window. Several timers can run at the same time, so hitting him with fire and electricity together starts both.
7. **When the timer ends, he adapts**, even if you stopped hitting him with that kind:
   - That damage now does **0** to him. For drowning, he no longer needs air. For harmful materials, materials no longer hurt him.
   - **He heals to full**, and his health and damage are multiplied by 1.5.
   - If that kind unlocks an attack, he announces it: *"Mahoraga learns Giant Napalm"*.

Once a kind has started its timer or been adapted to, more hits of that kind do nothing to the process.

### 4.2 Adapting to your defenses

Sometimes he can't hurt you at all because of a defense. He notices that too:

1. **The "futility clock" starts with his first attack** after the last time he hurt you.
2. The clock **resets** whenever you lose any health, and whenever you are more than 450 px away (not really fighting).
3. He looks for the **first defense in this list** that you have and that he hasn't beaten yet. The clock must reach that defense's time:

| Order | Defense | How he knows you have it | Time |
|---|---|---|---|
| 1 | Projectile fields | Perks: Projectile Repulsion Field, Repulsion Sector, Slow Field | 8 s |
| 2 | Energy shields | Perk: Permanent Shield | 6 s |
| 3 | Protections and immunities | Any immunity perk (fire, toxic, explosion, melee, electricity, freeze), or a full immunity from Adapt to Anything | 10 s |
| 4 | Invisibility | Perk: Invisibility | 6 s |
| 5 | Your evasion | Nothing else explains it, so you must be dodging | 5 s |

4. When the time is up, he adapts to that defense: a wheel turn (heal and ×1.5) and the counter from section 3.4.

Only the enemy Mahoraga does this. Your summoned Mahoraga does not adapt to defenses.

### 4.3 A worked example

You open with a fire wand:

- After about 100 HP of fire (fire counts ×0.4, so 40 ÷ 0.4), the message *"Mahoraga's wheel begins to turn: fire..."* appears.
- You keep burning him for 5 more seconds.
- Then the wheel turns. He becomes immune to fire, heals to 12,000 HP and hits 1.5× harder. He announces *"Mahoraga learns Giant Napalm"*.
- You switch to explosives. Around 60 HP of explosions later his wheel spins again, and after 6 s he becomes immune to explosions, heals to 18,000 HP and learns Giant Nuke.

**The lesson:** each kind of damage gives you a few seconds of real damage. Prepare many kinds and switch between them.

---

## 5. How it works inside (simplified)

### 5.1 The pieces

In Noita, every creature is an **entity**. An entity is a bag of **components**, small blocks of data and behavior. Mahoraga's main parts are:

| Part | Job |
|---|---|
| **Health component** (DamageModelComponent) | His health, and a damage multiplier for each kind of harm (0.5 at the start, 0 when adapted) |
| **Vanilla walking AI** (AnimalAIComponent) | Walking, jumping and his touch damage, using Noita's own creature brain |
| **`boss_ai.lua`** | His real brain. It runs **every frame**: attacks, adaptation timers, defense watching, escape chasing, swimming, the balance sliders |
| **`boss_damage.lua`** | Runs **every time he is hurt**. It reads the hit and fills the notice bars |
| **`boss_death.lua`** | Runs **when he dies**: rewards, gold, ending the escape chase |
| **Memory slots** (VariableStorageComponent) | Small named numbers stored on him, such as `adapted_fire = 1`, `adapt_count = 3` or `adapt_at_holy = <frame>`. They are saved with the game, so a save/load doesn't reset his progress |

All the numbers in this guide live in **data sheets** (`sheets/*.json`): one row per attack, projectile, kind of harm, defense and so on. A generator script (`tools/gen.ps1`) turns the sheets into the game files. **Most balance changes are just a number in a sheet.**

### 5.2 How he "reads" a hit

When something damages him, Noita calls `boss_damage.lua` with the amount, a **message** describing the damage, and sometimes the **projectile** that caused it. He decides the kind of harm in this order:

1. **The message.** Usually it is a label like `$damage_fire` or `$damage_explosion`, which maps straight to a kind.
2. **Aliases.** Some damage sources use their own label instead. Most curse sources do (the Sun, the Dark Sun, the Omega Black Hole, the Holy Mountain curse...). A list of aliases maps them to the right kind.
3. **Materials.** Labels that start with `$mat_` (a material's name) mean harmful materials.
4. **The projectile.** If the label is unknown, he looks at the projectile that hit him. He takes its **strongest** damage type: plain projectile damage, fire, slicing and so on.
5. **The last resort.** He checks whether the game dealt him material damage or physics-impact damage this very frame.
6. **If nothing matches**, the hit is ignored for adaptation, and the game log records it as `[mahoraga] unknown damage message`. This makes new cases easy to find and add.

Damage he deals to himself is ignored, except drowning.

### 5.3 How he decides what to do (every frame)

1. **Wheel animation.** The wheel above his head spins while any adaptation timer is running.
2. **Timers.** Any adaptation timer that has finished is applied (section 4.1, step 7).
3. **Balance sliders.** If you moved a slider in Mod settings, his health is rescaled (he keeps the same health percentage) and his touch damage is updated.
4. **Phase.** Is he below 50% health?
5. **Target.** The enemy Mahoraga targets the player. A summoned Mahoraga targets the nearest enemy within 450 px. With no enemy around it teleports back to you if it is far away.
6. **Escape chase.** In escape mode, if he is far from you, he runs straight at you, digging through everything (section 6).
7. **Swimming.** If he has adapted to drowning and he is in liquid, he swims straight at his target.
8. **Defense watch.** He updates the futility clock (section 4.2).
9. **Holy Shower.** If it is active, he drops this frame's lances.
10. **Attack choice.** Three times per second he picks an attack, and **every** condition must be true:
    - it is unlocked;
    - it is allowed in his current phase;
    - you are within its range;
    - its cooldown is over;
    - you are within 450 px.

    He picks **randomly** among the attacks that pass. There is no favorite move.
11. **Attack execution.** He switches off the vanilla walking AI, faces you and plays a **wind-up**. The wind-up is the telegraph: he stands still with the sword pulled back, and big attacks show a warning text. Then the attack's **behavior** runs:

| Behavior | Used by | Meaning |
|---|---|---|
| fan_at_target | Sword of Extermination, Giant Slash | Projectiles in a fan aimed at where you stood when he started |
| leap_then_blast | Crushing Leap | Jumps toward you, and on landing makes a blast plus a fan of shards |
| dash_digging | Unstoppable Charge | Fast dash in your direction, leaving blasts |
| ring | Wheel Pulse, Cursed Wheel | Rings of projectiles in every direction |
| lob_at_target | Giant Napalm, Magma Torrent | Throws in an arc that lands on your position |
| blast_at_self | Giant Nuke, Electrocute Giant Punch | A blast on himself or just in front of him |
| rain | Holy Shower | Starts a long rain that runs in the background |
| cut_storm | World Cutting Slash | Waves of huge cuts at random angles around you |
| hold_above | Omega Black Hole | A still black hole above his head |
| earthquake | Earthquake | Shockwaves hitting everything on the ground near him |
| blink_strike | Phantom Step | Teleports behind you and fires |

12. When the attack ends, the vanilla AI is switched back on, so he walks and jumps toward you again.

**Damage formula.** Every hit he deals = the sheet value × 25 (Noita's internal unit) × 5 (`damage_scale`) × 1.5 per adaptation × the escape factor (if he is the chaser) × the damage slider.

Attacks aim at **where you were when the wind-up started**. Moving during his wind-up is how you dodge.

### 5.4 Adapting, in code terms

- **Noticing:** `boss_damage.lua` adds to `progress_<kind>`. When it reaches the threshold, it calls `mh_start_adapt_timer`, which stores `adapt_at_<kind> = now + adapt time`.
- **Adapting:** every frame, `mh_tick_adapt_timers` checks those times. When one has passed, `mh_apply_adaptation` runs. It:
  - sets that kind's damage multiplier to 0 (or switches off air / material damage);
  - gives the passive gift;
  - calls `mh_wheel_turn` (+1 adaptation, full heal, ×1.5 health, damage recalculated);
  - announces any newly unlocked attack.
- **Unlocking attacks** needs no extra code. Each attack in the sheet has an `unlock` column (for example `fire` or `defense:evasion`), and the attack chooser only allows it once he has adapted to that.

---

## 6. Escape from Mahoraga (game mode)

This is an option in Mod settings, for new games:

- **The chase.** When the run begins, Mahoraga leaves his arena and digs toward you. He reaches you in about **10 minutes** (an invisible point moving toward you). Every 30 s a message tells you how far away he is.
- **When he finds you.** He appears about 600 px away, bursting out of the ground. When he is far away he runs straight at you through any terrain. Within 300 px he fights normally.
- **The chaser's stats.** He has **25%** of the usual health and damage, and he takes **150%** damage of every kind instead of 50%. He still adapts normally.
- **Killing him** ends the chase. You get 2,000 gold and the **Wheel of Mahoraga** wand:
  - never shuffles;
  - −0.1 s cast delay, 0.1 s recharge;
  - 500 mana that recharges at 200 per second;
  - 8 slots, holding Formation - Trifurcated and three Mahoraga's Slash.
- **After the chase.** He then waits in his arena at full strength, with the usual perk rewards.
- **Perks.** The Divine Dogs perk is in the normal perk pool in this mode.

---

## 7. The rewards (what Mahoraga gives the player)

### Adapt to Anything (perk)

You adapt like he does, in steps:

- **Starting a step.** Any hit of a kind you haven't fully adapted to starts that kind's timer, with the same times as his.
- **Step 1:** that damage ×0.5. The first step of each new kind also gives **+50% max health and +50% damage** on everything you shoot (compounding).
- **Step 2:** ×0.25.
- **Step 3:** immune.
- **Drowning** steps lower the damage and give you bigger lungs; the last step means you no longer need air.
- **Harmful materials** steps lower all material damage; the last step makes materials harmless.
- Your perk is **not** affected by the adaptation time slider.

### Summon Mahoraga (perk)

- **Calling him.** Press your key (default **G**) to call your own Mahoraga. Press it again to send him away.
- **What he fights.** Everything except you, your other summons and the Divine Dogs. His blasts can't hurt you, and he won't throw Giant Napalm while you're inside its fire.
- **His adaptations.** He **copies your adaptations**: every kind you have taken at least one step in becomes a full adaptation for him, with the heal, ×1.5 and the attacks it unlocks. He can also adapt on his own when hit.
- **Following you.** He teleports back to you if he is more than 260 px away with nothing to fight.

---

## 8. Other parts of the mod

### Divine Dogs (perk, key H)

- **Phase 1:** a white dog that bites and dashes to claw enemies.
- **Phase 2:** after 25 kills (or any boss kill), the black dog joins, and both have double health and bite damage.
- **Phase 3:** after another 25 kills, they merge into **Totality**, one big dog with 5× the base stats.
- **When they die:** 30 s before you can call them again.

### Starting reward shrine

This is on by default and works in any mode. Every new run starts inside a small fool's-gold shrine. Pick **one** of three rewards; the other two and the shrine disappear:

- **A wand:** tier 3 that never shuffles, or half the time a tier 4 that shuffles.
- **A random useful perk:** one of the six immunities, Tinker With Wands Everywhere, Wand Experimenter, All-Seeing Eye or Permanent Shield.
- **The Divine Dogs perk.**

### Mahoraga's Slash (spell)

A white slash that cuts through the ground. It comes in his wand, and rarely appears in shops and chests.

### Mod settings

| Setting | Effect |
|---|---|
| Summon Mahoraga key / Divine Dogs key | Click, then press any key |
| Escape from Mahoraga | The game mode above (new games) |
| Starting reward | The shrine (new games) |
| **Balance:** Arena health / Arena damage | −80% to +200%. Applies right away, even mid-fight |
| **Balance:** Escape health / Escape damage | −80% to +200%, on top of the chaser's 25% |
| **Balance:** Adaptation time | −90% to +200%. Changes every adapt time above (enemy and summoned Mahoraga, not your perk) |

---

## 9. Version 2.0: Adaptive mode and the summoning treasure

**Adaptation style** (Mod settings, new games). **Adaptive (2.0)** is the default. **Classic (1.x)** is everything sections 2 to 5 describe. Saves started before 2.0 stay Classic.

### What changes in Adaptive mode

**He adapts to anything that troubles him**, not to a fixed list. The most specific answer wins.

| What he notices | Examples |
|---|---|
| A spell | Spark Bolt: a pushing aura grows and small bolts curve away. Arrows: he learns to close the distance |
| A material | Lava: he wades through it and learns Magma Torrent. Acid, poison, toxic gas, cursed rock... |
| A kind of damage | Fire: immune, learns Giant Napalm (the same attack unlocks as in Classic) |
| A status effect | Confusion (Flummoxium), charm, polymorph, teleportation, freezing, slowness, blindness, and any effect from other mods |
| A situation | You flee fast: he steps through space to you and learns Phantom Step. He is trapped: he digs out, can't be knocked back, learns Giant Slash. His target can't be hurt: his blade strips Protection from All, he learns Cursed Wheel |
| Your defenses | As in Classic, each with a real answer |

**How the answers work**
- **The list:** 83 hand-written adaptations (123 since 2.1, section 10). Anything else gets an automatic answer: immunity to that kind of damage or that effect.
- **What the answers are made of:** immunities, perks the game lets monsters have, body changes (speed, jumps, gills, weight, digging), attack changes and new attacks.
- **No growth in 2.0:** no ×1.5, so his health and damage never grew. Every adaptation heals him fully. His answers are the danger. (2.1 brings back a small ×1.1, section 10.)
- **He copies your spells.** A spell of yours that made him adapt joins his arsenal, but he never fires it back as it came:
  - in a fan, a ring, a rain from above, or after blinking behind you;
  - up to 6 spells;
  - world-ending spells, teleports, polymorph and summons are never copied.
- **Timing:** he notices a harm at 0.5% of his max health of it, then the wheel turns. In 2.0 he waited the adapt time of its row; since 2.1 it is a number of turns that heal him (section 10). The Adaptation time slider still applies.
- **Your Adapt to Anything perk:**
  - immune at once when the timer ends, with no 50/25% steps;
  - no +50% power;
  - your summoned Mahoraga copies your adaptations.

### The summoning treasure (both styles)

- **The arena:** it no longer wakes Mahoraga. Walk in and a pedestal holds the **Treasure of the Eight-Handled Wheel**.
- **Summoning him:** throw it where you want to fight. A moment later Mahoraga appears there.
- **Rewards:** perks and gold drop where he dies.
- **How many:** one treasure per arena. A parallel world's treasure summons a stronger Mahoraga.
- **Escape mode:** unchanged, except that when the chaser dies, the pedestal appears in the arena.

### Where to change Adaptive mode

| To change... | Edit |
|---|---|
| The adaptations (keys, messages, pieces, times) | `sheets/adaptations_v2.json` |
| Detection numbers, copy rules, ignored effects | `sheets/world.json` (rows starting with `v2_`) |
| The logic | `mod/mahoraga/files/scripts/v2/` (keys, adapt, pieces, perceive) |

---

## 10. Version 2.1: the wheel turns (Adaptive mode)

Everything here is Adaptive mode only. Classic is unchanged.

### Adapting in turns of the wheel

- **Turns:** each adaptation needs **1 to 6 turns** of the wheel. Harder things need more. The wheel turns once every **2 seconds**, and the Adaptation time slider scales that.
- **Each turn but the last:**
  - the wheel's sound plays;
  - you see "Mahoraga's wheel turns (2/4): fire...";
  - **he heals 50% of his max health**, never above the max.
- **The last turn:** he adapts and heals fully, as before.
- **One at a time:** while the wheel turns for one problem, he ignores new ones. A problem that keeps happening is noticed again once the wheel is free.
- **Your Adapt to Anything:** your wheel turns the same way, but your turns don't heal you.
- **Conversion from 2.0:** the old times became turns, one every 2 s. A 5 s adaptation is now 3 turns.

### Growth is back, but small

Each finished adaptation gives him **×1.1 health, ×1.1 damage and ×1.1 blast radius** for all his attacks, spells he copied included. 10 adaptations make about ×2.6; 20 make about ×6.7. Your summoned Mahoraga grows the same way.

### New changes to his body

| Change | What it does |
|---|---|
| Regeneration | Heals a share of his max health every second (at most 2%/s) |
| Thorns | Sends part of the damage he takes back to whoever caused it (at most 50%) |
| Auras | Fire, frost, lightning or poison around him (50 px); each kind once |
| Faster attacks | Shorter waits between attacks (never under half) |
| More projectiles | Fans and rings gain projectiles (at most +4) |
| Growing | He gets bigger (at most ×1.6) |
| Trails | Leaves a material where he walks (fire, gas...) |
| Reflection | Chance to send nearby projectiles back (at most 60%) |
| Homing | His projectiles follow their target |
| Wounding hits | His hits carry a status effect (wet, poison) |

Your summoned Mahoraga never turns auras, thorns or wounding hits on you, and leaves no trails.

### 40 new adaptations (123 in all)

- **21 spells:**
  - magic missiles, large missiles, concentrated light, thunder;
  - flamethrower, firebombs, nukes, pipe bombs, mines;
  - spitter bolts, buckshot, spiral shots, omega saw blades, holy lances, bouncing orbs;
  - blood tentacles, glitter bombs, bubbles, giant black holes, fire swarms, wasps.
- **7 status effects:** burning, inner fire, inner ice, levitation, berserk, being soaked, gas.
- **8 materials:** freezing vapour, toxic gas, toxic ice and glass, acid glass, toxic gold, cursed green rock, healing gas.
- **4 situations:**

| Situation | When | His answer |
|---|---|---|
| You stay above him | More than 80 px above him for 4 s | Learns Sky Fall, jumps higher |
| Your allies | Something other than you hurts him | Learns Spinning Cut, grows thorns |
| You teleport | You jump more than 120 px at once, 3 times in 20 s | Learns Wheel Chain, steps through space after you |
| You heal | Your health rises by 5% of its max, 3 times in 30 s | Learns Sealed Wound, regenerates |

### 6 new attacks

| Attack | Learned from | What it does |
|---|---|---|
| Wheel Ray | lasers, concentrated light | A beam of light from his hand sweeps 90° across where you stood |
| Sky Fall | you staying above him | He leaps into the sky (or steps through space under a low ceiling) and crashes down on you with a blast |
| Spinning Cut | your allies | Blades whirl around him on two rings |
| Wheel Chain | your teleports | A hook on a golden chain flies at you and drags you to him |
| Ice Lances | ice, iceballs | Lances of ice burst from the floor in a line toward you, freezing for a moment |
| Sealed Wound | your healing | A close blow that leaves a curse seal: you can't heal for 8 s |

### Where to change 2.1

| To change... | Edit |
|---|---|
| Turns per adaptation | `spins` column of `sheets/adaptations_v2.json` |
| Seconds per turn, heal per turn | `sheets/world.json`: `v2_spin_seconds`, `v2_spin_heal` |
| Growth per adaptation | `sheets/boss.json`: `v2_hp_mult`, `v2_damage_mult`, `v2_radius_mult` |
| Caps, aura reach, situations | `sheets/world.json`: `v2_cap_*`, `v2_aura_radius`, `v2_above_*`, `v2_teleport_*`, `v2_heal_*` |
| The new attacks | `sheets/attacks.json` and `sheets/projectiles.json` |
| The body changes (code) | `mod/mahoraga/files/scripts/v2/body.lua` |

---

## 11. Known gaps and open questions (good topics for feedback)

- **Invisibility counter.** The sheet says *"He no longer needs to see you"*. In practice his own attacks always aim at your real position, so invisibility never stopped them. Adapting to it only gives the heal and ×1.5. Should it give something unique?
- **Phase 2 resets.** Every adaptation heals him fully, so he often drops back to phase 1.
- **Growth curve.** ×1.5 per adaptation compounds fast: about ×58 after 10. Is that too punishing, or the point of the fight?
- **Random attack choice.** He doesn't favor attacks that suit the situation. Should he prefer, for example, Earthquake when you stand on the ground?
- **Kinds without a new attack.** Ice, drilling, toxic sludge and poison give only immunity. Ideas for attacks they could unlock are welcome.
- **The Omega Black Hole** is extremely strong up close. It is meant as a "get away from him" moment.
- **Unknown damage labels.** If you find damage he doesn't adapt to, it is probably an unknown label. The game log line `[mahoraga] unknown damage message: ...` names it.

### Where to change things

| To change... | Edit |
|---|---|
| Attack damage, size, speed | `sheets/projectiles.json` |
| Attack cooldowns, ranges, unlocks, wind-up | `sheets/attacks.json` |
| Adaptation times, thresholds, aliases | `sheets/adaptation.json` |
| Defense order, times, counters | `sheets/defenses.json` |
| Health, damage scale, growth per adaptation | `sheets/boss.json` |
| Escape mode, dogs, shrine numbers | `sheets/world.json`, `sheets/dogs.json` |
| Behavior logic | `mod/mahoraga/files/scripts/boss_ai.lua` and `common.lua` |

Fan-made, inspired by Jujutsu Kaisen by Gege Akutami. Not affiliated with the series or with Nolla Games.
