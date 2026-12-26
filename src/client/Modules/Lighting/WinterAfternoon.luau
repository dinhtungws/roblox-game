--!strict

-- Lower sun for longer cast shadows without pushing snow into sunset orange.
return table.freeze({
	clockTime = 15.6,
	ambient = Color3.fromRGB(65, 77, 105),
	outdoorAmbient = Color3.fromRGB(91, 112, 148),
	sunTint = Color3.fromRGB(62, 35, 11),
})
