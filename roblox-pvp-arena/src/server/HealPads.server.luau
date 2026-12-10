-- HealPads: зелёные площадки на арене восстанавливают здоровье.
-- После использования площадка гаснет и перезаряжается.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local arena = workspace:WaitForChild("Arena")
local padsFolder = arena:WaitForChild("HealPads")

local READY_COLOR = Color3.fromRGB(60, 255, 120)
local USED_COLOR = Color3.fromRGB(70, 80, 75)

local function setupPad(pad: BasePart)
	local ready = true
	pad.Color = READY_COLOR
	pad.Material = Enum.Material.Neon

	pad.Touched:Connect(function(hit)
		if not ready then
			return
		end
		local character = hit.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not humanoid or not player or humanoid.Health <= 0 then
			return
		end
		if humanoid.Health >= humanoid.MaxHealth then
			return
		end

		ready = false
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.HEAL_PAD_AMOUNT)
		pad.Color = USED_COLOR
		pad.Material = Enum.Material.SmoothPlastic

		task.delay(Config.HEAL_PAD_COOLDOWN, function()
			ready = true
			pad.Color = READY_COLOR
			pad.Material = Enum.Material.Neon
		end)
	end)
end

for _, pad in padsFolder:GetChildren() do
	if pad:IsA("BasePart") then
		setupPad(pad)
	end
end
