# PvP Арена для Roblox

Готовая PvP-игра «все против всех»: лобби, раунды, меч и бластер, лента убийств,
аптечки, таблица лидеров, монеты и победы сохраняются между сессиями.

## Как запустить

1. Скачай файл **`PvPArena.rbxlx`**.
2. Открой **Roblox Studio** → **File → Open from File…** → выбери `PvPArena.rbxlx`.
3. Нажми **Play** (F5). В Studio раунд стартует даже для одного игрока.
4. Чтобы проверить бой вдвоём: вкладка **Test** → **Clients and Servers** →
   выбери 2 игрока → **Start**.

## Как опубликовать на сервер Roblox

1. В Studio: **File → Publish to Roblox As…** → **Create new game**, введи название
   и описание → **Create**.
2. Включи сохранение прогресса: **Home → Game Settings → Security** →
   **Enable Studio Access to API Services** (нужно только для теста в Studio,
   на серверах Roblox сохранение работает само).
3. Сделай игру публичной: на [create.roblox.com](https://create.roblox.com) →
   твоя игра → **Settings → Privacy (или Audience)** → **Public**.
   Перед этим Roblox попросит заполнить анкету о возрастном рейтинге (Maturity /
   Experience Questionnaire).
4. Добавь иконку и миниатюры там же, в настройках игры.

После любых правок в Studio снова нажимай **File → Publish to Roblox**.

## Как играть

| Что | Как |
|---|---|
| Меч | клавиша **1**, клик — удар (30 урона вблизи) |
| Бластер | клавиша **2**, клик — выстрел (18 урона, далеко) |
| Аптечка | зелёная площадка, +40 здоровья, перезарядка 15 с |
| Победа | первым набрать **15 убийств** или иметь больше всех к концу раунда (3 мин) |
| Награды | +5 монет за убийство, +50 монет и +1 победа за раунд |

После появления на арене у игрока 3 секунды защитного поля.

## Настройка баланса

Все числа (время раунда, урон, перезарядка, награды) лежат в одном месте:
**ReplicatedStorage → Config**. Поменяй значение, нажми Play и проверь.

## Что где лежит в игре

| В Studio | Файл | Что делает |
|---|---|---|
| ReplicatedStorage → Config | `src/shared/Config.luau` | настройки |
| ReplicatedStorage → Remotes | — | события между клиентом и сервером |
| ServerScriptService → RoundManager | `src/server/RoundManager.server.luau` | цикл раундов, убийства, победитель |
| ServerScriptService → Weapons | `src/server/Weapons.server.luau` | оружие и проверка попаданий |
| ServerScriptService → Combat | `src/server/Combat.luau` | правила урона |
| ServerScriptService → PlayerData | `src/server/PlayerData.server.luau` | таблица лидеров и сохранение |
| ServerScriptService → HealPads | `src/server/HealPads.server.luau` | аптечки |
| StarterPlayerScripts → ClientUI | `src/client/ClientUI.client.luau` | интерфейс |
| StarterPlayerScripts → WeaponClient | `src/client/WeaponClient.client.luau` | стрельба на клиенте |
| Workspace → Lobby, Arena | `build.luau` | карта |

Карту можно свободно менять прямо в Studio. Важно только сохранить имена
`Arena`, `Arena/Spawns` (точки появления) и `Arena/HealPads` (аптечки).

## Защита от читов

Урон считается только на сервере: клиент сообщает лишь точку прицела, а сервер
сам проверяет перезарядку, наличие оружия и пускает луч от головы игрока
(сквозь стены стрелять нельзя). Бить можно только тех, кто сейчас в раунде.

## Пересборка из исходников (по желанию)

Если правишь код в папке `src/`, а не в Studio, собери файл заново:

```bash
# установить Lune: https://github.com/lune-org/lune
lune run build.luau
```
