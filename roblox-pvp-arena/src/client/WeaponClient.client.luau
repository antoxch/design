-- WeaponClient: стрельба из бластера на стороне игрока.
-- Отправляет серверу точку прицела; сервер сам проверяет попадание и наносит урон.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BlasterFire = Remotes:WaitForChild("BlasterFire") :: RemoteEvent

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local CROSSHAIR = "rbxasset://textures/GunCursor.png"

local hooked = setmetatable({}, { __mode = "k" })
local lastShot = 0

local function hookTool(tool: Instance)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	if tool:GetAttribute("Weapon") ~= "Blaster" then
		return
	end
	hooked[tool] = true

	tool.Equipped:Connect(function()
		mouse.Icon = CROSSHAIR
	end)
	tool.Unequipped:Connect(function()
		mouse.Icon = ""
	end)
	tool.Activated:Connect(function()
		local now = os.clock()
		if now - lastShot < Config.BLASTER_COOLDOWN then
			return
		end
		lastShot = now
		BlasterFire:FireServer(mouse.Hit.Position)
	end)
end

local function watchContainer(container: Instance)
	for _, child in container:GetChildren() do
		hookTool(child)
	end
	container.ChildAdded:Connect(hookTool)
end

local function onCharacterAdded(character: Model)
	mouse.Icon = ""
	watchContainer(character)
	watchContainer(player:WaitForChild("Backpack"))
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	onCharacterAdded(player.Character)
end
