local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG_FILE = "ist_config.json"
local Config = { toggles = {}, sliders = {}, keybinds = {} }

local function saveConfig()
    pcall(function()
        writefile(CONFIG_FILE, HttpService:JSONEncode(Config))
    end)
end

local function loadConfig()
    if isfile and isfile(CONFIG_FILE) then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(CONFIG_FILE))
        end)
        if ok and data then
            Config.toggles = data.toggles or {}
            Config.sliders = data.sliders or {}
            Config.keybinds = data.keybinds or {}
        end
    end
end
loadConfig()

local ISTConnections = {}
local instaRootPart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
local instaHumanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
local AutoGiantPotion = false
_G.savedPos = _G.savedPos or nil

LocalPlayer.CharacterAdded:Connect(function(char)
    instaRootPart = char:WaitForChild("HumanoidRootPart")
    instaHumanoid = char:WaitForChild("Humanoid")
end)

local function saveUIPosition(frame)
    if frame then _G.savedPos = frame.Position end
end

local PlotController = require(game.ReplicatedStorage.Controllers.PlotController)
local MyPlot = PlotController:GetMyPlot().PlotModel

local fflags = {
    GameNetPVHeaderRotationalVelocityZeroCutoffExponent = -5000,
    LargeReplicatorWrite5 = true, LargeReplicatorEnabled9 = true,
    AngularVelociryLimit = 360,
    TimestepArbiterVelocityCriteriaThresholdTwoDt = 2147483646,
    S2PhysicsSenderRate = 15000, DisableDPIScale = true,
    MaxDataPacketPerSend = 2147483647, PhysicsSenderMaxBandwidthBps = 20000,
    TimestepArbiterHumanoidLinearVelThreshold = 21,
    MaxMissedWorldStepsRemembered = -2147483648,
    PlayerHumanoidPropertyUpdateRestrict = true,
    SimDefaultHumanoidTimestepMultiplier = 0,
    StreamJobNOUVolumeLengthCap = 2147483647,
    DebugSendDistInSteps = -2147483648,
    GameNetDontSendRedundantNumTimes = 1,
    CheckPVLinearVelocityIntegrateVsDeltaPositionThresholdPercent = 1,
    CheckPVDifferencesForInterpolationMinVelThresholdStudsPerSecHundredth = 1,
    LargeReplicatorSerializeRead3 = true,
    ReplicationFocusNouExtentsSizeCutoffForPauseStuds = 2147483647,
    CheckPVCachedVelThresholdPercent = 10,
    CheckPVDifferencesForInterpolationMinRotVelThresholdRadsPerSecHundredth = 1,
    GameNetDontSendRedundantDeltaPositionMillionth = 1,
    InterpolationFrameVelocityThresholdMillionth = 5,
    StreamJobNOUVolumeCap = 2147483647,
    InterpolationFrameRotVelocityThresholdMillionth = 5,
    CheckPVCachedRotVelThresholdPercent = 10,
    WorldStepMax = 30, InterpolationFramePositionThresholdMillionth = 5,
    TimestepArbiterHumanoidTurningVelThreshold = 1,
    SimOwnedNOUCountThresholdMillionth = 2147483647,
    GameNetPVHeaderLinearVelocityZeroCutoffExponent = -5000,
    NextGenReplicatorEnabledWrite4 = true,
    TimestepArbiterOmegaThou = 1073741823,
    MaxAcceptableUpdateDelay = 1, LargeReplicatorSerializeWrite4 = true
}

local function setfflags()
    for k, v in pairs(fflags) do
        pcall(function() setfflag(k, tostring(v)) end)
    end
end

-- =============================================
-- COULEURS GALAXIE
-- =============================================
local COL = {
    BG          = Color3.fromRGB(5, 3, 12),       -- noir espace profond
    HEADER_BG   = Color3.fromRGB(8, 5, 18),       -- noir légèrement violet
    SURFACE     = Color3.fromRGB(12, 8, 25),      -- surface sombre violette
    ACCENT      = Color3.fromRGB(120, 60, 220),   -- violet galactique
    ACCENT2     = Color3.fromRGB(60, 120, 255),   -- bleu étoile
    ACCENT3     = Color3.fromRGB(180, 80, 255),   -- violet clair
    BTN_BG      = Color3.fromRGB(20, 10, 45),     -- bouton fond
    BTN_HOVER   = Color3.fromRGB(35, 18, 70),     -- bouton hover
    TEXT        = Color3.fromRGB(230, 220, 255),  -- texte blanc violet
    TEXT_DIM    = Color3.fromRGB(120, 100, 160),  -- texte dim
    TOGGLE_ON   = Color3.fromRGB(100, 50, 200),   -- toggle actif
    TOGGLE_OFF  = Color3.fromRGB(25, 15, 50),     -- toggle inactif
    CLOSE       = Color3.fromRGB(200, 60, 100),   -- bouton fermer rose
    MINIMIZE    = Color3.fromRGB(80, 60, 180),    -- bouton minimiser violet
    SLIDER_FILL = Color3.fromRGB(100, 60, 220),
    SLIDER_TRACK= Color3.fromRGB(20, 12, 40),
}

-- =============================================
-- DESTROY ANCIEN + CREATION SCREENGUI
-- =============================================

pcall(function()
    local old = playerGui:FindFirstChild("InstantStealTP")
    if old then old:Destroy() end
end)

local teleporting    = false
local teleportDebounce = false
local currentKeybind = (Config.sliders and Config.sliders.ist_keybind and Enum.KeyCode[Config.sliders.ist_keybind]) or Enum.KeyCode.F
local listening      = false
local debounce       = false
local Speed          = false
local Potion         = false

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "InstantStealTP"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- =============================================
-- MAIN FRAME
-- =============================================

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 178, 0, 252)
main.Active = true
main.Position = _G.savedPos or UDim2.new(0.5, -89, 0.5, -126)
main.BackgroundColor3 = COL.BG
main.BorderSizePixel = 0
main.ZIndex = 2
main.Parent = screenGui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)

-- Stroke animé galaxie (violet ↔ bleu)
local mainStroke = Instance.new("UIStroke")
mainStroke.Thickness = 1.8
mainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
mainStroke.Parent = main

task.spawn(function()
    local t = 0
    while screenGui.Parent do
        t = t + task.wait(0.03)
        local alpha = (math.sin(t * 0.9) + 1) / 2
        mainStroke.Color = Color3.fromRGB(
            math.floor(60  + alpha * (180 - 60)),
            math.floor(40  + alpha * (80  - 40)),
            math.floor(180 + alpha * (255 - 180))
        )
    end
end)

-- =============================================
-- ETOILES / PARTICULES GALAXIE (background)
-- =============================================

local starLayer = Instance.new("Frame")
starLayer.Name = "StarLayer"
starLayer.Size = UDim2.new(1, 0, 1, 0)
starLayer.BackgroundTransparency = 1
starLayer.ZIndex = 1
starLayer.ClipsDescendants = true
starLayer.Parent = main
Instance.new("UICorner", starLayer).CornerRadius = UDim.new(0, 12)

local stars = {}

local starColors = {
    Color3.fromRGB(255, 255, 255),  -- blanc pur
    Color3.fromRGB(180, 160, 255),  -- violet clair
    Color3.fromRGB(140, 180, 255),  -- bleu clair
    Color3.fromRGB(255, 200, 255),  -- rose pâle
    Color3.fromRGB(200, 240, 255),  -- cyan pâle
}

-- Petites étoiles statiques + quelques grosses
for i = 1, 38 do
    local isBig = (i % 9 == 0)
    local sz = isBig and math.random(3, 5) or math.random(1, 2)
    local star = Instance.new("Frame")
    star.Size = UDim2.new(0, sz, 0, sz)
    star.Position = UDim2.new(math.random(), 0, math.random(), 0)
    star.BackgroundColor3 = starColors[math.random(#starColors)]
    star.BackgroundTransparency = math.random(20, 65) / 100
    star.BorderSizePixel = 0
    star.ZIndex = 1
    star.Parent = starLayer
    Instance.new("UICorner", star).CornerRadius = UDim.new(1, 0)

    -- Chaque étoile pulse légèrement
    local speed = math.random(15, 35) / 10
    local offset = math.random() * math.pi * 2
    table.insert(stars, { frame = star, speed = speed, offset = offset, base = star.BackgroundTransparency })
end

-- Boucle de scintillement des étoiles
task.spawn(function()
    local t = 0
    while screenGui.Parent do
        t = t + task.wait(0.05)
        for _, s in ipairs(stars) do
            if s.frame and s.frame.Parent then
                local alpha = (math.sin(t * s.speed + s.offset) + 1) / 2
                s.frame.BackgroundTransparency = s.base + alpha * 0.35
            end
        end
    end
end)

-- Quelques étoiles filantes (petites boules qui bougent doucement)
local shootingStars = {}
for i = 1, 5 do
    local ss = Instance.new("Frame")
    ss.Size = UDim2.new(0, math.random(2, 3), 0, math.random(2, 3))
    ss.Position = UDim2.new(math.random(), 0, math.random(), 0)
    ss.BackgroundColor3 = Color3.fromRGB(200, 180, 255)
    ss.BackgroundTransparency = 0.4
    ss.BorderSizePixel = 0
    ss.ZIndex = 2
    ss.Parent = starLayer
    Instance.new("UICorner", ss).CornerRadius = UDim.new(1, 0)
    table.insert(shootingStars, {
        frame = ss,
        dx = (math.random() - 0.5) * 0.18,
        dy = (math.random() - 0.5) * 0.18,
        x = math.random(),
        y = math.random(),
    })
end

task.spawn(function()
    while screenGui.Parent do
        task.wait(0.04)
        local W = main.AbsoluteSize.X
        local H = main.AbsoluteSize.Y
        if W == 0 then continue end
        for _, s in ipairs(shootingStars) do
            if s.frame and s.frame.Parent then
                s.x = s.x + s.dx * 0.012
                s.y = s.y + s.dy * 0.012
                if s.x < 0 then s.x = 1 elseif s.x > 1 then s.x = 0 end
                if s.y < 0 then s.y = 1 elseif s.y > 1 then s.y = 0 end
                s.frame.Position = UDim2.new(s.x, 0, s.y, 0)
            end
        end
    end
end)

-- Content frame (au-dessus des étoiles)
local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, 0, 1, -42)
content.Position = UDim2.new(0, 0, 0, 42)
content.BackgroundTransparency = 1
content.ClipsDescendants = true
content.ZIndex = 3
content.Parent = main

local expandedSize = main.Size
local minimizedSize = UDim2.new(0, 178, 0, 42)
local minimized = false

-- =============================================
-- HEADER
-- =============================================

local headerBG = Instance.new("Frame")
headerBG.Size = UDim2.new(1, 0, 0, 42)
headerBG.BackgroundColor3 = COL.HEADER_BG
headerBG.BorderSizePixel = 0
headerBG.ZIndex = 3
headerBG.Parent = main
Instance.new("UICorner", headerBG).CornerRadius = UDim.new(0, 12)

-- Masquer les coins du bas du header
local headerFix = Instance.new("Frame")
headerFix.Size = UDim2.new(1, 0, 0, 12)
headerFix.Position = UDim2.new(0, 0, 1, -12)
headerFix.BackgroundColor3 = COL.HEADER_BG
headerFix.BorderSizePixel = 0
headerFix.ZIndex = 3
headerFix.Parent = headerBG

-- Divider dégradé violet sous le header
local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, 0, 0, 1.5)
divider.Position = UDim2.new(0, 0, 0, 42)
divider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
divider.BorderSizePixel = 0
divider.ZIndex = 4
divider.Parent = main
local divGrad = Instance.new("UIGradient")
divGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(20, 10, 60)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 60, 255)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(20, 10, 60)),
})
divGrad.Parent = divider

-- Zone header cliquable (drag)
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundTransparency = 1
header.Active = true
header.ZIndex = 5
header.Parent = main

-- Titre
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -55, 0, 20)
titleLabel.Position = UDim2.new(0, 10, 0, 4)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Instant Steal TP"
titleLabel.TextColor3 = COL.TEXT
titleLabel.TextSize = 13
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 6
titleLabel.Parent = header

-- Sous-titre
local subLabel = Instance.new("TextLabel")
subLabel.Size = UDim2.new(1, -55, 0, 12)
subLabel.Position = UDim2.new(0, 10, 0, 26)
subLabel.BackgroundTransparency = 1
subLabel.Text = "E/R Teleport Helper"
subLabel.TextColor3 = COL.TEXT_DIM
subLabel.TextSize = 9
subLabel.Font = Enum.Font.Gotham
subLabel.TextXAlignment = Enum.TextXAlignment.Left
subLabel.ZIndex = 6
subLabel.Parent = header

-- Bouton FERMER (rose/rouge)
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 18, 0, 18)
closeBtn.Position = UDim2.new(1, -26, 0, 12)
closeBtn.BackgroundColor3 = COL.CLOSE
closeBtn.Text = "x"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 10
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 7
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 5)

closeBtn.MouseEnter:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(255, 80, 120) }):Play()
end)
closeBtn.MouseLeave:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.12), { BackgroundColor3 = COL.CLOSE }):Play()
end)
closeBtn.MouseButton1Click:Connect(function()
    for _, conn in pairs(ISTConnections) do
        if conn then pcall(function() conn:Disconnect() end) end
    end
    screenGui:Destroy()
end)

-- Bouton MINIMISER (violet)
local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 18, 0, 18)
minimizeBtn.Position = UDim2.new(1, -48, 0, 12)
minimizeBtn.BackgroundColor3 = COL.MINIMIZE
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = Color3.fromRGB(220, 210, 255)
minimizeBtn.TextSize = 14
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.BorderSizePixel = 0
minimizeBtn.ZIndex = 7
minimizeBtn.Parent = header
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 5)

minimizeBtn.MouseEnter:Connect(function()
    TweenService:Create(minimizeBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(110, 85, 230) }):Play()
end)
minimizeBtn.MouseLeave:Connect(function()
    TweenService:Create(minimizeBtn, TweenInfo.new(0.12), { BackgroundColor3 = COL.MINIMIZE }):Play()
end)
minimizeBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    if minimized then
        minimizeBtn.Text = "+"
        TweenService:Create(main, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = minimizedSize }):Play()
    else
        minimizeBtn.Text = "-"
        TweenService:Create(main, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = expandedSize }):Play()
    end
end)

-- =============================================
-- DRAG (PC + Mobile)
-- =============================================

local dragging, dragStart, startPos = false, nil, nil

local dragConn = UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
table.insert(ISTConnections, dragConn)

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and dragging then
        dragging = false
        saveUIPosition(main)
    end
end)

-- =============================================
-- HELPER: créer un bouton galaxie
-- =============================================

local function makeBtn(parent, yPos, txt)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 24)
    btn.Position = UDim2.new(0, 8, 0, yPos)
    btn.BackgroundColor3 = COL.BTN_BG
    btn.Text = txt
    btn.TextColor3 = COL.TEXT
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.ZIndex = 4
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local stroke = Instance.new("UIStroke")
    stroke.Color = COL.ACCENT
    stroke.Thickness = 1
    stroke.Transparency = 0.5
    stroke.Parent = btn

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COL.BTN_HOVER }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.12), { Transparency = 0 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COL.BTN_BG }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.12), { Transparency = 0.5 }):Play()
    end)
    return btn
end

-- =============================================
-- KEYBIND
-- =============================================

local keybindLbl = Instance.new("TextLabel")
keybindLbl.Size = UDim2.new(1, -16, 0, 11)
keybindLbl.Position = UDim2.new(0, 8, 0, 4)
keybindLbl.BackgroundTransparency = 1
keybindLbl.Text = "Keybind"
keybindLbl.TextColor3 = COL.TEXT_DIM
keybindLbl.TextSize = 9
keybindLbl.Font = Enum.Font.Gotham
keybindLbl.TextXAlignment = Enum.TextXAlignment.Left
keybindLbl.ZIndex = 4
keybindLbl.Parent = content

local keybindBtn = Instance.new("TextButton")
keybindBtn.Size = UDim2.new(1, -16, 0, 20)
keybindBtn.Position = UDim2.new(0, 8, 0, 14)
keybindBtn.BackgroundColor3 = COL.SURFACE
keybindBtn.Text = Config.sliders and Config.sliders.ist_keybind and ("[ " .. Config.sliders.ist_keybind .. " ]") or "[ F ]"
keybindBtn.TextColor3 = COL.TEXT
keybindBtn.TextSize = 11
keybindBtn.Font = Enum.Font.GothamBold
keybindBtn.BorderSizePixel = 0
keybindBtn.ZIndex = 4
keybindBtn.Parent = content
Instance.new("UICorner", keybindBtn).CornerRadius = UDim.new(0, 7)

local kbStroke = Instance.new("UIStroke")
kbStroke.Color = COL.ACCENT2
kbStroke.Thickness = 1.2
kbStroke.Transparency = 0.4
kbStroke.Parent = keybindBtn

keybindBtn.MouseButton1Click:Connect(function()
    if listening then return end
    listening = true
    keybindBtn.Text = "Appuie une touche..."
    keybindBtn.TextColor3 = Color3.fromRGB(255, 220, 80)
    TweenService:Create(kbStroke, TweenInfo.new(0.15), { Color = Color3.fromRGB(255, 180, 40), Transparency = 0 }):Play()

    local conn
    conn = UserInputService.InputBegan:Connect(function(input, gpe)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local ignored = {
            [Enum.KeyCode.Escape]=true, [Enum.KeyCode.LeftShift]=true,
            [Enum.KeyCode.RightShift]=true, [Enum.KeyCode.LeftControl]=true,
            [Enum.KeyCode.RightControl]=true, [Enum.KeyCode.LeftAlt]=true,
            [Enum.KeyCode.RightAlt]=true,
        }
        if ignored[input.KeyCode] then return end
        conn:Disconnect()
        currentKeybind = input.KeyCode
        keybindBtn.Text = "[ " .. input.KeyCode.Name .. " ]"
        Config.sliders = Config.sliders or {}
        Config.sliders.ist_keybind = input.KeyCode.Name
        saveConfig()
        keybindBtn.TextColor3 = COL.TEXT
        TweenService:Create(kbStroke, TweenInfo.new(0.15), { Color = COL.ACCENT2, Transparency = 0.4 }):Play()
        task.wait()
        listening = false
    end)
    table.insert(ISTConnections, conn)
end)

-- =============================================
-- BOUTONS TELEPORT + ACTIVATE
-- =============================================

local teleportBtn = makeBtn(content, 38, "Teleport")
local activateBtn = makeBtn(content, 65, "Activate")

activateBtn.MouseButton1Click:Connect(function()
    local char = LocalPlayer.Character
    if char then char:Destroy() end
    for i = 1, 10 do setfflags() end
end)

-- =============================================
-- DIVIDER + OPTIONS
-- =============================================

local div2 = Instance.new("Frame")
div2.Size = UDim2.new(1, -16, 0, 1)
div2.Position = UDim2.new(0, 8, 0, 93)
div2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
div2.BorderSizePixel = 0
div2.ZIndex = 4
div2.Parent = content
local div2Grad = Instance.new("UIGradient")
div2Grad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(10, 5, 30)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 50, 220)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(10, 5, 30)),
})
div2Grad.Parent = div2

local optLbl = Instance.new("TextLabel")
optLbl.Size = UDim2.new(1, -16, 0, 11)
optLbl.Position = UDim2.new(0, 8, 0, 96)
optLbl.BackgroundTransparency = 1
optLbl.Text = "Options"
optLbl.TextColor3 = COL.TEXT_DIM
optLbl.TextSize = 9
optLbl.Font = Enum.Font.Gotham
optLbl.TextXAlignment = Enum.TextXAlignment.Left
optLbl.ZIndex = 4
optLbl.Parent = content

-- =============================================
-- TOGGLE ROW GALAXIE
-- =============================================

local function createToggleRow(parent, yPos, labelText, defaultState, configKey)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -16, 0, 28)
    row.Position = UDim2.new(0, 8, 0, yPos)
    row.BackgroundColor3 = COL.SURFACE
    row.BorderSizePixel = 0
    row.ZIndex = 4
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local rowStroke = Instance.new("UIStroke")
    rowStroke.Color = COL.ACCENT
    rowStroke.Thickness = 1
    rowStroke.Transparency = 0.6
    rowStroke.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -48, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = COL.TEXT
    lbl.TextSize = 11
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 5
    lbl.Parent = row

    -- Pill toggle
    local pillBg = Instance.new("Frame")
    pillBg.Size = UDim2.new(0, 34, 0, 16)
    pillBg.Position = UDim2.new(1, -42, 0.5, -8)
    pillBg.BorderSizePixel = 0
    pillBg.ZIndex = 5
    pillBg.Parent = row
    Instance.new("UICorner", pillBg).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 10, 0, 10)
    knob.Position = UDim2.new(0, 3, 0.5, -5)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.ZIndex = 6
    knob.Parent = pillBg
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local state
    if configKey and Config.toggles["ist_" .. configKey] ~= nil then
        state = Config.toggles["ist_" .. configKey]
    else
        state = defaultState or false
    end

    local function applyState(on, animate)
        local col   = on and COL.TOGGLE_ON or COL.TOGGLE_OFF
        local knobX = on and UDim2.new(0, 21, 0.5, -5) or UDim2.new(0, 3, 0.5, -5)
        if animate then
            TweenService:Create(pillBg, TweenInfo.new(0.18), { BackgroundColor3 = col }):Play()
            TweenService:Create(knob,   TweenInfo.new(0.18), { Position = knobX }):Play()
        else
            pillBg.BackgroundColor3 = col
            knob.Position = knobX
        end
    end
    applyState(state, false)

    local clickBtn = Instance.new("TextButton")
    clickBtn.Size = UDim2.new(1, 0, 1, 0)
    clickBtn.BackgroundTransparency = 1
    clickBtn.Text = ""
    clickBtn.ZIndex = 7
    clickBtn.Parent = row

    clickBtn.MouseButton1Click:Connect(function()
        state = not state
        applyState(state, true)
        if configKey then
            Config.toggles["ist_" .. configKey] = state
            saveConfig()
        end
    end)

    clickBtn.MouseEnter:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(18, 12, 38) }):Play()
        TweenService:Create(rowStroke, TweenInfo.new(0.12), { Transparency = 0.2 }):Play()
    end)
    clickBtn.MouseLeave:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = COL.SURFACE }):Play()
        TweenService:Create(rowStroke, TweenInfo.new(0.12), { Transparency = 0.6 }):Play()
    end)

    return function() return state end
end

local getPotionSteal = createToggleRow(content, 109, "Potion Steal", false, "potion_steal")
local getStealSpeed  = createToggleRow(content, 140, "Steal Speed",  false, "steal_speed")

-- =============================================
-- SLIDER SPEED
-- =============================================

local sliderFrame = Instance.new("Frame")
sliderFrame.Size = UDim2.new(1, -16, 0, 30)
sliderFrame.Position = UDim2.new(0, 8, 0, 173)
sliderFrame.BackgroundTransparency = 1
sliderFrame.ZIndex = 4
sliderFrame.Parent = content

local sliderLabel = Instance.new("TextLabel")
sliderLabel.Size = UDim2.new(1, 0, 0, 12)
sliderLabel.BackgroundTransparency = 1
sliderLabel.Text = "Speed: 28"
sliderLabel.TextColor3 = COL.TEXT_DIM
sliderLabel.TextSize = 10
sliderLabel.Font = Enum.Font.Gotham
sliderLabel.TextXAlignment = Enum.TextXAlignment.Left
sliderLabel.ZIndex = 4
sliderLabel.Parent = sliderFrame

local sliderBar = Instance.new("Frame")
sliderBar.Size = UDim2.new(1, 0, 0, 6)
sliderBar.Position = UDim2.new(0, 0, 0, 18)
sliderBar.BackgroundColor3 = COL.SLIDER_TRACK
sliderBar.BorderSizePixel = 0
sliderBar.ZIndex = 4
sliderBar.Parent = sliderFrame
Instance.new("UICorner", sliderBar).CornerRadius = UDim.new(1, 0)

local sliderFill = Instance.new("Frame")
sliderFill.Size = UDim2.new(0.2, 0, 1, 0)
sliderFill.BackgroundColor3 = COL.SLIDER_FILL
sliderFill.BorderSizePixel = 0
sliderFill.ZIndex = 5
sliderFill.Parent = sliderBar
Instance.new("UICorner", sliderFill).CornerRadius = UDim.new(1, 0)

-- Dégradé sur le fill
local fillGrad = Instance.new("UIGradient")
fillGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(60, 120, 255)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(150, 60, 255)),
})
fillGrad.Parent = sliderFill

local sliderKnob = Instance.new("Frame")
sliderKnob.Size = UDim2.new(0, 13, 0, 13)
sliderKnob.Position = UDim2.new(0.2, -6, 0.5, -6)
sliderKnob.BackgroundColor3 = Color3.fromRGB(200, 180, 255)
sliderKnob.BorderSizePixel = 0
sliderKnob.ZIndex = 6
sliderKnob.Parent = sliderBar
Instance.new("UICorner", sliderKnob).CornerRadius = UDim.new(1, 0)

local draggingSlider = false
local minSpeed, maxSpeed = 26, 36
local currentSpeed = (Config.sliders and Config.sliders.ist_speed) or 28

local function updateSlider(x)
    local pct = math.clamp((x - sliderBar.AbsolutePosition.X) / sliderBar.AbsoluteSize.X, 0, 1)
    sliderFill.Size = UDim2.new(pct, 0, 1, 0)
    sliderKnob.Position = UDim2.new(pct, -6, 0.5, -6)
    currentSpeed = math.floor(minSpeed + (maxSpeed - minSpeed) * pct)
    sliderLabel.Text = "Speed: " .. currentSpeed
    Config.sliders = Config.sliders or {}
    Config.sliders.ist_speed = currentSpeed
    saveConfig()
end

sliderKnob.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        draggingSlider = true
    end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        draggingSlider = false
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if draggingSlider and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        updateSlider(i.Position.X)
    end
end)
sliderBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        updateSlider(i.Position.X)
    end
end)

if currentSpeed ~= 28 then
    task.defer(function()
        local pct = math.clamp((currentSpeed - minSpeed) / (maxSpeed - minSpeed), 0, 1)
        sliderFill.Size = UDim2.new(pct, 0, 1, 0)
        sliderKnob.Position = UDim2.new(pct, -6, 0.5, -6)
        sliderLabel.Text = "Speed: " .. currentSpeed
    end)
end

-- =============================================
-- LOGIQUE TELEPORT
-- =============================================

local function teleportHRP(position)
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.CFrame = CFrame.new(position)
end

local function equipGrappleForTP()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char or not backpack then return end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then tool.Parent = backpack end
    end
    local carpet = backpack:FindFirstChild("Flying Carpet")
    if carpet then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum:EquipTool(carpet) end
    end
end

local function runStealLogic()
    local function g() return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait() end
    local function h() return g():WaitForChild("HumanoidRootPart", 5) end
    local j = h()
    local function m(n)
        local o = n.Parent
        if o:IsA("BasePart") then return o end
        if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart") end
        if o:IsA("Attachment") then return o.Parent end
        return o:FindFirstChildWhichIsA("BasePart", true)
    end
    local function p()
        local q, r = nil, math.huge
        local s = workspace:FindFirstChild("Plots")
        if not s then return nil end
        for _, t in pairs(s:GetDescendants()) do
            if t:IsA("ProximityPrompt") and t.Enabled and t.ActionText == "Steal" then
                local u = m(t)
                if u then
                    local v = (j.Position - u.Position).Magnitude
                    if v < r then r = v; q = t end
                end
            end
        end
        return q
    end
    local function w(x)
        if not x or not x:IsDescendantOf(workspace) then return end
        x.MaxActivationDistance = 9e9
        x.RequiresLineOfSight = false
        x.ClickablePrompt = true
        pcall(function() fireproximityprompt(x, 9e9, 0.01) end)
    end
    local z = p()
    if z then w(z) end
end

local function Teleport()
    for i = 1, 10 do setfflags() end
    Potion = getPotionSteal()
    Speed  = getStealSpeed()

    if Speed then
        local char = LocalPlayer.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if humanoid and hrp then
            RunService.Heartbeat:Connect(function()
                if not Speed then return end
                local moveDir = humanoid.MoveDirection
                if moveDir.Magnitude > 0 then
                    hrp.AssemblyLinearVelocity = Vector3.new(
                        moveDir.X * 34,
                        hrp.AssemblyLinearVelocity.Y,
                        moveDir.Z * 34
                    )
                end
            end)
        end
    end

    if MyPlot:GetAttribute("Order") == 2 then
        debounce = true
        equipGrappleForTP()
        LocalPlayer.Character.HumanoidRootPart.CFrame = MyPlot.Spawn.CFrame
        task.wait(0.11)
        teleportHRP(Vector3.new(-368.18, -6.97, 69.17))
        task.wait(0.11)
        teleportHRP(Vector3.new(-335.650, -5.103, 100.070))
        task.wait(0.11)
        teleportHRP(Vector3.new(-372, -7, 37))
        if Potion then
            local bp = LocalPlayer.Backpack
            local pot = bp and bp:FindFirstChild("Giant Potion")
            if pot then pot.Parent = LocalPlayer.Character; pot:Activate() end
        end
        runStealLogic()
        debounce = false
    elseif MyPlot:GetAttribute("Order") == 1 then
        debounce = true
        equipGrappleForTP()
        LocalPlayer.Character.HumanoidRootPart.CFrame = MyPlot.Spawn.CFrame
        task.wait(0.11)
        teleportHRP(Vector3.new(-368.18, -7.02, 42.17))
        task.wait(0.11)
        teleportHRP(Vector3.new(-336.110, -5.037, 19.840))
        task.wait(0.11)
        teleportHRP(Vector3.new(-372, -7, 37))
        if Potion then
            local bp = LocalPlayer.Backpack
            local pot = bp and bp:FindFirstChild("Giant Potion")
            if pot then pot.Parent = LocalPlayer.Character; pot:Activate() end
        end
        runStealLogic()
        debounce = false
    end
end

local function doTeleport()
    if teleporting or teleportDebounce then return end
    teleporting = true
    teleportDebounce = true
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local root = character:WaitForChild("HumanoidRootPart", 2)
    if not root then
        teleporting = false
        teleportDebounce = false
        return
    end
    task.spawn(function()
        task.wait(0.75)
        Teleport()
        task.wait(1.2)
        teleporting = false
        task.wait(0.5)
        teleportDebounce = false
    end)
end

table.insert(ISTConnections, teleportBtn.MouseButton1Click:Connect(doTeleport))

table.insert(ISTConnections, UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe or listening then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if input.KeyCode == currentKeybind then doTeleport() end
end))

print("🌌 Instant Steal TP — Galaxy Edition chargé !")
