--!strict
-- Auto-generated unique fallback blueprints for the 30 Mystery species (#71 ANTI-1222-MYS).
local VoxelModel = require(script.Parent:WaitForChild("VoxelModel"))
local MysteryBlueprints: { [string]: VoxelModel.VoxelMonsterBlueprint } = {}

MysteryBlueprints["mys_astral_seraph"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("2E2664"),
		B = Color3.fromHex("5C4CA8"),
		C = Color3.fromHex("FFD464"),
		G = Color3.fromHex("7CF4FF"),
		K = Color3.fromHex("100E24"),
		W = Color3.fromHex("F2F6FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.0932, 1.1453, 1.0397),
			Offset = CFrame.new(Vector3.new(0.0, 1.099, 0.0651)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.7939, 0.9631, 0.7939),
			Offset = CFrame.new(Vector3.new(0.0, 0.8098, -0.0651)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.7516, 0.4815, 0.5387),
			Offset = CFrame.new(Vector3.new(0.0, 1.1207, -0.2024)),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2863, 0.9753, 0.4098),
			Offset = CFrame.new(Vector3.new(-0.2386, -0.5527, -0.155)),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2863, 0.9753, 0.4098),
			Offset = CFrame.new(Vector3.new(0.2386, -0.5527, -0.155)),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(1.1192, 0.0586, 1.0645),
			Offset = CFrame.new(Vector3.new(0.0, -0.6218, -0.0)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2863, 0.1562, 1.2426),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3145, -0.0615, -0.3904),
				Vector3.new(-0.966, 0.2586, 0.0),
				Vector3.new(0.0325, 0.1214, -0.9921)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2863, 0.1562, 1.2426),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3145, -0.0615, -0.3904),
				Vector3.new(-0.966, -0.2586, 0.0),
				Vector3.new(-0.0325, 0.1214, -0.9921)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2343, 0.1562, 1.1284),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3109, -0.0145, -0.4194),
				Vector3.new(-0.9666, 0.2562, 0.0),
				Vector3.new(0.0355, 0.1338, -0.9904)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2343, 0.1562, 1.1284),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3109, -0.0145, -0.4194),
				Vector3.new(-0.9666, -0.2562, 0.0),
				Vector3.new(-0.0355, 0.1338, -0.9904)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.6247, 0.0781, 0.6247),
			Offset = CFrame.new(Vector3.new(0.0, 0.6001, -0.0651)),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5596, 0.0781, 0.5596),
			Offset = CFrame.new(Vector3.new(0.0, 1.3015, -0.0651)),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.0976, 0.2343, 0.335),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 1.099, -0.5278),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.0976, 0.1822, 0.2606),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.5929, -0.4266),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0781, 0.1616, 0.2343),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 1.099, -0.5712),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail15",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0781, 0.1257, 0.1822),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.5929, -0.47),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.4259, 0.6247, 0.4385),
			Offset = CFrame.new(Vector3.new(0.0, 1.663, -0.1085)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.615, 0.6153, 0.0501),
			Offset = CFrame.new(Vector3.new(-0.0001, 0.2458, 0.2892)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1236, 0.1887, 0.472),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.2964, -0.1844),
				Vector3.new(0.0, 0.262, -0.9651),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1676, 0.3891, 0.1205),
			Offset = CFrame.new(Vector3.new(0.1685, -0.0847, -0.0994)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1628, 0.3876, 0.1205),
			Offset = CFrame.new(Vector3.new(-0.1619, -0.084, -0.0994)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.5339, 0.5341, 0.0235),
			Offset = CFrame.new(Vector3.new(-0.0001, 0.2458, 0.2458)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1197, 0.0911, 0.3624),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1555, 0.1374, -0.188),
				Vector3.new(0.5174, 0.8557, -0.0),
				Vector3.new(-0.3688, 0.223, -0.9024)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1197, 0.0911, 0.3624),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1555, 0.1374, -0.188),
				Vector3.new(0.5174, -0.8557, 0.0),
				Vector3.new(0.3688, 0.223, -0.9024)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.0716, 0.1184, 0.3665),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.2964, -0.2386),
				Vector3.new(0.0, 0.2841, -0.9588),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0859, 0.0372, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, -0.1089, 0.2892),
				Vector3.new(-1.0, -0.0, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0372, 0.0859, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3547, 0.2458, 0.2892),
				Vector3.new(0.0, 0.0, 1.0),
				Vector3.new(0.0, -1.0, 0.0)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0372, 0.0859, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3547, 0.2458, 0.2892),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-0.0, -1.0, -0.0)
			),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0859, 0.0372, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2508, 0.4967, 0.2892),
				Vector3.new(0.7071, -0.7071, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0859, 0.0372, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2508, 0.4967, 0.2892),
				Vector3.new(0.7071, 0.7071, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0859, 0.0372, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2508, -0.005, 0.2892),
				Vector3.new(-0.7071, -0.7071, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail15",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0859, 0.0372, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2508, -0.005, 0.2892),
				Vector3.new(-0.7071, 0.7071, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail16",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0372, 0.0859, 0.1575),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.6005, 0.2892),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail17",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0521, 0.039, 0.1783),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1193, 0.0072, -0.2343),
				Vector3.new(0.4626, 0.8866, -0.0),
				Vector3.new(-0.2848, 0.1486, -0.947)
			),
		},
		{
			Name = "Head_Detail18",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0521, 0.039, 0.1783),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1193, 0.0072, -0.2343),
				Vector3.new(0.4626, -0.8866, 0.0),
				Vector3.new(0.2848, 0.1486, -0.947)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5178, 0.7292, 0.1465),
			Offset = CFrame.new(Vector3.new(-0.4838, 1.414, 0.0723)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 1.2473),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2031, 0.1983, 0.1482),
				Vector3.new(0.7622, 0.6473, -0.0),
				Vector3.new(-0.0236, 0.0278, -0.9993)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 1.085),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1687, 0.108, 0.1482),
				Vector3.new(0.7263, 0.6873, -0.0),
				Vector3.new(-0.0289, 0.0305, -0.9991)
			),
		},
		{
			Name = "Wing_L_Detail3",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.9269),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1344, 0.0176, 0.1482),
				Vector3.new(0.6748, 0.738, -0.0),
				Vector3.new(-0.0363, 0.0332, -0.9988)
			),
		},
		{
			Name = "Wing_L_Detail4",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.7757),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1, -0.0728, 0.1482),
				Vector3.new(0.5966, 0.8025, -0.0),
				Vector3.new(-0.0471, 0.035, -0.9983)
			),
		},
		{
			Name = "Wing_L_Detail5",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.6363),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0657, -0.1632, 0.1482),
				Vector3.new(0.4717, 0.8818, -0.0),
				Vector3.new(-0.0631, 0.0338, -0.9974)
			),
		},
		{
			Name = "Wing_L_Detail6",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.5182),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0313, -0.2535, 0.1482),
				Vector3.new(0.2647, 0.9643, -0.0),
				Vector3.new(-0.0848, 0.0233, -0.9961)
			),
		},
		{
			Name = "Wing_L_Detail7",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.8141),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1778, -0.7814, 0.1482),
				Vector3.new(-0.4568, 0.8896, 0.0),
				Vector3.new(-0.064, -0.0329, -0.9974)
			),
		},
		{
			Name = "Wing_L_Detail8",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.7639),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1308, -0.8067, 0.1482),
				Vector3.new(-0.5468, 0.8373, 0.0),
				Vector3.new(-0.0642, -0.0419, -0.9971)
			),
		},
		{
			Name = "Wing_L_Detail9",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.7231),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0838, -0.832, 0.1482),
				Vector3.new(-0.6411, 0.7675, 0.0),
				Vector3.new(-0.0622, -0.0519, -0.9967)
			),
		},
		{
			Name = "Wing_L_Detail10",
			Parent = "Wing_L",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.6932),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0368, -0.8573, 0.1482),
				Vector3.new(-0.7348, 0.6783, 0.0),
				Vector3.new(-0.0573, -0.0621, -0.9964)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.5422, 0.4915, 0.5226),
			Offset = CFrame.new(Vector3.new(-0.5686, 0.953, -0.1979)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.433, 0.1041, 0.4441),
			Offset = CFrame.new(Vector3.new(0.1401, 0.2328, 0.1328)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "B",
			Size = Vector3.new(0.4113, 0.1041, 0.4219),
			Offset = CFrame.new(Vector3.new(0.1395, 0.2689, 0.1328)),
		},
		{
			Name = "Arm_L_Detail3",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.3835, 0.1041, 0.3933),
			Offset = CFrame.new(Vector3.new(0.1387, 0.1243, 0.1328)),
		},
		{
			Name = "Arm_L_Detail4",
			Parent = "Arm_L",
			Key = "B",
			Size = Vector3.new(0.3643, 0.1041, 0.3737),
			Offset = CFrame.new(Vector3.new(0.1381, 0.1605, 0.1328)),
		},
		{
			Name = "Arm_L_Detail5",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0705, 2.5508, 0.0723),
			Offset = CFrame.new(Vector3.new(-0.2319, -0.6349, -0.2432)),
		},
		{
			Name = "Arm_L_Detail6",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.1822, 0.1041, 0.5),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0444, 0.3991, -0.0046),
				Vector3.new(0.8093, 0.5874, -0.0),
				Vector3.new(-0.0459, 0.0632, -0.9969)
			),
		},
		{
			Name = "Arm_L_Detail7",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.4752, 0.4754, 0.0387),
			Offset = CFrame.new(Vector3.new(-0.2341, 1.0136, -0.2432)),
		},
		{
			Name = "Arm_L_Detail8",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.1822, 0.2212, 0.1575),
			Offset = CFrame.new(Vector3.new(-0.234, -0.1649, -0.2432)),
		},
		{
			Name = "Arm_L_Detail9",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.1627, 0.1692, 0.166),
			Offset = CFrame.new(Vector3.new(-0.2304, 1.0136, -0.2432)),
		},
		{
			Name = "Arm_L_Detail10",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.0651, 0.1171, 0.1692),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1854, 0.2834, -0.0986),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Arm_L_Detail11",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0664, 0.0288, 0.1217),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4713, 0.8766, -0.2432),
				Vector3.new(-0.5, 0.866, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Arm_L_Detail12",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0664, 0.0288, 0.1217),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0034, 0.8766, -0.2432),
				Vector3.new(-0.5, -0.866, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Arm_L_Detail13",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0664, 0.0288, 0.1217),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4713, 1.1507, -0.2432),
				Vector3.new(0.5, 0.866, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Arm_L_Detail14",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0664, 0.0288, 0.1217),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0034, 1.1507, -0.2432),
				Vector3.new(0.5, -0.866, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Arm_L_Detail15",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0288, 0.0664, 0.1217),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.234, 1.2877, -0.2432),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Arm_L_Detail16",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0288, 0.0664, 0.1217),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.234, 0.7395, -0.2432),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5178, 0.7292, 0.1465),
			Offset = CFrame.new(Vector3.new(0.4838, 1.414, 0.0723)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 1.2473),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2031, 0.1983, 0.1482),
				Vector3.new(0.7622, -0.6473, 0.0),
				Vector3.new(0.0236, 0.0278, -0.9993)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 1.085),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1687, 0.108, 0.1482),
				Vector3.new(0.7263, -0.6873, 0.0),
				Vector3.new(0.0289, 0.0305, -0.9991)
			),
		},
		{
			Name = "Wing_R_Detail3",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.9269),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1344, 0.0176, 0.1482),
				Vector3.new(0.6748, -0.738, 0.0),
				Vector3.new(0.0363, 0.0332, -0.9988)
			),
		},
		{
			Name = "Wing_R_Detail4",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.7757),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1, -0.0728, 0.1482),
				Vector3.new(0.5966, -0.8025, 0.0),
				Vector3.new(0.0471, 0.035, -0.9983)
			),
		},
		{
			Name = "Wing_R_Detail5",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.6363),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0657, -0.1632, 0.1482),
				Vector3.new(0.4717, -0.8818, 0.0),
				Vector3.new(0.0631, 0.0338, -0.9974)
			),
		},
		{
			Name = "Wing_R_Detail6",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2707, 0.121, 0.5182),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0313, -0.2535, 0.1482),
				Vector3.new(0.2647, -0.9643, 0.0),
				Vector3.new(0.0848, 0.0233, -0.9961)
			),
		},
		{
			Name = "Wing_R_Detail7",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.8141),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1778, -0.7814, 0.1482),
				Vector3.new(-0.4568, -0.8896, 0.0),
				Vector3.new(0.064, -0.0329, -0.9974)
			),
		},
		{
			Name = "Wing_R_Detail8",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.7639),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1308, -0.8067, 0.1482),
				Vector3.new(-0.5468, -0.8373, 0.0),
				Vector3.new(0.0642, -0.0419, -0.9971)
			),
		},
		{
			Name = "Wing_R_Detail9",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.7231),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0838, -0.832, 0.1482),
				Vector3.new(-0.6411, -0.7675, 0.0),
				Vector3.new(0.0622, -0.0519, -0.9967)
			),
		},
		{
			Name = "Wing_R_Detail10",
			Parent = "Wing_R",
			Key = "W",
			Size = Vector3.new(0.2082, 0.0937, 0.6932),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0368, -0.8573, 0.1482),
				Vector3.new(-0.7348, -0.6783, 0.0),
				Vector3.new(0.0573, -0.0621, -0.9964)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3653, 0.843, 0.3703),
			Offset = CFrame.new(Vector3.new(0.4838, 0.759, -0.1133)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.433, 0.1041, 0.4441),
			Offset = CFrame.new(Vector3.new(-0.0302, 0.4268, 0.0482)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "B",
			Size = Vector3.new(0.4113, 0.1041, 0.4219),
			Offset = CFrame.new(Vector3.new(-0.0308, 0.463, 0.0482)),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.3835, 0.1041, 0.3933),
			Offset = CFrame.new(Vector3.new(-0.0316, 0.3184, 0.0482)),
		},
		{
			Name = "Arm_R_Detail4",
			Parent = "Arm_R",
			Key = "B",
			Size = Vector3.new(0.3643, 0.1041, 0.3737),
			Offset = CFrame.new(Vector3.new(-0.0322, 0.3545, 0.0482)),
		},
		{
			Name = "Arm_R_Detail5",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.1822, 0.1041, 0.5),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0404, 0.5931, -0.0892),
				Vector3.new(0.8093, -0.5874, 0.0),
				Vector3.new(0.0459, 0.0632, -0.9969)
			),
		},
		{
			Name = "Arm_R_Detail6",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.1822, 0.2212, 0.1575),
			Offset = CFrame.new(Vector3.new(0.1163, -0.4408, -0.1253)),
		},
		{
			Name = "Arm_R_Detail7",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.0651, 0.1171, 0.1692),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1006, 0.4774, -0.1832),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
	},
}
MysteryBlueprints["mys_chronos_owl"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("4A3B6E"),
		B = Color3.fromHex("2B2246"),
		C = Color3.fromHex("F6BD41"),
		G = Color3.fromHex("68F0FF"),
		K = Color3.fromHex("121024"),
		W = Color3.fromHex("FFF3D2"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.3839, 1.6727, 1.0575),
			Offset = CFrame.new(Vector3.new(0.0, 1.3656, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.8145, 0.8145, 0.1455),
			Offset = CFrame.new(Vector3.new(0.0, 0.0323, -0.606)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.8782, 0.8655, 0.0927),
			Offset = CFrame.new(Vector3.new(-0.0003, 0.0323, -0.6869)),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0524, 0.0305, 0.2676),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.101, 0.1414, -0.7111),
				Vector3.new(0.7338, -0.6794, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0524, 0.0305, 0.1986),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.101, 0.0768, -0.7111),
				Vector3.new(0.4027, 0.9153, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1657, 0.3192, -0.6949),
				Vector3.new(0.866, -0.5, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1657, 0.3192, -0.6949),
				Vector3.new(0.866, 0.5, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0305, 0.0349, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3313, 0.0323, -0.6949),
				Vector3.new(0.0, 0.0, 1.0),
				Vector3.new(0.0, -1.0, 0.0)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0305, 0.0349, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3313, 0.0323, -0.6949),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-0.0, -1.0, -0.0)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0305, 0.0349, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.3636, -0.6949),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2869, 0.198, -0.6949),
				Vector3.new(0.5, -0.866, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2869, 0.198, -0.6949),
				Vector3.new(0.5, 0.866, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, -0.299, -0.6949),
				Vector3.new(-1.0, -0.0, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2869, -0.1333, -0.6949),
				Vector3.new(-0.5, -0.866, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2869, -0.1333, -0.6949),
				Vector3.new(-0.5, 0.866, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail15",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1657, -0.2546, -0.6949),
				Vector3.new(-0.866, -0.5, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail16",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0349, 0.0305, 0.0873),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1657, -0.2546, -0.6949),
				Vector3.new(-0.866, 0.5, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.2654, 1.0909, 1.1061),
			Offset = CFrame.new(Vector3.new(0.0, 1.1555, -0.0727)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.553, 0.5527, 0.2912),
			Offset = CFrame.new(Vector3.new(-0.2869, -0.0485, -0.404)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.553, 0.5527, 0.2912),
			Offset = CFrame.new(Vector3.new(0.2869, -0.0485, -0.404)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.909, 0.0487, 0.8955),
			Offset = CFrame.new(Vector3.new(-0.0002, 0.8941, 0.0727)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2327, 0.1309, 0.9194),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3859, 0.404, -0.4404),
				Vector3.new(0.6501, 0.7599, -0.0),
				Vector3.new(-0.3306, 0.2828, -0.9004)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2327, 0.1309, 0.9194),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3859, 0.404, -0.4404),
				Vector3.new(0.6501, -0.7599, 0.0),
				Vector3.new(0.3306, 0.2828, -0.9004)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3927, 0.3782, 0.1833),
			Offset = CFrame.new(Vector3.new(-0.2869, 0.0162, -0.5333)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3927, 0.3782, 0.1833),
			Offset = CFrame.new(Vector3.new(0.2869, 0.0162, -0.5333)),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1871, 0.3927, 0.2887),
			Offset = CFrame.new(Vector3.new(0.0084, -0.1212, -0.6707)),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4643, 0.4651, 0.0595),
			Offset = CFrame.new(Vector3.new(0.2864, 0.0162, -0.606)),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4643, 0.4651, 0.0595),
			Offset = CFrame.new(Vector3.new(-0.2873, 0.0162, -0.606)),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.736, 0.0225, 0.7362),
			Offset = CFrame.new(Vector3.new(-0.0001, 0.8956, 0.0727)),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2309, 0.2327, 0.1184),
			Offset = CFrame.new(Vector3.new(-0.2818, 0.0162, -0.5996)),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2309, 0.2327, 0.1184),
			Offset = CFrame.new(Vector3.new(0.2919, 0.0162, -0.5996)),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.4444, 1.1636, 0.8927),
			Offset = CFrame.new(Vector3.new(-0.7579, 0.1131, 0.0323)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "A",
			Size = Vector3.new(0.1884, 0.3044, 1.4839),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1027, -0.2909, 0.303),
				Vector3.new(-0.0, 0.6744, 0.7384),
				Vector3.new(-0.9957, 0.0688, -0.0628)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1882, 0.3041, 1.3413),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1431, -0.3151, 0.1293),
				Vector3.new(-0.0, 0.5161, 0.8565),
				Vector3.new(-0.9876, 0.1347, -0.0812)
			),
		},
		{
			Name = "Wing_L_Detail3",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.3054, 0.1891, 1.274),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2239, -0.3636, -0.2182),
				Vector3.new(-0.96, 0.28, 0.0),
				Vector3.new(-0.0128, -0.0438, -0.999)
			),
		},
		{
			Name = "Wing_L_Detail4",
			Parent = "Wing_L",
			Key = "A",
			Size = Vector3.new(0.1886, 0.3047, 1.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1835, -0.3394, -0.0444),
				Vector3.new(-0.0, 0.3003, 0.9538),
				Vector3.new(-0.9746, 0.2135, -0.0672)
			),
		},
		{
			Name = "Wing_L_Detail5",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.3979, 0.4073, 0.151),
			Offset = CFrame.new(Vector3.new(-0.1015, 0.3071, -0.396)),
		},
		{
			Name = "Wing_L_Detail6",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1964, 0.1964, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.1067, 0.3071, -0.4848)),
		},
		{
			Name = "Wing_L_Detail7",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(0.0492, 0.4631, -0.396)),
		},
		{
			Name = "Wing_L_Detail8",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(0.0492, 0.1511, -0.396)),
		},
		{
			Name = "Wing_L_Detail9",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.2627, 0.4631, -0.396)),
		},
		{
			Name = "Wing_L_Detail10",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.2627, 0.1511, -0.396)),
		},
		{
			Name = "Wing_L_Detail11",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.0691, 0.0873, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.1067, 0.0865, -0.396)),
		},
		{
			Name = "Wing_L_Detail12",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.0691, 0.0873, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.1067, 0.5277, -0.396)),
		},
		{
			Name = "Wing_L_Detail13",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.0873, 0.0691, 0.0727),
			Offset = CFrame.new(Vector3.new(0.1139, 0.3071, -0.396)),
		},
		{
			Name = "Wing_L_Detail14",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.0873, 0.0691, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.3273, 0.3071, -0.396)),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.1306, 0.2467, 0.9582),
			Offset = CFrame.new(Vector3.new(-0.0485, -0.6949, 0.6545)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "A",
			Size = Vector3.new(0.1306, 0.2467, 0.9582),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.097, 0.0, 0.0),
				Vector3.new(-0.0, 0.6097, 0.7926),
				Vector3.new(-0.9958, 0.0722, -0.0555)
			),
		},
		{
			Name = "Tail1_Detail2",
			Parent = "Tail1",
			Key = "A",
			Size = Vector3.new(0.1309, 0.2472, 0.9147),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0606, 0.0283, 0.0),
				Vector3.new(-0.0, 0.6363, 0.7715),
				Vector3.new(-0.9997, 0.0184, -0.0152)
			),
		},
		{
			Name = "Tail1_Detail3",
			Parent = "Tail1",
			Key = "A",
			Size = Vector3.new(0.1309, 0.2472, 0.9147),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1576, 0.0283, 0.0),
				Vector3.new(-0.0, 0.6363, 0.7715),
				Vector3.new(-0.9997, -0.0184, 0.0152)
			),
		},
		{
			Name = "Tail1_Detail4",
			Parent = "Tail1",
			Key = "A",
			Size = Vector3.new(0.1298, 0.2452, 0.8855),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1212, 0.0566, 0.0),
				Vector3.new(-0.0, 0.6644, 0.7474),
				Vector3.new(-0.989, 0.1105, -0.0982)
			),
		},
		{
			Name = "Tail1_Detail5",
			Parent = "Tail1",
			Key = "A",
			Size = Vector3.new(0.1298, 0.2452, 0.8855),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2182, 0.0566, 0.0),
				Vector3.new(-0.0, 0.6644, 0.7474),
				Vector3.new(-0.989, -0.1105, 0.0982)
			),
		},
		{
			Name = "Tail1_Detail6",
			Parent = "Tail1",
			Key = "A",
			Size = Vector3.new(0.1265, 0.239, 0.872),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1818, 0.0848, 0.0),
				Vector3.new(-0.0, 0.694, 0.72),
				Vector3.new(-0.9614, 0.1982, -0.191)
			),
		},
		{
			Name = "Tail1_Detail7",
			Parent = "Tail1",
			Key = "A",
			Size = Vector3.new(0.1265, 0.239, 0.872),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2788, 0.0848, 0.0),
				Vector3.new(-0.0, 0.694, 0.72),
				Vector3.new(-0.9614, -0.1982, 0.191)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2036, 0.6121, 0.2972),
			Offset = CFrame.new(Vector3.new(-0.3313, -1.0332, -0.0671)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "C",
			Size = Vector3.new(0.1087, 0.1334, 0.383),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0808, -0.2556, -0.1793),
				Vector3.new(0.9057, -0.0, 0.4239),
				Vector3.new(-0.0724, -0.9853, 0.1548)
			),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "C",
			Size = Vector3.new(0.1087, 0.1334, 0.383),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.097, -0.2556, -0.1793),
				Vector3.new(0.9057, 0.0, -0.4239),
				Vector3.new(0.0724, -0.9853, 0.1548)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "C",
			Size = Vector3.new(0.1338, 0.1091, 0.348),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0081, -0.2556, -0.1793),
				Vector3.new(0.0, -0.9822, 0.1881),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "K",
			Size = Vector3.new(0.0785, 0.0655, 0.1912),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1576, -0.2879, -0.3571),
				Vector3.new(0.0, -0.9312, 0.3644),
				Vector3.new(-0.9396, -0.1248, -0.3188)
			),
		},
		{
			Name = "Leg_L_Detail5",
			Parent = "Leg_L",
			Key = "K",
			Size = Vector3.new(0.0649, 0.0778, 0.1912),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1737, -0.2879, -0.3571),
				Vector3.new(0.9312, 0.0, -0.3644),
				Vector3.new(0.1248, -0.9396, 0.3188)
			),
		},
		{
			Name = "Leg_L_Detail6",
			Parent = "Leg_L",
			Key = "K",
			Size = Vector3.new(0.0785, 0.0655, 0.1796),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0081, -0.2879, -0.3571),
				Vector3.new(0.0, -0.9312, 0.3644),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.4444, 1.1636, 0.8927),
			Offset = CFrame.new(Vector3.new(0.7774, 0.1131, 0.0323)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "A",
			Size = Vector3.new(0.1884, 0.3044, 1.4839),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0831, -0.2909, 0.303),
				Vector3.new(-0.0, 0.6744, 0.7384),
				Vector3.new(-0.9957, -0.0688, 0.0628)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1882, 0.3041, 1.3413),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1236, -0.3151, 0.1293),
				Vector3.new(-0.0, 0.5161, 0.8565),
				Vector3.new(-0.9876, -0.1347, 0.0812)
			),
		},
		{
			Name = "Wing_R_Detail3",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.3054, 0.1891, 1.274),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2044, -0.3636, -0.2182),
				Vector3.new(-0.96, -0.28, 0.0),
				Vector3.new(0.0128, -0.0438, -0.999)
			),
		},
		{
			Name = "Wing_R_Detail4",
			Parent = "Wing_R",
			Key = "A",
			Size = Vector3.new(0.1886, 0.3047, 1.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.164, -0.3394, -0.0444),
				Vector3.new(-0.0, 0.3003, 0.9538),
				Vector3.new(-0.9746, -0.2135, 0.0672)
			),
		},
		{
			Name = "Wing_R_Detail5",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.3979, 0.4073, 0.151),
			Offset = CFrame.new(Vector3.new(0.0924, 0.3071, -0.396)),
		},
		{
			Name = "Wing_R_Detail6",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1964, 0.1964, 0.0727),
			Offset = CFrame.new(Vector3.new(0.0872, 0.3071, -0.4848)),
		},
		{
			Name = "Wing_R_Detail7",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.0688, 0.4631, -0.396)),
		},
		{
			Name = "Wing_R_Detail8",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.0688, 0.1511, -0.396)),
		},
		{
			Name = "Wing_R_Detail9",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(0.2432, 0.4631, -0.396)),
		},
		{
			Name = "Wing_R_Detail10",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.1106, 0.1106, 0.0727),
			Offset = CFrame.new(Vector3.new(0.2432, 0.1511, -0.396)),
		},
		{
			Name = "Wing_R_Detail11",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.0691, 0.0873, 0.0727),
			Offset = CFrame.new(Vector3.new(0.0872, 0.0865, -0.396)),
		},
		{
			Name = "Wing_R_Detail12",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.0691, 0.0873, 0.0727),
			Offset = CFrame.new(Vector3.new(0.0872, 0.5277, -0.396)),
		},
		{
			Name = "Wing_R_Detail13",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.0873, 0.0691, 0.0727),
			Offset = CFrame.new(Vector3.new(-0.1334, 0.3071, -0.396)),
		},
		{
			Name = "Wing_R_Detail14",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.0873, 0.0691, 0.0727),
			Offset = CFrame.new(Vector3.new(0.3078, 0.3071, -0.396)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2036, 0.6121, 0.2972),
			Offset = CFrame.new(Vector3.new(0.3313, -1.0332, -0.0671)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "C",
			Size = Vector3.new(0.1087, 0.1334, 0.383),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0808, -0.2556, -0.1793),
				Vector3.new(0.9057, 0.0, -0.4239),
				Vector3.new(0.0724, -0.9853, 0.1548)
			),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "C",
			Size = Vector3.new(0.1087, 0.1334, 0.383),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.097, -0.2556, -0.1793),
				Vector3.new(0.9057, -0.0, 0.4239),
				Vector3.new(-0.0724, -0.9853, 0.1548)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "C",
			Size = Vector3.new(0.1338, 0.1091, 0.348),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0081, -0.2556, -0.1793),
				Vector3.new(0.0, -0.9822, 0.1881),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "K",
			Size = Vector3.new(0.0785, 0.0655, 0.1912),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1576, -0.2879, -0.3571),
				Vector3.new(0.0, -0.9312, 0.3644),
				Vector3.new(-0.9396, 0.1248, 0.3188)
			),
		},
		{
			Name = "Leg_R_Detail5",
			Parent = "Leg_R",
			Key = "K",
			Size = Vector3.new(0.0649, 0.0778, 0.1912),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1737, -0.2879, -0.3571),
				Vector3.new(0.9312, -0.0, 0.3644),
				Vector3.new(-0.1248, -0.9396, 0.3188)
			),
		},
		{
			Name = "Leg_R_Detail6",
			Parent = "Leg_R",
			Key = "K",
			Size = Vector3.new(0.0785, 0.0655, 0.1796),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0081, -0.2879, -0.3571),
				Vector3.new(0.0, -0.9312, 0.3644),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
	},
}
MysteryBlueprints["mys_nebula_jelly"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("7C3AED"),
		B = Color3.fromHex("4C1D95"),
		C = Color3.fromHex("38BDF8"),
		G = Color3.fromHex("F472B6"),
		K = Color3.fromHex("140C2E"),
		W = Color3.fromHex("F8F0FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "C",
			Size = Vector3.new(0.7773, 0.3349, 0.8115),
			Offset = CFrame.new(Vector3.new(-0.0001, 1.4787, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.3669, 0.4093, 0.2949),
			Offset = CFrame.new(Vector3.new(0.0001, 0.0032, 0.0)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1976, 0.1157, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1221, -0.1187, 0.0),
				Vector3.new(-0.7071, -0.7071, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1976, 0.1157, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1219, -0.1187, 0.0),
				Vector3.new(-0.7071, 0.7071, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1157, 0.1976, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1726, 0.0032, 0.0),
				Vector3.new(0.0, 0.0, 1.0),
				Vector3.new(0.0, -1.0, 0.0)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1157, 0.1976, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1724, 0.0032, 0.0),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-0.0, -1.0, -0.0)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1976, 0.1157, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1221, 0.1252, 0.0),
				Vector3.new(0.7071, -0.7071, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1976, 0.1157, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1219, 0.1252, 0.0),
				Vector3.new(0.7071, 0.7071, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1157, 0.1976, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0001, 0.1757, 0.0),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1976, 0.1157, 0.3105),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0001, -0.1693, 0.0),
				Vector3.new(-1.0, -0.0, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.4477, 1.242, 1.4229),
			Offset = CFrame.new(Vector3.new(0.0191, 1.2892, 0.0)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(1.3267, 0.8892, 1.2227),
			Offset = CFrame.new(Vector3.new(-0.019, -0.2744, 0.0)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(1.5624, 0.2046, 1.5624),
			Offset = CFrame.new(Vector3.new(-0.019, -0.149, 0.0)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.127, 0.3246, 0.435),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.019, -0.1411, -0.8703),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3246, 0.127, 0.435),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.8513, -0.1411, 0.0),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.127, 0.3246, 0.435),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.019, -0.1411, 0.8703),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3246, 0.127, 0.435),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.8893, -0.1411, 0.0),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.127, 0.2117, 0.2837),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.019, -0.1411, -0.9252),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2117, 0.127, 0.2837),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.9062, -0.1411, 0.0),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.127, 0.2117, 0.2837),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.019, -0.1411, 0.9252),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2117, 0.127, 0.2837),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.9442, -0.1411, 0.0),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1242, 0.0635, 0.3525),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2797, -0.3646, -0.6908),
				Vector3.new(0.3853, 0.9228, -0.0),
				Vector3.new(-0.1478, 0.0617, -0.9871)
			),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1242, 0.0635, 0.3525),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2417, -0.3646, -0.6908),
				Vector3.new(0.3853, -0.9228, 0.0),
				Vector3.new(0.1478, 0.0617, -0.9871)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5236, 1.012, 0.1781),
			Offset = CFrame.new(Vector3.new(-0.7701, 0.2834, -0.0372)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.1763, 0.2172, 0.4097),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1255, -0.7036, -0.0255),
				Vector3.new(0.0, -0.2095, 0.9778),
				Vector3.new(-0.9865, -0.1603, -0.0344)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.323, 1.3471, 0.1781),
			Offset = CFrame.new(Vector3.new(-0.4822, 0.077, -0.3979)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "A",
			Size = Vector3.new(0.1764, 0.2173, 0.4061),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0521, -0.8971, -0.0255),
				Vector3.new(0.0, -0.2095, 0.9778),
				Vector3.new(-0.9951, -0.0965, -0.0207)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1989, 1.7383, 0.1781),
			Offset = CFrame.new(Vector3.new(-0.1973, -0.1335, 0.2608)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "B",
			Size = Vector3.new(0.1989, 1.7383, 0.1781),
			Offset = CFrame.new(Vector3.new(0.3948, 0.0, 0.0)),
		},
		{
			Name = "Tail1_Detail2",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(0.1764, 0.2173, 0.4044),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0167, -1.1178, -0.0255),
				Vector3.new(0.0, -0.2095, 0.9778),
				Vector3.new(-0.9994, -0.0328, -0.007)
			),
		},
		{
			Name = "Tail1_Detail3",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(0.1764, 0.2173, 0.4044),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.378, -1.1178, -0.0255),
				Vector3.new(0.0, -0.2095, 0.9778),
				Vector3.new(-0.9994, 0.0328, 0.007)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5236, 1.012, 0.1781),
			Offset = CFrame.new(Vector3.new(0.7703, 0.2834, -0.0372)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.1763, 0.2172, 0.4097),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1255, -0.7036, -0.0255),
				Vector3.new(0.0, -0.2095, 0.9778),
				Vector3.new(-0.9865, 0.1603, 0.0344)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.323, 1.3471, 0.1781),
			Offset = CFrame.new(Vector3.new(0.4825, 0.077, -0.3979)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "A",
			Size = Vector3.new(0.1764, 0.2173, 0.4061),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0521, -0.8971, -0.0255),
				Vector3.new(0.0, -0.2095, 0.9778),
				Vector3.new(-0.9951, 0.0965, 0.0207)
			),
		},
	},
}
MysteryBlueprints["mys_solaris_griffin"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("D97706"),
		B = Color3.fromHex("92400E"),
		C = Color3.fromHex("FDE047"),
		G = Color3.fromHex("FFF7AE"),
		K = Color3.fromHex("1E140A"),
		W = Color3.fromHex("FFFBEB"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.1762, 1.4855, 2.7762),
			Offset = CFrame.new(Vector3.new(0.0, 1.7293, -0.079)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.8109, 1.039, 0.9999),
			Offset = CFrame.new(Vector3.new(0.0178, -0.1392, -0.8359)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3137, 0.4313, 1.0866),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.0133, -1.2988),
				Vector3.new(0.0, -0.2255, 0.9742),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3137, 0.4313, 1.0866),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.0133, -1.2988),
				Vector3.new(0.0, -0.2255, 0.9742),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3135, 0.4311, 0.8917),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1764, 0.1277, -1.2988),
				Vector3.new(0.0, -0.2762, 0.9611),
				Vector3.new(-0.9951, 0.0951, 0.0273)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3135, 0.4311, 0.8917),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1764, 0.1277, -1.2988),
				Vector3.new(0.0, -0.2762, 0.9611),
				Vector3.new(-0.9951, -0.0951, -0.0273)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3123, 0.4294, 0.7139),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3529, 0.242, -1.2988),
				Vector3.new(0.0, -0.3542, 0.9352),
				Vector3.new(-0.969, 0.2311, 0.0875)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3123, 0.4294, 0.7139),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3529, 0.242, -1.2988),
				Vector3.new(0.0, -0.3542, 0.9352),
				Vector3.new(-0.969, -0.2311, -0.0875)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.137, 0.227, 0.6117),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0862, -0.3906, -1.3804),
				Vector3.new(0.0, -0.5788, 0.8155),
				Vector3.new(-0.9966, 0.0671, 0.0476)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.137, 0.227, 0.6117),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0862, -0.3906, -1.3804),
				Vector3.new(0.0, -0.5788, 0.8155),
				Vector3.new(-0.9966, -0.0671, -0.0476)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1366, 0.2263, 0.5964),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.812, 0.5441, -1.3804),
				Vector3.new(0.5969, 0.0, -0.8023),
				Vector3.new(-0.1059, -0.9912, -0.0788)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1366, 0.2263, 0.5964),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.812, 0.5441, -1.3804),
				Vector3.new(0.5969, -0.0, 0.8023),
				Vector3.new(0.1059, -0.9912, -0.0788)
			),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1356, 0.2247, 0.597),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.7972, 0.2173, -1.3804),
				Vector3.new(0.604, 0.0, -0.797),
				Vector3.new(0.1637, -0.9787, 0.1241)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1356, 0.2247, 0.597),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.7972, 0.2173, -1.3804),
				Vector3.new(0.604, -0.0, 0.797),
				Vector3.new(-0.1637, -0.9787, 0.1241)
			),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.131, 0.217, 0.6081),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4021, -0.2915, -1.3804),
				Vector3.new(0.0, -0.6291, 0.7773),
				Vector3.new(-0.9224, 0.3002, 0.243)
			),
		},
		{
			Name = "Body_Detail15",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.131, 0.217, 0.6081),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4021, -0.2915, -1.3804),
				Vector3.new(0.0, -0.6291, 0.7773),
				Vector3.new(-0.9224, -0.3002, -0.243)
			),
		},
		{
			Name = "Body_Detail16",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1243, 0.206, 0.6019),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.6527, -0.0772, -1.3804),
				Vector3.new(0.6793, 0.0, -0.7339),
				Vector3.new(0.3707, -0.8631, 0.3431)
			),
		},
		{
			Name = "Body_Detail17",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1243, 0.206, 0.6019),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.6527, -0.0772, -1.3804),
				Vector3.new(0.6793, -0.0, 0.7339),
				Vector3.new(-0.3707, -0.8631, 0.3431)
			),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.1454, 1.0586, 1.1322),
			Offset = CFrame.new(Vector3.new(0.0, 0.841, -1.2824)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.3126, 0.3126, 0.7911),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3894, -0.1574, -0.4193),
				Vector3.new(-0.4397, 0.0, -0.8982),
				Vector3.new(-0.148, -0.9863, 0.0725)
			),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.3126, 0.3126, 0.7911),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3894, -0.1574, -0.4193),
				Vector3.new(-0.4397, 0.0, 0.8982),
				Vector3.new(0.148, -0.9863, 0.0725)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2886, 0.4632, 0.52),
			Offset = CFrame.new(Vector3.new(0.0, -0.0997, -0.7006)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1982, 0.1933, 1.129),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4291, 0.4356, -0.2265),
				Vector3.new(-0.8187, 0.0, -0.5743),
				Vector3.new(-0.2792, -0.8739, 0.398)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1982, 0.1933, 1.129),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4291, 0.4356, -0.2265),
				Vector3.new(-0.8187, 0.0, 0.5743),
				Vector3.new(0.2792, -0.8739, 0.398)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1882, 0.0961, 0.3834),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2995, 0.0545, -0.6012),
				Vector3.new(0.4363, 0.8998, -0.0),
				Vector3.new(-0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1882, 0.0961, 0.3834),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2995, 0.0545, -0.6012),
				Vector3.new(0.4363, -0.8998, 0.0),
				Vector3.new(0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1176, 0.0961, 0.3834),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2995, 0.0545, -0.6448),
				Vector3.new(0.4363, 0.8998, -0.0),
				Vector3.new(-0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1176, 0.0961, 0.3834),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2995, 0.0545, -0.6448),
				Vector3.new(0.4363, -0.8998, 0.0),
				Vector3.new(0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0608, 0.0961, 0.3834),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2995, 0.0545, -0.6698),
				Vector3.new(0.4363, 0.8998, -0.0),
				Vector3.new(-0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0608, 0.0961, 0.3834),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2995, 0.0545, -0.6698),
				Vector3.new(0.4363, -0.8998, 0.0),
				Vector3.new(0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4903, 0.9802, 0.7499),
			Offset = CFrame.new(Vector3.new(-0.4194, -0.3461, -0.7923)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "B",
			Size = Vector3.new(0.4979, 1.1576, 0.4312),
			Offset = CFrame.new(Vector3.new(-0.0108, -0.5887, 0.0)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.347, 0.2411, 0.4673),
			Offset = CFrame.new(Vector3.new(-0.0032, -1.2481, -0.098)),
		},
		{
			Name = "Arm_L_Detail3",
			Parent = "Arm_L",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1192, -1.2928, -0.3262),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Arm_L_Detail4",
			Parent = "Arm_L",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0976, -1.2928, -0.3262),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Arm_L_Detail5",
			Parent = "Arm_L",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2639),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0108, -1.2928, -0.3262),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.4979, 1.3264, 0.8371),
			Offset = CFrame.new(Vector3.new(-0.4302, -0.884, 1.0461)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.4903, 0.9802, 0.7499),
			Offset = CFrame.new(Vector3.new(0.0108, 0.5379, 0.0457)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "K",
			Size = Vector3.new(0.347, 0.2411, 0.4673),
			Offset = CFrame.new(Vector3.new(0.0076, -0.7102, -0.0523)),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1084, -0.7548, -0.2805),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1084, -0.7548, -0.2805),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Leg_L_Detail5",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2639),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, -0.7548, -0.2805),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4903, 0.9802, 0.7499),
			Offset = CFrame.new(Vector3.new(0.441, -0.3461, -0.7923)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "B",
			Size = Vector3.new(0.4979, 1.1576, 0.4312),
			Offset = CFrame.new(Vector3.new(-0.0108, -0.5887, 0.0)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.347, 0.2411, 0.4673),
			Offset = CFrame.new(Vector3.new(-0.0032, -1.2481, -0.098)),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0976, -1.2928, -0.3262),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Arm_R_Detail4",
			Parent = "Arm_R",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1192, -1.2928, -0.3262),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Arm_R_Detail5",
			Parent = "Arm_R",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2639),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0108, -1.2928, -0.3262),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.4979, 1.3264, 0.8371),
			Offset = CFrame.new(Vector3.new(0.4302, -0.884, 1.0461)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.4903, 0.9802, 0.7499),
			Offset = CFrame.new(Vector3.new(0.0108, 0.5379, 0.0457)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "K",
			Size = Vector3.new(0.347, 0.2411, 0.4673),
			Offset = CFrame.new(Vector3.new(0.0076, -0.7102, -0.0523)),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1084, -0.7548, -0.2805),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2661),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1084, -0.7548, -0.2805),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Leg_R_Detail5",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1019, 0.1039, 0.2639),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0, -0.7548, -0.2805),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.3529, 1.4728, 1.4604),
			Offset = CFrame.new(Vector3.new(-0.9398, 0.8292, 0.4774)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2412, 0.4572, 2.001),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.781, 0.355, 1.0555),
				Vector3.new(-0.8954, 0.0, -0.4452),
				Vector3.new(0.1112, -0.9683, -0.2237)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.261, 0.3796, 1.8486),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.6689, 0.166, 0.9575),
				Vector3.new(-0.8964, 0.0, -0.4431),
				Vector3.new(0.1506, -0.9405, -0.3047)
			),
		},
		{
			Name = "Wing_L_Detail3",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2697, 0.3735, 1.7155),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5567, -0.023, 0.8595),
				Vector3.new(-0.0, 0.8771, 0.4802),
				Vector3.new(-0.9185, 0.1899, -0.3468)
			),
		},
		{
			Name = "Wing_L_Detail4",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2428, 0.4601, 1.5012),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0042, -0.9678, 0.3694),
				Vector3.new(-0.0, 0.3365, 0.9417),
				Vector3.new(-0.9894, 0.1365, -0.0488)
			),
		},
		{
			Name = "Wing_L_Detail5",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2416, 0.4578, 1.4721),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.108, -0.7788, 0.4674),
				Vector3.new(-0.0, 0.47, 0.8827),
				Vector3.new(-0.9776, 0.1857, -0.0989)
			),
		},
		{
			Name = "Wing_L_Detail6",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2382, 0.4515, 1.4808),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2201, -0.5898, 0.5655),
				Vector3.new(-0.0, 0.5983, 0.8012),
				Vector3.new(-0.9625, 0.2175, -0.1624)
			),
		},
		{
			Name = "Wing_L_Detail7",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2309, 0.4377, 1.5266),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3323, -0.4009, 0.6635),
				Vector3.new(-0.0, 0.7125, 0.7017),
				Vector3.new(-0.9462, 0.2271, -0.2306)
			),
		},
		{
			Name = "Wing_L_Detail8",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2177, 0.4125, 1.6064),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4445, -0.2119, 0.7615),
				Vector3.new(-0.0, 0.8061, 0.5918),
				Vector3.new(-0.9311, 0.2159, -0.2941)
			),
		},
		{
			Name = "Wing_L_Detail9",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1737, 0.2849, 1.2597),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.6471, 0.4094, 0.5273),
				Vector3.new(-0.8538, 0.0, -0.5205),
				Vector3.new(0.1661, -0.9477, -0.2724)
			),
		},
		{
			Name = "Wing_L_Detail10",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.3215, 0.196, 0.9749),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0238, -0.7227, -0.0445),
				Vector3.new(-0.9824, 0.187, 0.0),
				Vector3.new(0.0019, 0.0099, -0.9999)
			),
		},
		{
			Name = "Wing_L_Detail11",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.3215, 0.196, 0.9221),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.072, -0.561, 0.0372),
				Vector3.new(-0.9632, 0.2688, 0.0),
				Vector3.new(-0.04, -0.1433, -0.9889)
			),
		},
		{
			Name = "Wing_L_Detail12",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.3215, 0.196, 0.9021),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1679, -0.3993, 0.1189),
				Vector3.new(-0.9331, 0.3595, 0.0),
				Vector3.new(-0.1133, -0.2941, -0.9491)
			),
		},
		{
			Name = "Wing_L_Detail13",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1905, 0.3125, 0.917),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2637, -0.2375, 0.2006),
				Vector3.new(-0.0, 0.5142, 0.8577),
				Vector3.new(-0.9147, 0.3465, -0.2077)
			),
		},
		{
			Name = "Wing_L_Detail14",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1767, 0.2686, 1.1423),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5512, 0.2477, 0.4456),
				Vector3.new(-0.8421, 0.0, -0.5393),
				Vector3.new(0.2272, -0.9069, -0.3548)
			),
		},
		{
			Name = "Wing_L_Detail15",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1817, 0.2979, 0.9653),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3595, -0.0758, 0.2823),
				Vector3.new(-0.0, 0.6704, 0.742),
				Vector3.new(-0.8936, 0.333, -0.3009)
			),
		},
		{
			Name = "Wing_L_Detail16",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1685, 0.2738, 1.0423),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4554, 0.0859, 0.364),
				Vector3.new(-0.0, 0.7912, 0.6116),
				Vector3.new(-0.8795, 0.291, -0.3765)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.3529, 1.4728, 1.4604),
			Offset = CFrame.new(Vector3.new(0.9398, 0.8292, 0.4774)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2412, 0.4572, 2.001),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.781, 0.355, 1.0555),
				Vector3.new(-0.8954, 0.0, 0.4452),
				Vector3.new(-0.1112, -0.9683, -0.2237)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.261, 0.3796, 1.8486),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.6689, 0.166, 0.9575),
				Vector3.new(-0.8964, 0.0, 0.4431),
				Vector3.new(-0.1506, -0.9405, -0.3047)
			),
		},
		{
			Name = "Wing_R_Detail3",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2697, 0.3735, 1.7155),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5567, -0.023, 0.8595),
				Vector3.new(-0.0, 0.8771, 0.4802),
				Vector3.new(-0.9185, -0.1899, 0.3468)
			),
		},
		{
			Name = "Wing_R_Detail4",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2428, 0.4601, 1.5012),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0042, -0.9678, 0.3694),
				Vector3.new(-0.0, 0.3365, 0.9417),
				Vector3.new(-0.9894, -0.1365, 0.0488)
			),
		},
		{
			Name = "Wing_R_Detail5",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2416, 0.4578, 1.4721),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.108, -0.7788, 0.4674),
				Vector3.new(-0.0, 0.47, 0.8827),
				Vector3.new(-0.9776, -0.1857, 0.0989)
			),
		},
		{
			Name = "Wing_R_Detail6",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2382, 0.4515, 1.4808),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2201, -0.5898, 0.5655),
				Vector3.new(-0.0, 0.5983, 0.8012),
				Vector3.new(-0.9625, -0.2175, 0.1624)
			),
		},
		{
			Name = "Wing_R_Detail7",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2309, 0.4377, 1.5266),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3323, -0.4009, 0.6635),
				Vector3.new(-0.0, 0.7125, 0.7017),
				Vector3.new(-0.9462, -0.2271, 0.2306)
			),
		},
		{
			Name = "Wing_R_Detail8",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2177, 0.4125, 1.6064),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4445, -0.2119, 0.7615),
				Vector3.new(-0.0, 0.8061, 0.5918),
				Vector3.new(-0.9311, -0.2159, 0.2941)
			),
		},
		{
			Name = "Wing_R_Detail9",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1737, 0.2849, 1.2597),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.6471, 0.4094, 0.5273),
				Vector3.new(-0.8538, 0.0, 0.5205),
				Vector3.new(-0.1661, -0.9477, -0.2724)
			),
		},
		{
			Name = "Wing_R_Detail10",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.3215, 0.196, 0.9749),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0238, -0.7227, -0.0445),
				Vector3.new(-0.9824, -0.187, 0.0),
				Vector3.new(-0.0019, 0.0099, -0.9999)
			),
		},
		{
			Name = "Wing_R_Detail11",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.3215, 0.196, 0.9221),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.072, -0.561, 0.0372),
				Vector3.new(-0.9632, -0.2688, 0.0),
				Vector3.new(0.04, -0.1433, -0.9889)
			),
		},
		{
			Name = "Wing_R_Detail12",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.3215, 0.196, 0.9021),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1679, -0.3993, 0.1189),
				Vector3.new(-0.9331, -0.3595, 0.0),
				Vector3.new(0.1133, -0.2941, -0.9491)
			),
		},
		{
			Name = "Wing_R_Detail13",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1905, 0.3125, 0.917),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2637, -0.2375, 0.2006),
				Vector3.new(-0.0, 0.5142, 0.8577),
				Vector3.new(-0.9147, -0.3465, 0.2077)
			),
		},
		{
			Name = "Wing_R_Detail14",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1767, 0.2686, 1.1423),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5512, 0.2477, 0.4456),
				Vector3.new(-0.8421, 0.0, 0.5393),
				Vector3.new(-0.2272, -0.9069, -0.3548)
			),
		},
		{
			Name = "Wing_R_Detail15",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1817, 0.2979, 0.9653),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3595, -0.0758, 0.2823),
				Vector3.new(-0.0, 0.6704, 0.742),
				Vector3.new(-0.8936, -0.333, 0.3009)
			),
		},
		{
			Name = "Wing_R_Detail16",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1685, 0.2738, 1.0423),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4554, 0.0859, 0.364),
				Vector3.new(-0.0, 0.7912, 0.6116),
				Vector3.new(-0.8795, -0.291, 0.3765)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.8218, 0.8195, 1.4854),
			Offset = CFrame.new(Vector3.new(0.3405, -0.4131, 2.0446)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(0.3281, 0.3784, 0.3577),
			Offset = CFrame.new(Vector3.new(0.3964, 0.3284, 0.7681)),
		},
		{
			Name = "Tail1_Detail2",
			Parent = "Tail1",
			Key = "C",
			Size = Vector3.new(0.223, 0.2504, 0.4764),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3293, 0.519, 0.8007),
				Vector3.new(0.0, 0.335, -0.9422),
				Vector3.new(-0.9827, -0.1745, -0.062)
			),
		},
	},
}
MysteryBlueprints["mys_comet_fox"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1E3A8A"),
		B = Color3.fromHex("312E81"),
		C = Color3.fromHex("38BDF8"),
		G = Color3.fromHex("A855F7"),
		K = Color3.fromHex("0F172A"),
		W = Color3.fromHex("F0F9FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(0.884, 1.1165, 2.0866),
			Offset = CFrame.new(Vector3.new(0.0, 1.2997, -0.0593)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.6094, 0.7809, 0.7515),
			Offset = CFrame.new(Vector3.new(0.0134, -0.1046, -0.6282)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.2357, 0.3241, 0.8167),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.01, -0.9761),
				Vector3.new(0.0, -0.2255, 0.9742),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.2357, 0.3241, 0.8167),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.01, -0.9761),
				Vector3.new(0.0, -0.2255, 0.9742),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.2356, 0.324, 0.6702),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1326, 0.096, -0.9761),
				Vector3.new(0.0, -0.2762, 0.9611),
				Vector3.new(-0.9951, 0.0951, 0.0273)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.2356, 0.324, 0.6702),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1326, 0.096, -0.9761),
				Vector3.new(0.0, -0.2762, 0.9611),
				Vector3.new(-0.9951, -0.0951, -0.0273)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.2347, 0.3227, 0.5366),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2652, 0.1819, -0.9761),
				Vector3.new(0.0, -0.3542, 0.9352),
				Vector3.new(-0.969, 0.2311, 0.0875)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.2347, 0.3227, 0.5366),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2652, 0.1819, -0.9761),
				Vector3.new(0.0, -0.3542, 0.9352),
				Vector3.new(-0.969, -0.2311, -0.0875)
			),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.8609, 0.7956, 0.851),
			Offset = CFrame.new(Vector3.new(0.0, 0.6321, -0.9639)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.3735, 0.3542, 0.4308),
			Offset = CFrame.new(Vector3.new(0.0, -0.1125, -0.4977)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3463, 0.2344, 0.652),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.354, 0.5026, 0.0696),
				Vector3.new(0.9463, 0.3234, -0.0),
				Vector3.new(-0.0292, 0.0855, -0.9959)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3463, 0.2344, 0.652),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.354, 0.5026, 0.0696),
				Vector3.new(0.9463, -0.3234, 0.0),
				Vector3.new(0.0292, 0.0855, -0.9959)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.235, 0.235, 0.5946),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2926, -0.1183, -0.3151),
				Vector3.new(-0.4397, 0.0, -0.8982),
				Vector3.new(-0.148, -0.9863, 0.0725)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.235, 0.235, 0.5946),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2926, -0.1183, -0.3151),
				Vector3.new(-0.4397, 0.0, 0.8982),
				Vector3.new(0.148, -0.9863, 0.0725)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2092, 0.1416, 0.5531),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.354, 0.4437, -0.0884),
				Vector3.new(0.9243, 0.3818, -0.0),
				Vector3.new(-0.0407, 0.0985, -0.9943)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2092, 0.1416, 0.5531),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.354, 0.4437, -0.0884),
				Vector3.new(0.9243, -0.3818, 0.0),
				Vector3.new(0.0407, 0.0985, -0.9943)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.1326, 0.0898, 0.395),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.354, 0.3442, -0.1432),
				Vector3.new(0.8432, 0.5376, -0.0),
				Vector3.new(-0.0802, 0.1258, -0.9888)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.1326, 0.0898, 0.395),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.354, 0.3442, -0.1432),
				Vector3.new(0.8432, -0.5376, 0.0),
				Vector3.new(0.0802, 0.1258, -0.9888)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1414, 0.0722, 0.2882),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2251, 0.0409, -0.4518),
				Vector3.new(0.4363, 0.8998, -0.0),
				Vector3.new(-0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1414, 0.0722, 0.2882),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2251, 0.0409, -0.4518),
				Vector3.new(0.4363, -0.8998, 0.0),
				Vector3.new(0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0884, 0.0722, 0.2882),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2251, 0.0409, -0.4846),
				Vector3.new(0.4363, 0.8998, -0.0),
				Vector3.new(-0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0884, 0.0722, 0.2882),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2251, 0.0409, -0.4846),
				Vector3.new(0.4363, -0.8998, 0.0),
				Vector3.new(0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.144, 0.1017, 0.0876),
			Offset = CFrame.new(Vector3.new(0.0, -0.1441, -0.7326)),
		},
		{
			Name = "Head_Detail15",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0457, 0.0722, 0.2882),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2251, 0.0409, -0.5034),
				Vector3.new(0.4363, 0.8998, -0.0),
				Vector3.new(-0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Head_Detail16",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0457, 0.0722, 0.2882),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2251, 0.0409, -0.5034),
				Vector3.new(0.4363, -0.8998, 0.0),
				Vector3.new(0.3129, 0.1517, -0.9376)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3685, 0.7367, 0.5636),
			Offset = CFrame.new(Vector3.new(-0.3152, -0.2601, -0.5955)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "A",
			Size = Vector3.new(0.3742, 0.8701, 0.3241),
			Offset = CFrame.new(Vector3.new(-0.0081, -0.4424, 0.0)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "B",
			Size = Vector3.new(0.2608, 0.1812, 0.3512),
			Offset = CFrame.new(Vector3.new(-0.0024, -0.9381, -0.0737)),
		},
		{
			Name = "Arm_L_Detail3",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0896, -0.9716, -0.2452),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Arm_L_Detail4",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0733, -0.9716, -0.2452),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Arm_L_Detail5",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.1984),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0081, -0.9716, -0.2452),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3742, 0.9969, 0.6291),
			Offset = CFrame.new(Vector3.new(-0.3233, -0.6644, 0.7863)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "A",
			Size = Vector3.new(0.3685, 0.7367, 0.5636),
			Offset = CFrame.new(Vector3.new(0.0081, 0.4043, 0.0343)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.2608, 0.1812, 0.3512),
			Offset = CFrame.new(Vector3.new(0.0057, -0.5338, -0.0393)),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0814, -0.5673, -0.2108),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0814, -0.5673, -0.2108),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Leg_L_Detail5",
			Parent = "Leg_L",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.1984),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, -0.5673, -0.2108),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3685, 0.7367, 0.5636),
			Offset = CFrame.new(Vector3.new(0.3314, -0.2601, -0.5955)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "A",
			Size = Vector3.new(0.3742, 0.8701, 0.3241),
			Offset = CFrame.new(Vector3.new(-0.0081, -0.4424, 0.0)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "B",
			Size = Vector3.new(0.2608, 0.1812, 0.3512),
			Offset = CFrame.new(Vector3.new(-0.0024, -0.9381, -0.0737)),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0733, -0.9716, -0.2452),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Arm_R_Detail4",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0896, -0.9716, -0.2452),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Arm_R_Detail5",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.1984),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0081, -0.9716, -0.2452),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3742, 0.9969, 0.6291),
			Offset = CFrame.new(Vector3.new(0.3233, -0.6644, 0.7863)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "A",
			Size = Vector3.new(0.3685, 0.7367, 0.5636),
			Offset = CFrame.new(Vector3.new(0.0081, 0.4043, 0.0343)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.2608, 0.1812, 0.3512),
			Offset = CFrame.new(Vector3.new(0.0057, -0.5338, -0.0393)),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0814, -0.5673, -0.2108),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, 0.0594, 0.1144)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.2),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0814, -0.5673, -0.2108),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-0.9917, -0.0594, -0.1144)
			),
		},
		{
			Name = "Leg_R_Detail5",
			Parent = "Leg_R",
			Key = "K",
			Size = Vector3.new(0.0766, 0.0781, 0.1984),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0, -0.5673, -0.2108),
				Vector3.new(0.0, -0.8876, 0.4605),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(1.0404, 1.3282, 0.9242),
			Offset = CFrame.new(Vector3.new(-0.4975, 0.5398, 1.4028)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "W",
			Size = Vector3.new(0.3815, 0.6302, 0.3187),
			Offset = CFrame.new(Vector3.new(-0.4028, 0.7227, 0.2765)),
		},
		{
			Name = "Tail1_Detail2",
			Parent = "Tail1",
			Key = "C",
			Size = Vector3.new(0.2652, 0.1429, 0.8567),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4982, 0.4363, 0.179),
				Vector3.new(0.8496, 0.5275, -0.0),
				Vector3.new(-0.0181, 0.0292, -0.9994)
			),
		},
		{
			Name = "Tail2",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(1.0341, 1.3416, 0.9242),
			Offset = CFrame.new(Vector3.new(0.4914, 0.5401, 1.4028)),
		},
		{
			Name = "Tail2_Detail1",
			Parent = "Tail2",
			Key = "W",
			Size = Vector3.new(0.5581, 0.6212, 0.3187),
			Offset = CFrame.new(Vector3.new(0.4972, 0.7294, 0.2765)),
		},
		{
			Name = "Tail2_Detail2",
			Parent = "Tail2",
			Key = "C",
			Size = Vector3.new(0.2652, 0.1429, 0.7835),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4143, 0.436, 0.179),
				Vector3.new(0.9291, -0.3698, 0.0),
				Vector3.new(0.0139, 0.0349, -0.9993)
			),
		},
		{
			Name = "TailTip",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.4481, 1.7417, 0.9093),
			Offset = CFrame.new(Vector3.new(-0.013, 0.7743, 1.4174)),
		},
		{
			Name = "TailTip_Detail1",
			Parent = "TailTip",
			Key = "W",
			Size = Vector3.new(0.3109, 0.5429, 0.3186),
			Offset = CFrame.new(Vector3.new(0.004, 1.0753, 0.2619)),
		},
		{
			Name = "TailTip_Detail2",
			Parent = "TailTip",
			Key = "G",
			Size = Vector3.new(0.2652, 0.1429, 0.8537),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0321, 0.6719, 0.1645),
				Vector3.new(0.9955, 0.095, -0.0),
				Vector3.new(-0.0033, 0.0344, -0.9994)
			),
		},
	},
}
MysteryBlueprints["mys_eclipse_sphinx"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("27213C"),
		B = Color3.fromHex("433666"),
		C = Color3.fromHex("F5B942"),
		G = Color3.fromHex("FFDF7A"),
		K = Color3.fromHex("0B0816"),
		W = Color3.fromHex("F8F4FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(0.6999, 1.0844, 0.6999),
			Offset = CFrame.new(Vector3.new(0.0, 1.8659, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.8757, 0.1852, 0.8328),
			Offset = CFrame.new(Vector3.new(0.0, 0.3074, 0.0)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5334, 0.0856, 0.5334),
			Offset = CFrame.new(Vector3.new(0.0, -0.4969, 0.0)),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.1137, 0.9154, 0.8383),
			Offset = CFrame.new(Vector3.new(0.0, -0.9505, 0.5746)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4947, 0.5522, 0.66),
			Offset = CFrame.new(Vector3.new(0.0, 0.7392, -0.129)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.9636, 0.9636, 0.1043),
			Offset = CFrame.new(Vector3.new(0.0, 0.1016, 0.4741)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(1.0437, 1.0442, 0.085),
			Offset = CFrame.new(Vector3.new(-0.0002, 0.1016, 0.4351)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.9624, 0.9627, 0.0513),
			Offset = CFrame.new(Vector3.new(-0.0001, 0.1016, 0.4005)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.2674, 0.27, 0.3793),
			Offset = CFrame.new(Vector3.new(0.0, -0.0187, -0.391)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1735, 0.1735, 0.4373),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1566, 0.3579, 0.0384),
				Vector3.new(0.9904, 0.138, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1735, 0.1735, 0.4373),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1566, 0.3579, 0.0384),
				Vector3.new(0.9904, -0.138, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.2657, -0.1055, 0.1075)),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.2774, -0.1765, 0.1075)),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.2892, -0.2475, 0.1075)),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.3009, -0.3185, 0.1075)),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.2657, -0.1055, 0.1075)),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.2774, -0.1765, 0.1075)),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.2892, -0.2475, 0.1075)),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.3009, -0.3185, 0.1075)),
		},
		{
			Name = "Head_Detail15",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.254, -0.0345, 0.1075)),
		},
		{
			Name = "Head_Detail16",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.254, -0.0345, 0.1075)),
		},
		{
			Name = "Head_Detail17",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.2188, 0.1784, 0.1075)),
		},
		{
			Name = "Head_Detail18",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.2306, 0.1075, 0.1075)),
		},
		{
			Name = "Head_Detail19",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.2188, 0.1784, 0.1075)),
		},
		{
			Name = "Head_Detail20",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.2306, 0.1075, 0.1075)),
		},
		{
			Name = "Head_Detail21",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(-0.2423, 0.0365, 0.1075)),
		},
		{
			Name = "Head_Detail22",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.1301, 0.0837, 0.3622),
			Offset = CFrame.new(Vector3.new(0.2423, 0.0365, 0.1075)),
		},
		{
			Name = "Head_Detail23",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0809, 0.0809, 0.4373),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1566, 0.3579, -0.0482),
				Vector3.new(0.9904, 0.138, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail24",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0809, 0.0809, 0.4373),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1566, 0.3579, -0.0482),
				Vector3.new(0.9904, -0.138, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail25",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0632, 0.1458, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.602, 0.1016, 0.4351),
				Vector3.new(0.0, 0.0, 1.0),
				Vector3.new(0.0, -1.0, 0.0)
			),
		},
		{
			Name = "Head_Detail26",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0632, 0.1458, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.602, 0.1016, 0.4351),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-0.0, -1.0, -0.0)
			),
		},
		{
			Name = "Head_Detail27",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0632, 0.1458, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.7036, 0.4351),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail28",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4257, -0.3241, 0.4351),
				Vector3.new(-0.7071, -0.7071, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail29",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4257, -0.3241, 0.4351),
				Vector3.new(-0.7071, 0.7071, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail30",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4257, 0.5273, 0.4351),
				Vector3.new(0.7071, -0.7071, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail31",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4257, 0.5273, 0.4351),
				Vector3.new(0.7071, 0.7071, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail32",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2304, 0.6578, 0.4351),
				Vector3.new(0.9239, -0.3827, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail33",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2304, 0.6578, 0.4351),
				Vector3.new(0.9239, 0.3827, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail34",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, -0.5004, 0.4351),
				Vector3.new(-1.0, -0.0, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail35",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5562, 0.332, 0.4351),
				Vector3.new(0.3827, -0.9239, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail36",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5562, 0.332, 0.4351),
				Vector3.new(0.3827, 0.9239, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail37",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2304, -0.4546, 0.4351),
				Vector3.new(-0.9239, -0.3827, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail38",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2304, -0.4546, 0.4351),
				Vector3.new(-0.9239, 0.3827, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail39",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5562, -0.1288, 0.4351),
				Vector3.new(-0.3827, -0.9239, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail40",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1458, 0.0632, 0.2673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5562, -0.1288, 0.4351),
				Vector3.new(-0.3827, 0.9239, 0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Head_Detail41",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.061, 0.1418, 0.1747),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.1817, -0.2898),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail42",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1219, 0.0938, 0.0735),
			Offset = CFrame.new(Vector3.new(0.0, -0.0742, -0.594)),
		},
		{
			Name = "Head_Detail43",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0437, 0.0564, 0.1673),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1384, 0.0462, -0.3191),
				Vector3.new(-0.4985, 0.0, -0.8669),
				Vector3.new(-0.2916, -0.9417, 0.1677)
			),
		},
		{
			Name = "Head_Detail44",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0437, 0.0564, 0.1673),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1384, 0.0462, -0.3191),
				Vector3.new(-0.4985, 0.0, 0.8669),
				Vector3.new(0.2916, -0.9417, 0.1677)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3484, 1.1646, 0.4022),
			Offset = CFrame.new(Vector3.new(-0.1794, -1.1479, -0.0073)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "A",
			Size = Vector3.new(0.1917, 0.1442, 0.2806),
			Offset = CFrame.new(Vector3.new(-0.0737, -0.6308, -0.1191)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "C",
			Size = Vector3.new(0.0539, 0.0656, 0.1617),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0193, -0.6698, -0.2435),
				Vector3.new(0.0, -0.8915, 0.453),
				Vector3.new(-0.9924, -0.0559, -0.1099)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "C",
			Size = Vector3.new(0.0539, 0.0656, 0.1617),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1365, -0.6698, -0.2435),
				Vector3.new(0.0, -0.8915, 0.453),
				Vector3.new(-0.9924, 0.0559, 0.1099)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "C",
			Size = Vector3.new(0.0539, 0.0656, 0.1604),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0779, -0.6698, -0.2435),
				Vector3.new(0.0, -0.8915, 0.453),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4254, 0.8727, 0.2697),
			Offset = CFrame.new(Vector3.new(-0.4591, -0.1987, -0.0044)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.2307, 0.2828, 0.233),
			Offset = CFrame.new(Vector3.new(-0.0964, -0.2481, -0.0069)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "A",
			Size = Vector3.new(0.1571, 0.2098, 0.1282),
			Offset = CFrame.new(Vector3.new(-0.1714, -0.5119, -0.0893)),
		},
		{
			Name = "Arm_L_Detail3",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.061, 0.0492, 0.1527),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1076, -0.617, -0.1095),
				Vector3.new(-0.9615, -0.2747, 0.0),
				Vector3.new(-0.057, 0.1993, -0.9783)
			),
		},
		{
			Name = "Arm_L_Detail4",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.061, 0.0492, 0.1519),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1509, -0.617, -0.1095),
				Vector3.new(-0.9666, -0.2564, 0.0),
				Vector3.new(-0.0534, 0.2014, -0.9781)
			),
		},
		{
			Name = "Arm_L_Detail5",
			Parent = "Arm_L",
			Key = "K",
			Size = Vector3.new(0.061, 0.0492, 0.1512),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1942, -0.617, -0.1095),
				Vector3.new(-0.9713, -0.2379, 0.0),
				Vector3.new(-0.0498, 0.2033, -0.9778)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.347, 1.166, 0.4022),
			Offset = CFrame.new(Vector3.new(0.1918, -1.1471, -0.0073)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "A",
			Size = Vector3.new(0.1917, 0.1442, 0.2806),
			Offset = CFrame.new(Vector3.new(0.0697, -0.6315, -0.1191)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "C",
			Size = Vector3.new(0.0539, 0.0656, 0.1617),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0068, -0.6706, -0.2435),
				Vector3.new(0.0, -0.8915, 0.453),
				Vector3.new(-0.9924, 0.0559, 0.1099)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "C",
			Size = Vector3.new(0.0539, 0.0656, 0.1617),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1241, -0.6706, -0.2435),
				Vector3.new(0.0, -0.8915, 0.453),
				Vector3.new(-0.9924, -0.0559, -0.1099)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "C",
			Size = Vector3.new(0.0539, 0.0656, 0.1604),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0655, -0.6706, -0.2435),
				Vector3.new(0.0, -0.8915, 0.453),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4179, 0.8765, 0.2697),
			Offset = CFrame.new(Vector3.new(0.4688, -0.1959, -0.0044)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.2279, 0.2834, 0.233),
			Offset = CFrame.new(Vector3.new(0.0937, -0.2494, -0.0069)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "A",
			Size = Vector3.new(0.1571, 0.2098, 0.1282),
			Offset = CFrame.new(Vector3.new(0.1616, -0.5146, -0.0893)),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.061, 0.0492, 0.1527),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0978, -0.6198, -0.1095),
				Vector3.new(-0.9615, 0.2747, 0.0),
				Vector3.new(0.057, 0.1993, -0.9783)
			),
		},
		{
			Name = "Arm_R_Detail4",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.061, 0.0492, 0.1519),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1411, -0.6198, -0.1095),
				Vector3.new(-0.9666, 0.2564, 0.0),
				Vector3.new(0.0534, 0.2014, -0.9781)
			),
		},
		{
			Name = "Arm_R_Detail5",
			Parent = "Arm_R",
			Key = "K",
			Size = Vector3.new(0.061, 0.0492, 0.1512),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1844, -0.6198, -0.1095),
				Vector3.new(-0.9713, 0.2379, 0.0),
				Vector3.new(0.0498, 0.2033, -0.9778)
			),
		},
	},
}
MysteryBlueprints["mys_rift_stalker"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1E1B38"),
		B = Color3.fromHex("3B1F5C"),
		C = Color3.fromHex("A855F7"),
		G = Color3.fromHex("FF3B8D"),
		K = Color3.fromHex("0B0914"),
		W = Color3.fromHex("F5E8FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.3621, 1.643, 2.243),
			Offset = CFrame.new(Vector3.new(0.0, 1.6749, 0.167)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2356, 0.2477, 0.662),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3354, 0.7684, -1.0846),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2356, 0.2477, 0.662),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3354, 0.7684, -1.0846),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.234, 0.246, 0.58),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2875, 0.5853, -1.0846),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.234, 0.246, 0.58),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2875, 0.5853, -1.0846),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3265, 0.4128, 0.232),
			Offset = CFrame.new(Vector3.new(0.0, 0.6298, -1.1856)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1222, 0.2794, 0.8839),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 1.027, -0.749),
				Vector3.new(0.0, 0.3951, -0.9186),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1222, 0.2794, 0.852),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.8911, -0.3125),
				Vector3.new(0.0, 0.4099, -0.9121),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2313, 0.2432, 0.5017),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2396, 0.4022, -1.0846),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2313, 0.2432, 0.5017),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2396, 0.4022, -1.0846),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1222, 0.2794, 0.8202),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.7553, 0.1241),
				Vector3.new(0.0, 0.4258, -0.9048),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1222, 0.2794, 0.7888),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.6195, 0.5607),
				Vector3.new(0.0, 0.4428, -0.8966),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1222, 0.2794, 0.7576),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.4837, 0.9972),
				Vector3.new(0.0, 0.461, -0.8874),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1654, 0.2649, 0.1008),
			Offset = CFrame.new(Vector3.new(0.0074, 0.6298, -1.3122)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.0827, 0.943, 1.2573),
			Offset = CFrame.new(Vector3.new(0.0, 0.3818, -1.6707)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.4715, 0.3143, 0.454),
			Offset = CFrame.new(Vector3.new(0.0, -0.1358, -0.553)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1324, 0.2851, 0.8775),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5627, 0.6791, 0.5336),
				Vector3.new(0.0, 0.7593, -0.6508),
				Vector3.new(-0.9174, -0.259, -0.3022)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1324, 0.2851, 0.8775),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5627, 0.6791, 0.5336),
				Vector3.new(0.0, 0.7593, -0.6508),
				Vector3.new(-0.9174, 0.259, 0.3022)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.4042, 0.3047, 0.2686),
			Offset = CFrame.new(Vector3.new(-0.241, 0.1276, -0.6158)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.4042, 0.3047, 0.2686),
			Offset = CFrame.new(Vector3.new(0.2588, 0.1324, -0.6158)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.267, 0.1921, 0.6298),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3137, 0.2971, -0.5955),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.267, 0.1921, 0.6298),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3137, 0.2971, -0.5955),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1786, 0.0999, 0.4412),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2608, 0.1857, -0.7476),
				Vector3.new(0.4605, 0.8877, -0.0),
				Vector3.new(-0.0443, 0.023, -0.9988)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1786, 0.0999, 0.4412),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2608, 0.1857, -0.7476),
				Vector3.new(0.4605, -0.8877, 0.0),
				Vector3.new(0.0443, 0.023, -0.9988)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0869, 0.119, 0.3164),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4319, -0.0113, -0.6036),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0869, 0.119, 0.3164),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4319, -0.0113, -0.6036),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.6212, 1.4322, 0.6418),
			Offset = CFrame.new(Vector3.new(-0.7801, -0.6786, -1.1895)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.1041, 0.3124, 1.0102),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2725, -0.7053, -0.6752),
				Vector3.new(0.8836, 0.0, -0.4683),
				Vector3.new(0.0971, -0.9782, 0.1833)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.5383, 1.2346, 0.6352),
			Offset = CFrame.new(Vector3.new(-0.6419, -0.898, 0.9747)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.5089, 0.2897, 0.5437),
			Offset = CFrame.new(Vector3.new(-0.0066, -0.5249, -0.1621)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.147, 0.1218, 0.3978),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0178, -0.5984, -0.4584),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.147, 0.1218, 0.3419),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1951, -0.5984, -0.4187),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.147, 0.1218, 0.3419),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1595, -0.5984, -0.4187),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.6212, 1.4322, 0.6418),
			Offset = CFrame.new(Vector3.new(0.7801, -0.6786, -1.1895)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.1041, 0.3124, 1.0102),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2725, -0.7053, -0.6752),
				Vector3.new(0.8836, -0.0, 0.4683),
				Vector3.new(-0.0971, -0.9782, 0.1833)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.5383, 1.2346, 0.6352),
			Offset = CFrame.new(Vector3.new(0.6419, -0.898, 0.9747)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.5089, 0.2897, 0.5437),
			Offset = CFrame.new(Vector3.new(0.029, -0.5249, -0.1621)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.147, 0.1218, 0.3978),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0178, -0.5984, -0.4584),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.147, 0.1218, 0.3419),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1951, -0.5984, -0.4187),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.147, 0.1218, 0.3419),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1595, -0.5984, -0.4187),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3143, 1.3914, 1.2631),
			Offset = CFrame.new(Vector3.new(0.0, 0.3497, 2.052)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(0.1048, 0.4191, 0.9955),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 1.0799, 0.8855),
				Vector3.new(0.0, 0.6139, -0.7894),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
	},
}
MysteryBlueprints["mys_prism_mantis"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("0D9488"),
		B = Color3.fromHex("115E59"),
		C = Color3.fromHex("67E8F9"),
		G = Color3.fromHex("F0ABFC"),
		K = Color3.fromHex("0A1C1E"),
		W = Color3.fromHex("ECFEFF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(0.7013, 1.2377, 0.9932),
			Offset = CFrame.new(Vector3.new(0.0, 1.5428, 0.1746)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0906, 0.0953, 0.2546),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.129, 0.3146, -0.5129),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0906, 0.0953, 0.2546),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.129, 0.3146, -0.5129),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.09, 0.0946, 0.2231),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1106, 0.2442, -0.5129),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.09, 0.0946, 0.2231),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1106, 0.2442, -0.5129),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.1256, 0.1588, 0.0892),
			Offset = CFrame.new(Vector3.new(0.0, 0.2613, -0.5518)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.089, 0.0935, 0.193),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0922, 0.1737, -0.5129),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.089, 0.0935, 0.193),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0922, 0.1737, -0.5129),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0636, 0.1019, 0.0388),
			Offset = CFrame.new(Vector3.new(0.0028, 0.2613, -0.6005)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.7448, 0.5078, 0.459),
			Offset = CFrame.new(Vector3.new(0.0, 0.956, -0.4567)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4652, 0.7305, 0.2575),
			Offset = CFrame.new(Vector3.new(-0.3697, 0.6306, -0.1256)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4652, 0.7305, 0.2575),
			Offset = CFrame.new(Vector3.new(0.3697, 0.6306, -0.1256)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2793, 0.3385, 0.2504),
			Offset = CFrame.new(Vector3.new(-0.3224, 0.0403, -0.1746)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2793, 0.3385, 0.2504),
			Offset = CFrame.new(Vector3.new(0.3224, 0.0403, -0.1746)),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6463, 0.6838, 0.9253),
			Offset = CFrame.new(Vector3.new(-0.5149, 0.4955, -0.777)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.0956, 0.4064, 1.0934),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1232, -0.7621, -0.741),
				Vector3.new(0.0, -0.5145, 0.8575),
				Vector3.new(-0.9671, -0.2181, -0.1308)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.6424, 1.0541, 0.4416),
			Offset = CFrame.new(Vector3.new(-0.6276, -0.8691, 0.4211)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.5904, 1.171, 0.2353),
			Offset = CFrame.new(Vector3.new(0.0543, 0.0628, -0.4148)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.4396, 0.2503, 0.4696),
			Offset = CFrame.new(Vector3.new(-0.1856, -0.4487, -0.4649)),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.127, 0.1052, 0.3436),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1952, -0.5121, -0.7208),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.127, 0.1052, 0.2953),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3484, -0.5121, -0.6866),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail5",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.127, 0.1052, 0.2953),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0421, -0.5121, -0.6866),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1612, 0.4302, 1.2426),
			Offset = CFrame.new(Vector3.new(-0.6045, 0.6738, 0.4534)),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6449, 0.6709, 0.9253),
			Offset = CFrame.new(Vector3.new(0.5246, 0.493, -0.777)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.0956, 0.4064, 1.0934),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1135, -0.7596, -0.741),
				Vector3.new(0.0, -0.5145, 0.8575),
				Vector3.new(-0.9671, 0.2181, 0.1308)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.6593, 1.0577, 0.4416),
			Offset = CFrame.new(Vector3.new(0.6265, -0.8668, 0.4211)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.5978, 1.1843, 0.2353),
			Offset = CFrame.new(Vector3.new(-0.0438, 0.0671, -0.4148)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.4396, 0.2503, 0.4696),
			Offset = CFrame.new(Vector3.new(0.206, -0.4518, -0.4649)),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.127, 0.1052, 0.3436),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1963, -0.5152, -0.7208),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.127, 0.1052, 0.2953),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3495, -0.5152, -0.6866),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail5",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.127, 0.1052, 0.2953),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0432, -0.5152, -0.6866),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1612, 0.4302, 1.2426),
			Offset = CFrame.new(Vector3.new(0.6045, 0.6738, 0.4534)),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.5864, 0.7802, 1.0436),
			Offset = CFrame.new(Vector3.new(0.0, -0.6928, 0.9348)),
		},
	},
}
MysteryBlueprints["mys_void_lantern"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1F1938"),
		B = Color3.fromHex("372C63"),
		C = Color3.fromHex("CBD5E1"),
		G = Color3.fromHex("4ADE80"),
		K = Color3.fromHex("080712"),
		W = Color3.fromHex("E2E8F0"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.4021, 1.9362, 1.4021),
			Offset = CFrame.new(Vector3.new(0.0, 1.5578, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1952, 0.2052, 0.5484),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2779, 0.4017, -0.495),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1952, 0.2052, 0.5484),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2779, 0.4017, -0.495),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1938, 0.2038, 0.4805),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2382, 0.25, -0.495),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1938, 0.2038, 0.4805),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2382, 0.25, -0.495),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.2705, 0.3419, 0.1922),
			Offset = CFrame.new(Vector3.new(0.0, 0.2869, -0.5786)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1916, 0.2015, 0.4156),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1985, 0.0983, -0.495),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1916, 0.2015, 0.4156),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1985, 0.0983, -0.495),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3472, 0.0801, 0.5053),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.7047, -1.1981, 0.0),
				Vector3.new(-0.9645, -0.2642, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3472, 0.0801, 0.5053),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.7047, -1.1981, 0.0),
				Vector3.new(-0.9645, 0.2642, 0.0),
				Vector3.new(-0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0801, 0.347, 0.5053),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3524, -1.1981, 0.6103),
				Vector3.new(-0.0, 0.2309, 0.973),
				Vector3.new(-0.9912, -0.1285, 0.0305)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0801, 0.347, 0.5053),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3524, -1.1981, 0.6103),
				Vector3.new(-0.0, 0.2309, 0.973),
				Vector3.new(-0.9912, 0.1285, -0.0305)
			),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0801, 0.347, 0.5053),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3524, -1.1981, -0.6103),
				Vector3.new(0.0, -0.2309, 0.973),
				Vector3.new(-0.9912, 0.1285, 0.0305)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0801, 0.347, 0.5053),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3524, -1.1981, -0.6103),
				Vector3.new(0.0, -0.2309, 0.973),
				Vector3.new(-0.9912, -0.1285, -0.0305)
			),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.137, 0.2195, 0.0835),
			Offset = CFrame.new(Vector3.new(0.0061, 0.2869, -0.6835)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.9138, 0.812, 0.9147),
			Offset = CFrame.new(Vector3.new(0.0264, 1.5301, 0.1221)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.617, 0.6944, 0.617),
			Offset = CFrame.new(Vector3.new(-0.0264, -0.0835, -0.2556)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2671, 0.3205, 0.1436),
			Offset = CFrame.new(Vector3.new(-0.0264, -0.0612, -0.5969)),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.7579, 0.5806, 0.5449),
			Offset = CFrame.new(Vector3.new(-0.823, 0.6598, -0.1799)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.4807, 0.454, 0.4163),
			Offset = CFrame.new(Vector3.new(-0.3491, -0.9936, -0.2504)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.3472, 0.4273, 0.3112),
			Offset = CFrame.new(Vector3.new(-0.3491, -0.9936, -0.2504)),
		},
		{
			Name = "Arm_L_Detail3",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.0534, 0.3472, 0.0534),
			Offset = CFrame.new(Vector3.new(-0.3491, -0.4669, -0.2504)),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.7579, 0.5806, 0.5449),
			Offset = CFrame.new(Vector3.new(0.823, 0.6598, -0.1799)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.4807, 0.454, 0.4163),
			Offset = CFrame.new(Vector3.new(0.3491, -0.9936, -0.2504)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.3472, 0.4273, 0.3112),
			Offset = CFrame.new(Vector3.new(0.3491, -0.9936, -0.2504)),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.0534, 0.3472, 0.0534),
			Offset = CFrame.new(Vector3.new(0.3491, -0.4669, -0.2504)),
		},
	},
}
MysteryBlueprints["mys_shatter_knight"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("334155"),
		B = Color3.fromHex("1E293B"),
		C = Color3.fromHex("94A3B8"),
		G = Color3.fromHex("38BDF8"),
		K = Color3.fromHex("0F172A"),
		W = Color3.fromHex("F1F5F9"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.3911, 0.9804, 1.2048),
			Offset = CFrame.new(Vector3.new(0.0, 1.8769, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.4336, 0.5565, 0.2515),
			Offset = CFrame.new(Vector3.new(0.0, 0.0736, -0.4784)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.7419, 0.5565, 0.6425),
			Offset = CFrame.new(Vector3.new(0.0, 0.9569, -0.0368)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2385, 0.1192, 0.5857),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4784, 0.5152, 0.092),
				Vector3.new(0.8493, 0.5279, -0.0),
				Vector3.new(-0.0896, 0.1441, -0.9855)
			),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2385, 0.1192, 0.5857),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4784, 0.5152, 0.092),
				Vector3.new(0.8493, -0.5279, 0.0),
				Vector3.new(0.0896, 0.1441, -0.9855)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3842, 0.1192, 0.0795),
			Offset = CFrame.new(Vector3.new(0.0, 0.0221, -0.3607)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.053, 0.106, 0.371),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.0221, -0.4048),
				Vector3.new(0.0, 0.0, 1.0),
				Vector3.new(0.0, -1.0, 0.0)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4268, 1.0482, 0.5711),
			Offset = CFrame.new(Vector3.new(-0.8964, -0.3731, -0.1572)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.6262, 0.563, 0.5278),
			Offset = CFrame.new(Vector3.new(0.0247, 0.8192, 0.1572)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3961, 0.9011, 0.35),
			Offset = CFrame.new(Vector3.new(-0.3686, -1.205, -0.0171)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.3745, 0.2132, 0.4),
			Offset = CFrame.new(Vector3.new(-0.0206, -0.3822, -0.1133)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1081, 0.0896, 0.2927),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0289, -0.4363, -0.3313),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1081, 0.0896, 0.2516),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1593, -0.4363, -0.3021),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1081, 0.0896, 0.2516),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1016, -0.4363, -0.3021),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4268, 1.0482, 0.5711),
			Offset = CFrame.new(Vector3.new(0.8964, -0.3731, -0.1572)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.6262, 0.563, 0.5278),
			Offset = CFrame.new(Vector3.new(-0.0247, 0.8192, 0.1572)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "A",
			Size = Vector3.new(0.2915, 0.106, 1.9214),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0752, 0.8515, -0.2365),
				Vector3.new(0.9999, -0.0138, 0.0),
				Vector3.new(-0.0001, -0.0103, -0.9999)
			),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "A",
			Size = Vector3.new(0.2915, 0.106, 1.9214),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1309, 0.8515, -0.2365),
				Vector3.new(0.9999, 0.0138, -0.0),
				Vector3.new(0.0001, -0.0103, -0.9999)
			),
		},
		{
			Name = "Arm_R_Detail4",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.0662, 0.1325, 1.7224),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0278, 0.8147, -0.2476),
				Vector3.new(0.0, -0.0077, -1.0),
				Vector3.new(-1.0, 0.0, -0.0)
			),
		},
		{
			Name = "Arm_R_Detail5",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.1079, 0.475, 0.1592),
			Offset = CFrame.new(Vector3.new(-0.0342, -0.5469, -0.1997)),
		},
		{
			Name = "Arm_R_Detail6",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.5631, 0.106, 0.1192),
			Offset = CFrame.new(Vector3.new(-0.0278, -0.2672, -0.2255)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3961, 0.9011, 0.35),
			Offset = CFrame.new(Vector3.new(0.3686, -1.205, -0.0171)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.3745, 0.2132, 0.4),
			Offset = CFrame.new(Vector3.new(0.0371, -0.3822, -0.1133)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1081, 0.0896, 0.2927),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0289, -0.4363, -0.3313),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1081, 0.0896, 0.2516),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1593, -0.4363, -0.3021),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1081, 0.0896, 0.2516),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1016, -0.4363, -0.3021),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_mirror_hydra"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("3B82F6"),
		B = Color3.fromHex("1D4ED8"),
		C = Color3.fromHex("C4B5FD"),
		G = Color3.fromHex("67E8F9"),
		K = Color3.fromHex("0F172A"),
		W = Color3.fromHex("EFF6FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.3407, 1.698, 1.6262),
			Offset = CFrame.new(Vector3.new(0.2608, 0.8457, 0.1474)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2496, 0.2624, 0.7013),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.6162, 0.5053, -0.7965),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2496, 0.2624, 0.7013),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0945, 0.5053, -0.7965),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2479, 0.2606, 0.6145),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5654, 0.3113, -0.7965),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2479, 0.2606, 0.6145),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0437, 0.3113, -0.7965),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3459, 0.4373, 0.2457),
			Offset = CFrame.new(Vector3.new(-0.2608, 0.3585, -0.9034)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2451, 0.2576, 0.5315),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5147, 0.1173, -0.7965),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2451, 0.2576, 0.5315),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.007, 0.1173, -0.7965),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1752, 0.2807, 0.1068),
			Offset = CFrame.new(Vector3.new(-0.253, 0.3585, -1.0376)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4916, 1.1829, 0.8898),
			Offset = CFrame.new(Vector3.new(-0.2751, 1.3739, -0.4884)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.5473, 0.5172, 0.7209),
			Offset = CFrame.new(Vector3.new(0.0263, 0.5991, -0.5142)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2463, 0.0739, 0.6563),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3475, 0.7967, -0.1722),
				Vector3.new(0.6941, 0.7199, -0.0),
				Vector3.new(-0.1756, 0.1693, -0.9698)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2463, 0.0739, 0.6563),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.376, 0.7967, -0.1722),
				Vector3.new(0.6941, -0.7199, 0.0),
				Vector3.new(0.1756, 0.1693, -0.9698)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2463, 0.0739, 0.5851),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1866, 0.8301, -0.1722),
				Vector3.new(0.8919, 0.4521, -0.0),
				Vector3.new(-0.1237, 0.2441, -0.9618)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2463, 0.0739, 0.5851),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2151, 0.8301, -0.1722),
				Vector3.new(0.8919, -0.4521, 0.0),
				Vector3.new(0.1237, 0.2441, -0.9618)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0739, 0.2463, 0.5473),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0142, 0.842, -0.1722),
				Vector3.new(0.0, 0.2925, -0.9563),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1541, 0.1108, 0.349),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1596, 0.7677, -0.8486),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1541, 0.1108, 0.349),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1881, 0.7677, -0.8486),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2298, 0.1614, 0.1488),
			Offset = CFrame.new(Vector3.new(-0.1192, 0.6741, -0.8599)),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2298, 0.1614, 0.1488),
			Offset = CFrame.new(Vector3.new(0.1578, 0.6761, -0.8599)),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1031, 0.0576, 0.2348),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1303, 0.6931, -0.9329),
				Vector3.new(0.3813, 0.9244, -0.0),
				Vector3.new(-0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1031, 0.0576, 0.2348),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1587, 0.6931, -0.9329),
				Vector3.new(0.3813, -0.9244, 0.0),
				Vector3.new(0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0501, 0.0686, 0.1753),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2251, 0.5968, -0.8531),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0501, 0.0686, 0.1753),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2535, 0.5968, -0.8531),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.8508, 0.9989, 0.7808),
			Offset = CFrame.new(Vector3.new(-0.8939, 1.0878, -0.4602)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "A",
			Size = Vector3.new(0.4742, 0.4433, 0.5526),
			Offset = CFrame.new(Vector3.new(-0.3795, 0.4748, -0.4945)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.2217, 0.0739, 0.5255),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5061, 0.7347, -0.1661),
				Vector3.new(0.7008, 0.7133, -0.0),
				Vector3.new(-0.2507, 0.2463, -0.9362)
			),
		},
		{
			Name = "Arm_L_Detail3",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.2052, 0.1478, 0.1185),
			Offset = CFrame.new(Vector3.new(-0.3703, 0.5158, -0.7956)),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.8508, 0.9989, 0.7808),
			Offset = CFrame.new(Vector3.new(0.3722, 1.0878, -0.4602)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "A",
			Size = Vector3.new(0.4742, 0.4433, 0.5526),
			Offset = CFrame.new(Vector3.new(0.3795, 0.4748, -0.4945)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.2217, 0.0739, 0.5255),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5061, 0.7347, -0.1661),
				Vector3.new(0.7008, -0.7133, 0.0),
				Vector3.new(0.2507, 0.2463, -0.9362)
			),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.2052, 0.1478, 0.1185),
			Offset = CFrame.new(Vector3.new(0.3887, 0.5158, -0.7956)),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(1.0452, 1.3312, 1.2206),
			Offset = CFrame.new(Vector3.new(-0.4263, -0.1009, 1.0223)),
		},
	},
}
MysteryBlueprints["mys_paradox_cube"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1E1B4B"),
		B = Color3.fromHex("4338CA"),
		C = Color3.fromHex("FACC15"),
		G = Color3.fromHex("2DD4BF"),
		K = Color3.fromHex("09081A"),
		W = Color3.fromHex("FEF9C3"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "C",
			Size = Vector3.new(3.0849, 2.058, 2.4801),
			Offset = CFrame.new(Vector3.new(0.0, 2.1898, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(2.4659, 2.4237, 1.4725),
			Offset = CFrame.new(Vector3.new(0.0, 0.0, 0.0)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.7668, 2.0543, 1.874),
			Offset = CFrame.new(Vector3.new(0.0, -0.0, 0.0)),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(1.8877, 1.7537, 1.1368),
			Offset = CFrame.new(Vector3.new(0.0, -0.0, 0.0)),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3134, 0.3294, 0.8803),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.446, 0.6188, -0.9069),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3134, 0.3294, 0.8803),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.446, 0.6188, -0.9069),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3111, 0.3271, 0.7713),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3823, 0.3753, -0.9069),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3111, 0.3271, 0.7713),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3823, 0.3753, -0.9069),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.4342, 0.5489, 0.3085),
			Offset = CFrame.new(Vector3.new(0.0, 0.4345, -1.0411)),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3076, 0.3234, 0.6672),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3186, 0.1318, -0.9069),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3076, 0.3234, 0.6672),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3186, 0.1318, -0.9069),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2199, 0.3523, 0.1341),
			Offset = CFrame.new(Vector3.new(0.0098, 0.4345, -1.2095)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.8038, 0.6028, 0.8038),
			Offset = CFrame.new(Vector3.new(0.0, 1.4599, 0.0)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.7737, 0.8038, 0.3571),
			Offset = CFrame.new(Vector3.new(0.0, -1.3482, -0.79)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.4019, 0.4946, 0.2217),
			Offset = CFrame.new(Vector3.new(0.0, -1.3482, -0.9618)),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.6732, 0.7272, 0.6597),
			Offset = CFrame.new(Vector3.new(-1.7182, 0.1876, -0.0802)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.2575, 0.2782, 0.2678),
			Offset = CFrame.new(Vector3.new(-0.1166, 0.07, -0.1345)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6202, 0.7339, 0.6363),
			Offset = CFrame.new(Vector3.new(-1.3509, -1.2475, 0.2013)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.562, 0.32, 0.6004),
			Offset = CFrame.new(Vector3.new(0.2238, -0.2299, -0.1261)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1623, 0.1345, 0.4393),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2114, -0.3111, -0.4533),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1623, 0.1345, 0.3776),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4072, -0.3111, -0.4095),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1623, 0.1345, 0.3776),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0156, -0.3111, -0.4095),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.6732, 0.7272, 0.6597),
			Offset = CFrame.new(Vector3.new(1.7182, 0.1876, -0.0802)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.2575, 0.2782, 0.2678),
			Offset = CFrame.new(Vector3.new(0.1396, 0.07, -0.1345)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6202, 0.7339, 0.6363),
			Offset = CFrame.new(Vector3.new(1.3509, -1.2475, 0.2013)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.562, 0.32, 0.6004),
			Offset = CFrame.new(Vector3.new(-0.199, -0.2299, -0.1261)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1623, 0.1345, 0.4393),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2114, -0.3111, -0.4533),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1623, 0.1345, 0.3776),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4072, -0.3111, -0.4095),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1623, 0.1345, 0.3776),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0156, -0.3111, -0.4095),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_abyss_nautilus"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("155E75"),
		B = Color3.fromHex("0E7490"),
		C = Color3.fromHex("F59E0B"),
		G = Color3.fromHex("5EEAD4"),
		K = Color3.fromHex("08202A"),
		W = Color3.fromHex("ECFEFF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.9503, 3.0578, 3.3148),
			Offset = CFrame.new(Vector3.new(0.0, 1.6963, 0.6518)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1182, 1.9162, 2.0063),
			Offset = CFrame.new(Vector3.new(0.0, -0.6398, 0.6544)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1182, 1.6657, 1.7429),
			Offset = CFrame.new(Vector3.new(0.0, -0.6031, -0.5266)),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1182, 1.4152, 1.4794),
			Offset = CFrame.new(Vector3.new(0.0, 0.2104, -1.1225)),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1182, 1.1646, 1.216),
			Offset = CFrame.new(Vector3.new(0.0, 1.0125, -0.8859)),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1182, 0.9141, 0.9526),
			Offset = CFrame.new(Vector3.new(0.0, 1.2378, -0.2591)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1182, 0.6636, 0.6892),
			Offset = CFrame.new(Vector3.new(0.0, 0.9419, 0.1435)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2585, 0.2717, 0.7261),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3679, 0.8282, -1.8336),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2585, 0.2717, 0.7261),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3679, 0.8282, -1.8336),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2566, 0.2698, 0.6362),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3154, 0.6273, -1.8336),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2566, 0.2698, 0.6362),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3154, 0.6273, -1.8336),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3581, 0.4528, 0.2544),
			Offset = CFrame.new(Vector3.new(0.0, 0.6761, -1.9444)),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2537, 0.2667, 0.5503),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2628, 0.4265, -1.8336),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2537, 0.2667, 0.5503),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2628, 0.4265, -1.8336),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1814, 0.2906, 0.1106),
			Offset = CFrame.new(Vector3.new(0.0081, 0.6761, -2.0833)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(1.2833, 1.1482, 1.2158),
			Offset = CFrame.new(Vector3.new(0.0, 0.2268, -1.543)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.5521, 0.3312, 0.3525),
			Offset = CFrame.new(Vector3.new(-0.3158, 0.1756, -0.648)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.5521, 0.3312, 0.3525),
			Offset = CFrame.new(Vector3.new(0.3401, 0.179, -0.648)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3286, 0.2364, 0.8265),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4117, 0.3965, -0.6213),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3286, 0.2364, 0.8265),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4117, 0.3965, -0.6213),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2199, 0.1229, 0.5415),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3422, 0.1969, -0.8209),
				Vector3.new(0.3144, 0.9493, -0.0),
				Vector3.new(-0.0506, 0.0168, -0.9986)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2199, 0.1229, 0.5415),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3422, 0.1969, -0.8209),
				Vector3.new(0.3144, -0.9493, 0.0),
				Vector3.new(0.0506, 0.0168, -0.9986)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1069, 0.1464, 0.4152),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5668, -0.0081, -0.632),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1069, 0.1464, 0.4152),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5668, -0.0081, -0.632),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.8627, 0.65, 0.9162),
			Offset = CFrame.new(Vector3.new(-0.8679, 0.0826, -2.2039)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6262, 1.2627, 0.6111),
			Offset = CFrame.new(Vector3.new(-0.5692, -0.8165, -1.8012)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.592, 0.337, 0.6325),
			Offset = CFrame.new(Vector3.new(-0.0556, -0.5143, 0.0234)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "G",
			Size = Vector3.new(0.2777, 0.7554, 0.5589),
			Offset = CFrame.new(Vector3.new(0.2817, 0.1471, -0.3212)),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.171, 0.1417, 0.4628),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0687, -0.5997, -0.3212),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.171, 0.1417, 0.3977),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1376, -0.5997, -0.2751),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_L_Detail5",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.171, 0.1417, 0.3977),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2749, -0.5997, -0.2751),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.8627, 0.65, 0.9162),
			Offset = CFrame.new(Vector3.new(0.8679, 0.0826, -2.2039)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6262, 1.2627, 0.6111),
			Offset = CFrame.new(Vector3.new(0.5692, -0.8165, -1.8012)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.592, 0.337, 0.6325),
			Offset = CFrame.new(Vector3.new(0.0817, -0.5143, 0.0234)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "G",
			Size = Vector3.new(0.2686, 0.7622, 0.5589),
			Offset = CFrame.new(Vector3.new(-0.269, 0.1566, -0.3212)),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.171, 0.1417, 0.4628),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0687, -0.5997, -0.3212),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.171, 0.1417, 0.3977),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1376, -0.5997, -0.2751),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_R_Detail5",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.171, 0.1417, 0.3977),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2749, -0.5997, -0.2751),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_tide_seraphim"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("0284C7"),
		B = Color3.fromHex("0369A1"),
		C = Color3.fromHex("7DD3FC"),
		G = Color3.fromHex("34D399"),
		K = Color3.fromHex("082032"),
		W = Color3.fromHex("F0F9FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.1566, 1.1883, 1.5822),
			Offset = CFrame.new(Vector3.new(0.0, 1.4648, 0.0333)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2091, 0.2198, 0.5874),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2976, 0.3739, -0.7119),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2091, 0.2198, 0.5874),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2976, 0.3739, -0.7119),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2076, 0.2182, 0.5146),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2551, 0.2114, -0.7119),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2076, 0.2182, 0.5146),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2551, 0.2114, -0.7119),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.2897, 0.3662, 0.2058),
			Offset = CFrame.new(Vector3.new(0.0, 0.2509, -0.8015)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2053, 0.2158, 0.4452),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2126, 0.0489, -0.7119),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2053, 0.2158, 0.4452),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2126, 0.0489, -0.7119),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1467, 0.2351, 0.0894),
			Offset = CFrame.new(Vector3.new(0.0066, 0.2509, -0.9139)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.7745, 0.5783, 0.8229),
			Offset = CFrame.new(Vector3.new(0.0, 0.2673, -1.1158)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.6026, 0.6972, 0.5212),
			Offset = CFrame.new(Vector3.new(-0.5561, 0.373, -0.3965)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.5923, 0.706, 0.5212),
			Offset = CFrame.new(Vector3.new(0.5609, 0.3661, -0.3965)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3659, 0.2065, 0.2348),
			Offset = CFrame.new(Vector3.new(-0.2104, 0.0944, -0.3942)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3659, 0.2065, 0.2348),
			Offset = CFrame.new(Vector3.new(0.2265, 0.097, -0.3942)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1922, 0.1383, 0.5506),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2743, 0.2417, -0.3764),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1922, 0.1383, 0.5506),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2743, 0.2417, -0.3764),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1286, 0.0719, 0.3642),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.228, 0.1147, -0.5094),
				Vector3.new(0.3408, 0.9401, -0.0),
				Vector3.new(-0.0496, 0.018, -0.9986)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1286, 0.0719, 0.3642),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.228, 0.1147, -0.5094),
				Vector3.new(0.3408, -0.9401, 0.0),
				Vector3.new(0.0496, 0.018, -0.9986)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0625, 0.0856, 0.2766),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3776, -0.0278, -0.3835),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0625, 0.0856, 0.2766),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3776, -0.0278, -0.3835),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.1943, 0.1509, 1.7076),
			Offset = CFrame.new(Vector3.new(-1.327, 0.3162, -0.0333)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "B",
			Size = Vector3.new(0.1128, 0.7016, 1.1384),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3667, -0.4889, 0.6286),
				Vector3.new(-0.5021, 0.0, -0.8648),
				Vector3.new(0.1241, -0.9896, -0.0721)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "G",
			Size = Vector3.new(0.0751, 0.4003, 1.3892),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0349, -0.0, 0.0594),
				Vector3.new(-0.3176, 0.0, -0.9482),
				Vector3.new(-0.2832, -0.9544, 0.0949)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.1943, 0.1509, 1.7076),
			Offset = CFrame.new(Vector3.new(1.327, 0.3162, -0.0333)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "B",
			Size = Vector3.new(0.1128, 0.7016, 1.1384),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3667, -0.4889, 0.6286),
				Vector3.new(-0.5021, 0.0, 0.8648),
				Vector3.new(-0.1241, -0.9896, -0.0721)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "G",
			Size = Vector3.new(0.0751, 0.4003, 1.3892),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0349, -0.0, 0.0594),
				Vector3.new(-0.3176, 0.0, 0.9482),
				Vector3.new(0.2832, -0.9544, 0.0949)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.4573, 0.5514, 1.3358),
			Offset = CFrame.new(Vector3.new(0.0, -0.242, 1.5161)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(0.1185, 0.3046, 0.8058),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2968, 0.3731, 0.93),
				Vector3.new(-0.6854, 0.0, -0.7282),
				Vector3.new(-0.3011, -0.9105, 0.2834)
			),
		},
		{
			Name = "Tail1_Detail2",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(0.1185, 0.3046, 0.8058),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2968, 0.3731, 0.93),
				Vector3.new(-0.6854, 0.0, 0.7282),
				Vector3.new(0.3011, -0.9105, 0.2834)
			),
		},
	},
}
MysteryBlueprints["mys_sunken_bell"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("5C4033"),
		B = Color3.fromHex("3D2B1F"),
		C = Color3.fromHex("D97706"),
		G = Color3.fromHex("38BDF8"),
		K = Color3.fromHex("141010"),
		W = Color3.fromHex("FEF3C7"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.8585, 1.3423, 1.7676),
			Offset = CFrame.new(Vector3.new(0.0, 1.7209, 0.0)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.2941, 1.1289, 1.2457),
			Offset = CFrame.new(Vector3.new(0.0, 0.9178, 0.0)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.7311, 0.6976, 0.1178),
			Offset = CFrame.new(Vector3.new(-0.0014, -0.0765, -0.6272)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.5036, 0.5231, 0.1855),
			Offset = CFrame.new(Vector3.new(0.0, -0.0765, -0.6272)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.555, 0.5299, 0.1047),
			Offset = CFrame.new(Vector3.new(-0.0012, 0.7113, 0.0)),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6988, 1.328, 0.6887),
			Offset = CFrame.new(Vector3.new(-1.0665, -0.1447, -0.1323)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.3304, 0.1377, 0.4875),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2719, -0.9643, -0.2119),
				Vector3.new(-0.7359, 0.6771, 0.0),
				Vector3.new(0.1912, 0.2078, -0.9593)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.5623, 0.7001, 0.5637),
			Offset = CFrame.new(Vector3.new(-0.4965, -1.1376, 0.0)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.5006, 0.285, 0.5347),
			Offset = CFrame.new(Vector3.new(-0.0125, -0.2306, -0.2214)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1446, 0.1198, 0.3913),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0236, -0.3029, -0.5128),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1446, 0.1198, 0.3363),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1979, -0.3029, -0.4738),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1446, 0.1198, 0.3363),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1508, -0.3029, -0.4738),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.7024, 1.3298, 0.6887),
			Offset = CFrame.new(Vector3.new(1.0816, -0.1481, -0.1323)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.3304, 0.1377, 0.4875),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2569, -0.9609, -0.2119),
				Vector3.new(-0.7359, -0.6771, 0.0),
				Vector3.new(-0.1912, 0.2078, -0.9593)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.5651, 0.6999, 0.5637),
			Offset = CFrame.new(Vector3.new(0.5268, -1.1357, 0.0)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.5006, 0.285, 0.5347),
			Offset = CFrame.new(Vector3.new(0.0043, -0.2305, -0.2214)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1446, 0.1198, 0.3913),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0067, -0.3028, -0.5128),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1446, 0.1198, 0.3363),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1677, -0.3028, -0.4738),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1446, 0.1198, 0.3363),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1811, -0.3028, -0.4738),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_pearl_siren"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("0F766E"),
		B = Color3.fromHex("115E59"),
		C = Color3.fromHex("FDA4AF"),
		G = Color3.fromHex("FEF08A"),
		K = Color3.fromHex("0B1F22"),
		W = Color3.fromHex("FFF5F5"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.242, 1.8303, 1.242),
			Offset = CFrame.new(Vector3.new(0.0, 1.4163, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.3389, 0.3661, 0.2222),
			Offset = CFrame.new(Vector3.new(0.0075, 0.5811, -0.4067)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1519, 0.1597, 0.4268),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2162, 0.4758, -0.3852),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1519, 0.1597, 0.4268),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2162, 0.4758, -0.3852),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1508, 0.1586, 0.3739),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1853, 0.3577, -0.3852),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1508, 0.1586, 0.3739),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1853, 0.3577, -0.3852),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.2105, 0.2661, 0.1495),
			Offset = CFrame.new(Vector3.new(0.0, 0.3864, -0.4503)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1491, 0.1568, 0.3235),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1545, 0.2397, -0.3852),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1491, 0.1568, 0.3235),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1545, 0.2397, -0.3852),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1066, 0.1708, 0.065),
			Offset = CFrame.new(Vector3.new(0.0048, 0.3864, -0.532)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.6275, 0.6798, 0.6014),
			Offset = CFrame.new(Vector3.new(0.0, 1.4526, -0.0363)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1046, 0.3399, 1.1514),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.1997, 0.3414),
				Vector3.new(0.0, 0.1135, -0.9935),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.3399, 0.1046, 1.1501),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2171, 0.1785, 0.3414),
				Vector3.new(0.9677, 0.2519, -0.0),
				Vector3.new(-0.0286, 0.11, -0.9935)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.3399, 0.1046, 1.1501),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2171, 0.1785, 0.3414),
				Vector3.new(0.9677, -0.2519, 0.0),
				Vector3.new(0.0286, 0.11, -0.9935)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.3399, 0.1046, 1.1429),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4121, 0.1171, 0.3414),
				Vector3.new(0.8765, 0.4814, -0.0),
				Vector3.new(-0.0551, 0.1003, -0.9934)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.3399, 0.1046, 1.1429),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4121, 0.1171, 0.3414),
				Vector3.new(0.8765, -0.4814, 0.0),
				Vector3.new(0.0551, 0.1003, -0.9934)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.3399, 0.1046, 1.1212),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5652, 0.0216, 0.3414),
				Vector3.new(0.7394, 0.6733, -0.0),
				Vector3.new(-0.0785, 0.0862, -0.9932)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.3399, 0.1046, 1.1212),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5652, 0.0216, 0.3414),
				Vector3.new(0.7394, -0.6733, 0.0),
				Vector3.new(0.0785, 0.0862, -0.9932)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1454, 0.1046, 0.3031),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.151, 0.1378, -0.3089),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1454, 0.1046, 0.3031),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.151, 0.1378, -0.3089),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1996, 0.149, 0.1293),
			Offset = CFrame.new(Vector3.new(-0.1159, 0.0565, -0.3187)),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1996, 0.149, 0.1293),
			Offset = CFrame.new(Vector3.new(0.1247, 0.0582, -0.3187)),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0973, 0.0544, 0.2039),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1255, 0.0731, -0.3821),
				Vector3.new(0.3813, 0.9244, -0.0),
				Vector3.new(-0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0973, 0.0544, 0.2039),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1255, 0.0731, -0.3821),
				Vector3.new(0.3813, -0.9244, 0.0),
				Vector3.new(0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0473, 0.0648, 0.1523),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2079, -0.0106, -0.3128),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail15",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0473, 0.0648, 0.1523),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2079, -0.0106, -0.3128),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4765, 0.9005, 0.5353),
			Offset = CFrame.new(Vector3.new(-0.5598, 0.3707, -0.176)),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4765, 0.9005, 0.5353),
			Offset = CFrame.new(Vector3.new(0.5598, 0.3707, -0.176)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.0981, 2.5494, 0.0849),
			Offset = CFrame.new(Vector3.new(0.1084, -0.1165, -0.2452)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.0654, 0.1569, 0.5229),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1084, 1.5177, -0.2452),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.5622, 0.0915, 0.0915),
			Offset = CFrame.new(Vector3.new(0.1084, 1.2054, -0.2452)),
		},
		{
			Name = "Arm_R_Detail4",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.1569, 0.0654, 0.3743),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1727, 1.4341, -0.2452),
				Vector3.new(0.9955, 0.0943, -0.0),
				Vector3.new(-0.0, 0.0, -1.0)
			),
		},
		{
			Name = "Arm_R_Detail5",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.1569, 0.0654, 0.3743),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3895, 1.4341, -0.2452),
				Vector3.new(0.9955, -0.0943, 0.0),
				Vector3.new(0.0, 0.0, -1.0)
			),
		},
	},
}
MysteryBlueprints["mys_trench_angler"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1E293B"),
		B = Color3.fromHex("0F172A"),
		C = Color3.fromHex("38BDF8"),
		G = Color3.fromHex("FACC15"),
		K = Color3.fromHex("050810"),
		W = Color3.fromHex("F8FAFC"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(2.2097, 2.0768, 2.2932),
			Offset = CFrame.new(Vector3.new(0.0, 1.9067, 0.1956)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3568, 0.3751, 1.0023),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5079, 0.6483, -1.1211),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3568, 0.3751, 1.0023),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5079, 0.6483, -1.1211),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3543, 0.3724, 0.8782),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4353, 0.3711, -1.1211),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3543, 0.3724, 0.8782),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4353, 0.3711, -1.1211),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.4944, 0.625, 0.3512),
			Offset = CFrame.new(Vector3.new(0.0, 0.4384, -1.274)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3503, 0.3682, 0.7597),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3628, 0.0938, -1.1211),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3503, 0.3682, 0.7597),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3628, 0.0938, -1.1211),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2504, 0.4011, 0.1526),
			Offset = CFrame.new(Vector3.new(0.0112, 0.4384, -1.4658)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(1.7788, 0.9856, 1.2198),
			Offset = CFrame.new(Vector3.new(0.0, -0.3227, -1.056)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2112, 1.0559, 1.8919),
			Offset = CFrame.new(Vector3.new(0.0, 1.776, -0.2603)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.6438, 0.6688, 0.6438),
			Offset = CFrame.new(Vector3.new(0.0, 1.0364, -1.2711)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(1.2496, 0.4048, 0.3696),
			Offset = CFrame.new(Vector3.new(0.0, 0.2933, -0.2933)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.7742, 0.4163, 0.5027),
			Offset = CFrame.new(Vector3.new(0.4848, 0.9089, -0.316)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.7742, 0.4163, 0.5027),
			Offset = CFrame.new(Vector3.new(-0.4507, 0.9019, -0.316)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3425, 0.2464, 1.1789),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5873, 1.2181, -0.2779),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3425, 0.2464, 1.1789),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5873, 1.2181, -0.2779),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2292, 0.1281, 0.7966),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4881, 0.9715, -0.5626),
				Vector3.new(0.3911, 0.9203, -0.0),
				Vector3.new(-0.0476, 0.0202, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2292, 0.1281, 0.7966),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4881, 0.9715, -0.5626),
				Vector3.new(0.3911, -0.9203, 0.0),
				Vector3.new(0.0476, 0.0202, -0.9987)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1114, 0.1526, 0.5921),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.8084, 0.641, -0.2931),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.1114, 0.1526, 0.5921),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.8084, 0.641, -0.2931),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.1232, 0.088, 0.3255),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5573, 0.2151, -0.4987),
				Vector3.new(0.9864, -0.1644, 0.0),
				Vector3.new(-0.0267, -0.16, -0.9868)
			),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.1232, 0.088, 0.3255),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5573, 0.2151, -0.4987),
				Vector3.new(0.9864, 0.1644, -0.0),
				Vector3.new(0.0267, -0.16, -0.9868)
			),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.088, 0.1232, 0.3231),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3716, 0.2151, -0.4987),
				Vector3.new(0.0, -0.1644, -0.9864),
				Vector3.new(-0.994, 0.1075, -0.0179)
			),
		},
		{
			Name = "Head_Detail15",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.088, 0.1232, 0.3231),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3716, 0.2151, -0.4987),
				Vector3.new(0.0, -0.1644, -0.9864),
				Vector3.new(-0.994, -0.1075, 0.0179)
			),
		},
		{
			Name = "Head_Detail16",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.088, 0.1232, 0.3217),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1858, 0.2151, -0.4987),
				Vector3.new(0.0, -0.1644, -0.9864),
				Vector3.new(-0.9985, 0.054, -0.009)
			),
		},
		{
			Name = "Head_Detail17",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.088, 0.1232, 0.3217),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1858, 0.2151, -0.4987),
				Vector3.new(0.0, -0.1644, -0.9864),
				Vector3.new(-0.9985, -0.054, 0.009)
			),
		},
		{
			Name = "Head_Detail18",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.088, 0.1232, 0.3212),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.2151, -0.4987),
				Vector3.new(0.0, -0.1644, -0.9864),
				Vector3.new(-1.0, 0.0, -0.0)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1575, 0.9098, 1.0956),
			Offset = CFrame.new(Vector3.new(-1.6622, -0.3422, 0.1956)),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1575, 0.9098, 1.0956),
			Offset = CFrame.new(Vector3.new(1.6622, -0.3422, 0.1956)),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.9952, 0.9643, 0.8642),
			Offset = CFrame.new(Vector3.new(0.0, -0.0279, 1.5481)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "C",
			Size = Vector3.new(0.1232, 0.4928, 1.1269),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.5168, 0.8474),
				Vector3.new(0.0, 0.7809, -0.6247),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Tail1_Detail2",
			Parent = "Tail1",
			Key = "C",
			Size = Vector3.new(0.1232, 0.4928, 1.1269),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, -0.2654, 0.8474),
				Vector3.new(-0.0, 0.7809, 0.6247),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
	},
}
MysteryBlueprints["mys_vortex_crab"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("B91C1C"),
		B = Color3.fromHex("312E81"),
		C = Color3.fromHex("F97316"),
		G = Color3.fromHex("22D3EE"),
		K = Color3.fromHex("1A0B12"),
		W = Color3.fromHex("FFEDD5"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "B",
			Size = Vector3.new(1.6596, 2.3848, 1.6612),
			Offset = CFrame.new(Vector3.new(-0.0134, 2.2272, 0.1841)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.9006, 1.053, 1.4782),
			Offset = CFrame.new(Vector3.new(0.0134, -1.2115, -0.3872)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(1.5944, 0.4683, 1.5498),
			Offset = CFrame.new(Vector3.new(0.0124, -0.5673, 0.019)),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(1.2287, 0.3778, 1.1955),
			Offset = CFrame.new(Vector3.new(0.0124, 0.0421, 0.2465)),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.8631, 0.2874, 0.8412),
			Offset = CFrame.new(Vector3.new(0.0124, 0.6515, 0.474)),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2777, 0.2919, 0.78),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3818, 0.5206, -0.294),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2777, 0.2919, 0.78),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4086, 0.5206, -0.294),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2757, 0.2898, 0.6834),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3254, 0.3048, -0.294),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2757, 0.2898, 0.6834),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3522, 0.3048, -0.294),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3847, 0.4864, 0.2733),
			Offset = CFrame.new(Vector3.new(0.0134, 0.3573, -0.413)),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2726, 0.2866, 0.5912),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2689, 0.0891, -0.294),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2726, 0.2866, 0.5912),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2957, 0.0891, -0.294),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1949, 0.3121, 0.1188),
			Offset = CFrame.new(Vector3.new(0.0221, 0.3573, -0.5622)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.975, 0.702, 0.7181),
			Offset = CFrame.new(Vector3.new(0.0349, -1.0734, -1.0373)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2291, 0.4247, 0.283),
			Offset = CFrame.new(Vector3.new(0.3287, 0.4447, -0.1996)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2283, 0.4247, 0.283),
			Offset = CFrame.new(Vector3.new(-0.379, 0.4453, -0.1996)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2633, 0.2633, 0.236),
			Offset = CFrame.new(Vector3.new(-0.444, 0.6988, -0.325)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2633, 0.2633, 0.236),
			Offset = CFrame.new(Vector3.new(0.4011, 0.6988, -0.325)),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.8027, 0.608, 0.7494),
			Offset = CFrame.new(Vector3.new(-1.1274, -1.0875, -1.1473)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.598, 0.5651, 0.8639),
			Offset = CFrame.new(Vector3.new(-0.2436, 0.1198, -0.5969)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.1458, 0.2415, 0.482),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0032, 0.1726, -1.0275),
				Vector3.new(0.9285, -0.0, 0.3714),
				Vector3.new(0.0732, -0.9804, -0.1831)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6639, 0.7771, 0.2504),
			Offset = CFrame.new(Vector3.new(-1.1962, -1.6912, -0.4685)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.6639, 0.7771, 0.2504),
			Offset = CFrame.new(Vector3.new(0.0, 0.0, 0.5688)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.5318, 0.3028, 0.5681),
			Offset = CFrame.new(Vector3.new(-0.1762, -0.2635, 0.0357)),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1536, 0.1272, 0.4157),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1879, -0.3403, -0.2739),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1536, 0.1272, 0.3573),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3732, -0.3403, -0.2325),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail5",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1536, 0.1272, 0.3573),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0027, -0.3403, -0.2325),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.793, 0.7494, 1.1456),
			Offset = CFrame.new(Vector3.new(1.4284, -0.9677, -1.7442)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "A",
			Size = Vector3.new(0.9143, 0.7585, 0.8507),
			Offset = CFrame.new(Vector3.new(-0.2639, -0.1058, 0.5875)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.1458, 0.3202, 0.482),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2775, 0.0528, -0.4306),
				Vector3.new(0.9285, 0.0, -0.3714),
				Vector3.new(-0.0732, -0.9804, -0.1831)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6736, 0.8034, 0.2504),
			Offset = CFrame.new(Vector3.new(1.2354, -1.6788, -0.4685)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.6736, 0.8034, 0.2504),
			Offset = CFrame.new(Vector3.new(0.0, 0.0, 0.5688)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.5318, 0.3028, 0.5681),
			Offset = CFrame.new(Vector3.new(0.1872, -0.2781, 0.0357)),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1536, 0.1272, 0.4157),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1755, -0.3549, -0.2739),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1536, 0.1272, 0.3573),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3608, -0.3549, -0.2325),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail5",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1536, 0.1272, 0.3573),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0097, -0.3549, -0.2325),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_jade_kirin"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("059669"),
		B = Color3.fromHex("065F46"),
		C = Color3.fromHex("FDE047"),
		G = Color3.fromHex("6EE7B7"),
		K = Color3.fromHex("06221A"),
		W = Color3.fromHex("ECFDF5"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(0.9877, 1.0961, 1.613),
			Offset = CFrame.new(Vector3.new(0.0, 1.5277, -0.0233)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1754, 0.1844, 0.4927),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2496, 0.3346, -0.7319),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1754, 0.1844, 0.4927),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2496, 0.3346, -0.7319),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1741, 0.1831, 0.4317),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.214, 0.1983, -0.7319),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1741, 0.1831, 0.4317),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.214, 0.1983, -0.7319),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.243, 0.3072, 0.1726),
			Offset = CFrame.new(Vector3.new(0.0, 0.2314, -0.807)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1722, 0.181, 0.3734),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1783, 0.062, -0.7319),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1722, 0.181, 0.3734),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1783, 0.062, -0.7319),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1231, 0.1972, 0.075),
			Offset = CFrame.new(Vector3.new(0.0055, 0.2314, -0.9013)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.5682, 1.0983, 0.9138),
			Offset = CFrame.new(Vector3.new(-0.0164, 0.6618, -0.9768)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.5113, 0.7532, 0.57),
			Offset = CFrame.new(Vector3.new(0.4156, 0.9579, 0.1372)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.5123, 0.7468, 0.57),
			Offset = CFrame.new(Vector3.new(-0.3825, 0.9624, 0.1372)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4939, 0.4159, 0.3728),
			Offset = CFrame.new(Vector3.new(0.0164, 0.1426, 0.3286)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4939, 0.4159, 0.3728),
			Offset = CFrame.new(Vector3.new(0.0164, -0.0885, 0.4875)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4939, 0.4159, 0.3728),
			Offset = CFrame.new(Vector3.new(0.0164, -0.3195, 0.6463)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4939, 0.4159, 0.3728),
			Offset = CFrame.new(Vector3.new(0.0164, 0.3736, 0.1698)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.3119, 0.2859, 0.5068),
			Offset = CFrame.new(Vector3.new(0.0164, 0.3014, -0.6244)),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.13, 0.2079, 0.7139),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0164, 0.8646, -0.7796),
				Vector3.new(0.0, -0.5735, -0.8192),
				Vector3.new(-1.0, 0.0, -0.0)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1626, 0.117, 0.3683),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.167, 0.5298, -0.7318),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1626, 0.117, 0.3683),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1999, 0.5298, -0.7318),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2419, 0.1719, 0.1571),
			Offset = CFrame.new(Vector3.new(-0.1244, 0.431, -0.7437)),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2419, 0.1719, 0.1571),
			Offset = CFrame.new(Vector3.new(0.1679, 0.4332, -0.7437)),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1088, 0.0608, 0.2489),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.136, 0.4527, -0.8207),
				Vector3.new(0.3911, 0.9203, -0.0),
				Vector3.new(-0.0476, 0.0202, -0.9987)
			),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1088, 0.0608, 0.2489),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1689, 0.4527, -0.8207),
				Vector3.new(0.3911, -0.9203, 0.0),
				Vector3.new(0.0476, 0.0202, -0.9987)
			),
		},
		{
			Name = "Head_Detail15",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0529, 0.0724, 0.185),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2361, 0.3495, -0.7365),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail16",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0529, 0.0724, 0.185),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.269, 0.3495, -0.7365),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3116, 1.227, 0.329),
			Offset = CFrame.new(Vector3.new(-0.3754, -0.7103, -0.6961)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.0777, 0.1812, 0.4012),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0289, -0.4564, 0.2356),
				Vector3.new(0.0, 0.8115, -0.5843),
				Vector3.new(-0.9979, -0.0379, -0.0526)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3376, 1.178, 0.3797),
			Offset = CFrame.new(Vector3.new(-0.3754, -0.7565, 0.8119)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.3191, 0.1817, 0.3409),
			Offset = CFrame.new(Vector3.new(-0.0074, -0.5535, -0.1126)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0922, 0.0764, 0.2494),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0144, -0.5996, -0.2984),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0922, 0.0764, 0.2144),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1256, -0.5996, -0.2735),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0922, 0.0764, 0.2144),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0967, -0.5996, -0.2735),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3116, 1.227, 0.329),
			Offset = CFrame.new(Vector3.new(0.3754, -0.7103, -0.6961)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.0777, 0.1812, 0.4012),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0289, -0.4564, 0.2356),
				Vector3.new(0.0, 0.8115, -0.5843),
				Vector3.new(-0.9979, 0.0379, 0.0526)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3376, 1.178, 0.3797),
			Offset = CFrame.new(Vector3.new(0.3754, -0.7565, 0.8119)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.3191, 0.1817, 0.3409),
			Offset = CFrame.new(Vector3.new(0.0215, -0.5535, -0.1126)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0922, 0.0764, 0.2494),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0144, -0.5996, -0.2984),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0922, 0.0764, 0.2144),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1256, -0.5996, -0.2735),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0922, 0.0764, 0.2144),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0967, -0.5996, -0.2735),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.4419, 0.8998, 0.8191),
			Offset = CFrame.new(Vector3.new(0.0, 0.3583, 1.5735)),
		},
	},
}
MysteryBlueprints["mys_obsidian_shogun"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1C1917"),
		B = Color3.fromHex("991B1B"),
		C = Color3.fromHex("F59E0B"),
		G = Color3.fromHex("FF4D6D"),
		K = Color3.fromHex("0A080C"),
		W = Color3.fromHex("FEF2F2"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.3724, 0.9496, 1.1885),
			Offset = CFrame.new(Vector3.new(0.0, 1.5997, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.8271, 0.2328, 0.1348),
			Offset = CFrame.new(Vector3.new(0.0, 0.1157, -0.5582)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.4779, 0.8884, 0.0368),
			Offset = CFrame.new(Vector3.new(0.0, 1.3615, 0.6535)),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.0665, 1.8696, 0.0944),
			Offset = CFrame.new(Vector3.new(-0.0039, 0.936, 0.6127)),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0896, 0.0942, 0.2516),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1275, 1.2517, 0.6715),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0896, 0.0942, 0.2516),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1275, 1.2517, 0.6715),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.0889, 0.0935, 0.2205),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1093, 1.1821, 0.6715),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.0889, 0.0935, 0.2205),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1093, 1.1821, 0.6715),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.1241, 0.1569, 0.0882),
			Offset = CFrame.new(Vector3.new(0.0, 1.199, 0.6331)),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0879, 0.0924, 0.1907),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0911, 1.1125, 0.6715),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.0879, 0.0924, 0.1907),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0911, 1.1125, 0.6715),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0629, 0.1007, 0.0383),
			Offset = CFrame.new(Vector3.new(0.0028, 1.199, 0.585)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.0783, 0.3431, 1.0783),
			Offset = CFrame.new(Vector3.new(0.0, 1.0688, 0.034)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.7107, 0.7107, 0.6862),
			Offset = CFrame.new(Vector3.new(0.0, -0.1634, -0.0681)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2451, 0.0735, 0.8771),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4016, 0.4493, -0.3846),
				Vector3.new(0.5612, 0.8277, -0.0),
				Vector3.new(-0.0752, 0.051, -0.9959)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2451, 0.0735, 0.8771),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4016, 0.4493, -0.3846),
				Vector3.new(0.5612, -0.8277, 0.0),
				Vector3.new(0.0752, 0.051, -0.9959)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1703, 0.1225, 0.3472),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.173, -0.0774, -0.4552),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1703, 0.1225, 0.3472),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.173, -0.0774, -0.4552),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2254, 0.1804, 0.1481),
			Offset = CFrame.new(Vector3.new(0.1427, -0.1683, -0.4664)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2254, 0.1804, 0.1481),
			Offset = CFrame.new(Vector3.new(-0.1328, -0.1707, -0.4664)),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.114, 0.0637, 0.2391),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1438, -0.144, -0.5391),
				Vector3.new(0.4291, 0.9033, -0.0),
				Vector3.new(-0.0458, 0.0218, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.114, 0.0637, 0.2391),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1438, -0.144, -0.5391),
				Vector3.new(0.4291, -0.9033, 0.0),
				Vector3.new(0.0458, 0.0218, -0.9987)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0554, 0.0759, 0.1744),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2381, -0.2474, -0.4597),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0554, 0.0759, 0.1744),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2381, -0.2474, -0.4597),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3877, 0.832, 0.6549),
			Offset = CFrame.new(Vector3.new(-0.8193, -0.1846, -0.2336)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "B",
			Size = Vector3.new(0.5551, 0.5278, 0.5391),
			Offset = CFrame.new(Vector3.new(-0.0316, 0.6611, 0.2336)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.0745, 0.1268, 1.2401),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.178, -0.0537, -0.9237),
				Vector3.new(0.0, -0.8838, -0.4679),
				Vector3.new(-0.9503, -0.1456, 0.2751)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3914, 0.8595, 0.3576),
			Offset = CFrame.new(Vector3.new(-0.3543, -0.9978, -0.0106)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.37, 0.2106, 0.3953),
			Offset = CFrame.new(Vector3.new(-0.0188, -0.3605, -0.1308)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1068, 0.0885, 0.2892),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0269, -0.4139, -0.3462),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1068, 0.0885, 0.2486),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1558, -0.4139, -0.3174),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1068, 0.0885, 0.2486),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.102, -0.4139, -0.3174),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3877, 0.832, 0.6549),
			Offset = CFrame.new(Vector3.new(0.8193, -0.1846, -0.2336)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "B",
			Size = Vector3.new(0.5551, 0.5278, 0.5391),
			Offset = CFrame.new(Vector3.new(0.0316, 0.6611, 0.2336)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.0745, 0.1268, 1.2401),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.178, -0.0537, -0.9237),
				Vector3.new(0.0, -0.8838, -0.4679),
				Vector3.new(-0.9503, 0.1456, -0.2751)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3914, 0.8595, 0.3576),
			Offset = CFrame.new(Vector3.new(0.3543, -0.9978, -0.0106)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.37, 0.2106, 0.3953),
			Offset = CFrame.new(Vector3.new(0.035, -0.3605, -0.1308)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1068, 0.0885, 0.2892),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0269, -0.4139, -0.3462),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1068, 0.0885, 0.2486),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1558, -0.4139, -0.3174),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1068, 0.0885, 0.2486),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.102, -0.4139, -0.3174),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_gilded_scarab"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("047857"),
		B = Color3.fromHex("1E3A8A"),
		C = Color3.fromHex("FACC15"),
		G = Color3.fromHex("FEF08A"),
		K = Color3.fromHex("0C1612"),
		W = Color3.fromHex("FFFBEB"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.7445, 1.2227, 2.0335),
			Offset = CFrame.new(Vector3.new(0.0, 1.4281, 0.193)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1667, 0.1112, 1.7021),
			Offset = CFrame.new(Vector3.new(0.0, 0.6407, 0.0)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2188, 0.23, 0.6147),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3114, 0.4028, -1.036),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2188, 0.23, 0.6147),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3114, 0.4028, -1.036),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2172, 0.2284, 0.5386),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.267, 0.2328, -1.036),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2172, 0.2284, 0.5386),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.267, 0.2328, -1.036),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3032, 0.3833, 0.2154),
			Offset = CFrame.new(Vector3.new(0.0, 0.2741, -1.1297)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2148, 0.2258, 0.4659),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2225, 0.0628, -1.036),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2148, 0.2258, 0.4659),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2225, 0.0628, -1.036),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1536, 0.246, 0.0936),
			Offset = CFrame.new(Vector3.new(0.0069, 0.2741, -1.2473)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(1.0432, 0.7781, 0.9095),
			Offset = CFrame.new(Vector3.new(0.0, -0.0772, -1.1579)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.8615, 0.8615, 0.8615),
			Offset = CFrame.new(Vector3.new(0.0, 0.4863, -0.9032)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.4478, 0.2483, 0.29),
			Offset = CFrame.new(Vector3.new(0.2797, 0.117, -0.4561)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.4478, 0.2483, 0.29),
			Offset = CFrame.new(Vector3.new(-0.26, 0.1131, -0.4561)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2125, 0.1528, 0.6801),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3388, 0.2954, -0.4341),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2125, 0.1528, 0.6801),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3388, 0.2954, -0.4341),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2223, 0.1251, 0.5505),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3358, 0.1042, -0.6561),
				Vector3.new(0.0, -0.9045, -0.4264),
				Vector3.new(-0.9767, -0.0915, 0.1941)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2223, 0.1251, 0.5505),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3358, 0.1042, -0.6561),
				Vector3.new(0.0, -0.9045, -0.4264),
				Vector3.new(-0.9767, 0.0915, -0.1941)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1421, 0.0795, 0.4575),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2816, 0.1502, -0.5983),
				Vector3.new(0.3813, 0.9244, -0.0),
				Vector3.new(-0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1421, 0.0795, 0.4575),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2816, 0.1502, -0.5983),
				Vector3.new(0.3813, -0.9244, 0.0),
				Vector3.new(0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0691, 0.0947, 0.3416),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4664, -0.0375, -0.4429),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0691, 0.0947, 0.3416),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4664, -0.0375, -0.4429),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.9032, 0.1389, 1.8351),
			Offset = CFrame.new(Vector3.new(-1.3779, 0.9263, 0.0772)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "G",
			Size = Vector3.new(0.1518, 0.5635, 1.4889),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1042, -0.22, 0.386),
				Vector3.new(-0.6, 0.0, -0.8),
				Vector3.new(-0.2874, -0.9332, 0.2156)
			),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5662, 0.9227, 0.2379),
			Offset = CFrame.new(Vector3.new(-1.0405, -0.7862, -0.6175)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "C",
			Size = Vector3.new(0.5662, 0.9227, 0.2379),
			Offset = CFrame.new(Vector3.new(0.0, 0.0, 0.7719)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.5052, 0.2876, 0.5397),
			Offset = CFrame.new(Vector3.new(-0.1217, -0.3528, 0.0266)),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3949),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1328, -0.4258, -0.2675),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3088, -0.4258, -0.2282),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail5",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0432, -0.4258, -0.2282),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.9032, 0.1389, 1.8351),
			Offset = CFrame.new(Vector3.new(1.3779, 0.9263, 0.0772)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "G",
			Size = Vector3.new(0.1518, 0.5635, 1.4889),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1042, -0.22, 0.386),
				Vector3.new(-0.6, 0.0, 0.8),
				Vector3.new(0.2874, -0.9332, 0.2156)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.569, 0.9437, 0.2379),
			Offset = CFrame.new(Vector3.new(1.0582, -0.7768, -0.6175)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "C",
			Size = Vector3.new(0.569, 0.9437, 0.2379),
			Offset = CFrame.new(Vector3.new(0.0, 0.0, 0.7719)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.5052, 0.2876, 0.5397),
			Offset = CFrame.new(Vector3.new(0.1262, -0.3645, 0.0266)),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3949),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1151, -0.4375, -0.2675),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0609, -0.4375, -0.2282),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_R_Detail5",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2911, -0.4375, -0.2282),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_rune_gargoyle"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("475569"),
		B = Color3.fromHex("334155"),
		C = Color3.fromHex("94A3B8"),
		G = Color3.fromHex("22D3EE"),
		K = Color3.fromHex("0F172A"),
		W = Color3.fromHex("E2E8F0"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.1168, 1.3958, 1.3326),
			Offset = CFrame.new(Vector3.new(-0.0323, 1.4982, -0.0218)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2202, 0.2315, 0.6187),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2811, 0.4242, -0.646),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2202, 0.2315, 0.6187),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3458, 0.4242, -0.646),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2186, 0.2299, 0.542),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2364, 0.2531, -0.646),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2186, 0.2299, 0.542),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.301, 0.2531, -0.646),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3051, 0.3857, 0.2168),
			Offset = CFrame.new(Vector3.new(0.0323, 0.2947, -0.7403)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2162, 0.2273, 0.4689),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1916, 0.082, -0.646),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2162, 0.2273, 0.4689),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2562, 0.082, -0.646),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0639, 0.1149, 0.6194),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0323, 0.2508, -0.6168),
				Vector3.new(-0.0, 0.0, 1.0),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1545, 0.2476, 0.0942),
			Offset = CFrame.new(Vector3.new(0.0392, 0.2947, -0.8587)),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.0639, 0.1149, 0.4853),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0323, 0.3111, -0.6026),
				Vector3.new(0.0, 0.0, 1.0),
				Vector3.new(0.0, -1.0, 0.0)
			),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.7332, 0.7407, 0.7959),
			Offset = CFrame.new(Vector3.new(0.0485, 1.0703, -0.3898)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.4952, 0.6776, 0.3373),
			Offset = CFrame.new(Vector3.new(-0.4781, 0.563, 0.1763)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.4952, 0.6776, 0.3373),
			Offset = CFrame.new(Vector3.new(0.4458, 0.563, 0.1763)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1953, 0.1405, 0.4113),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.221, 0.1605, -0.4408),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1953, 0.1405, 0.4113),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1887, 0.1605, -0.4408),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2662, 0.2105, 0.1754),
			Offset = CFrame.new(Vector3.new(0.1529, 0.0529, -0.4541)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2662, 0.2105, 0.1754),
			Offset = CFrame.new(Vector3.new(-0.1735, 0.05, -0.4541)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1307, 0.0731, 0.2845),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1864, 0.0834, -0.5401),
				Vector3.new(0.4382, 0.8989, -0.0),
				Vector3.new(-0.0454, 0.0221, -0.9987)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1307, 0.0731, 0.2845),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1542, 0.0834, -0.5401),
				Vector3.new(0.4382, -0.8989, 0.0),
				Vector3.new(0.0454, 0.0221, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0635, 0.087, 0.2066),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2982, -0.0408, -0.4461),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0635, 0.087, 0.2066),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2659, -0.0408, -0.4461),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(1.5349, 1.0719, 0.5449),
			Offset = CFrame.new(Vector3.new(-1.1732, 1.0842, 0.3582)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "A",
			Size = Vector3.new(0.5364, 0.0894, 1.1916),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2832, -0.6135, 0.1247),
				Vector3.new(-0.9942, 0.1075, 0.0),
				Vector3.new(-0.0081, -0.0746, -0.9972)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "A",
			Size = Vector3.new(0.5364, 0.0894, 0.9497),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0716, -0.578, 0.1247),
				Vector3.new(-0.9793, 0.2026, 0.0),
				Vector3.new(-0.0191, -0.0922, -0.9956)
			),
		},
		{
			Name = "Wing_L_Detail3",
			Parent = "Wing_L",
			Key = "A",
			Size = Vector3.new(0.5364, 0.0894, 0.723),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4263, -0.5425, 0.1247),
				Vector3.new(-0.9345, 0.356, 0.0),
				Vector3.new(-0.044, -0.1155, -0.9923)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.5571, 1.5108, 0.6885),
			Offset = CFrame.new(Vector3.new(-0.7152, -0.2124, -0.3327)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.429, 0.9527, 0.579),
			Offset = CFrame.new(Vector3.new(-0.4103, -0.911, 0.0206)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.4056, 0.2309, 0.4333),
			Offset = CFrame.new(Vector3.new(-0.0026, -0.401, -0.0101)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1171, 0.097, 0.317),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0115, -0.4596, -0.2462),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1171, 0.097, 0.2725),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1528, -0.4596, -0.2146),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1171, 0.097, 0.2725),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1298, -0.4596, -0.2146),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(1.5439, 1.0863, 0.5449),
			Offset = CFrame.new(Vector3.new(1.2369, 1.0954, 0.3582)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "A",
			Size = Vector3.new(0.5364, 0.0894, 1.1916),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2822, -0.6247, 0.1247),
				Vector3.new(-0.9942, -0.1075, 0.0),
				Vector3.new(0.0081, -0.0746, -0.9972)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "A",
			Size = Vector3.new(0.5364, 0.0894, 0.9497),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0726, -0.5892, 0.1247),
				Vector3.new(-0.9793, -0.2026, 0.0),
				Vector3.new(0.0191, -0.0922, -0.9956)
			),
		},
		{
			Name = "Wing_R_Detail3",
			Parent = "Wing_R",
			Key = "A",
			Size = Vector3.new(0.5364, 0.0894, 0.723),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4274, -0.5538, 0.1247),
				Vector3.new(-0.9345, -0.356, 0.0),
				Vector3.new(0.044, -0.1155, -0.9923)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.5571, 1.5108, 0.6885),
			Offset = CFrame.new(Vector3.new(0.7799, -0.2124, -0.3327)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.429, 0.9527, 0.579),
			Offset = CFrame.new(Vector3.new(0.4749, -0.911, 0.0206)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.4056, 0.2309, 0.4333),
			Offset = CFrame.new(Vector3.new(0.0204, -0.401, -0.0101)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1171, 0.097, 0.317),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0115, -0.4596, -0.2462),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1171, 0.097, 0.2725),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1298, -0.4596, -0.2146),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1171, 0.097, 0.2725),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1528, -0.4596, -0.2146),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_origami_crane"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("F8FAFC"),
		B = Color3.fromHex("E2E8F0"),
		C = Color3.fromHex("F59E0B"),
		G = Color3.fromHex("FB7185"),
		K = Color3.fromHex("1E293B"),
		W = Color3.fromHex("FFFFFF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.1183, 1.2677, 1.1183),
			Offset = CFrame.new(Vector3.new(0.2205, 1.5091, -0.2205)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.9561, 1.3522, 0.9561),
			Offset = CFrame.new(Vector3.new(-0.1779, -0.0, 0.1779)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2379, 0.2501, 0.6684),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5592, 0.4254, -0.5194),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2379, 0.2501, 0.6684),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1181, 0.4254, -0.5194),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2362, 0.2483, 0.5856),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5108, 0.2405, -0.5194),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2362, 0.2483, 0.5856),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0697, 0.2405, -0.5194),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3297, 0.4167, 0.2342),
			Offset = CFrame.new(Vector3.new(-0.2205, 0.2855, -0.6213)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2336, 0.2455, 0.5066),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4624, 0.0557, -0.5194),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2336, 0.2455, 0.5066),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0214, 0.0557, -0.5194),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.167, 0.2675, 0.1018),
			Offset = CFrame.new(Vector3.new(-0.2131, 0.2855, -0.7492)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3863, 1.2638, 0.7606),
			Offset = CFrame.new(Vector3.new(-0.2205, 0.7441, -0.4643)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.2898, 0.1932, 0.7066),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.5303, -0.6768),
				Vector3.new(0.0, -0.9398, 0.3417),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1175, 0.0845, 0.2177),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1085, 0.6598, -0.45),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1175, 0.0845, 0.2177),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1085, 0.6598, -0.45),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1434, 0.1168, 0.0928),
			Offset = CFrame.new(Vector3.new(-0.0832, 0.6014, -0.4571)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1434, 0.1168, 0.0928),
			Offset = CFrame.new(Vector3.new(0.0895, 0.6026, -0.4571)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0786, 0.0439, 0.1465),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0901, 0.6133, -0.5026),
				Vector3.new(0.3813, 0.9244, -0.0),
				Vector3.new(-0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0786, 0.0439, 0.1465),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0901, 0.6133, -0.5026),
				Vector3.new(0.3813, -0.9244, 0.0),
				Vector3.new(0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0382, 0.0523, 0.1094),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1493, 0.5532, -0.4528),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0382, 0.0523, 0.1094),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1493, 0.5532, -0.4528),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.2677, 0.0966, 1.947),
			Offset = CFrame.new(Vector3.new(-1.4279, 0.6037, 0.2809)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.1932, 0.1207, 1.9),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0436, 0.0335, -0.0134),
				Vector3.new(0.4331, 0.9013, -0.0),
				Vector3.new(-0.063, 0.0303, -0.9976)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "G",
			Size = Vector3.new(0.1449, 0.0724, 1.1522),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1442, -0.0671, -0.0134),
				Vector3.new(0.4197, 0.9077, -0.0),
				Vector3.new(-0.0476, 0.022, -0.9986)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.2677, 0.0966, 1.947),
			Offset = CFrame.new(Vector3.new(0.9868, 0.6037, 0.2809)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.1932, 0.1207, 1.9),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0436, 0.0335, -0.0134),
				Vector3.new(0.4331, -0.9013, 0.0),
				Vector3.new(0.063, 0.0303, -0.9976)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "G",
			Size = Vector3.new(0.1449, 0.0724, 1.1522),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1442, -0.0671, -0.0134),
				Vector3.new(0.4197, -0.9077, 0.0),
				Vector3.new(0.0476, 0.022, -0.9986)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.1449, 0.6761, 1.5931),
			Offset = CFrame.new(Vector3.new(-0.2205, 0.7378, 1.3507)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "C",
			Size = Vector3.new(0.169, 0.169, 1.5887),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, 0.0201, 0.0369),
				Vector3.new(0.0, 0.7295, -0.6839),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
	},
}
MysteryBlueprints["mys_amber_colossus"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("B45309"),
		B = Color3.fromHex("78350F"),
		C = Color3.fromHex("FBBF24"),
		G = Color3.fromHex("FEF08A"),
		K = Color3.fromHex("1C1208"),
		W = Color3.fromHex("FEF3C7"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.9543, 1.3546, 2.0046),
			Offset = CFrame.new(Vector3.new(0.0566, 1.9682, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.6175, 0.778, 0.3673),
			Offset = CFrame.new(Vector3.new(-0.043, 0.1003, -0.8104)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5279, 0.3334, 0.9983),
			Offset = CFrame.fromMatrix(
				Vector3.new(-1.2413, 1.0806, 0.1466),
				Vector3.new(0.8416, 0.54, -0.0),
				Vector3.new(-0.0676, 0.1054, -0.9921)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.5279, 0.3334, 0.9983),
			Offset = CFrame.fromMatrix(
				Vector3.new(1.1282, 1.0806, 0.1466),
				Vector3.new(0.8416, -0.54, 0.0),
				Vector3.new(0.0676, 0.1054, -0.9921)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.3612, 0.2501, 0.9157),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.8786, 1.1693, 0.2701),
				Vector3.new(0.944, 0.33, -0.0),
				Vector3.new(-0.0501, 0.1432, -0.9884)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.3612, 0.2501, 0.9157),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.7654, 1.1693, 0.2701),
				Vector3.new(0.944, -0.33, 0.0),
				Vector3.new(0.0501, 0.1432, -0.9884)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2816, 0.2961, 0.7912),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4575, 0.9975, -0.993),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2816, 0.2961, 0.7912),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3443, 0.9975, -0.993),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2796, 0.294, 0.6932),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4002, 0.7787, -0.993),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2796, 0.294, 0.6932),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2871, 0.7787, -0.993),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3903, 0.4933, 0.2772),
			Offset = CFrame.new(Vector3.new(-0.0566, 0.8318, -1.1137)),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2765, 0.2907, 0.5997),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3429, 0.5598, -0.993),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2765, 0.2907, 0.5997),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2298, 0.5598, -0.993),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1977, 0.3166, 0.1205),
			Offset = CFrame.new(Vector3.new(-0.0477, 0.8318, -1.265)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(1.0559, 0.5974, 0.9144),
			Offset = CFrame.new(Vector3.new(-0.0566, 1.0265, -0.193)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2317, 0.1667, 0.5011),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2496, 0.2055, -0.5355),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2317, 0.1667, 0.5011),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2496, 0.2055, -0.5355),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3268, 0.2469, 0.2137),
			Offset = CFrame.new(Vector3.new(0.206, 0.0742, -0.5517)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3268, 0.2469, 0.2137),
			Offset = CFrame.new(Vector3.new(-0.1916, 0.0709, -0.5517)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.155, 0.0867, 0.3425),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2075, 0.106, -0.6565),
				Vector3.new(0.4151, 0.9098, -0.0),
				Vector3.new(-0.0465, 0.0212, -0.9987)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.155, 0.0867, 0.3425),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2075, 0.106, -0.6565),
				Vector3.new(0.4151, -0.9098, 0.0),
				Vector3.new(0.0465, 0.0212, -0.9987)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0754, 0.1032, 0.2517),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3436, -0.0398, -0.542),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0754, 0.1032, 0.2517),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3436, -0.0398, -0.542),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.8878, 1.5572, 0.8475),
			Offset = CFrame.new(Vector3.new(-1.2884, -0.3937, -0.1673)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.8892, 0.5696, 0.77),
			Offset = CFrame.new(Vector3.new(-0.0648, -0.9184, -0.1029)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.7621, 0.9563, 0.6256),
			Offset = CFrame.new(Vector3.new(-0.6663, -1.2747, 0.0)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.5051, 0.2876, 0.5396),
			Offset = CFrame.new(Vector3.new(-0.0121, -0.3715, -0.255)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3949),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0232, -0.4445, -0.549),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1992, -0.4445, -0.5097),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1528, -0.4445, -0.5097),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.8878, 1.5572, 0.8475),
			Offset = CFrame.new(Vector3.new(1.1753, -0.3937, -0.1673)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.8892, 0.5696, 0.77),
			Offset = CFrame.new(Vector3.new(0.0648, -0.9184, -0.1029)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.7621, 0.9563, 0.6256),
			Offset = CFrame.new(Vector3.new(0.5531, -1.2747, 0.0)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.5051, 0.2876, 0.5396),
			Offset = CFrame.new(Vector3.new(0.0343, -0.3715, -0.255)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3949),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0232, -0.4445, -0.549),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1992, -0.4445, -0.5097),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.1459, 0.1209, 0.3394),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1528, -0.4445, -0.5097),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_tempest_djinn"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1D4ED8"),
		B = Color3.fromHex("1E40AF"),
		C = Color3.fromHex("FACC15"),
		G = Color3.fromHex("67E8F9"),
		K = Color3.fromHex("0B1228"),
		W = Color3.fromHex("F0F9FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.5245, 0.8285, 1.5245),
			Offset = CFrame.new(Vector3.new(0.0, 2.1725, 0.0)),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(1.0502, 1.54, 1.0639),
			Offset = CFrame.new(Vector3.new(-0.0237, -1.232, 0.0)),
		},
		{
			Name = "Tail1_Detail1",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(1.3686, 0.4673, 1.3862),
			Offset = CFrame.new(Vector3.new(0.0233, 0.3444, 0.0)),
		},
		{
			Name = "Tail1_Detail2",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(1.081, 0.2935, 1.0731),
			Offset = CFrame.new(Vector3.new(0.0231, -0.0613, 0.0)),
		},
		{
			Name = "Tail1_Detail3",
			Parent = "Tail1",
			Key = "G",
			Size = Vector3.new(0.7699, 0.2013, 0.7601),
			Offset = CFrame.new(Vector3.new(0.023, -0.4664, 0.0)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.8677, 0.5568, 0.8167),
			Offset = CFrame.new(Vector3.new(0.0, 1.0531, 0.0147)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.6893, 0.7158, 0.6628),
			Offset = CFrame.new(Vector3.new(0.0, -0.3388, -0.0884)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2651, 0.3712, 0.1664),
			Offset = CFrame.new(Vector3.new(0.0, -0.0, -0.4713)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1843, 0.1326, 0.3415),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1701, -0.2114, -0.4544),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1843, 0.1326, 0.3415),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1701, -0.2114, -0.4544),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2237, 0.186, 0.1456),
			Offset = CFrame.new(Vector3.new(0.1404, -0.3009, -0.4654)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.2237, 0.186, 0.1456),
			Offset = CFrame.new(Vector3.new(-0.1306, -0.303, -0.4654)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1233, 0.0689, 0.2318),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1414, -0.2813, -0.5369),
				Vector3.new(0.4008, 0.9162, -0.0),
				Vector3.new(-0.0472, 0.0206, -0.9987)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1233, 0.0689, 0.2318),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1414, -0.2813, -0.5369),
				Vector3.new(0.4008, -0.9162, 0.0),
				Vector3.new(0.0472, 0.0206, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0599, 0.0821, 0.1715),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2342, -0.3785, -0.4588),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0599, 0.0821, 0.1715),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2342, -0.3785, -0.4588),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.6111, 0.8842, 0.7756),
			Offset = CFrame.new(Vector3.new(-0.9227, -0.1729, -0.2497)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.5614, 0.4772, 0.4347),
			Offset = CFrame.new(Vector3.new(0.0537, 0.5412, 0.2497)),
		},
		{
			Name = "Arm_L_Detail2",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.4296, 0.0839, 0.4329),
			Offset = CFrame.new(Vector3.new(0.1475, -0.3107, -0.2511)),
		},
		{
			Name = "Arm_L_Detail3",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.2121, 0.0795, 0.7157),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2667, 0.9941, 0.4338),
				Vector3.new(0.7257, 0.688, -0.0),
				Vector3.new(-0.1274, 0.1344, -0.9827)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.6111, 0.8842, 0.7756),
			Offset = CFrame.new(Vector3.new(0.9227, -0.1729, -0.2497)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.5614, 0.4772, 0.4347),
			Offset = CFrame.new(Vector3.new(-0.0537, 0.5412, 0.2497)),
		},
		{
			Name = "Arm_R_Detail2",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.4296, 0.0839, 0.4329),
			Offset = CFrame.new(Vector3.new(-0.1513, -0.3107, -0.2511)),
		},
		{
			Name = "Arm_R_Detail3",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.2121, 0.0795, 0.7157),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2667, 0.9941, 0.4338),
				Vector3.new(0.7257, -0.688, 0.0),
				Vector3.new(0.1274, 0.1344, -0.9827)
			),
		},
	},
}
MysteryBlueprints["mys_cinder_moth"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("9A3412"),
		B = Color3.fromHex("431407"),
		C = Color3.fromHex("FB923C"),
		G = Color3.fromHex("FDE047"),
		K = Color3.fromHex("1A0B06"),
		W = Color3.fromHex("FFEDD5"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(0.8511, 1.4776, 1.0048),
			Offset = CFrame.new(Vector3.new(0.0, 1.4119, 0.0657)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(1.0468, 0.662, 0.933),
			Offset = CFrame.new(Vector3.new(0.0, 0.591, -0.1642)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1962, 0.2063, 0.5512),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2793, 0.5225, -0.5985),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1962, 0.2063, 0.5512),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2793, 0.5225, -0.5985),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1948, 0.2048, 0.4829),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2394, 0.3701, -0.5985),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.1948, 0.2048, 0.4829),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2394, 0.3701, -0.5985),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.2719, 0.3437, 0.1931),
			Offset = CFrame.new(Vector3.new(0.0, 0.4071, -0.6825)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1926, 0.2025, 0.4177),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1995, 0.2176, -0.5985),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1926, 0.2025, 0.4177),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1995, 0.2176, -0.5985),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1377, 0.2206, 0.0839),
			Offset = CFrame.new(Vector3.new(0.0061, 0.4071, -0.788)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.6144, 0.5674, 0.5917),
			Offset = CFrame.new(Vector3.new(0.0, 0.9654, -0.2955)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.3073, 0.0709, 0.7401),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4006, 0.5451, -0.1872),
				Vector3.new(0.7857, 0.6186, -0.0),
				Vector3.new(0.1828, -0.2322, -0.9554)
			),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.3073, 0.0709, 0.7401),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4006, 0.5451, -0.1872),
				Vector3.new(0.7857, -0.6186, 0.0),
				Vector3.new(-0.1828, -0.2322, -0.9554)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2364, 0.2601, 0.1695),
			Offset = CFrame.new(Vector3.new(-0.2233, 0.0394, -0.2824)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.2364, 0.2601, 0.1695),
			Offset = CFrame.new(Vector3.new(0.2233, 0.0394, -0.2824)),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.3594, 0.0946, 1.8474),
			Offset = CFrame.new(Vector3.new(-1.2904, 0.8537, 0.174)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.8984, 0.0827, 1.36),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3152, -1.3988, 0.023),
				Vector3.new(-0.528, 0.8492, 0.0),
				Vector3.new(-0.1329, -0.0826, -0.9877)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "G",
			Size = Vector3.new(0.4776, 0.4965, 0.1391),
			Offset = CFrame.new(Vector3.new(-0.0453, 0.0657, -0.0164)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1614, 0.5558, 0.2275),
			Offset = CFrame.new(Vector3.new(-0.2737, -0.6879, -0.336)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.1576, 0.0897, 0.1684),
			Offset = CFrame.new(Vector3.new(-0.038, -0.2589, -0.0975)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0455, 0.0377, 0.1232),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0415, -0.2817, -0.1893),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0455, 0.0377, 0.1059),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0964, -0.2817, -0.177),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0455, 0.0377, 0.1059),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0134, -0.2817, -0.177),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(1.3594, 0.0946, 1.8474),
			Offset = CFrame.new(Vector3.new(1.2904, 0.8537, 0.174)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.8984, 0.0827, 1.36),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3152, -1.3988, 0.023),
				Vector3.new(-0.528, -0.8492, 0.0),
				Vector3.new(0.1329, -0.0826, -0.9877)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "G",
			Size = Vector3.new(0.4776, 0.4965, 0.1391),
			Offset = CFrame.new(Vector3.new(0.0663, 0.0657, -0.0164)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1559, 0.5568, 0.2275),
			Offset = CFrame.new(Vector3.new(0.2876, -0.6853, -0.336)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.1576, 0.0897, 0.1684),
			Offset = CFrame.new(Vector3.new(0.0311, -0.2595, -0.0975)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0455, 0.0377, 0.1232),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0277, -0.2823, -0.1893),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0455, 0.0377, 0.1059),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0826, -0.2823, -0.177),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0455, 0.0377, 0.1059),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0272, -0.2823, -0.177),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_frost_valkyrie"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("0369A1"),
		B = Color3.fromHex("1E3A8A"),
		C = Color3.fromHex("BAE6FD"),
		G = Color3.fromHex("67E8F9"),
		K = Color3.fromHex("0C192C"),
		W = Color3.fromHex("F8FAFC"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(0.8947, 1.2426, 0.8947),
			Offset = CFrame.new(Vector3.new(0.0, 1.5533, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.1243, 1.0935, 1.733),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0, -0.2416, 0.573),
				Vector3.new(-0.0, 0.251, 0.968),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2049, 0.2155, 0.5758),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2917, 0.2331, -0.2712),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2049, 0.2155, 0.5758),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2917, 0.2331, -0.2712),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2035, 0.2139, 0.5045),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2501, 0.0738, -0.2712),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2035, 0.2139, 0.5045),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2501, 0.0738, -0.2712),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.284, 0.359, 0.2017),
			Offset = CFrame.new(Vector3.new(0.0, 0.1125, -0.359)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2012, 0.2115, 0.4364),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2084, -0.0854, -0.2712),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2012, 0.2115, 0.4364),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2084, -0.0854, -0.2712),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1438, 0.2304, 0.0877),
			Offset = CFrame.new(Vector3.new(0.0064, 0.1125, -0.4691)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.5965, 0.671, 0.5965),
			Offset = CFrame.new(Vector3.new(0.0, 1.1046, -0.0552)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.6959, 0.2796, 0.6959),
			Offset = CFrame.new(Vector3.new(0.0, 0.1864, 0.0552)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.2982, 0.0746, 0.6674),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.5661, 0.4591, 0.1657),
				Vector3.new(0.712, 0.7022, -0.0),
				Vector3.new(-0.2092, 0.2121, -0.9546)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "W",
			Size = Vector3.new(0.2982, 0.0746, 0.6674),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.5661, 0.4591, 0.1657),
				Vector3.new(0.712, -0.7022, 0.0),
				Vector3.new(0.2092, 0.2121, -0.9546)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1382, 0.0994, 0.2881),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1435, 0.1033, -0.3143),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1382, 0.0994, 0.2881),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1435, 0.1033, -0.3143),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1897, 0.1416, 0.1229),
			Offset = CFrame.new(Vector3.new(-0.1101, 0.0261, -0.3236)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1897, 0.1416, 0.1229),
			Offset = CFrame.new(Vector3.new(0.1185, 0.0277, -0.3236)),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0925, 0.0517, 0.1938),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1193, 0.0418, -0.3839),
				Vector3.new(0.3813, 0.9244, -0.0),
				Vector3.new(-0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0925, 0.0517, 0.1938),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1193, 0.0418, -0.3839),
				Vector3.new(0.3813, -0.9244, 0.0),
				Vector3.new(0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.045, 0.0616, 0.1447),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1976, -0.0377, -0.318),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.045, 0.0616, 0.1447),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1976, -0.0377, -0.318),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2982, 0.0746, 1.5073),
			Offset = CFrame.new(Vector3.new(-1.0459, 0.9665, 0.3797)),
		},
		{
			Name = "Wing_L_Detail1",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.2982, 0.0746, 1.2866),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0759, -0.2761, -0.0),
				Vector3.new(0.4134, 0.9105, -0.0),
				Vector3.new(-0.1759, 0.0799, -0.9812)
			),
		},
		{
			Name = "Wing_L_Detail2",
			Parent = "Wing_L",
			Key = "G",
			Size = Vector3.new(0.2982, 0.0746, 1.0846),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1519, -0.5523, 0.0),
				Vector3.new(0.2825, 0.9593, -0.0),
				Vector3.new(-0.2198, 0.0647, -0.9734)
			),
		},
		{
			Name = "Wing_L_Detail3",
			Parent = "Wing_L",
			Key = "C",
			Size = Vector3.new(0.0745, 0.2982, 0.9137),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2278, -0.8284, -0.0),
				Vector3.new(-0.2729, 0.0, -0.962),
				Vector3.new(-0.0785, -0.9967, 0.0223)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4419, 0.9215, 0.5466),
			Offset = CFrame.new(Vector3.new(-0.6022, 0.103, -0.1773)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.7207, 0.7207, 0.087),
			Offset = CFrame.new(Vector3.new(-0.1917, -0.3792, -0.2921)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2979, 0.7768, 0.2672),
			Offset = CFrame.new(Vector3.new(-0.2625, -1.0164, -0.0054)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.2816, 0.1603, 0.3009),
			Offset = CFrame.new(Vector3.new(-0.0213, -0.3425, -0.0937)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0813, 0.0674, 0.2201),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0275, -0.3832, -0.2577),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0813, 0.0674, 0.1892),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1256, -0.3832, -0.2357),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.0813, 0.0674, 0.1892),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0706, -0.3832, -0.2357),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2982, 0.0746, 1.5073),
			Offset = CFrame.new(Vector3.new(1.0459, 0.9665, 0.3797)),
		},
		{
			Name = "Wing_R_Detail1",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.2982, 0.0746, 1.2866),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0759, -0.2761, -0.0),
				Vector3.new(0.4134, -0.9105, 0.0),
				Vector3.new(0.1759, 0.0799, -0.9812)
			),
		},
		{
			Name = "Wing_R_Detail2",
			Parent = "Wing_R",
			Key = "G",
			Size = Vector3.new(0.2982, 0.0746, 1.0846),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1519, -0.5523, 0.0),
				Vector3.new(0.2825, -0.9593, 0.0),
				Vector3.new(0.2198, 0.0647, -0.9734)
			),
		},
		{
			Name = "Wing_R_Detail3",
			Parent = "Wing_R",
			Key = "C",
			Size = Vector3.new(0.0745, 0.2982, 0.9137),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2278, -0.8284, -0.0),
				Vector3.new(-0.2729, 0.0, 0.962),
				Vector3.new(0.0785, -0.9967, 0.0223)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.4419, 0.9215, 0.5466),
			Offset = CFrame.new(Vector3.new(0.6022, 0.103, -0.1773)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.1243, 0.2485, 2.9823),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0537, 0.2421, -0.2507),
				Vector3.new(0.0, 0.0, -1.0),
				Vector3.new(-1.0, 0.0, 0.0)
			),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2979, 0.7768, 0.2672),
			Offset = CFrame.new(Vector3.new(0.2625, -1.0164, -0.0054)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.2816, 0.1603, 0.3009),
			Offset = CFrame.new(Vector3.new(0.0337, -0.3425, -0.0937)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0813, 0.0674, 0.2201),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0275, -0.3832, -0.2577),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0813, 0.0674, 0.1892),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1256, -0.3832, -0.2357),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.0813, 0.0674, 0.1892),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0706, -0.3832, -0.2357),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
	},
}
MysteryBlueprints["mys_sakura_dryad"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("5C3A21"),
		B = Color3.fromHex("3F2614"),
		C = Color3.fromHex("F472B6"),
		G = Color3.fromHex("FBCFE8"),
		K = Color3.fromHex("1A1014"),
		W = Color3.fromHex("FFF1F2"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.1094, 1.7304, 1.1094),
			Offset = CFrame.new(Vector3.new(0.0, 1.2829, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2444, 0.257, 0.6867),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3479, 0.962, -0.2436),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2444, 0.257, 0.6867),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3479, 0.962, -0.2436),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2427, 0.2552, 0.6017),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2982, 0.7721, -0.2436),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2427, 0.2552, 0.6017),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2982, 0.7721, -0.2436),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3387, 0.4282, 0.2406),
			Offset = CFrame.new(Vector3.new(0.0, 0.8182, -0.3483)),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.24, 0.2523, 0.5205),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2485, 0.5821, -0.2436),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.24, 0.2523, 0.5205),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2485, 0.5821, -0.2436),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.41, 0.0723, 0.6741),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.623, -0.6465, 0.0),
				Vector3.new(-0.8944, -0.4472, 0.0),
				Vector3.new(0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.41, 0.0723, 0.6741),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.623, -0.6465, 0.0),
				Vector3.new(-0.8944, 0.4472, 0.0),
				Vector3.new(-0.0, -0.0, -1.0)
			),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.072, 0.4081, 0.6741),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3115, -0.6465, 0.5395),
				Vector3.new(-0.0, 0.3974, 0.9177),
				Vector3.new(-0.9747, -0.2052, 0.0889)
			),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.072, 0.4081, 0.6741),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3115, -0.6465, 0.5395),
				Vector3.new(-0.0, 0.3974, 0.9177),
				Vector3.new(-0.9747, 0.2052, -0.0889)
			),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.072, 0.4081, 0.6741),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3115, -0.6465, -0.5395),
				Vector3.new(0.0, -0.3974, 0.9177),
				Vector3.new(-0.9747, 0.2052, 0.0889)
			),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.072, 0.4081, 0.6741),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3115, -0.6465, -0.5395),
				Vector3.new(0.0, -0.3974, 0.9177),
				Vector3.new(-0.9747, -0.2052, -0.0889)
			),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(0.0, -0.0569, 0.3483)),
		},
		{
			Name = "Body_Detail15",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(0.8843, 0.8273, 0.3483)),
		},
		{
			Name = "Body_Detail16",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(-0.8843, 0.8273, 0.3483)),
		},
		{
			Name = "Body_Detail17",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(-0.6253, 0.2021, 0.3483)),
		},
		{
			Name = "Body_Detail18",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(0.6253, 0.2021, 0.3483)),
		},
		{
			Name = "Body_Detail19",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(0.6253, 1.4526, 0.3483)),
		},
		{
			Name = "Body_Detail20",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(-0.6253, 1.4526, 0.3483)),
		},
		{
			Name = "Body_Detail21",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.2653, 0.3135, 0.1297),
			Offset = CFrame.new(Vector3.new(0.0, 1.7116, 0.3483)),
		},
		{
			Name = "Body_Detail22",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1715, 0.2748, 0.1046),
			Offset = CFrame.new(Vector3.new(0.0077, 0.8182, -0.4797)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.5547, 0.627, 0.5547),
			Offset = CFrame.new(Vector3.new(0.0, 1.3164, -0.0335)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.6466, 0.7121, 0.1997),
			Offset = CFrame.new(Vector3.new(-0.5002, 0.5832, 0.0683)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "A",
			Size = Vector3.new(0.65, 0.7054, 0.1997),
			Offset = CFrame.new(Vector3.new(0.4955, 0.5879, 0.0683)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4875, 0.4341, 0.3954),
			Offset = CFrame.new(Vector3.new(-0.6163, 0.6297, 0.067)),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.4875, 0.4341, 0.3954),
			Offset = CFrame.new(Vector3.new(0.6163, 0.6297, 0.067)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.41, 0.3859, 0.3459),
			Offset = CFrame.new(Vector3.new(-0.8374, 0.9379, 0.1407)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.41, 0.3859, 0.3459),
			Offset = CFrame.new(Vector3.new(0.8374, 0.9379, 0.1407)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1341, 0.0965, 0.2796),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1393, 0.107, -0.2849),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1341, 0.0965, 0.2796),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1393, 0.107, -0.2849),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1841, 0.1374, 0.1192),
			Offset = CFrame.new(Vector3.new(-0.1069, 0.032, -0.294)),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1841, 0.1374, 0.1192),
			Offset = CFrame.new(Vector3.new(0.115, 0.0336, -0.294)),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0897, 0.0502, 0.1881),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1158, 0.0473, -0.3524),
				Vector3.new(0.3813, 0.9244, -0.0),
				Vector3.new(-0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail12",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0897, 0.0502, 0.1881),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1158, 0.0473, -0.3524),
				Vector3.new(0.3813, -0.9244, 0.0),
				Vector3.new(0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail13",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0436, 0.0597, 0.1404),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1917, -0.0299, -0.2885),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail14",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0436, 0.0597, 0.1404),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1917, -0.0299, -0.2885),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.7235, 0.3927, 0.3438),
			Offset = CFrame.new(Vector3.new(-0.6686, 0.6239, -0.0917)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "C",
			Size = Vector3.new(0.3376, 0.3135, 0.281),
			Offset = CFrame.new(Vector3.new(-0.3899, 0.0896, -0.1428)),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.7268, 0.3885, 0.3438),
			Offset = CFrame.new(Vector3.new(0.6687, 0.6366, -0.0917)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "C",
			Size = Vector3.new(0.3376, 0.3135, 0.281),
			Offset = CFrame.new(Vector3.new(0.3897, 0.0769, -0.1428)),
		},
	},
}
MysteryBlueprints["mys_thunder_raiju"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("1E3A8A"),
		B = Color3.fromHex("0F172A"),
		C = Color3.fromHex("FACC15"),
		G = Color3.fromHex("38BDF8"),
		K = Color3.fromHex("090D1C"),
		W = Color3.fromHex("FEF9C3"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.1221, 1.2675, 1.6309),
			Offset = CFrame.new(Vector3.new(0.0, 1.4694, 0.0113)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(2.1543, 2.1013, 0.0934),
			Offset = CFrame.new(Vector3.new(-0.0006, 0.7514, -0.1282)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2843, 0.2989, 0.7988),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4047, 1.3921, -0.5844),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2843, 0.2989, 0.7988),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4047, 1.3921, -0.5844),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2823, 0.2968, 0.6999),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3469, 1.1711, -0.5844),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2823, 0.2968, 0.6999),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3469, 1.1711, -0.5844),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.394, 0.4981, 0.2799),
			Offset = CFrame.new(Vector3.new(0.0, 1.2248, -0.7062)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2791, 0.2934, 0.6054),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2891, 0.9502, -0.5844),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2791, 0.2934, 0.6054),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2891, 0.9502, -0.5844),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3366, 0.3366, 0.1262),
			Offset = CFrame.new(Vector3.new(1.0834, 1.1469, -0.1282)),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3366, 0.3366, 0.1262),
			Offset = CFrame.new(Vector3.new(-1.0977, 1.105, -0.1282)),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3366, 0.3366, 0.1262),
			Offset = CFrame.new(Vector3.new(-0.688, 1.677, -0.1282)),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3366, 0.3366, 0.1262),
			Offset = CFrame.new(Vector3.new(0.6519, 1.7027, -0.1282)),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.3366, 0.3366, 0.1262),
			Offset = CFrame.new(Vector3.new(-0.0221, 1.9045, -0.1282)),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1995, 0.3197, 0.1216),
			Offset = CFrame.new(Vector3.new(0.0089, 1.2248, -0.859)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.8696, 0.8135, 1.0099),
			Offset = CFrame.new(Vector3.new(0.0, 0.4943, -1.1646)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.3366, 0.2665, 0.4348),
			Offset = CFrame.new(Vector3.new(0.0, -0.1091, -0.4442)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.3086, 0.1262, 0.7706),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.4442, 0.713, 0.2961),
				Vector3.new(0.9177, 0.3973, -0.0),
				Vector3.new(-0.1085, 0.2506, -0.962)
			),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.3086, 0.1262, 0.7706),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.4442, 0.713, 0.2961),
				Vector3.new(0.9177, -0.3973, 0.0),
				Vector3.new(0.1085, 0.2506, -0.962)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3284, 0.2378, 0.2157),
			Offset = CFrame.new(Vector3.new(-0.1935, 0.0871, -0.5025)),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.3284, 0.2378, 0.2157),
			Offset = CFrame.new(Vector3.new(0.208, 0.0906, -0.5025)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2145, 0.1543, 0.5059),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.252, 0.223, -0.4861),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.2145, 0.1543, 0.5059),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.252, 0.223, -0.4861),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1435, 0.0802, 0.3483),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2095, 0.1259, -0.6083),
				Vector3.new(0.4291, 0.9033, -0.0),
				Vector3.new(-0.0458, 0.0218, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1435, 0.0802, 0.3483),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2095, 0.1259, -0.6083),
				Vector3.new(0.4291, -0.9033, 0.0),
				Vector3.new(0.0458, 0.0218, -0.9987)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0698, 0.0955, 0.2541),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3469, -0.0246, -0.4926),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0698, 0.0955, 0.2541),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3469, -0.0246, -0.4926),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3643, 1.1474, 0.4054),
			Offset = CFrame.new(Vector3.new(-0.4675, -0.694, -0.7247)),
		},
		{
			Name = "Leg_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3919, 1.1122, 0.4579),
			Offset = CFrame.new(Vector3.new(-0.4675, -0.7406, 0.7789)),
		},
		{
			Name = "Leg_L_Detail1",
			Parent = "Leg_L",
			Key = "B",
			Size = Vector3.new(0.3705, 0.2109, 0.3958),
			Offset = CFrame.new(Vector3.new(-0.0074, -0.5007, -0.135)),
		},
		{
			Name = "Leg_L_Detail2",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.107, 0.0887, 0.2896),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.0156, -0.5542, -0.3507),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_L_Detail3",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.107, 0.0887, 0.2489),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1447, -0.5542, -0.3218),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Leg_L_Detail4",
			Parent = "Leg_L",
			Key = "W",
			Size = Vector3.new(0.107, 0.0887, 0.2489),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1135, -0.5542, -0.3218),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "A",
			Size = Vector3.new(0.3643, 1.1474, 0.4054),
			Offset = CFrame.new(Vector3.new(0.4675, -0.694, -0.7247)),
		},
		{
			Name = "Leg_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.3919, 1.1122, 0.4579),
			Offset = CFrame.new(Vector3.new(0.4675, -0.7406, 0.7789)),
		},
		{
			Name = "Leg_R_Detail1",
			Parent = "Leg_R",
			Key = "B",
			Size = Vector3.new(0.3705, 0.2109, 0.3958),
			Offset = CFrame.new(Vector3.new(0.0237, -0.5007, -0.135)),
		},
		{
			Name = "Leg_R_Detail2",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.107, 0.0887, 0.2896),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.0156, -0.5542, -0.3507),
				Vector3.new(0.0, -0.9183, 0.3958),
				Vector3.new(-1.0, -0.0, 0.0)
			),
		},
		{
			Name = "Leg_R_Detail3",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.107, 0.0887, 0.2489),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1447, -0.5542, -0.3218),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, -0.1044, -0.1949)
			),
		},
		{
			Name = "Leg_R_Detail4",
			Parent = "Leg_R",
			Key = "W",
			Size = Vector3.new(0.107, 0.0887, 0.2489),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1135, -0.5542, -0.3218),
				Vector3.new(0.0, -0.8815, 0.4722),
				Vector3.new(-0.9753, 0.1044, 0.1949)
			),
		},
		{
			Name = "Tail1",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.8484, 1.5937, 1.3148),
			Offset = CFrame.new(Vector3.new(0.0277, 0.6706, 1.7459)),
		},
	},
}
MysteryBlueprints["mys_dream_weaver"] = {
	VoxelSize = 1,
	Palette = {
		A = Color3.fromHex("4C1D95"),
		B = Color3.fromHex("2E1065"),
		C = Color3.fromHex("F59E0B"),
		G = Color3.fromHex("F0ABFC"),
		K = Color3.fromHex("0E061C"),
		W = Color3.fromHex("FAF5FF"),
	},
	Assemblies = {
		{
			Name = "Body",
			Parent = "",
			Key = "A",
			Size = Vector3.new(1.1362, 1.7624, 1.1362),
			Offset = CFrame.new(Vector3.new(0.0, 1.4238, 0.0)),
		},
		{
			Name = "Body_Detail1",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(2.4819, 2.4449, 0.1105),
			Offset = CFrame.new(Vector3.new(-0.0004, 0.8357, 0.4662)),
		},
		{
			Name = "Body_Detail2",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2617, 0.2752, 0.7353),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3726, 1.3643, -0.3469),
				Vector3.new(-0.4672, 0.0, -0.8842),
				Vector3.new(-0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail3",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2617, 0.2752, 0.7353),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3726, 1.3643, -0.3469),
				Vector3.new(-0.4672, 0.0, 0.8842),
				Vector3.new(0.3332, -0.9263, 0.1761)
			),
		},
		{
			Name = "Body_Detail4",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2599, 0.2732, 0.6442),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.3193, 1.1609, -0.3469),
				Vector3.new(-0.5321, 0.0, -0.8467),
				Vector3.new(-0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail5",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(0.2599, 0.2732, 0.6442),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.3193, 1.1609, -0.3469),
				Vector3.new(-0.5321, 0.0, 0.8467),
				Vector3.new(0.3148, -0.9283, 0.1978)
			),
		},
		{
			Name = "Body_Detail6",
			Parent = "Body",
			Key = "K",
			Size = Vector3.new(0.3627, 0.4585, 0.2576),
			Offset = CFrame.new(Vector3.new(0.0, 1.2103, -0.4591)),
		},
		{
			Name = "Body_Detail7",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2569, 0.2701, 0.5573),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2661, 0.9575, -0.3469),
				Vector3.new(-0.6126, 0.0, -0.7904),
				Vector3.new(-0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail8",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.2569, 0.2701, 0.5573),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2661, 0.9575, -0.3469),
				Vector3.new(-0.6126, 0.0, 0.7904),
				Vector3.new(0.2863, -0.9321, 0.2219)
			),
		},
		{
			Name = "Body_Detail9",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.6322, 1.0433, 0.0516),
			Offset = CFrame.new(Vector3.new(-0.3264, 0.2704, 0.4662)),
		},
		{
			Name = "Body_Detail10",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.6322, 1.0433, 0.0516),
			Offset = CFrame.new(Vector3.new(0.3264, 0.2704, 0.4662)),
		},
		{
			Name = "Body_Detail11",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.6322, 1.0433, 0.0516),
			Offset = CFrame.new(Vector3.new(0.3264, 1.4009, 0.4662)),
		},
		{
			Name = "Body_Detail12",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.6322, 1.0433, 0.0516),
			Offset = CFrame.new(Vector3.new(-0.3264, 1.4009, 0.4662)),
		},
		{
			Name = "Body_Detail13",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(0.1837, 0.2943, 0.112),
			Offset = CFrame.new(Vector3.new(0.0082, 1.2103, -0.5997)),
		},
		{
			Name = "Body_Detail14",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(1.1749, 0.0516, 0.0516),
			Offset = CFrame.new(Vector3.new(0.6527, 0.8357, 0.4662)),
		},
		{
			Name = "Body_Detail15",
			Parent = "Body",
			Key = "G",
			Size = Vector3.new(1.1749, 0.0516, 0.0516),
			Offset = CFrame.new(Vector3.new(-0.6527, 0.8357, 0.4662)),
		},
		{
			Name = "Head",
			Parent = "Body",
			Key = "W",
			Size = Vector3.new(0.6456, 0.6972, 0.6197),
			Offset = CFrame.new(Vector3.new(0.0, 1.388, -0.0574)),
		},
		{
			Name = "Head_Detail1",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.5229, 0.7713, 0.1565),
			Offset = CFrame.new(Vector3.new(-0.4198, 0.6544, 0.0215)),
		},
		{
			Name = "Head_Detail2",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.5229, 0.7713, 0.1565),
			Offset = CFrame.new(Vector3.new(0.4198, 0.6544, 0.0215)),
		},
		{
			Name = "Head_Detail3",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1436, 0.1033, 0.2994),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1491, 0.0715, -0.3266),
				Vector3.new(0.3721, 0.9282, -0.0),
				Vector3.new(-0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail4",
			Parent = "Head",
			Key = "B",
			Size = Vector3.new(0.1436, 0.1033, 0.2994),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1491, 0.0715, -0.3266),
				Vector3.new(0.3721, -0.9282, 0.0),
				Vector3.new(0.2918, 0.117, -0.9493)
			),
		},
		{
			Name = "Head_Detail5",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.1808, 0.2324, 0.0926),
			Offset = CFrame.new(Vector3.new(0.0, 0.1865, -0.33)),
		},
		{
			Name = "Head_Detail6",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1971, 0.1471, 0.1277),
			Offset = CFrame.new(Vector3.new(-0.1144, -0.0087, -0.3363)),
		},
		{
			Name = "Head_Detail7",
			Parent = "Head",
			Key = "K",
			Size = Vector3.new(0.1971, 0.1471, 0.1277),
			Offset = CFrame.new(Vector3.new(0.1231, -0.007, -0.3363)),
		},
		{
			Name = "Head_Detail8",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0961, 0.0537, 0.2014),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.1239, 0.0076, -0.3989),
				Vector3.new(0.3813, 0.9244, -0.0),
				Vector3.new(-0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail9",
			Parent = "Head",
			Key = "G",
			Size = Vector3.new(0.0961, 0.0537, 0.2014),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.1239, 0.0076, -0.3989),
				Vector3.new(0.3813, -0.9244, 0.0),
				Vector3.new(0.048, 0.0198, -0.9987)
			),
		},
		{
			Name = "Head_Detail10",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0467, 0.064, 0.1504),
			Offset = CFrame.fromMatrix(
				Vector3.new(-0.2053, -0.075, -0.3305),
				Vector3.new(-0.6276, 0.0, -0.7785),
				Vector3.new(0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Head_Detail11",
			Parent = "Head",
			Key = "C",
			Size = Vector3.new(0.0467, 0.064, 0.1504),
			Offset = CFrame.fromMatrix(
				Vector3.new(0.2053, -0.075, -0.3305),
				Vector3.new(-0.6276, 0.0, 0.7785),
				Vector3.new(-0.1805, -0.9728, -0.1455)
			),
		},
		{
			Name = "Arm_L",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.8811, 0.7062, 0.531),
			Offset = CFrame.new(Vector3.new(-0.8904, 0.4768, -0.1766)),
		},
		{
			Name = "Arm_L_Detail1",
			Parent = "Arm_L",
			Key = "G",
			Size = Vector3.new(0.2582, 0.2582, 0.2315),
			Offset = CFrame.new(Vector3.new(-0.4581, -0.4087, -0.2681)),
		},
		{
			Name = "Wing_L",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(1.0193, 0.7379, 0.3561),
			Offset = CFrame.new(Vector3.new(-0.9398, -0.0724, 0.0555)),
		},
		{
			Name = "Arm_R",
			Parent = "Body",
			Key = "B",
			Size = Vector3.new(0.8915, 0.7277, 0.531),
			Offset = CFrame.new(Vector3.new(0.8867, 0.4815, -0.1766)),
		},
		{
			Name = "Arm_R_Detail1",
			Parent = "Arm_R",
			Key = "G",
			Size = Vector3.new(0.2582, 0.2582, 0.2315),
			Offset = CFrame.new(Vector3.new(0.4619, -0.4134, -0.2681)),
		},
		{
			Name = "Wing_R",
			Parent = "Body",
			Key = "C",
			Size = Vector3.new(1.0142, 0.7564, 0.3561),
			Offset = CFrame.new(Vector3.new(0.9406, -0.0675, 0.0555)),
		},
	},
}
return MysteryBlueprints
