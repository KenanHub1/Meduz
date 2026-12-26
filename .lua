-- Silent Aim + Settings Panel + MM2 ESP (Mobile, No Keyboard)
-- =============================================
-- AUTO-ENABLED ON EXECUTE:
--   Infinite Jump only
--   Speed, Fly, Noclip, Player ESP start OFF
-- UI:
--   Small "SA" box (draggable) = Silent Aim lock-on
--   Photo button (TOP-LEFT, 70x70) = Open/close Settings
--   Settings panel (draggable) = Toggles + Speed value + Teleport
--   Fly ↑/↓ buttons (left side) = Visible only while Fly is ON
-- ESP COLORS (MM2 style):
--   Innocent = Green
--   Sheriff  = Blue
--   Killer   = Red
-- =============================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HapticService = game:GetService("HapticService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- ===== INITIAL STATE =====
local locked = false
local target = nil
local speedEnabled = false
local infJumpEnabled = true
local flyEnabled = false
local noclipEnabled = false
local espEnabled = false
local savedSpeed = nil
local SPEED_VALUE = 71
local FLY_SPEED = 60
local flyDown = false
local flyUp = false

-- ===== HAPTIC =====
local function buzz()
    pcall(function()
        if HapticService:IsVibrationSupported(Enum.UserInputType.Touch) then
            HapticService:SetMotor(Enum.UserInputType.Touch, Enum.VibrationMotor.Small, 0.6)
            task.delay(0.1, function()
                HapticService:SetMotor(Enum.UserInputType.Touch, Enum.VibrationMotor.Small, 0)
            end)
        end
    end)
end

-- ===== CLOSEST ALIVE PLAYER =====
local function getClosestPlayer()
    local closest, closestDist = nil, math.huge
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player then
            local oc = other.Character
            local ohrp = oc and oc:FindFirstChild("HumanoidRootPart")
            local ohum = oc and oc:FindFirstChildOfClass("Humanoid")
            if ohrp and ohum and ohum.Health > 0 then
                local d = (hrp.Position - ohrp.Position).Magnitude
                if d < closestDist then
                    closestDist = d
                    closest = other
                end
            end
        end
    end
    return closest
end

-- ===== SMALL SILENT AIM UI =====
local aimGui = Instance.new("ScreenGui")
aimGui.Name = "SilentAimGui"
aimGui.ResetOnSpawn = false
aimGui.DisplayOrder = 5
aimGui.Parent = player:WaitForChild("PlayerGui")

local aimFrame = Instance.new("Frame")
aimFrame.Size = UDim2.new(0, 110, 0, 55)
aimFrame.Position = UDim2.new(0.5, -55, 0.5, -27)
aimFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
aimFrame.BorderSizePixel = 0
aimFrame.Parent = aimGui

local aimTitle = Instance.new("TextLabel")
aimTitle.Size = UDim2.new(1, 0, 0, 18)
aimTitle.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
aimTitle.BorderSizePixel = 0
aimTitle.Text = "SA"
aimTitle.TextColor3 = Color3.fromRGB(200, 200, 200)
aimTitle.TextScaled = true
aimTitle.Font = Enum.Font.GothamBold
aimTitle.Parent = aimFrame

local aimBtn = Instance.new("TextButton")
aimBtn.Size = UDim2.new(1, -8, 0, 32)
aimBtn.Position = UDim2.new(0, 4, 0, 20)
aimBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
aimBtn.BorderSizePixel = 0
aimBtn.Text = "Silent Aim"
aimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
aimBtn.TextScaled = true
aimBtn.Font = Enum.Font.GothamBold
aimBtn.Parent = aimFrame

local aDrag, aInput, aStart, aPos
aimTitle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        aDrag = true; aStart = input.Position; aPos = aimFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then aDrag = false end
        end)
    end
end)
aimTitle.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        aInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == aInput and aDrag then
        local d = input.Position - aStart
        aimFrame.Position = UDim2.new(aPos.X.Scale, aPos.X.Offset + d.X, aPos.Y.Scale, aPos.Y.Offset + d.Y)
    end
end)

local function setAimOff()
    locked = false; target = nil
    aimBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    aimBtn.Text = "Silent Aim"
end
local function setAimOn(t)
    locked = true; target = t
    aimBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 0)
    aimBtn.Text = "Locked"
end

aimBtn.MouseButton1Click:Connect(function()
    buzz()
    if locked then setAimOff() else
        local t = getClosestPlayer()
        if t then setAimOn(t) end
    end
end)

RunService.RenderStepped:Connect(function()
    if not locked then return end
    if not target or not target.Character then
        local t = getClosestPlayer(); if t then setAimOn(t) else setAimOff() end
        return
    end
    local tChar = target.Character
    local tHrp = tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar:FindFirstChildOfClass("Humanoid")
    if not tHrp or not tHum or tHum.Health <= 0 then
        local t = getClosestPlayer(); if t then setAimOn(t) else setAimOff() end
        return
    end
    local desired = CFrame.lookAt(camera.CFrame.Position, tHrp.Position)
    camera.CFrame = camera.CFrame:Lerp(desired, 0.3)
end)

-- ===== MM2 ROLE DETECTION =====
local function getRoleInfo(p)
    local char = p.Character
    local backpack = p:FindFirstChildOfClass("Backpack")

    -- Check attributes / role values (MM2 / custom)
    local roleNames = {p, char, char and char:FindFirstChild("Humanoid")}
    for _, host in ipairs(roleNames) do
        if host then
            local r = host:GetAttribute("Role") or host:GetAttribute("role")
            if type(r) == "string" then
                local rl = r:lower()
                if rl:find("murder") or rl:find("killer") then
                    return "Killer", Color3.fromRGB(255, 0, 0)
                elseif rl:find("sheriff") then
                    return "Sheriff", Color3.fromRGB(0, 120, 255)
                elseif rl:find("innocent") then
                    return "Innocent", Color3.fromRGB(0, 255, 0)
                end
            end
            -- Check ValueBase children named Role
            local roleVal = host:FindFirstChild("Role")
            if roleVal and roleVal:IsA("ValueBase") and type(roleVal.Value) == "string" then
                local rl = tostring(roleVal.Value):lower()
                if rl:find("murder") or rl:find("killer") then
                    return "Killer", Color3.fromRGB(255, 0, 0)
                elseif rl:find("sheriff") then
                    return "Sheriff", Color3.fromRGB(0, 120, 255)
                elseif rl:find("innocent") then
                    return "Innocent", Color3.fromRGB(0, 255, 0)
                end
            end
        end
    end

    -- Tool-based detection (MM2 standard)
    local function hasTool(keyword)
        for _, container in ipairs({char, backpack}) do
            if container then
                for _, item in ipairs(container:GetChildren()) do
                    if item:IsA("Tool") and item.Name:lower():find(keyword) then
                        return true
                    end
                end
            end
        end
        return false
    end

    if hasTool("knife") or hasTool("dagger") or hasTool("sword") then
        return "Killer", Color3.fromRGB(255, 0, 0)
    elseif hasTool("gun") or hasTool("revolver") or hasTool("pistol") then
        return "Sheriff", Color3.fromRGB(0, 120, 255)
    end

    return "Innocent", Color3.fromRGB(0, 255, 0)
end

-- ===== ESP CLEANUP / UPDATE =====
local function clearESP(p)
    local char = p.Character
    if not char then return end
    local hl = char:FindFirstChild("MM2_ESP_Highlight")
    if hl then hl:Destroy() end
    local head = char:FindFirstChild("Head")
    if head then
        local bb = head:FindFirstChild("MM2_ESP_Billboard")
        if bb then bb:Destroy() end
    end
end

local function updateESPForPlayer(p)
    if p == player then return end
    local char = p.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local head = char and (char:FindFirstChild("Head") or hrp)

    if not char or not hrp or not hum or hum.Health <= 0 then
        clearESP(p)
        return
    end

    local roleName, roleColor = getRoleInfo(p)

    -- Highlight
    local hl = char:FindFirstChild("MM2_ESP_Highlight")
    if not hl then
        hl = Instance.new("Highlight")
        hl.Name = "MM2_ESP_Highlight"
        hl.Adornee = char
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.FillTransparency = 0.55
        hl.OutlineTransparency = 0
        hl.Parent = char
    end
    hl.FillColor = roleColor
    hl.OutlineColor = roleColor

    -- Billboard text
    if head then
        local bb = head:FindFirstChild("MM2_ESP_Billboard")
        if not bb then
            bb = Instance.new("BillboardGui")
            bb.Name = "MM2_ESP_Billboard"
            bb.Size = UDim2.new(0, 160, 0, 40)
            bb.StudsOffset = Vector3.new(0, 2.5, 0)
            bb.AlwaysOnTop = true
            bb.Parent = head

            local lbl = Instance.new("TextLabel")
            lbl.Name = "ESP_Label"
            lbl.Size = UDim2.new(1, 0, 1, 0)
            lbl.BackgroundTransparency = 1
            lbl.TextScaled = true
            lbl.Font = Enum.Font.GothamBold
            lbl.TextStrokeTransparency = 0
            lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            lbl.Parent = bb
        end
        local lbl = bb:FindFirstChild("ESP_Label")
        if lbl then
            lbl.Text = p.Name .. " [" .. roleName .. "]"
            lbl.TextColor3 = roleColor
        end
    end
end

local function refreshAllESP()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then
            if espEnabled then
                updateESPForPlayer(p)
            else
                clearESP(p)
            end
        end
    end
end

task.spawn(function()
    while true do
        task.wait(0.35)
        if espEnabled then
            refreshAllESP()
        end
    end
end)

Players.PlayerRemoving:Connect(function(p)
    clearESP(p)
end)

-- ===== SETTINGS GUI =====
local settingsGui = Instance.new("ScreenGui")
settingsGui.Name = "SettingsGui"
settingsGui.ResetOnSpawn = false
settingsGui.DisplayOrder = 10
settingsGui.Parent = player:WaitForChild("PlayerGui")

-- Fly controls
local flyControls = Instance.new("Frame")
flyControls.Size = UDim2.new(0, 55, 0, 110)
flyControls.Position = UDim2.new(0, 10, 0.5, -55)
flyControls.BackgroundTransparency = 1
flyControls.Visible = flyEnabled
flyControls.Parent = settingsGui

local upBtn = Instance.new("TextButton")
upBtn.Size = UDim2.new(1, 0, 0, 50)
upBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
upBtn.BackgroundTransparency = 0.3
upBtn.Text = "↑"
upBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
upBtn.TextScaled = true
upBtn.Font = Enum.Font.GothamBold
upBtn.BorderSizePixel = 0
upBtn.Parent = flyControls

local downBtn = Instance.new("TextButton")
downBtn.Size = UDim2.new(1, 0, 0, 50)
downBtn.Position = UDim2.new(0, 0, 0, 60)
downBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
downBtn.BackgroundTransparency = 0.3
downBtn.Text = "↓"
downBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
downBtn.TextScaled = true
downBtn.Font = Enum.Font.GothamBold
downBtn.BorderSizePixel = 0
downBtn.Parent = flyControls

upBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        flyUp = true
    end
end)
upBtn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        flyUp = false
    end
end)
downBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        flyDown = true
    end
end)
downBtn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        flyDown = false
    end
end)

-- Photo settings button (TOP-LEFT, 70x70)
local openBtn = Instance.new("ImageButton")
openBtn.Size = UDim2.new(0, 70, 0, 70)
openBtn.Position = UDim2.new(0, 15, 0, 15)
openBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
openBtn.BackgroundTransparency = 0.1
openBtn.BorderSizePixel = 0
openBtn.ScaleType = Enum.ScaleType.Crop
-- Replace YOUR_ASSET_ID_HERE with your uploaded Roblox image ID
openBtn.Image = "rbxassetid://YOUR_ASSET_ID_HERE"
openBtn.Parent = settingsGui

-- Settings panel
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 230, 0, 395)
panel.Position = UDim2.new(1, -240, 0.5, -197)
panel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = settingsGui

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 32)
header.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
header.BorderSizePixel = 0
header.Text = "Settings"
header.TextColor3 = Color3.fromRGB(255, 255, 255)
header.TextScaled = true
header.Font = Enum.Font.GothamBold
header.Parent = panel

local pDrag, pInput, pStart, pPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        pDrag = true; pStart = input.Position; pPos = panel.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then pDrag = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        pInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == pInput and pDrag then
        local d = input.Position - pStart
        panel.Position = UDim2.new(pPos.X.Scale, pPos.X.Offset + d.X, pPos.Y.Scale, pPos.Y.Offset + d.Y)
    end
end)

openBtn.MouseButton1Click:Connect(function()
    buzz()
    panel.Visible = not panel.Visible
end)

-- Toggle row helper
local function makeToggle(yPos, labelText, getValue, setValue)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -16, 0, 40)
    row.Position = UDim2.new(0, 8, 0, yPos)
    row.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    row.BorderSizePixel = 0
    row.Parent = panel

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -100, 1, 0)
    label.Position = UDim2.new(0, 10, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = labelText
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextScaled = true
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local toggle = Instance.new("TextButton")
    toggle.Size = UDim2.new(0, 80, 1, -8)
    toggle.Position = UDim2.new(1, -85, 0, 4)
    toggle.BackgroundColor3 = getValue() and Color3.fromRGB(0, 170, 0) or Color3.fromRGB(60, 60, 60)
    toggle.Text = getValue() and "ON" or "OFF"
    toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
    toggle.TextScaled = true
    toggle.Font = Enum.Font.GothamBold
    toggle.BorderSizePixel = 0
    toggle.Parent = row

    toggle.MouseButton1Click:Connect(function()
        buzz()
        local newVal = not getValue()
        setValue(newVal)
        toggle.BackgroundColor3 = newVal and Color3.fromRGB(0, 170, 0) or Color3.fromRGB(60, 60, 60)
        toggle.Text = newVal and "ON" or "OFF"
    end)
    return row, toggle
end

makeToggle(40, "Speed", function() return speedEnabled end, function(v)
    speedEnabled = v
    local char = player.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            if v then
                if not savedSpeed then savedSpeed = hum.WalkSpeed end
                hum.WalkSpeed = SPEED_VALUE
            else
                hum.WalkSpeed = savedSpeed or 16
            end
        end
    end
end)

makeToggle(85, "Infinite Jump", function() return infJumpEnabled end, function(v) infJumpEnabled = v end)

makeToggle(130, "Fly", function() return flyEnabled end, function(v)
    flyEnabled = v
    flyControls.Visible = v
    if not v then
        flyDown = false; flyUp = false
        local char = player.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local bv = hrp:FindFirstChild("FlyBV"); if bv then bv:Destroy() end
                local bg = hrp:FindFirstChild("FlyBG"); if bg then bg:Destroy() end
            end
        end
    end
end)

makeToggle(175, "Noclip", function() return noclipEnabled end, function(v) noclipEnabled = v end)

makeToggle(220, "Player ESP (MM2)", function() return espEnabled end, function(v)
    espEnabled = v
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then clearESP(p) end
        end
    else
        refreshAllESP()
    end
end)

-- Speed value
local speedRow = Instance.new("Frame")
speedRow.Size = UDim2.new(1, -16, 0, 40)
speedRow.Position = UDim2.new(0, 8, 0, 265)
speedRow.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
speedRow.BorderSizePixel = 0
speedRow.Parent = panel

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(0.5, -10, 1, 0)
speedLabel.Position = UDim2.new(0, 10, 0, 0)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed Value"
speedLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
speedLabel.TextScaled = true
speedLabel.Font = Enum.Font.Gotham
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Parent = speedRow

local speedBox = Instance.new("TextBox")
speedBox.Size = UDim2.new(0, 80, 1, -8)
speedBox.Position = UDim2.new(1, -85, 0, 4)
speedBox.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
speedBox.Text = tostring(SPEED_VALUE)
speedBox.TextColor3 = Color3.fromRGB(255, 255, 255)
speedBox.TextScaled = true
speedBox.Font = Enum.Font.GothamBold
speedBox.BorderSizePixel = 0
speedBox.PlaceholderText = "1-1000"
speedBox.Parent = speedRow

speedBox.FocusLost:Connect(function()
    local v = tonumber(speedBox.Text)
    if v then
        v = math.clamp(v, 1, 1000)
        SPEED_VALUE = v
        speedBox.Text = tostring(v)
        if speedEnabled then
            local char = player.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.WalkSpeed = v end
            end
        end
    else
        speedBox.Text = tostring(SPEED_VALUE)
    end
end)

local tpBtn = Instance.new("TextButton")
tpBtn.Size = UDim2.new(1, -16, 0, 40)
tpBtn.Position = UDim2.new(0, 8, 0, 310)
tpBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
tpBtn.Text = "Teleport to Closest"
tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tpBtn.TextScaled = true
tpBtn.Font = Enum.Font.GothamBold
tpBtn.BorderSizePixel = 0
tpBtn.Parent = panel

tpBtn.MouseButton1Click:Connect(function()
    buzz()
    local t = getClosestPlayer()
    if t and t.Character then
        local tHrp = t.Character:FindFirstChild("HumanoidRootPart")
        local char = player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if tHrp and hrp then
            hrp.CFrame = tHrp.CFrame + Vector3.new(0, 3, 0)
        end
    end
end)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(1, -16, 0,
