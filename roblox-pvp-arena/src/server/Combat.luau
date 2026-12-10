-- Combat (ModuleScript): общая логика урона.
-- Урон можно нанести только другому игроку, и только если оба участвуют в раунде.

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Combat = {}

-- Находит Humanoid по любой части персонажа (в том числе по аксессуарам).
function Combat.findHumanoid(part: Instance?): Humanoid?
	local current = part
	while current and current ~= workspace do
		local humanoid = current:FindFirstChildOfClass("Humanoid")
		if humanoid then
			return humanoid
		end
		current = current.Parent
	end
	return nil
end

function Combat.canDamage(attacker: Player, humanoid: Humanoid?): boolean
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	local victimCharacter = humanoid.Parent
	local victim = victimCharacter and Players:GetPlayerFromCharacter(victimCharacter)
	if not victim or victim == attacker then
		return false
	end
	if not attacker:GetAttribute("InRound") or not victim:GetAttribute("InRound") then
		return false
	end
	return true
end

-- Наносит урон и помечает, кто ударил (для подсчёта убийств).
function Combat.damage(attacker: Player, humanoid: Humanoid?, amount: number): boolean
	if not Combat.canDamage(attacker, humanoid) then
		return false
	end
	local h = humanoid :: Humanoid

	local oldTag = h:FindFirstChild("creator")
	if oldTag then
		oldTag:Destroy()
	end
	local tag = Instance.new("ObjectValue")
	tag.Name = "creator"
	tag.Value = attacker
	tag.Parent = h
	Debris:AddItem(tag, 5)

	-- TakeDamage не наносит урон, если на персонаже защитное поле (ForceField).
	h:TakeDamage(amount)
	return true
end

return Combat
