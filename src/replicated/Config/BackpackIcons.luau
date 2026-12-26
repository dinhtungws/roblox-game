--!strict

-- Monster portraits use live viewport models. Weapons use Tool.TextureId.
local icons: { [string]: string } = {
	wooden_katana = "rbxassetid://98909442709886",
	iron_kunai_blade = "rbxassetid://128088747917955",
	gale_wind_katana = "rbxassetid://104341953521983",
	dusk_mace = "rbxassetid://87325402626567",
	sunstone_cleaver = "rbxassetid://116167246695474",
	coral_fan = "rbxassetid://103833817917934",
	frostbite_greatsword = "rbxassetid://77726202593244",
	twin_fang_blades = "rbxassetid://108824433599412",
	stormbreaker_odachi = "rbxassetid://101693873845814",
	void_rift_katana = "rbxassetid://86134454440870",
	dragon_halberd = "rbxassetid://112073459898105",
	crimson_demon_blade = "rbxassetid://70915361094545",
	astral_chakram = "rbxassetid://93617301105052",
	celestial_rail_blade = "rbxassetid://77326360340713",
	glacial_sovereign = "rbxassetid://125651482916954",
}

return table.freeze(icons)
