--[[
	Сборка файла места PvPArena.rbxlx для Roblox Studio.

	Запуск (нужен Lune: https://github.com/lune-org/lune):
		lune run build.luau

	Скрипт строит карту (лобби + арена), кладёт весь код из src/
	в нужные сервисы и сохраняет готовый файл.
]]

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum
local UDim2 = roblox.UDim2

local game = Instance.new("DataModel")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local Lighting = game:GetService("Lighting")

------------------------------------------------------------------------
-- Код
------------------------------------------------------------------------
local function addScript(className: string, name: string, path: string, parent)
	local script = Instance.new(className)
	script.Name = name
	script.Source = fs.readFile(path)
	script.Parent = parent
	return script
end

addScript("ModuleScript", "Config", "src/shared/Config.luau", ReplicatedStorage)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
for _, name in { "BlasterFire", "KillFeed", "Announce" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end

addScript("ModuleScript", "Combat", "src/server/Combat.luau", ServerScriptService)
addScript("Script", "PlayerData", "src/server/PlayerData.server.luau", ServerScriptService)
addScript("Script", "Weapons", "src/server/Weapons.server.luau", ServerScriptService)
addScript("Script", "RoundManager", "src/server/RoundManager.server.luau", ServerScriptService)
addScript("Script", "HealPads", "src/server/HealPads.server.luau", ServerScriptService)

local starterPlayerScripts = Instance.new("StarterPlayerScripts")
starterPlayerScripts.Parent = StarterPlayer
addScript("LocalScript", "ClientUI", "src/client/ClientUI.client.luau", starterPlayerScripts)
addScript("LocalScript", "WeaponClient", "src/client/WeaponClient.client.luau", starterPlayerScripts)

------------------------------------------------------------------------
-- Освещение
------------------------------------------------------------------------
Lighting.ClockTime = 16.5
Lighting.Brightness = 2
Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 160)

------------------------------------------------------------------------
-- Построение карты
------------------------------------------------------------------------
local function part(props: { [string]: any }, parent)
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		if key ~= "ClassName" then
			p[key] = value
		end
	end
	p.Parent = parent
	return p
end

local function block(name: string, position, size, color, material, parent)
	return part({
		Name = name,
		CFrame = CFrame.new(position),
		Size = size,
		Color = color,
		Material = material,
	}, parent)
end

-- Наклонная плита от точки low до точки high.
local function ramp(name: string, low, high, width: number, color, material, parent)
	local length = (high - low).Magnitude
	local mid = (low + high) / 2
	local cf = CFrame.lookAt(mid, high) * CFrame.new(0, -0.5, 0)
	return part({
		Name = name,
		CFrame = cf,
		Size = Vector3.new(width, 1, length),
		Color = color,
		Material = material,
	}, parent)
end

local function sign(target, face, text: string, textColor)
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.Parent = target

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = textColor
	label.Parent = surface
end

local WHITE = Color3.fromRGB(240, 240, 245)
local DARK = Color3.fromRGB(45, 47, 58)
local ACCENT = Color3.fromRGB(255, 90, 60)
local BLUE = Color3.fromRGB(70, 140, 255)
local SAND = Color3.fromRGB(205, 185, 140)
local STONE = Color3.fromRGB(120, 120, 130)
local WOOD = Color3.fromRGB(150, 105, 65)

----------------------------- ЛОББИ -------------------------------------
local lobby = Instance.new("Model")
lobby.Name = "Lobby"
lobby.Parent = Workspace

block("Floor", Vector3.new(0, 0, 0), Vector3.new(80, 2, 80), Color3.fromRGB(90, 160, 90), Enum.Material.Grass, lobby)

local spawnLocation = part({
	ClassName = "SpawnLocation",
	Name = "LobbySpawn",
	CFrame = CFrame.new(0, 1.5, 0),
	Size = Vector3.new(14, 1, 14),
	Color = BLUE,
	Material = Enum.Material.Neon,
}, lobby)
spawnLocation.Neutral = true
spawnLocation.Duration = 0

-- Бортики, чтобы не упасть.
for _, data in {
	{ Vector3.new(0, 3, 40), Vector3.new(80, 4, 2) },
	{ Vector3.new(0, 3, -40), Vector3.new(80, 4, 2) },
	{ Vector3.new(40, 3, 0), Vector3.new(2, 4, 80) },
	{ Vector3.new(-40, 3, 0), Vector3.new(2, 4, 80) },
} do
	block("Rail", data[1], data[2], WHITE, Enum.Material.SmoothPlastic, lobby)
end

-- Табло с названием.
local board = block("Board", Vector3.new(0, 12, -36), Vector3.new(40, 14, 1), DARK, Enum.Material.SmoothPlastic, lobby)
sign(board, Enum.NormalId.Back, "PvP АРЕНА", ACCENT)
local rules = block("Rules", Vector3.new(0, 3.5, -36), Vector3.new(40, 3, 1), DARK, Enum.Material.SmoothPlastic, lobby)
sign(rules, Enum.NormalId.Back, "Раунд стартует автоматически. Набери больше всех убийств!", WHITE)

-- Декоративные колонны.
for _, x in { -30, 30 } do
	for _, z in { -30, 30 } do
		block("Pillar", Vector3.new(x, 8, z), Vector3.new(3, 14, 3), WHITE, Enum.Material.Marble, lobby)
		block("PillarLight", Vector3.new(x, 15.5, z), Vector3.new(3.4, 1, 3.4), ACCENT, Enum.Material.Neon, lobby)
	end
end

----------------------------- АРЕНА -------------------------------------
local ARENA_CENTER = Vector3.new(0, 0, 300)
local ARENA_SIZE = 150
local WALL_HEIGHT = 24
local half = ARENA_SIZE / 2

local arena = Instance.new("Model")
arena.Name = "Arena"
arena.Parent = Workspace

local function at(x: number, y: number, z: number)
	return ARENA_CENTER + Vector3.new(x, y, z)
end

block("Floor", at(0, 0, 0), Vector3.new(ARENA_SIZE, 2, ARENA_SIZE), SAND, Enum.Material.Sand, arena)

-- Стены.
for _, data in {
	{ at(0, WALL_HEIGHT / 2, half + 1), Vector3.new(ARENA_SIZE + 4, WALL_HEIGHT, 2) },
	{ at(0, WALL_HEIGHT / 2, -half - 1), Vector3.new(ARENA_SIZE + 4, WALL_HEIGHT, 2) },
	{ at(half + 1, WALL_HEIGHT / 2, 0), Vector3.new(2, WALL_HEIGHT, ARENA_SIZE + 4) },
	{ at(-half - 1, WALL_HEIGHT / 2, 0), Vector3.new(2, WALL_HEIGHT, ARENA_SIZE + 4) },
} do
	block("Wall", data[1], data[2], STONE, Enum.Material.Slate, arena)
	-- Светящаяся полоса по верху стены.
	local stripeSize = Vector3.new(
		if data[2].X > 2 then data[2].X else 2.4,
		1,
		if data[2].Z > 2 then data[2].Z else 2.4
	)
	block("WallLight", Vector3.new(data[1].X, WALL_HEIGHT + 0.5, data[1].Z), stripeSize, ACCENT, Enum.Material.Neon, arena)
end

-- Центральная платформа с четырьмя пандусами.
local PLATFORM_HEIGHT = 8
local PLATFORM_SIZE = 24
local p = PLATFORM_SIZE / 2
block("CenterPlatform", at(0, 1 + PLATFORM_HEIGHT / 2, 0), Vector3.new(PLATFORM_SIZE, PLATFORM_HEIGHT, PLATFORM_SIZE), DARK, Enum.Material.Concrete, arena)
block("CenterTop", at(0, 1 + PLATFORM_HEIGHT + 0.1, 0), Vector3.new(PLATFORM_SIZE - 6, 0.2, PLATFORM_SIZE - 6), ACCENT, Enum.Material.Neon, arena)
local top = 1 + PLATFORM_HEIGHT
local run = 18
for _, dir in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
	local high = ARENA_CENTER + dir * p + Vector3.new(0, top, 0)
	local low = ARENA_CENTER + dir * (p + run) + Vector3.new(0, 1, 0)
	ramp("Ramp", low, high, 8, STONE, Enum.Material.Concrete, arena)
end

-- Угловые башни-укрытия.
for _, sx in { -1, 1 } do
	for _, sz in { -1, 1 } do
		local cx, cz = sx * 45, sz * 45
		block("Tower", at(cx, 7, cz), Vector3.new(10, 12, 10), STONE, Enum.Material.Brick, arena)
		block("TowerTop", at(cx, 13.5, cz), Vector3.new(12, 1, 12), DARK, Enum.Material.Concrete, arena)
		-- Лестница на башню.
		ramp("TowerRamp", at(cx, 1, cz - sz * 25), at(cx, 14, cz - sz * 5), 5, WOOD, Enum.Material.WoodPlanks, arena)
	end
end

-- Ящики-укрытия.
local crates = {
	{ -20, -30 }, { 22, -28 }, { -30, 18 }, { 28, 24 },
	{ 0, -55 }, { 0, 55 }, { -55, 0 }, { 55, 0 },
	{ -12, 34 }, { 14, -40 }, { -40, -14 }, { 40, 12 },
}
for i, c in crates do
	local size = if i % 3 == 0 then 6 else 4
	block("Crate", at(c[1], 1 + size / 2, c[2]), Vector3.new(size, size, size), WOOD, Enum.Material.WoodPlanks, arena)
end

-- Низкие стенки-укрытия.
for _, data in {
	{ at(-25, 3, -10), Vector3.new(2, 4, 14) },
	{ at(25, 3, 10), Vector3.new(2, 4, 14) },
	{ at(10, 3, -25), Vector3.new(14, 4, 2) },
	{ at(-10, 3, 25), Vector3.new(14, 4, 2) },
} do
	block("CoverWall", data[1], data[2], WHITE, Enum.Material.Concrete, arena)
end

-- Аптечки.
local healPads = Instance.new("Folder")
healPads.Name = "HealPads"
healPads.Parent = arena
for _, pos in { at(-60, 1.2, -25), at(60, 1.2, 25), at(-25, 1.2, 60), at(25, 1.2, -60) } do
	block("HealPad", pos, Vector3.new(6, 0.4, 6), Color3.fromRGB(60, 255, 120), Enum.Material.Neon, healPads)
end

-- Точки появления на арене (невидимые).
local spawns = Instance.new("Folder")
spawns.Name = "Spawns"
spawns.Parent = arena
local spawnPositions = {
	{ -65, -65 }, { 0, -66 }, { 65, -65 }, { -66, 0 },
	{ 66, 0 }, { -65, 65 }, { 0, 66 }, { 65, 65 },
	{ -35, -50 }, { 35, 50 }, { -50, 35 }, { 50, -35 },
}
for i, s in spawnPositions do
	local pos = at(s[1], 1.5, s[2])
	part({
		Name = "Spawn" .. i,
		CFrame = CFrame.lookAt(pos, Vector3.new(ARENA_CENTER.X, pos.Y, ARENA_CENTER.Z)),
		Size = Vector3.new(4, 1, 4),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	}, spawns)
end

------------------------------------------------------------------------
-- Сохранение
------------------------------------------------------------------------
fs.writeFile("PvPArena.rbxlx", roblox.serializePlace(game, true))
print("Готово: PvPArena.rbxlx")
