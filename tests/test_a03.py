"""Offline QA contracts for Blade Hunt. No Studio or purchase calls."""
import json
import math
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
BOOT = {
    "server": """EmoteLockService WorldBuilderService DataService LeaderboardService
        EventService EconomyService PlotService TrainingService BiomeMonsterService
        BlizzardEventService BlizzardExchangeService HuntService IndexService QuestPassService""".split(),
    "client": """LoadingController AudioController StateController CharacterAnimationController
        VFXController LightingController BlizzardController WeaponAuraController MonsterAnimatorController
        MarketGreetingController HeldMonsterCardController HUDController TutorialController
        PlotUIController SocialUIController TrainingController HuntCutsceneController
        RobuxShopUIController ShopUIController BlizzardExchangeUIController IndexUIController
        PassUIController BackpackController SettingsUIController""".split(),
}

# Each profile is a projection. None means no saved record.
PROFILES = {
    "-1": None,
    "-2": {"SchemaVersion": 1, "Range": 80,
           "Currencies": {"Cash": 400, "Gems": 17, "EventCurrency": 9}},
}
RECEIPT = {"PlayerId": -1, "ProductId": 3748767269, "PurchaseId": "QA-OFFLINE-001"}
BONUS = 25
EXPECTED = {
    "-1": {"SchemaVersion": 2, "TutorialDone": False, "Range": 25,
           "Currencies": {"Cash": 100, "Gems": 150, "BlizzardGems": 50}},
    "-2": {"SchemaVersion": 2, "TutorialDone": True, "Range": 80,
           "Currencies": {"Cash": 400, "Gems": 17, "BlizzardGems": 9}},
}


def hunt(n):
    tiers = ["Rainbow"] * 5 + ["Gold"] * 3 if n == 8 else ["Normal"] * n
    faces = [3, 4, 5, 6, 3, 2, 3, 4] if n == 8 else [1, 2, 3, 4, 5, 6, 1][:n]
    return dict(DiceTiers=tiers, DiceFaces=faces, DiceRolls=faces.copy(),
                UseLucky=n == 0, TotalLuck=math.prod(faces) if n else 0)


def validate_grants(grants):
    # Record cash mutations only, not repeated PurchaseGranted acknowledgements.
    if grants != [(RECEIPT["PurchaseId"], RECEIPT["PlayerId"], BONUS)]:
        raise ValueError("incorrect grant count, receipt, player or amount")


def check_boot(side, names, available):
    if names != BOOT[side]:
        raise ValueError(f"{side} boot order differs: {names}")
    missing = set(names) - available
    if missing:
        raise ValueError(f"{side} missing modules: {sorted(missing)}")


class Contracts(unittest.TestCase):
    def test_boot(self):
        tree = json.loads((ROOT / "default.project.json").read_text("utf-8-sig"))["tree"]
        for side, node, folder, key in [
            ("server", tree["ServerScriptService"], "Services", "SERVICE_ORDER"),
            ("client", tree["StarterPlayer"]["StarterPlayerScripts"], "Controllers", "CONTROLLER_ORDER"),
        ]:
            with self.subTest(side=side):
                main = (ROOT / node["Main"]["$path"]).read_text("utf-8-sig")
                body = re.search(rf"local\s+{key}\s*=\s*{{([^}}]+)}}", main)[1]
                names = re.findall(r'"(\w+)"', re.sub(r"--[^\n]*", "", body))
                available = {p.stem for p in (ROOT / node[folder]["$path"]).glob("*.luau")}
                check_boot(side, names, available)

    def test_missing_module_detected(self):
        for side, names in BOOT.items():
            with self.assertRaisesRegex(ValueError, names[-1]):
                check_boot(side, names, set(names[:-1]))

    def test_profile_defaults(self):
        server = (ROOT / "src/server/Services/DataService.luau").read_text()
        balance = (ROOT / "src/replicated/Config/Balance.luau").read_text()
        new = EXPECTED["-1"]
        for source, field, value in [
            (server, "SCHEMA_VERSION", new["SchemaVersion"]),
            (server, "TutorialDone", "false"),
            (server, "Gems", new["Currencies"]["Gems"]),
            (server, "BlizzardGems", new["Currencies"]["BlizzardGems"]),
            (balance, "StartingCash", new["Currencies"]["Cash"]),
            (balance, "StartingRange", new["Range"]),
        ]:
            self.assertRegex(source, rf"\b{field}\s*=\s*{value}\b")
        self.assertEqual(PROFILES["-2"]["Currencies"]["EventCurrency"],
                         EXPECTED["-2"]["Currencies"]["BlizzardGems"])

    def test_hunt_rows(self):
        dice = (ROOT / "src/replicated/Config/Dice.luau").read_text()
        totals = [0, 1, 2, 6, 24, 120, 720, 720, 25920]
        for n, total in enumerate(totals):
            row = hunt(n)
            self.assertEqual(row["TotalLuck"], total)
            self.assertEqual(row["UseLucky"], n == 0)
            for field in ("DiceTiers", "DiceFaces", "DiceRolls"):
                self.assertEqual(len(row[field]), n)
            for tier, face, roll in zip(row["DiceTiers"], row["DiceFaces"], row["DiceRolls"]):
                section = dice.split(f'Id = "{tier}"', 1)[1].split("FaceMults", 1)
                weights, mults = [list(map(float, re.search(r"{([^}]+)}", text)[1].split(",")))
                                  for text in (section[0].split("FaceWeights")[1], section[1])]
                self.assertGreater(weights[face - 1], 0)
                self.assertEqual(mults[face - 1], roll)

    def test_receipt(self):
        catalog = (ROOT / "src/replicated/Config/RobuxShop.luau").read_text()
        self.assertRegex(catalog, r"OfflineDouble\s*=\s*\{\s*Id\s*=\s*3748767269\b")
        grant = ("QA-OFFLINE-001", -1, 25)
        validate_grants([grant])
        for wrong in ([], [grant, grant], [(grant[0], -2, 25)]):
            with self.assertRaises(ValueError):
                validate_grants(wrong)


if __name__ == "__main__":
    unittest.main(verbosity=2)
