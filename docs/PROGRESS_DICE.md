# Dice cutscene
1. Reviewed 3 fps reference frames and extracted temporary audio. Traced HuntService approval, weapon markers and EggHatchCutscene.
2. Moved existing grant before HuntApproved. Approved aborts consume the target, preventing free rerolls.
3. Added procedural dice, punch, pitch ladder, pooled motion lines and shards, travel and controls.
4. Connected selection, travel, impact, auto-skip, shorter repeats and timed egg result. Added HUD and CoreGui restoration.
5. Studio MCP full hunt passed (Huge Gold chick). Camera Custom, FOV 70, WalkSpeed 16, unanchored, no LuckRush left. Moved path inside cliff after reviewing screenshots, switched to reciprocal odds, added impact streak.
6. Second Studio MCP run passed full, repeat and auto-skip hunts. Captured six stages in docs/dice. Stopped play, left Studio edits unpublished. Rojo build, Selene and StyLua passed for the changed files. See DICE_CUTSCENE.md for limitations.
7. Replaced flat dice with procedural six-sided ViewportFrame dice. Verified 75 lineup cases across 15 weapons in Studio, captured Dawn Katana live hunt and Emerald Seraph presentation preview. Existing reward probabilities retained.
