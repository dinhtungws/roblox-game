# Hunt dice and dive

## What a roll changes

HuntService uses the existing Dice.GetPlayerDiceLineup, RollSingleDie, RollSize and RollMutation. Two starter dice and up to four additional dice multiply together. Existing luck bonuses and rounding produce TotalLuck. This affects size and mutation chances. It does not multiply cash or change species rarity, prices, stats, or drop tables. Lucky Hunt keeps its guaranteed pool rules and bypasses ordinary dice. Blizzard hunts retain their gem reward and shatter.

## Weapon dice

The server maps equipped weapon Lucky to a display row. Within each row the highest finish appears first. Each die is a six-sided procedural ViewportFrame model with a rotating camera.

| Weapon | White | Gold | Rainbow |
| --- | ---: | ---: | ---: |
| Dawn Katana | 1 | 0 | 0 |
| Moonfang Dagger | 2 | 0 | 0 |
| Gale Rapier | 1 | 1 | 0 |
| Dusk Claymore | 2 | 1 | 0 |
| Sunfire Axe | 1 | 2 | 0 |
| Tidal Cutlass | 2 | 2 | 0 |
| Frostfang | 0 | 4 | 0 |
| Rime Fangs | 0 | 5 | 0 |
| Storm Maul | 0 | 4 | 1 |
| Rift Reaver | 0 | 5 | 1 |
| Dragon Cleaver | 0 | 4 | 2 |
| Phoenix Flamberge | 0 | 5 | 2 |
| Glacial Sovereign | 0 | 4 | 3 |
| Astral Chakram | 0 | 4 | 4 |
| Emerald Seraph | 0 | 3 | 5 |

DiceTiers, DiceFaces and DiceRolls in HuntApproved describe the presentation. The original economy rolls and perks determine TotalLuck first. Surplus bonus multipliers fold into the last visible tag. The single white die shows the first rolled face and the combined total. Additional display dice reveal random factors of the existing weapon bonus. The final punch includes remaining boosts and rounding. Lucky Hunt bypasses the row.

The hatch shows the server size probabilities as reciprocal odds, rounded to one decimal below 100 and whole numbers above. Impossible tiers show zero percent.

## Authority and cleanup

The server checks the session, player position, range, animal and reservation. It records PendingResult and grants the capture or gems before sending HuntApproved. Costs, inventory and quest progress can therefore appear before the visual hit. CompleteHunt only retires the reserved target and closes the session. Abort or disconnect after approval consumes the same target. A watchdog retires abandoned approved sessions before the reservation expires. The client supplies no roll, size, mutation, weapon stats or payout.

The selection HUD offers Auto skip and Low, Med or High effects for the current session. Touch defaults to Low. The levels use 12, 24 or 40 pooled streaks and shards. Low disables impact shake. The first hunt has a 0.62 second intro, a roll lasting about 2 to 5 seconds and two second flight. Repeats use 42% of those times, with extra time for the equipped swing and reading the result. Skip remains available during playback. The existing death and character removal handlers drain the hunt maid and restore camera, subject, FOV, movement, HUD and saved CoreGui states.

## Audio

No reference audio or downloaded art is included. The recording segment peaked at -91 dB. The game uses built-in asset identifiers under `rbxasset://sounds/`.

| Cue | File under that prefix |
| --- | --- |
| DiceRoll and UIClick | clickfast.wav |
| WindWhoosh | Rocket whoosh 01.wav |
| RewardFanfare | victory.wav |
| HeroLand | bass.wav |
| EggCrack | snap.wav |
| CashRegister | electronicpingshort.wav |
| KillBurst | splat.wav |

PlayBlade uses the equipped WeaponAudio score with action_falling.ogg, volume_slider.ogg, action_jump_land.mp3, impact_explosion_03.mp3, impact_water.mp3 and action_jump.mp3 from the same prefix.

## Verification

Studio MCP desktop playtests used the portal and live animal selection remote. Full, repeat and auto-skip hunts returned to Custom camera, FOV 70, unanchored root and WalkSpeed 16 with no LuckRush overlay. Studio DataStore access was disabled. Persistence, other biomes, mobile devices, death and disconnect were not exercised. Screenshots in [dice](dice/) span multiple hunts.
