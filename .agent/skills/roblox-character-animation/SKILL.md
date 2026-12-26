---
name: roblox-character-animation
description: Use for player character poses/animations: platform riding, holding items/animals, sword idle, emote lock.
---

- One AnimationController module owns the Humanoid states while special modes are active (platform, cutscene); always restore in cleanup (death, leave, skip, errors).
- Never fake motion by moving an unanchored humanoid with CFrame; weld the root to the platform and disable Freefall/Jumping states while riding.
- Upper-body poses are layers on top of locomotion (Motor6D offsets or higher-priority Action tracks), never a replacement of walk/run.
- Animation assets only play if owned by the game's creator/group; prefer procedural Motor6D poses when no owned IDs exist.
- Allowlist every AnimationId; an AnimationGuard stops anything else. Emotes (menu, /e, PlayEmote) are disabled.
- Held items: scale-fit to a max size, fixed grip offset, no clipping; test with the largest size tier.
