-- PlayerData: таблица лидеров (leaderstats) и сохранение монет и побед.
-- Чтобы сохранение работало в Studio: Game Settings → Security →
-- Enable Studio Access to API Services. На опубликованном сервере работает сразу.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStore недоступен, прогресс не будет сохраняться:", result)
	end
end

local loaded: { [Player]: boolean } = {}

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function makeValue(className: string, name: string, parent: Instance)
	local value = Instance.new(className)
	value.Name = name
	value.Parent = parent
	return value
end

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	makeValue("IntValue", "Убийства", leaderstats)
	local coins = makeValue("IntValue", "Монеты", leaderstats)
	local wins = makeValue("IntValue", "Победы", leaderstats)

	leaderstats.Parent = player

	if store then
		local ok, data = pcall(function()
			return store:GetAsync(keyFor(player))
		end)
		if ok then
			if type(data) == "table" then
				coins.Value = tonumber(data.Coins) or 0
				wins.Value = tonumber(data.Wins) or 0
			end
			loaded[player] = true
		else
			warn("[PlayerData] Не удалось загрузить данные", player.Name, data)
		end
	end
end

local function save(player: Player)
	-- Не сохраняем, если загрузка не удалась: иначе можно затереть прогресс нулями.
	if not store or not loaded[player] then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return
	end
	local data = {
		Coins = leaderstats["Монеты"].Value,
		Wins = leaderstats["Победы"].Value,
	}
	local ok, err = pcall(function()
		store:SetAsync(keyFor(player), data)
	end)
	if not ok then
		warn("[PlayerData] Не удалось сохранить", player.Name, err)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	loaded[player] = nil
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(save, player)
	end
	task.wait(2)
end)

-- Автосохранение раз в 2 минуты.
task.spawn(function()
	while true do
		task.wait(120)
		for _, player in Players:GetPlayers() do
			task.spawn(save, player)
		end
	end
end)
