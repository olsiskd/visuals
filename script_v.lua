if _G.ZipplyVisualsCleanup then pcall(_G.ZipplyVisualsCleanup) end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local guiParent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")

local state = { headless = false, korblox = false, antianim = false }

local function getChar()
	local c = LP.Character
	if c and c:FindFirstChildOfClass("Humanoid") and c:FindFirstChild("HumanoidRootPart") then
		return c
	end
end

--==================== HEADLESS ====================--
local function setHeadless(on)
	local char = getChar()
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end
	head.Transparency = on and 1 or 0
	for _, d in ipairs(head:GetDescendants()) do
		if d:IsA("Decal") or d:IsA("Texture") then
			d.Transparency = on and 1 or 0
		end
	end
end

--==================== KORBLOX (невидимая нога) ====================--
local function setKorblox(on)
	local char = getChar()
	if not char then return end

	local parts = {}
	if char:FindFirstChild("RightUpperLeg") then
		for _, n in ipairs({ "RightUpperLeg", "RightLowerLeg", "RightFoot" }) do
			local p = char:FindFirstChild(n)
			if p then table.insert(parts, p) end
		end
	else
		local leg = char:FindFirstChild("Right Leg")
		if leg then table.insert(parts, leg) end
	end

	for _, p in ipairs(parts) do
		p.Transparency = on and 1 or 0
		for _, d in ipairs(p:GetDescendants()) do
			if d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = on and 1 or 0
			end
		end
	end
end

--==================== ANTI-ANIMATION (гибрид) ====================--
local BLOCKED = {
	walk   = true,   -- ходьба
	run    = true,   -- бег
	climb  = true,   -- лазанье
	fall   = true,   -- падение
	sit    = true,
	dance  = true, wave = true, point = true, laugh = true,
}

local animateIds = {}
local animConns = {}
local hbConn = nil

local function collectAnimateMap()
	animateIds = {}
	local char = getChar()
	if not char then return end
	local animate = char:FindFirstChild("Animate")
	if not animate then return end
	for _, str in ipairs(animate:GetDescendants()) do
		if str:IsA("StringValue") then
			for _, a in ipairs(str:GetDescendants()) do
				if a:IsA("Animation") and a.AnimationId ~= "" then
					animateIds[a.AnimationId] = str.Name
				end
			end
		end
	end
end

-- Правило 1: id совпадает с заблокированной веткой Animate
-- Правило 2: приоритет Core, анимация НЕ из Animate, оружия в руках НЕТ
--            (ловит заменённые анимации ходьбы/бега, которые MM2 грузит сама)
local function holdingGun()
	local char = getChar()
	if not char then return end
	for _, t in ipairs(char:GetChildren()) do
		if t:IsA("Tool") then return true end
	end
	return false
end

local function shouldKill(track)
	local okId, id = pcall(function() return track.Animation.AnimationId end)
	if not okId or not id then return false end

	local branch = animateIds[id]
	if branch then
		return BLOCKED[branch] == true
	end

	if holdingGun() then return false end

	local okP, pr = pcall(function() return track.Priority end)
	if okP and pr == Enum.AnimationPriority.Core then
		return true
	end
	return false
end

local function stopBlockedOnly()
	local char = getChar()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
		if shouldKill(t) then
			pcall(function() t:Stop(0) end)
		end
	end
end

local function onAnimPlayed(track)
	if not state.antianim then return end
	if shouldKill(track) then
		pcall(function() track:Stop(0) end)
		task.delay(0.03, function()
			if state.antianim and track.IsPlaying then
				pcall(function() track:Stop(0) end)
			end
		end)
	end
end

local function hookAnimator()
	local char = getChar()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	for _, c in ipairs(animConns) do
		if c.Animator == animator then return end
	end
	table.insert(animConns, { Animator = animator, Conn = animator.AnimationPlayed:Connect(onAnimPlayed) })
end

local function clearHooks()
	for _, c in ipairs(animConns) do
		pcall(function() c.Conn:Disconnect() end)
	end
	animConns = {}
end

local function restartAnimate()
	local char = getChar()
	local animate = char and char:FindFirstChild("Animate")
	if not animate then return end
	animate.Enabled = false
	task.wait(0.05)
	animate.Enabled = true
end

hbConn = RunService.Heartbeat:Connect(function()
	if not state.antianim then return end
	hookAnimator()
	stopBlockedOnly()
end)

--==================== ОКНО ====================--
local oldGui = guiParent:FindFirstChild("ZipplyVisuals")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "ZipplyVisuals"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local window = Instance.new("Frame")
window.Name = "Window"
window.Size = UDim2.fromOffset(215, 140)
window.Position = UDim2.new(0.5, -107, 0, 90)
window.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
window.BorderSizePixel = 0
window.Parent = gui
Instance.new("UICorner", window).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke", window)
stroke.Color = Color3.fromRGB(60, 60, 68)
stroke.Thickness = 1

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 26)
titleBar.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
titleBar.BorderSizePixel = 0
titleBar.Parent = window
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.fromOffset(10, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamMedium
title.TextSize = 12
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(235, 235, 240)
title.Text = "Visuals  •  H"
title.Parent = titleBar

local list = Instance.new("Frame")
list.Size = UDim2.new(1, -20, 1, -34)
list.Position = UDim2.fromOffset(10, 30)
list.BackgroundTransparency = 1
list.Parent = window

local layout = Instance.new("UIListLayout", list)
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local function makeRow(order, labelText, key)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 26)
	row.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = list
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -70, 1, 0)
	label.Position = UDim2.fromOffset(8, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Gotham
	label.TextSize = 11
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Color3.fromRGB(220, 220, 226)
	label.Text = labelText
	label.Parent = row

	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromOffset(24, 26)
	text.Position = UDim2.new(1, -64, 0, 0)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamMedium
	text.TextSize = 10
	text.TextColor3 = Color3.fromRGB(150, 150, 158)
	text.Text = "OFF"
	text.Parent = row

	local back = Instance.new("Frame")
	back.Size = UDim2.fromOffset(28, 14)
	back.Position = UDim2.new(1, -36, 0.5, -7)
	back.BackgroundColor3 = Color3.fromRGB(60, 60, 68)
	back.BorderSizePixel = 0
	back.Parent = row
	Instance.new("UICorner", back).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(10, 10)
	knob.Position = UDim2.fromOffset(2, 2)
	knob.BackgroundColor3 = Color3.fromRGB(230, 230, 235)
	knob.BorderSizePixel = 0
	knob.Parent = back
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local click = Instance.new("TextButton")
	click.Size = UDim2.fromScale(1, 1)
	click.BackgroundTransparency = 1
	click.Text = ""
	click.Parent = row

	local on = false

	local function refresh()
		TweenService:Create(knob, TweenInfo.new(0.15), {
			Position = on and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2),
		}):Play()
		TweenService:Create(back, TweenInfo.new(0.15), {
			BackgroundColor3 = on and Color3.fromRGB(60, 190, 110) or Color3.fromRGB(60, 60, 68),
		}):Play()
		text.Text = on and "ON" or "OFF"
		text.TextColor3 = on and Color3.fromRGB(80, 220, 130) or Color3.fromRGB(150, 150, 158)
		state[key] = on

		if key == "headless" then
			setHeadless(on)
		elseif key == "korblox" then
			setKorblox(on)
		elseif key == "antianim" then
			if on then
				collectAllowed()
				hookAnimator()
				stopAllExceptAllowed()
			else
				clearHooks()
				restartAnimate()
			end
		end
	end

	click.MouseButton1Click:Connect(function()
		on = not on
		refresh()
	end)
end

makeRow(1, "Visual Headless", "headless")
makeRow(2, "Visual Korblox", "korblox")
makeRow(3, "Anti-animation", "antianim")

--==================== H / ПЕРЕТАСКИВАНИЕ ====================--
UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.H then
		window.Visible = not window.Visible
	end
end)

do
	local dragging, dragStart, startPos
	titleBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = i.Position
			startPos = window.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

--==================== РЕСПАВН ====================--
LP.CharacterAdded:Connect(function()
	task.wait(0.7)
	collectAllowed()
	clearHooks()
	if state.headless then setHeadless(true) end
	if state.korblox then setKorblox(true) end
	if state.antianim then
		hookAnimator()
		stopAllExceptAllowed()
	end
end)

collectAllowed()

_G.ZipplyVisualsCleanup = function()
	clearHooks()
	if hbConn then pcall(function() hbConn:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end