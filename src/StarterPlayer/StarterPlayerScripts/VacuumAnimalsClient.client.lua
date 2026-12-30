-- Vacuum Animals! client input, beam and UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("VacuumAnimalsRemotes")
local Catch, Upgrade, Progress = remotes:WaitForChild("Catch"), remotes:WaitForChild("Upgrade"), remotes:WaitForChild("Progress")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.Parent = "VacuumAnimalsUI", false, player:WaitForChild("PlayerGui")
local function label(name, size, pos, text, color)
	local item = Instance.new("TextLabel")
	item.Name, item.Size, item.Position = name, size, pos
	item.BackgroundColor3, item.BackgroundTransparency = Color3.fromRGB(25, 35, 48), 0.12
	item.TextColor3, item.TextScaled, item.Font = color or Color3.new(1, 1, 1), true, Enum.Font.GothamBold
	item.Text, item.Parent = text, gui
	return item
end
local coinsLabel = label("Coins", UDim2.fromOffset(210, 48), UDim2.new(0, 18, 0, 18), "🪙 50 Coins", Color3.fromRGB(255, 220, 70))
local status = label("Status", UDim2.fromOffset(270, 40), UDim2.new(0.5, -135, 0, 18), "Aim at an animal", Color3.new(1, 1, 1))
local barBack = label("ProgressBack", UDim2.fromOffset(280, 24), UDim2.new(0.5, -140, 0, 64), "", Color3.new(1, 1, 1))
barBack.BackgroundTransparency = 0
local bar = Instance.new("Frame")
bar.Name, bar.Size, bar.BackgroundColor3, bar.Parent = "Progress", UDim2.new(0, 0, 1, 0), Color3.fromRGB(75, 220, 130), barBack
local upgradeButton = Instance.new("TextButton")
upgradeButton.Name, upgradeButton.Size, upgradeButton.Position = "Upgrade", UDim2.fromOffset(220, 54), UDim2.new(0, 18, 0, 76)
upgradeButton.BackgroundColor3, upgradeButton.TextColor3 = Color3.fromRGB(65, 135, 240), Color3.new(1, 1, 1)
upgradeButton.TextScaled, upgradeButton.Font, upgradeButton.Parent = true, Enum.Font.GothamBold, gui
local catchButton = Instance.new("TextButton")
catchButton.Name, catchButton.Size, catchButton.Position = "Catch", UDim2.fromOffset(150, 82), UDim2.new(1, -180, 1, -120)
catchButton.BackgroundColor3, catchButton.TextColor3 = Color3.fromRGB(50, 180, 110), Color3.new(1, 1, 1)
catchButton.Text, catchButton.TextScaled, catchButton.Font, catchButton.Parent = "CATCH", true, Enum.Font.GothamBlack, gui

local level, coins, activeAnimal, holding = 1, 50, nil, false
local costs = { 100, 350 }
local function refresh()
	coinsLabel.Text = "🪙 " .. coins .. " Coins"
	if level >= 3 then upgradeButton.Text = "VACUUM MAXED"
	else upgradeButton.Text = ("UPGRADE %d  •  %d Coins"):format(level + 1, costs[level]) end
end
refresh()
upgradeButton.Activated:Connect(function() Upgrade:FireServer() end)

local beamPart, sourceAttachment, targetAttachment, beam
local function clearBeam()
	if beamPart then beamPart:Destroy(); beamPart = nil end
end
local function showBeam(target)
	clearBeam()
	local camera = workspace.CurrentCamera
	if not camera or not target or not target.PrimaryPart then return end
	beamPart = Instance.new("Part")
	beamPart.Name, beamPart.Anchored, beamPart.CanCollide = "VacuumBeamAnchor", true, false
	beamPart.Transparency, beamPart.Size, beamPart.CFrame, beamPart.Parent = 1, Vector3.new(.1,.1,.1), camera.CFrame, workspace
	sourceAttachment = Instance.new("Attachment", beamPart)
	targetAttachment = Instance.new("Attachment", target.PrimaryPart)
	beam = Instance.new("Beam")
	beam.Name, beam.Attachment0, beam.Attachment1 = "VacuumStream", sourceAttachment, targetAttachment
	beam.Width0, beam.Width1 = 0.5, 0.15
	beam.Color = ColorSequence.new(Color3.fromRGB(90, 230, 255))
	beam.LightEmission, beam.FaceCamera, beam.Parent = 0.8, true, beamPart
	RunService:BindToRenderStep("VacuumBeam", Enum.RenderPriority.Camera.Value + 1, function()
		if beamPart and workspace.CurrentCamera then beamPart.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, -0.5, -2) end
	end)
end
local function clearStream()
	RunService:UnbindFromRenderStep("VacuumBeam")
	if beam then beam:Destroy(); beam = nil end
	if targetAttachment then targetAttachment:Destroy(); targetAttachment = nil end
	clearBeam()
end
local function targetUnderPointer()
	local camera = workspace.CurrentCamera
	if not camera then return nil end
	local point = UserInputService:GetMouseLocation()
	local ray
	if UserInputService.TouchEnabled then
		local size = camera.ViewportSize
		ray = camera:ViewportPointToRay(size.X * 0.5, size.Y * 0.42)
	else
		ray = camera:ViewportPointToRay(point.X, point.Y)
	end
	local result = workspace:Raycast(ray.Origin, ray.Direction * 120)
	local part = result and result.Instance
	local model = part and part:FindFirstAncestorOfClass("Model")
	if model and model.Parent == workspace:FindFirstChild("WildAnimals") then return model end
	return nil
end
local function beginCatch()
	if holding then return end
	local target = targetUnderPointer()
	if not target then status.Text = "Aim at a wild animal"; return end
	holding, activeAnimal = true, target
	Catch:FireServer("begin", target)
end
local function endCatch()
	if not holding then return end
	holding = false
	Catch:FireServer("end", activeAnimal)
	clearStream()
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then beginCatch() end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then endCatch() end
end)
catchButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then beginCatch() end
end)
catchButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then endCatch() end
end)

Progress.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "coins" then coins = a; refresh()
	elseif kind == "state" then coins, level = a, b; refresh(); status.Text = c .. " animals in your pen"
	elseif kind == "start" then
		status.Text = "Vacuuming " .. tostring(b) .. "..."
		showBeam(activeAnimal)
		bar.Size = UDim2.new(0, 0, 1, 0)
		task.spawn(function()
			local start = os.clock()
			while holding and os.clock() - start < a do
				bar.Size = UDim2.new(math.clamp((os.clock() - start) / a, 0, 1), 0, 1, 0)
				task.wait(0.03)
			end
		end)
	elseif kind == "caught" then status.Text = "Caught " .. tostring(a) .. "!"; bar.Size = UDim2.new(1, 0, 1, 0); clearStream()
	elseif kind == "cancel" then status.Text = "Too far away"; bar.Size = UDim2.new(0, 0, 1, 0); clearStream()
	elseif kind == "upgrade" then level, coins = a, b; status.Text = "Vacuum upgraded!"; refresh()
	elseif kind == "message" then status.Text = tostring(a)
	end
end)
