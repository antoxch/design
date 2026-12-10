-- ClientUI: интерфейс игрока.
-- Статус раунда сверху, лента убийств справа, крупные объявления по центру.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local KillFeed = Remotes:WaitForChild("KillFeed") :: RemoteEvent
local Announce = Remotes:WaitForChild("Announce") :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FONT = Enum.Font.GothamBold
local ACCENT = Color3.fromRGB(255, 90, 60)

local gui = Instance.new("ScreenGui")
gui.Name = "ArenaUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

------------------------------------------------------------------------
-- Статус сверху
------------------------------------------------------------------------
local statusFrame = Instance.new("Frame")
statusFrame.Name = "Status"
statusFrame.AnchorPoint = Vector2.new(0.5, 0)
statusFrame.Position = UDim2.new(0.5, 0, 0, 8)
statusFrame.Size = UDim2.fromOffset(360, 44)
statusFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
statusFrame.BackgroundTransparency = 0.25
statusFrame.Parent = gui
corner(statusFrame, 10)

local statusStroke = Instance.new("UIStroke")
statusStroke.Color = ACCENT
statusStroke.Thickness = 2
statusStroke.Parent = statusFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.BackgroundTransparency = 1
statusLabel.Size = UDim2.fromScale(1, 1)
statusLabel.Font = FONT
statusLabel.TextSize = 22
statusLabel.TextColor3 = Color3.new(1, 1, 1)
statusLabel.Text = "Загрузка..."
statusLabel.Parent = statusFrame

local function updateStatus()
	local text = ReplicatedStorage:GetAttribute("Status") or ""
	statusLabel.Text = text
end
ReplicatedStorage:GetAttributeChangedSignal("Status"):Connect(updateStatus)
updateStatus()

------------------------------------------------------------------------
-- Подсказка снизу (видна только в бою)
------------------------------------------------------------------------
local hint = Instance.new("TextLabel")
hint.Name = "Hint"
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 1, -90)
hint.Size = UDim2.fromOffset(520, 26)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.Gotham
hint.TextSize = 16
hint.TextColor3 = Color3.fromRGB(220, 220, 230)
hint.TextStrokeTransparency = 0.5
hint.Text = "1 — меч, 2 — бластер, клик — атака. Зелёные площадки лечат."
hint.Visible = false
hint.Parent = gui

local function updateHint()
	hint.Visible = player:GetAttribute("InRound") == true
end
player:GetAttributeChangedSignal("InRound"):Connect(updateHint)
updateHint()

------------------------------------------------------------------------
-- Лента убийств справа сверху
------------------------------------------------------------------------
local feed = Instance.new("Frame")
feed.Name = "KillFeed"
feed.AnchorPoint = Vector2.new(1, 0)
feed.Position = UDim2.new(1, -12, 0, 60)
feed.Size = UDim2.fromOffset(300, 200)
feed.BackgroundTransparency = 1
feed.Parent = gui

local feedLayout = Instance.new("UIListLayout")
feedLayout.SortOrder = Enum.SortOrder.LayoutOrder
feedLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
feedLayout.Padding = UDim.new(0, 4)
feedLayout.Parent = feed

local feedOrder = 0
local MAX_FEED = 5

local function addFeedLine(text: string, highlight: boolean)
	feedOrder += 1
	local line = Instance.new("TextLabel")
	line.LayoutOrder = feedOrder
	line.AutomaticSize = Enum.AutomaticSize.X
	line.Size = UDim2.fromOffset(0, 26)
	line.BackgroundColor3 = if highlight then ACCENT else Color3.fromRGB(20, 20, 28)
	line.BackgroundTransparency = 0.3
	line.Font = FONT
	line.TextSize = 16
	line.TextColor3 = Color3.new(1, 1, 1)
	line.Text = "  " .. text .. "  "
	line.Parent = feed
	corner(line, 6)

	local lines = {}
	for _, child in feed:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(lines, child)
		end
	end
	table.sort(lines, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #lines > MAX_FEED do
		local oldest = table.remove(lines, 1)
		if oldest then
			oldest:Destroy()
		end
	end

	task.delay(6, function()
		if line.Parent then
			local tween = TweenService:Create(line, TweenInfo.new(0.5), {
				BackgroundTransparency = 1,
				TextTransparency = 1,
			})
			tween:Play()
			tween.Completed:Wait()
			line:Destroy()
		end
	end)
end

KillFeed.OnClientEvent:Connect(function(killerName: string?, victimName: string)
	local me = player.Name
	if killerName then
		addFeedLine(killerName .. "  ⚔  " .. victimName, killerName == me or victimName == me)
	else
		addFeedLine(victimName .. " погиб", victimName == me)
	end
end)

------------------------------------------------------------------------
-- Большое объявление по центру
------------------------------------------------------------------------
local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.3)
banner.Size = UDim2.fromOffset(600, 110)
banner.BackgroundTransparency = 1
banner.Visible = false
banner.Parent = gui

local bannerTitle = Instance.new("TextLabel")
bannerTitle.BackgroundTransparency = 1
bannerTitle.Size = UDim2.new(1, 0, 0, 64)
bannerTitle.Font = Enum.Font.GothamBlack
bannerTitle.TextSize = 54
bannerTitle.TextColor3 = Color3.new(1, 1, 1)
bannerTitle.TextStrokeColor3 = ACCENT
bannerTitle.TextStrokeTransparency = 0
bannerTitle.Parent = banner

local bannerSub = Instance.new("TextLabel")
bannerSub.BackgroundTransparency = 1
bannerSub.Position = UDim2.fromOffset(0, 68)
bannerSub.Size = UDim2.new(1, 0, 0, 30)
bannerSub.Font = FONT
bannerSub.TextSize = 22
bannerSub.TextColor3 = Color3.fromRGB(230, 230, 240)
bannerSub.TextStrokeTransparency = 0.4
bannerSub.Parent = banner

local bannerToken = 0
Announce.OnClientEvent:Connect(function(title: string, subtitle: string?)
	bannerToken += 1
	local myToken = bannerToken
	bannerTitle.Text = title
	bannerSub.Text = subtitle or ""
	banner.Visible = true
	task.delay(3.5, function()
		if bannerToken == myToken then
			banner.Visible = false
		end
	end)
end)

gui.Parent = playerGui
