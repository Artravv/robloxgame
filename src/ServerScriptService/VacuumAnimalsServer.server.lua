-- Vacuum Animals! server-authoritative prototype
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local remotes = ReplicatedStorage:FindFirstChild("VacuumAnimalsRemotes") or Instance.new("Folder")
remotes.Name = "VacuumAnimalsRemotes"
remotes.Parent = ReplicatedStorage
local function getRemote(name)
	local event = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end
local Catch = getRemote("Catch")
local Upgrade = getRemote("Upgrade")
local Progress = getRemote("Progress")

local dataStore
local storeOK = pcall(function() dataStore = DataStoreService:GetDataStore("VacuumAnimals_v1") end)
local animalsFolder = workspace:FindFirstChild("WildAnimals") or Instance.new("Folder")
animalsFolder.Name = "WildAnimals"
animalsFolder.Parent = workspace

local kinds = {
	{ name = "Bunny", rarity = "Common", rate = 1, color = Color3.fromRGB(245, 245, 230), weight = 55 },
	{ name = "Fox", rarity = "Uncommon", rate = 3, color = Color3.fromRGB(240, 130, 50), weight = 27 },
	{ name = "Deer", rarity = "Rare", rate = 7, color = Color3.fromRGB(170, 120, 75), weight = 14 },
	{ name = "Dragon", rarity = "Epic", rate = 15, color = Color3.fromRGB(155, 90, 220), weight = 4 },
}
local upgrades = {
	{ range = 45, duration = 2, cost = 0 },
	{ range = 65, duration = 1.6, cost = 100 },
	{ range = 90, duration = 1.2, cost = 350 },
}

local states, plots, locks, slots = {}, {}, {}, {}
local function makePart(parent, name, size, pos, color, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Color = name, size, pos, color
	p.Anchored = true
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end
local function makeMap()
	if workspace:FindFirstChild("VacuumAnimalsMap") then return end
	local map = Instance.new("Folder")
	map.Name = "VacuumAnimalsMap"
	map.Parent = workspace
	makePart(map, "Island", Vector3.new(180, 2, 150), Vector3.new(0, -1, 0), Color3.fromRGB(105, 185, 100), Enum.Material.Grass)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name, spawn.Size, spawn.Position = "PlayerSpawn", Vector3.new(12, 1, 12), Vector3.new(0, 1, 52)
	spawn.Anchored, spawn.Neutral, spawn.Parent = true, true, map
	makePart(map, "AnimalField", Vector3.new(70, 1, 45), Vector3.new(0, 0.1, -25), Color3.fromRGB(135, 210, 120), Enum.Material.Grass)
	makePart(map, "ShopPad", Vector3.new(28, 1, 20), Vector3.new(-55, 0.1, 45), Color3.fromRGB(80, 170, 255))
	local sign = makePart(map, "ShopSign", Vector3.new(20, 12, 1), Vector3.new(-55, 7, 34), Color3.fromRGB(255, 210, 70))
	local gui = Instance.new("BillboardGui", sign)
	gui.Size, gui.StudsOffset, gui.AlwaysOnTop = UDim2.fromOffset(180, 50), Vector3.new(0, 0, 0), true
	local label = Instance.new("TextLabel", gui)
	label.Size, label.BackgroundTransparency, label.Text, label.TextScaled = UDim2.fromScale(1, 1), 1, "VACUUM SHOP", true
	for i = 1, 4 do
		local x = 10 + (i - 1) * 23
		makePart(map, "PenFloor" .. i, Vector3.new(20, 1, 38), Vector3.new(x, 0.1, 45), Color3.fromRGB(220, 190, 130), Enum.Material.WoodPlanks)
		for _, z in ipairs({26, 64}) do makePart(map, "PenFence", Vector3.new(20, 5, 1), Vector3.new(x, 2.5, z), Color3.fromRGB(125, 85, 50), Enum.Material.Wood) end
		for _, xx in ipairs({x - 10, x + 10}) do makePart(map, "PenFence", Vector3.new(1, 5, 38), Vector3.new(xx, 2.5, 45), Color3.fromRGB(125, 85, 50), Enum.Material.Wood) end
	end
end
makeMap()

local function makeAnimal(kind, position, parent)
	local model = Instance.new("Model")
	model.Name = kind.name
	model:SetAttribute("Kind", kind.name)
	model:SetAttribute("Rarity", kind.rarity)
	model:SetAttribute("Rate", kind.rate)
	local body = Instance.new("Part")
	body.Name, body.Shape, body.Size, body.Color = "Body", Enum.PartType.Ball, Vector3.new(3, 2, 2), kind.color
	body.Anchored, body.Position, body.Parent = true, position, model
	model.PrimaryPart = body
	local bill = Instance.new("BillboardGui", body)
	bill.Size, bill.StudsOffset, bill.AlwaysOnTop = UDim2.fromOffset(150, 34), Vector3.new(0, 2, 0), true
	local text = Instance.new("TextLabel", bill)
	text.Size, text.BackgroundTransparency, text.TextScaled = UDim2.fromScale(1, 1), 1, true
	text.Text = kind.name .. " • " .. kind.rarity .. " • +" .. kind.rate .. "/tick"
	text.TextColor3 = Color3.new(1, 1, 1)
	model.Parent = parent
	return model
end
local function randomKind()
	local roll, total = math.random(1, 100), 0
	for _, kind in ipairs(kinds) do total += kind.weight; if roll <= total then return kind end end
	return kinds[1]
end
local function save(player)
	local state = states[player]
	if not dataStore or not state then return end
	local ok, err = pcall(function()
		dataStore:SetAsync("u" .. player.UserId, { coins = state.coins.Value, level = state.level, pets = state.pets })
	end)
	if not ok then warn("Vacuum Animals save failed: " .. tostring(err)) end
end
local function makePen(player, state)
	local index = slots[player]
	local x = 10 + (index - 1) * 23
	local pen = Instance.new("Folder")
	pen.Name = "Pen_" .. player.UserId
	pen.Parent = workspace
	plots[player] = pen
	local floor = makePart(pen, "PenFloor", Vector3.new(16, 1, 16), Vector3.new(x, 1, 45), Color3.fromRGB(220, 190, 130), Enum.Material.WoodPlanks)
	pen:SetAttribute("OwnerUserId", player.UserId)
	local sign = makePart(pen, "OwnerSign", Vector3.new(14, 4, 1), Vector3.new(x, 4, 36), Color3.fromRGB(70, 150, 240))
	local gui = Instance.new("BillboardGui", sign)
	gui.Size, gui.AlwaysOnTop = UDim2.fromOffset(170, 42), true
	local label = Instance.new("TextLabel", gui)
	label.Size, label.BackgroundTransparency, label.Text, label.TextScaled = UDim2.fromScale(1, 1), 1, player.DisplayName .. "'s Pen", true
	for i, name in ipairs(state.pets) do
		for _, kind in ipairs(kinds) do
			if kind.name == name then
				local pet = makeAnimal(kind, Vector3.new(x + ((i - 1) % 3 - 1) * 4, 2, 42 + math.floor((i - 1) / 3) * 4), pen)
				pet:SetAttribute("Owner", player.UserId)
			end
		end
	end
	return floor
end
local function addPlayer(player)
	if states[player] then return end
	local taken = {}
	for _, slot in pairs(slots) do taken[slot] = true end
	local slot = 1
	while taken[slot] do slot += 1 end
	slots[player] = slot
	local stats = Instance.new("Folder")
	stats.Name, stats.Parent = "leaderstats", player
	local coins = Instance.new("IntValue")
	coins.Name, coins.Value, coins.Parent = "Coins", 50, stats
	local state = { coins = coins, level = 1, pets = {} }
	states[player] = state
	if dataStore then
		local ok, saved = pcall(function() return dataStore:GetAsync("u" .. player.UserId) end)
		if ok and type(saved) == "table" then
			coins.Value = math.max(0, tonumber(saved.coins) or 50)
			state.level = math.clamp(tonumber(saved.level) or 1, 1, #upgrades)
			state.pets = type(saved.pets) == "table" and saved.pets or {}
		elseif not ok then warn("DataStore unavailable; using in-memory play session.") end
	end
	makePen(player, state)
	task.spawn(function()
		while player.Parent do
			task.wait(10)
			local income = 0
			for _, name in ipairs(state.pets) do
				for _, kind in ipairs(kinds) do if kind.name == name then income += kind.rate end end
			end
			if income > 0 then coins.Value += income; Progress:FireClient(player, "coins", coins.Value) end
			save(player)
		end
	end)
	Progress:FireClient(player, "state", coins.Value, state.level, #state.pets, dataStore ~= nil)
end
Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	save(player)
	for animal, lock in pairs(locks) do
		if lock.player == player then locks[animal] = nil end
	end
	states[player] = nil
	if plots[player] then plots[player]:Destroy() end
	plots[player] = nil
	slots[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(addPlayer, player) end

local function validTarget(player, animal)
	local state = states[player]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not state or not root or typeof(animal) ~= "Instance" or not animal:IsA("Model") then return false end
	if animal.Parent ~= animalsFolder or not animal.PrimaryPart or animal:GetAttribute("Owner") then return false end
	return (root.Position - animal.PrimaryPart.Position).Magnitude <= upgrades[state.level].range
end
Catch.OnServerEvent:Connect(function(player, action, animal)
	if action == "end" then
		local locked = locks[animal]
		if locked and locked.player == player then locks[animal] = nil end
		return
	end
	if action ~= "begin" or not validTarget(player, animal) or locks[animal] then return end
	local state = states[player]
	local lock = { player = player, token = {} }
	locks[animal] = lock
	Progress:FireClient(player, "start", upgrades[state.level].duration, animal.Name)
	task.delay(upgrades[state.level].duration, function()
		if locks[animal] ~= lock then return end
		if not validTarget(player, animal) then
			locks[animal] = nil
			Progress:FireClient(player, "cancel")
			return
		end
		locks[animal] = nil
		animal:SetAttribute("Owner", player.UserId)
		table.insert(state.pets, animal:GetAttribute("Kind"))
		local pen = plots[player]
		if pen then
			animal.Parent = pen
			local i = #state.pets
			local x = pen.PenFloor.Position.X
			animal:PivotTo(CFrame.new(x + ((i - 1) % 3 - 1) * 4, 2, 42 + math.floor((i - 1) / 3) * 4))
		end
		Progress:FireClient(player, "caught", animal.Name)
		save(player)
	end)
end)
Upgrade.OnServerEvent:Connect(function(player)
	local state = states[player]
	if not state or state.level >= #upgrades then return end
	local nextUpgrade = upgrades[state.level + 1]
	if state.coins.Value < nextUpgrade.cost then Progress:FireClient(player, "message", "Need " .. nextUpgrade.cost .. " coins"); return end
	state.coins.Value -= nextUpgrade.cost
	state.level += 1
	Progress:FireClient(player, "upgrade", state.level, state.coins.Value)
	save(player)
end)
task.spawn(function()
	while true do
		task.wait(4)
		if #animalsFolder:GetChildren() < 12 then
			local x, z = math.random(-30, 30), math.random(-38, -12)
			makeAnimal(randomKind(), Vector3.new(x, 2, z), animalsFolder)
		end
	end
end)
