# PickupAll

Windows, static checks PASS StyLua and Selene for src/server/Services/PlotService.luau. Studio pending.

MonsterPlotAction("PickupAll") returns Ok and Message. Like Pickup, this inventory operation works remotely for the caller's loaded profile only. Repeat within 0.5 s or pass an unexpected UID, tile or point to test rejection.

Test mixed inventory on two clients. Expect only caller's placed monsters returned, slots cleared, income updated on sync, no sale or egg changes. Empty plot should produce a message without writes. Check Sell All Backpack carefully as newly returned monsters become eligible.

Rollback by removing PickupAll branch, timer table and corresponding UI button. No migration.

## Winter Pass

Windows static PASS StyLua and Selene on src/replicated/Config/Quests.luau and src/server/Services/QuestPassService.luau. Studio pending. Verify Free level 1 and Premium level 3 at $1020/s grant $204 each once, change income before claim to check recalculation. At $0–2/s rounded payout is zero and claim stays available. Check Free 5 grants one Lucky Hunt and Premium 2 still grants two. Roll back both files with Pass UI. Existing claims are retained.
