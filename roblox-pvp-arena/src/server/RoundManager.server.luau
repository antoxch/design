-- RoundManager: цикл игры.
-- Лобби → отсчёт → бой на арене (все против всех) → победитель → снова лобби.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local KillFeed = Remotes:WaitForChild("KillFeed") :: RemoteEvent
local Announce = Remotes:WaitForChild("Announce") :: RemoteEvent
local WeaponControl = ServerStorage:WaitForChild("WeaponControl") :: BindableEvent

local arena = workspace:WaitForChild("Arena")
local arenaSpawns = arena:WaitForChild("Spawns"):GetChildren()

Players.RespawnTime = Config.RESPAWN_TIME

local MIN_PLAYERS = if RunService:IsStudio() then Config.STUDIO_MIN_PLAYERS else Config.MIN_PLAYERS

local roundActive = false
local roundWinner: Player? = nil

------------------------------------------------------------------------
-- Вспомогательные функции
------------------------------------------------------------------------
local function setStatus(text: string)
	ReplicatedStorage:SetAttribute("Status", text)
end

local function formatTime(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function getStat(player: Player, name: string): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	return leaderstats and leaderstats:FindFirstChild(name) :: IntValue?
end

local function addStat(player: Player, name: string, amount: number)
	local stat = getStat(player, name)
	if stat then
		stat.Value += amount
	end
end

local function playersInRound(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InRound") then
			table.insert(list, player)
		end
	end
	return list
end

-- Перемешанный порядок точек появления, чтобы игроки не появлялись в одной точке.
local spawnIndex = 0
local function nextSpawn(): BasePart
	spawnIndex += 1
	if spawnIndex > #arenaSpawns then
		spawnIndex = 1
		for i = #arenaSpawns, 2, -1 do
			local j = math.random(i)
			arenaSpawns[i], arenaSpawns[j] = arenaSpawns[j], arenaSpawns[i]
		end
	end
	return arenaSpawns[spawnIndex] :: BasePart
end

local function sendToArena(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	task.wait() -- даём движку закончить стандартное появление
	local spawnPart = nextSpawn()
	character:PivotTo(spawnPart.CFrame + Vector3.new(0, 4, 0))

	local shield = Instance.new("ForceField")
	shield.Parent = character
	Debris:AddItem(shield, Config.SPAWN_PROTECTION)

	WeaponControl:Fire("give", player)
end

------------------------------------------------------------------------
-- Смерти и убийства
------------------------------------------------------------------------
local function onDied(victim: Player, humanoid: Humanoid)
	if not roundActive or not victim:GetAttribute("InRound") then
		return
	end
	local tag = humanoid:FindFirstChild("creator") :: ObjectValue?
	local killer = tag and tag.Value
	if killer and killer:IsA("Player") and killer ~= victim and killer.Parent == Players and killer:GetAttribute("InRound") then
		addStat(killer, "Убийства", 1)
		addStat(killer, "Монеты", Config.COINS_PER_KILL)
		KillFeed:FireAllClients(killer.Name, victim.Name)

		local kills = getStat(killer, "Убийства")
		if kills and kills.Value >= Config.KILLS_TO_WIN and not roundWinner then
			roundWinner = killer
		end
	else
		KillFeed:FireAllClients(nil, victim.Name)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		onDied(player, humanoid)
	end)
	if roundActive and player:GetAttribute("InRound") then
		sendToArena(player)
	end
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("InRound", false)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

------------------------------------------------------------------------
-- Фазы игры
------------------------------------------------------------------------
local function waitForPlayers()
	while #Players:GetPlayers() < MIN_PLAYERS do
		setStatus(string.format("Ждём игроков: %d/%d", #Players:GetPlayers(), MIN_PLAYERS))
		task.wait(1)
	end
end

local function intermission(): boolean
	for t = Config.INTERMISSION_TIME, 1, -1 do
		if #Players:GetPlayers() < MIN_PLAYERS then
			return false
		end
		setStatus("Бой начнётся через " .. t)
		task.wait(1)
	end
	return true
end

local function startRound()
	roundActive = true
	roundWinner = nil

	for _, player in Players:GetPlayers() do
		local kills = getStat(player, "Убийства")
		if kills then
			kills.Value = 0
		end
		player:SetAttribute("InRound", true)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			task.spawn(sendToArena, player)
		end
		-- Если игрок мёртв, его перенесёт на арену при возрождении (onCharacterAdded).
	end

	Announce:FireAllClients("В БОЙ!", "Первый, кто наберёт " .. Config.KILLS_TO_WIN .. " убийств, побеждает")
end

local function runRound()
	for t = Config.ROUND_TIME, 0, -1 do
		setStatus("Бой! Осталось " .. formatTime(t))
		if roundWinner then
			break
		end
		if #playersInRound() < MIN_PLAYERS then
			break
		end
		task.wait(1)
	end
end

local function pickWinner(): Player?
	if roundWinner and roundWinner.Parent == Players then
		return roundWinner
	end
	local best: Player? = nil
	local bestKills = 0
	local tie = false
	for _, player in playersInRound() do
		local kills = getStat(player, "Убийства")
		local value = kills and kills.Value or 0
		if value > bestKills then
			best, bestKills, tie = player, value, false
		elseif value == bestKills and value > 0 then
			tie = true
		end
	end
	if tie then
		return nil
	end
	return best
end

local function endRound()
	roundActive = false
	local winner = pickWinner()

	if winner then
		addStat(winner, "Победы", 1)
		addStat(winner, "Монеты", Config.COINS_PER_WIN)
		Announce:FireAllClients("Победитель: " .. winner.DisplayName, "+" .. Config.COINS_PER_WIN .. " монет")
		setStatus("Победитель: " .. winner.DisplayName)
	else
		Announce:FireAllClients("Ничья!", "Никто не вырвался вперёд")
		setStatus("Ничья!")
	end

	for _, player in Players:GetPlayers() do
		local wasInRound = player:GetAttribute("InRound")
		player:SetAttribute("InRound", false)
		WeaponControl:Fire("remove", player)
		if wasInRound then
			-- Возвращаем в лобби (там единственная SpawnLocation).
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
	end

	task.wait(Config.POST_ROUND_TIME)
end

------------------------------------------------------------------------
-- Главный цикл
------------------------------------------------------------------------
while true do
	waitForPlayers()
	if intermission() then
		startRound()
		runRound()
		endRound()
	end
end
