-- Config: все настройки игры в одном месте.
-- Меняй числа здесь, чтобы настроить баланс.

local Config = {
	-- Раунды
	INTERMISSION_TIME = 20, -- секунд ожидания в лобби перед раундом
	ROUND_TIME = 180, -- длительность раунда в секундах
	KILLS_TO_WIN = 15, -- сколько убийств нужно для досрочной победы
	MIN_PLAYERS = 2, -- минимум игроков для старта раунда
	STUDIO_MIN_PLAYERS = 1, -- в Roblox Studio можно тестировать одному
	POST_ROUND_TIME = 6, -- пауза после раунда

	-- Возрождение
	RESPAWN_TIME = 3, -- секунд до возрождения
	SPAWN_PROTECTION = 3, -- секунд защитного поля после появления на арене

	-- Меч
	SWORD_DAMAGE = 30,
	SWORD_RANGE = 7, -- дальность удара (в стадах)
	SWORD_COOLDOWN = 0.6,

	-- Бластер
	BLASTER_DAMAGE = 18,
	BLASTER_RANGE = 250,
	BLASTER_COOLDOWN = 0.35,

	-- Аптечки на арене
	HEAL_PAD_AMOUNT = 40,
	HEAL_PAD_COOLDOWN = 15,

	-- Награды
	COINS_PER_KILL = 5,
	COINS_PER_WIN = 50,

	-- Сохранение (DataStore)
	DATASTORE_NAME = "PvPArena_PlayerData_v1",
}

return Config
