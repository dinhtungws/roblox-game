--!strict

-- Robux-only Shop catalog (MarketplaceService GamePasses & Developer Products).
-- Structured directly for the UI Parity Shop sections:
--   2. Gamepasses (x2 Money, x2 Range, Luck, VIP)
--   3. Dice Section (Rainbow Dice, Void Dice, Glitch Dice)
--   4. Codes section (handled server-side in EconomyService)

export type RobuxCategory = "Passes" | "Dice"
export type RobuxProductKind = "GamePass" | "Product"

export type RobuxShopItem = {
	Id: string,
	Category: RobuxCategory,
	Kind: RobuxProductKind,
	MarketplaceId: number, -- Paste Creator Dashboard GamePass / Developer Product ID here
	Title: string,
	Subtitle: string,
	RibbonText: string?,
	RibbonIconKey: string?,
	PriceRobux: number,
	IconKey: string,
	TopColor: Color3,
	BottomColor: Color3,
	RewardKind: "Gamepass" | "DicePack" | "BoostCash" | "BoostRange" | "GemsPack",
	RewardAmount: number,
	DiceTier: ("Rainbow" | "Void" | "Glitch")?,
}

local List: { RobuxShopItem } = {
	-- =========================================================================
	-- 2. GAMEPASSES (PERMANENT)
	-- =========================================================================
	{
		Id = "pass_2x_money",
		Category = "Passes",
		Kind = "GamePass",
		MarketplaceId = 2130281067,
		Title = "2x MONEY",
		Subtitle = "Permanent 2x Cash from plots & sales!",
		RibbonText = "PERMANENT",
		PriceRobux = 149,
		IconKey = "robux_2x_money",
		TopColor = Color3.fromRGB(78, 232, 104),
		BottomColor = Color3.fromRGB(20, 146, 48),
		RewardKind = "Gamepass",
		RewardAmount = 1,
	},
	{
		Id = "pass_2x_range",
		Category = "Passes",
		Kind = "GamePass",
		MarketplaceId = 2132194721,
		Title = "2x RANGE",
		Subtitle = "Permanent 2x Range every training hit!",
		RibbonText = "PERMANENT",
		PriceRobux = 149,
		IconKey = "robux_2x_range",
		TopColor = Color3.fromRGB(76, 198, 255),
		BottomColor = Color3.fromRGB(26, 98, 214),
		RewardKind = "Gamepass",
		RewardAmount = 1,
	},
	{
		Id = "lucky_x5",
		Category = "Passes",
		Kind = "GamePass",
		MarketplaceId = 2131445087,
		Title = "LUCKY SLASH",
		Subtitle = "Permanent +1 Luck on normal hunts",
		RibbonText = "BEST VALUE",
		PriceRobux = 99,
		IconKey = "robux_lucky_x5",
		TopColor = Color3.fromRGB(196, 104, 255),
		BottomColor = Color3.fromRGB(108, 34, 196),
		RewardKind = "Gamepass",
		RewardAmount = 1,
	},
	{
		Id = "pass_vip",
		Category = "Passes",
		Kind = "GamePass",
		MarketplaceId = 2132734634,
		Title = "VIP PASS",
		Subtitle = "+20% Cash, +20% Training Range, +15% Luck!",
		RibbonText = "VIP",
		PriceRobux = 299,
		IconKey = "robux_vip_crown",
		TopColor = Color3.fromRGB(255, 214, 62),
		BottomColor = Color3.fromRGB(204, 114, 12),
		RewardKind = "Gamepass",
		RewardAmount = 1,
	},

	-- =========================================================================
	-- 3. DICE SECTION (RAINBOW / VOID / GLITCH)
	-- =========================================================================
	{
		Id = "dice_pack_rainbow",
		Category = "Dice",
		Kind = "Product",
		MarketplaceId = 3748746023,
		Title = "RAINBOW DICE",
		Subtitle = "Permanent +1 Rainbow Die (x3–x6 Luck)!",
		RibbonText = "PRISMATIC",
		PriceRobux = 49,
		IconKey = "dice_rainbow_v2",
		TopColor = Color3.fromRGB(232, 121, 249),
		BottomColor = Color3.fromRGB(56, 189, 248),
		RewardKind = "DicePack",
		RewardAmount = 1,
		DiceTier = "Rainbow",
	},
	{
		Id = "dice_pack_void",
		Category = "Dice",
		Kind = "Product",
		MarketplaceId = 3748746132,
		Title = "VOID DICE",
		Subtitle = "Permanent +1 Void Die (x4–x36 Luck)!",
		RibbonText = "GREAT VALUE",
		RibbonIconKey = "ribbon_great_value",
		PriceRobux = 99,
		IconKey = "dice_void",
		TopColor = Color3.fromRGB(158, 74, 248),
		BottomColor = Color3.fromRGB(48, 12, 98),
		RewardKind = "DicePack",
		RewardAmount = 1,
		DiceTier = "Void",
	},
	{
		Id = "dice_pack_glitch",
		Category = "Dice",
		Kind = "Product",
		MarketplaceId = 3748746212,
		Title = "GLITCH DICE",
		Subtitle = "Permanent +1 Glitch Die (up to x100 Luck!)",
		RibbonText = "MOST VALUE",
		RibbonIconKey = "ribbon_most_value",
		PriceRobux = 199,
		IconKey = "dice_glitch",
		TopColor = Color3.fromRGB(34, 211, 238),
		BottomColor = Color3.fromRGB(192, 38, 211),
		RewardKind = "DicePack",
		RewardAmount = 1,
		DiceTier = "Glitch",
	},
}

local ById: { [string]: RobuxShopItem } = {}
local ByMarketplaceId: { [number]: RobuxShopItem } = {}
for _, item in List do
	ById[item.Id] = item
	if item.MarketplaceId > 0 then
		ByMarketplaceId[item.MarketplaceId] = item
	end
end

local RobuxShop = {
	OfflineDouble = { Id = 3748767269, Price = 19 },
	LuckyOffers = {
		{ Id = 3748744338, Price = 4 },
		{ Id = 3748744978, Price = 9 },
		{ Id = 3748745199, Price = 18 },
		{
			Id = 3748745630,
			Price = 49,
		},
	},
	List = List,
	ById = ById,
	ByMarketplaceId = ByMarketplaceId,
}

function RobuxShop.NextLucky(purchases: number?)
	return RobuxShop.LuckyOffers[math.clamp((purchases or 0) + 1, 1, #RobuxShop.LuckyOffers)]
end

function RobuxShop.GetByCategory(cat: RobuxCategory): { RobuxShopItem }
	local out: { RobuxShopItem } = {}
	for _, item in List do
		if item.Category == cat then
			table.insert(out, item)
		end
	end
	return out
end

return RobuxShop
