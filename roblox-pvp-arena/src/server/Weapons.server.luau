-- Weapons: создаёт оружие (меч и бластер) и проверяет попадания на сервере.
-- Клиент только сообщает, куда целится; урон всегда считает сервер.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Combat = require(ServerScriptService:WaitForChild("Combat"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BlasterFire = Remotes:WaitForChild("BlasterFire") :: RemoteEvent

-- Шаблоны оружия хранятся в ServerStorage/WeaponTemplates.
local templates = Instance.new("Folder")
templates.Name = "WeaponTemplates"
templates.Parent = ServerStorage

local function makeHandle(size: Vector3, color: Color3, material: Enum.Material): Part
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = size
	handle.Color = color
	handle.Material = material
	handle.CanCollide = false
	handle.Massless = true
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	return handle
end

------------------------------------------------------------------------
-- Меч
------------------------------------------------------------------------
local swordTemplate = Instance.new("Tool")
swordTemplate.Name = "Меч"
swordTemplate.ToolTip = "Ближний бой: " .. Config.SWORD_DAMAGE .. " урона"
swordTemplate.CanBeDropped = false
swordTemplate:SetAttribute("Weapon", "Sword")
swordTemplate.GripPos = Vector3.new(0, 0, -1.5)
swordTemplate.GripForward = Vector3.new(-1, 0, 0)
swordTemplate.GripRight = Vector3.new(0, 1, 0)
swordTemplate.GripUp = Vector3.new(0, 0, 1)
do
	local blade = makeHandle(Vector3.new(0.3, 0.8, 4.5), Color3.fromRGB(200, 230, 255), Enum.Material.Neon)
	blade.Parent = swordTemplate
end
swordTemplate.Parent = templates

------------------------------------------------------------------------
-- Бластер
------------------------------------------------------------------------
local blasterTemplate = Instance.new("Tool")
blasterTemplate.Name = "Бластер"
blasterTemplate.ToolTip = "Дальний бой: " .. Config.BLASTER_DAMAGE .. " урона"
blasterTemplate.CanBeDropped = false
blasterTemplate:SetAttribute("Weapon", "Blaster")
blasterTemplate.GripPos = Vector3.new(0, -0.2, 0.4)
do
	local body = makeHandle(Vector3.new(0.5, 0.9, 2.2), Color3.fromRGB(40, 40, 50), Enum.Material.Metal)
	body.Parent = blasterTemplate

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0.2, -1.15)
	muzzle.Parent = body

	local glow = Instance.new("Part")
	glow.Name = "Glow"
	glow.Size = Vector3.new(0.52, 0.2, 1.4)
	glow.Color = Color3.fromRGB(255, 80, 60)
	glow.Material = Enum.Material.Neon
	glow.CanCollide = false
	glow.Massless = true
	glow.CFrame = body.CFrame * CFrame.new(0, 0.3, -0.2)
	glow.Parent = blasterTemplate

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = glow
	weld.Parent = body
end
blasterTemplate.Parent = templates

------------------------------------------------------------------------
-- Логика меча
------------------------------------------------------------------------
local function setupSword(tool: Tool)
	local lastSwing = 0
	local baseGrip = tool.Grip

	tool.Activated:Connect(function()
		local character = tool.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		local now = os.clock()
		if now - lastSwing < Config.SWORD_COOLDOWN then
			return
		end
		lastSwing = now

		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end

		-- Простая анимация взмаха через изменение хвата.
		tool.Grip = baseGrip * CFrame.Angles(0, 0, math.rad(-80))
		task.delay(0.2, function()
			if tool.Parent then
				tool.Grip = baseGrip
			end
		end)

		-- Зона удара перед игроком.
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		local boxCFrame = root.CFrame * CFrame.new(0, 0, -Config.SWORD_RANGE / 2)
		local parts = workspace:GetPartBoundsInBox(boxCFrame, Vector3.new(6, 6, Config.SWORD_RANGE), params)

		local hit: { [Humanoid]: boolean } = {}
		for _, part in parts do
			local humanoid = Combat.findHumanoid(part)
			if humanoid and not hit[humanoid] then
				hit[humanoid] = true
				Combat.damage(player, humanoid, Config.SWORD_DAMAGE)
			end
		end
	end)
end

------------------------------------------------------------------------
-- Логика бластера
------------------------------------------------------------------------
local lastShot: { [Player]: number } = {}

local function drawBeam(from: Vector3, to: Vector3)
	local distance = (to - from).Magnitude
	if distance < 0.1 then
		return
	end
	local beam = Instance.new("Part")
	beam.Name = "BlasterBeam"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = Color3.fromRGB(255, 90, 60)
	beam.Size = Vector3.new(0.15, 0.15, distance)
	beam.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance / 2)
	beam.Parent = workspace
	Debris:AddItem(beam, 0.08)
end

BlasterFire.OnServerEvent:Connect(function(player: Player, target: any)
	if typeof(target) ~= "Vector3" then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool or tool:GetAttribute("Weapon") ~= "Blaster" then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	if now - (lastShot[player] or 0) < Config.BLASTER_COOLDOWN * 0.9 then
		return
	end
	lastShot[player] = now

	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local muzzle = handle and handle:FindFirstChild("Muzzle") :: Attachment?
	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end

	-- Луч считается от головы (нельзя стрелять сквозь стены),
	-- а рисуется от дула бластера.
	local origin = head.Position
	local direction = target - origin
	if direction.Magnitude < 0.1 then
		return
	end
	direction = direction.Unit * Config.BLASTER_RANGE

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(origin, direction, params)

	local hitPosition = if result then result.Position else origin + direction
	local beamStart = if muzzle then muzzle.WorldPosition else origin
	drawBeam(beamStart, hitPosition)

	if result then
		local victim = Combat.findHumanoid(result.Instance)
		if victim then
			Combat.damage(player, victim, Config.BLASTER_DAMAGE)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastShot[player] = nil
end)

------------------------------------------------------------------------
-- Выдача оружия (вызывается из RoundManager через BindableEvent)
------------------------------------------------------------------------
local function removeWeapons(player: Player)
	local containers = { player:FindFirstChildOfClass("Backpack"), player.Character }
	for _, container in containers do
		if container then
			for _, item in container:GetChildren() do
				if item:IsA("Tool") then
					item:Destroy()
				end
			end
		end
	end
end

local function giveWeapons(player: Player)
	removeWeapons(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local sword = swordTemplate:Clone()
	setupSword(sword)
	sword.Parent = backpack

	local blaster = blasterTemplate:Clone()
	blaster.Parent = backpack
end

local weaponControl = Instance.new("BindableEvent")
weaponControl.Name = "WeaponControl"
weaponControl.Event:Connect(function(action: string, player: Player)
	if action == "give" then
		giveWeapons(player)
	elseif action == "remove" then
		removeWeapons(player)
	end
end)
weaponControl.Parent = ServerStorage
