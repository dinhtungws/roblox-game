--!strict

-- Centralized strict types for Slash for Monster.

export type RarityId =
	"Common"
	| "Uncommon"
	| "Rare"
	| "Epic"
	| "Legendary"
	| "Mythic"
	| "Secret"
	| "Ascendant"
	| "Divine"
	| "Celestial"
	| "Eternal"
	| "Sovereign"
	| "Mystery"

export type SizeTierId = "Normal" | "Big" | "Large" | "Huge" | "Gigantic" | "Massive" | "Colossal" | "Titanic"

export type MutationId = "Normal" | "Silver" | "Gold" | "Frost" | "Blizzard" | "Luminous" | "Rainbow" | "Ruby"

export type DiceTier = "Normal" | "Gold" | "Rainbow" | "Void" | "Glitch"

export type ArchetypeId = "Bird" | "Quadruped" | "Tall" | "Heavy" | "Reptile" | "Mecha" | "Alien" | "Boss"

export type RarityConfig = {
	Id: RarityId,
	DisplayName: string,
	Order: number,
	ValueMult: number,
	PrimaryColor: Color3,
	DarkColor: Color3,
	LightColor: Color3,
	TextColor: Color3,
	RayColor: Color3,
	OddsLabel: string,
}

export type SizeTierConfig = {
	Id: SizeTierId,
	DisplayName: string,
	Order: number,
	ModelScale: number,
	FootprintRadius: number,
	HasGlowRing: boolean,
	IncomeMult: number,
	ValueMult: number,
	BaseOddsDenom: number,
	MinLuckScore: number,
	Color: Color3,
	FlashColor: Color3,
}

export type MutationConfig = {
	Id: MutationId,
	DisplayName: string,
	IncomeMult: number,
	ValueMult: number,
	Color: Color3,
	SecondaryColor: Color3?,
}

export type VfxShapeId = "Crescent" | "Leaf" | "Wind" | "Fire" | "Ice" | "Void" | "Lightning" | "Rainbow"
export type VfxIdleStyleId =
	"None"
	| "Embers"
	| "IceCrystals"
	| "WindSwirls"
	| "LeafPetals"
	| "ElectricSparks"
	| "VoidSmoke"
	| "PhoenixFeathers"
	| "SunGlints"

export type WeaponVfxEffectId =
	"WoodenDust"
	| "IronSparks"
	| "GaleWind"
	| "SunfireFlame"
	| "FrostShard"
	| "RimeCross"
	| "VoltageBolt"
	| "VoidTear"
	| "PhoenixFeather"
	| "SeraphLight"
	| "Glacier"
	| "DuskPulse"
	| "TidalBloom"
	| "DragonFlare"
	| "AstralOrbit"

export type WeaponTrailStyleId =
	"Clean"
	| "Metallic"
	| "Airy"
	| "Heat"
	| "Ice"
	| "Vine"
	| "Lightning"
	| "Void"
	| "Phoenix"
	| "Rainbow"
	| "FrostRibbon"

export type WeaponKillBurstId =
	"Standard"
	| "VoltFlash"
	| "VoidImplosion"
	| "PhoenixFlame"
	| "SeraphNova"
	| "IceShatter"

export type WeaponVfxConfig = {
	EffectId: WeaponVfxEffectId,
	Tagline: string,
	Color: Color3,
	Color2: Color3,
	Color3Accent: Color3?,
	Trail: {
		Lifetime: number,
		WidthBase: number,
		MinLength: number,
		Style: WeaponTrailStyleId,
	},
	Arc: {
		Scale: number,
		FadeDuration: number,
		SegmentCount: number,
		GlowBrightness: number,
		SweepDeg: number,
	},
	Impact: {
		SparkCount: number,
		ShockwaveScale: number,
		ShockwaveDuration: number,
		HitStop: number,
		ShakeAmp: number,
		ShakeDuration: number,
		VignettePulse: boolean,
		KillBurstStyle: WeaponKillBurstId,
	},
	Aura: {
		Enabled: boolean,
		Style: VfxIdleStyleId,
		Rate: number,
		LightBrightness: number,
		LightRange: number,
		ParticleSize: number,
	},
}

export type SlashColorKey = "White" | "Cyan" | "Fire" | "Void" | "Gold" | "Rainbow"

export type WeaponConfig = {
	Id: string,
	Order: number,
	Name: string,
	Rarity: RarityId,
	Price: number,
	Currency: "Cash" | "Gems",
	RequiredRange: number?,
	Lucky: number,
	DiceRank: number,
	SlashColorKey: SlashColorKey,
	SlashColor: Color3,
	SlashAccent: Color3,
	VfxShape: VfxShapeId?,
	VfxIdleStyle: VfxIdleStyleId?,
	VfxPowerTier: number?, -- 1 (Common) .. 7 (Secret)
	Vfx: WeaponVfxConfig?,
	BladeColor: Color3,
	AccentColor: Color3,
	GlowColor: Color3,
	HandleColor: Color3,
	IconKey: string,
	VoxelStyleId: string,
	Description: string,
}

export type BiomeDoorConfig = {
	Id: string,
	Index: number,
	Side: number, -- -1 (West wall) or +1 (East wall)
	AlongDist: number, -- distance north (-Z) from biome southern entry edge
	Width: number,
	Height: number,
	WorldPosition: Vector3, -- arch center on the wall plane at floor level
	ThresholdPos: Vector3, -- inside the arena just past the doorway
	BehindPos: Vector3, -- dark chamber behind the doorway (spawn/despawn point)
	InwardDir: Vector3, -- unit vector pointing into the arena
}

export type BiomeConfig = {
	Id: string,
	Order: number,
	Name: string,
	WaypointName: string, -- Biome_1 .. Biome_5 in workspace.BiomeWaypoints
	IconText: string,
	UnlockRange: number,
	FullRange: number,
	RequiredRange: number, -- Alias of UnlockRange for backwards compatibility
	MinOpenLength: number,
	FullOpenLength: number,
	BaseValue: number,
	RespawnDelay: number,
	CenterPosition: Vector3,
	BoundsSize: Vector3,
	Doors: { BiomeDoorConfig }, -- Three rows, west and east in each row
	FloorColorA: Color3,
	FloorColorB: Color3,
	WallColorA: Color3,
	WallColorB: Color3,
	AccentColor: Color3,
	BannerColor: Color3,
	AtmosphereColor: Color3,
	TrailName: string,
	TrailCashBonus: number,
	TrailColor: Color3,
	MaxActiveMonsters: number,
}

export type MonsterSpawnRecord = {
	MonsterId: string,
	SpeciesId: string,
	BiomeId: string,
	DoorIn: number,
	DoorOut: number,
	StartTime: number,
	Speed: number,
	Seed: number,
	HipHeight: number,
	ReservedByUserId: number?,
	FrozenAtTime: number?,
}

export type MonsterSpeciesConfig = {
	Id: string,
	Name: string,
	BiomeId: string,
	Rarity: RarityId,
	RequiredRange: number, -- Defaults to Biome.RequiredRange or higher for apex species
	BaseIncome: number,
	SellValue: number,
	Weight: number,
	Speed: number,
	Archetype: ArchetypeId,
	PrimaryColor: Color3,
	SecondaryColor: Color3,
	AccentColor: Color3,
	BaseScale: number,
}

export type DummyTierConfig = {
	Tier: number,
	Name: string,
	Price: number,
	RangePerHit: number,
	AnimSpeedMult: number,
	BaseColor: Color3,
	PedestalColor: Color3,
	GlowColor: Color3,
}

export type QuestCadence = "Hourly" | "Daily"

export type QuestActionType = "TrainHits" | "HuntMonsters" | "EarnCash" | "CatchRarePlus" | "CatchMutation"

export type QuestConfig = {
	Id: string,
	Cadence: QuestCadence,
	Title: string,
	Action: QuestActionType,
	Target: number,
	PassXP: number,
	EventCoins: number,
	GemsReward: number,
}

export type PassTierReward = {
	Level: number,
	XPRequired: number,
	FreeType: "Cash" | "Gems" | "EventCurrency" | "LuckyHunt" | "BoostRangeX2",
	FreeAmount: number,
	FreeLabel: string,
	PremiumType: "GrandPrize" | "Cash" | "Gems" | "EventCurrency" | "LuckyHunt" | "BoostRangeX2",
	PremiumAmount: number,
	PremiumLabel: string,
}

export type EventShopItem = {
	Id: string,
	Name: string,
	Rarity: RarityId,
	Cost: number,
	Limit: number,
	Daily: boolean?,
	Kind: "Egg"
		| "PassXP"
		| "RangePack"
		| "MoneyPack"
		| "BoostRangeX2"
		| "BoostCashX2"
		| "GemsPack"
		| "ExclusiveWeapon",
	Amount: number,
	WeaponId: string?,
	Description: string,
}

export type DealConfig = {
	Id: string,
	Title: string,
	Subtitle: string,
	PriceGems: number,
	OriginalGems: number,
	RewardKind: "BoostBundle" | "CashBundle",
	RewardAmount: number,
}

export type OwnedMonster = {
	UID: string,
	SpeciesId: string,
	SizeId: SizeTierId,
	MutationId: MutationId,
	IncomePerSec: number,
	SellValue: number,
	OnPlot: boolean,
	SlotIndex: number?,
	CaughtAt: number,
}

export type IndexEntry = {
	Count: number,
	BestSize: SizeTierId,
}

export type QuestProgressEntry = {
	Value: number,
	Claimed: boolean,
}

export type PlayerSettings = {
	MusicVolume: number,
	SfxVolume: number,
	Brightness: number?, -- 0.50 .. 1.50 (default 1.00 = 100%)
	ViewMyMonsters: boolean,
	ViewOthersMonsters: boolean,
	AllNormalSize: boolean,
	FastMode: boolean,
	HidePlayerAuras: boolean,
}

export type PlayerData = {
	Rewards: { LastDay: number, NextDay: number, OnlineCount: number, Seconds: number, Updated: number },
	SchemaVersion: number,
	TutorialDone: boolean,
	Currencies: {
		Cash: number,
		Gems: number,
		BlizzardGems: number,
	},
	BlizzardDiceUpgrades: number?,
	TrainingFraction: number?,
	OwnedBlizzardItems: { [string]: boolean }?,
	Range: number,
	PlotSlots: number?,
	LuckyHunts: {
		Purchases: number?,
		Charges: number,
		LastRechargeAt: number,
	},
	DummyTier: number,
	Eggs: { [string]: number },
	OwnedWeapons: { [string]: boolean },
	EquippedWeaponId: string,
	HotbarSlots: { string },
	BonusDice: { [DiceTier]: number }?,
	Monsters: { OwnedMonster },
	Index: {
		Unlocked: { [string]: IndexEntry },
		ClaimedTrails: { [string]: boolean },
		EquippedTrail: string?,
	},
	Boosts: {
		RangeX2Until: number,
		CashX2Until: number,
		TapBoostUntil: number,
	},
	Settings: PlayerSettings?,
	RedeemedCodes: { [string]: boolean }?,
	Gamepasses: { [string]: boolean }?,
	OfflineBonusDue: number?,
	ProcessedReceipts: { [string]: boolean }?,
	EventPass: {
		SeasonId: string,
		XP: number,
		Level: number,
		IsPremium: boolean,
		PlusUsed: boolean?,
		ClaimedFree: { [string]: boolean },
		ClaimedPremium: { [string]: boolean },
		ShopBought: { [string]: number },
	},
	Quests: {
		HourlyResetAt: number,
		DailyResetAt: number,
		Progress: { [string]: QuestProgressEntry },
	},
	Stats: {
		TotalHunts: number,
		TotalTrainedHits: number,
		TotalCashEarned: number,
	},
	LastLogoutTime: number,
}

export type PlayerMultipliers = {
	Cash: number,
	Range: number,
	Luck: number,
	PlotIncomePerSec: number,
}

export type EventTimersState = {
	BlizzardActive: boolean,
	BlizzardLeft: number,
	BlizzardBiomes: { string }?,
	BlizzardBiomeStatus: { { BiomeId: string, Alive: number, Max: number } }?,
	BlizzardCycleId: number?,
	DealId: string,
	DealLeft: number,
}

export type EnterHuntPayload = {
	SessionId: string,
	PlayerRange: number,
	WeaponId: string,
	HighestBiomeOrder: number,
	MinAllowedZ: number,
	PortalReturnCFrame: CFrame,
	WaypointNames: { string },
}

export type SizeStepEntry = {
	SizeId: SizeTierId,
	OddsDenom: number,
}

export type HuntResultPayload = {
	OriginalSpeciesId: string?,
	SessionId: string,
	MonsterInstanceId: string,
	SpeciesId: string,
	SpeciesName: string,
	BiomeId: string,
	Rarity: RarityId,
	SizeId: SizeTierId,
	MutationId: MutationId,
	OddsDisplay: string,
	SizeSteps: { SizeStepEntry },
	DiceTiers: { DiceTier },
	DiceFaces: { number }?,
	DiceRolls: { number },
	TotalLuck: number,
	IncomePerSec: number,
	SellValue: number,
	CashBonus: number,
	EventCoinsBonus: number,
	TargetPosition: Vector3,
	WeaponId: string,
	IsNewIndex: boolean,
	UseLucky: boolean,
	IsBlizzardSpecial: boolean?,
	BlizzardGemsReward: number?,
	IsMystery: boolean?,
}

export type ServiceLifecycle = {
	Name: string,
	Init: (self: any) -> (),
	Start: (self: any) -> (),
}

return {}
