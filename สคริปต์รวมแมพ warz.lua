-- [PROSCRIPT HUB - UNIVERSAL ALL-MAP EDITION V8 (PC & MOBILE OPTIMIZED - ZERO LAG + STEALTH ESP + X-RAY)]
-- 1. Keyless Standalone Execution: Runs immediately across all Roblox maps on both PC and Mobile.
-- 2. Mobile & PC Smooth UI Engine: Adaptive UIScale with off-screen viewport clamping, touch-friendly controls, snappy tweens, and zero-stutter event-driven hooks.
-- 3. Zero-Lag ESP & Scanner Architecture:
--    - 0% CPU idle when ESP is disabled (instant early-exit in Heartbeat & Scanner).
--    - Dirty-flag property caching & pre-allocated Vector3 constants (eliminates GC spikes & redundant C++ bridge calls).
--    - Event-driven Name Spoofer & Jump Binder (no heavy Descendant loops every 0.25s).
-- 4. Zero-Workspace-Footprint Stealth ESP + Streaming Wall X-Ray + Deadzone Anti-Jitter Lock.

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera
local IsTouchDevice = UserInputService.TouchEnabled

-- Localized Fast Math & Globals
local _mathFloor = math.floor
local _mathClamp = math.clamp
local _mathMin = math.min
local _mathMax = math.max
local _mathAbs = math.abs
local _mathSqrt = math.sqrt
local _mathAtan2 = math.atan2
local _mathDeg = math.deg
local _mathCos = math.cos
local _mathSin = math.sin
local _tick = tick
local _strLower = string.lower
local _strFind = string.find
local _strSub = string.sub
local _strGsub = string.gsub
local _strFormat = string.format
local _tblInsert = table.insert
local _tblClear = table.clear
local _tblSort = table.sort

-- Universal Executor Function Fallbacks
local _gethui = (type(gethui) == "function" and gethui) or nil
local _writefile = (type(writefile) == "function" and writefile) or nil
local _readfile = (type(readfile) == "function" and readfile) or nil
local _isfile = (type(isfile) == "function" and isfile) or nil
local _isfolder = (type(isfolder) == "function" and isfolder) or nil
local _makefolder = (type(makefolder) == "function" and makefolder) or nil
local _setclipboard = (type(setclipboard) == "function" and setclipboard) or (type(toclipboard) == "function" and toclipboard) or nil
local _hookmetamethod = (type(hookmetamethod) == "function" and hookmetamethod) or nil
local _hookfunction = (type(hookfunction) == "function" and hookfunction) or nil
local _getnamecallmethod = (type(getnamecallmethod) == "function" and getnamecallmethod) or nil
local _checkcaller = (type(checkcaller) == "function" and checkcaller) or function() return false end
local _newcclosure = (type(newcclosure) == "function" and newcclosure) or function(f) return f end
local _getcustomasset = (type(getcustomasset) == "function" and getcustomasset) or (type(getsynasset) == "function" and getsynasset) or nil

-- Resolve External/Topmost GUI Container (Stealth outside Workspace & PlayerGui)
local function GetExternalGuiParent()
    if _gethui then
        local ok, hui = pcall(_gethui)
        if ok and hui then return hui end
    end
    local okCore, coreRef = pcall(function()
        local test = Instance.new("Folder")
        test.Parent = CoreGui
        test:Destroy()
        return CoreGui
    end)
    if okCore and coreRef then return coreRef end
    return PlayerGui
end

-- Forward Wall X-Ray restore helper
local XRayModifiedParts = {}
local function RestoreWallXRay()
    for part, _ in pairs(XRayModifiedParts) do
        if part and part.Parent then
            pcall(function() part.LocalTransparencyModifier = 0 end)
        end
    end
    _tblClear(XRayModifiedParts)
end

-- Cleanup previous UI instances, RenderStep bindings, and connections
local function CleanupExistingUI()
    pcall(function() RunService:UnbindFromRenderStep("ProScriptMovementOverride") end)
    pcall(function() RunService:UnbindFromRenderStep("ProScriptESPRender") end)
    if _G.ProScriptConnections then
        for _, conn in ipairs(_G.ProScriptConnections) do
            pcall(function() conn:Disconnect() end)
        end
    end
    _G.ProScriptConnections = {}

    if _G.ProScriptDrawings then
        for _, drawObj in ipairs(_G.ProScriptDrawings) do
            pcall(function()
                drawObj.Visible = false
                drawObj:Remove()
            end)
        end
    end
    _G.ProScriptDrawings = {}

    RestoreWallXRay()

    local containers = {PlayerGui}
    if _gethui then pcall(function() _tblInsert(containers, _gethui()) end) end
    _tblInsert(containers, CoreGui)

    for _, parentObj in ipairs(containers) do
        pcall(function()
            if parentObj and parentObj:FindFirstChild("ProScriptHub") then
                parentObj.ProScriptHub:Destroy()
            end
        end)
    end

    pcall(function()
        if Workspace:FindFirstChild("ProScriptHLContainer") then
            Workspace.ProScriptHLContainer:Destroy()
        end
    end)

    if Lighting:FindFirstChild("ProScriptBlur") then
        Lighting.ProScriptBlur:Destroy()
    end
    if Lighting:FindFirstChild("ProScriptNightVision") then
        Lighting.ProScriptNightVision:Destroy()
    end
end

CleanupExistingUI()

local Connections = _G.ProScriptConnections
local function TrackConnection(conn)
    _tblInsert(Connections, conn)
    return conn
end

local TargetGuiParent = GetExternalGuiParent()

-- Runtime Configuration State
local Config = {
    -- Stealth Indirect ESP & Customization (Zero Workspace Footprint)
    ESPMaster = false,
    ESPChams = true,
    ESPWallXRay = false,
    ESPBox2D = true,
    ESPSilhouette = false,
    ESPRadar = false,
    ESPTeamCheck = false,
    ESPUseTeamColor = false,
    ESPRainbow = false,
    ESPColorHex = "3EEB82",
    ESPThickness = 2,
    ESPTracer = false,
    ESPTracerOrigin = "ล่างจอ", -- "ล่างจอ" or "กลางจอ"
    ESPNameDist = true,
    ESPWeapon = true,
    ESPHealth = true,
    ESPHeadDot = false,
    ESPLookLine = false,
    ESPItems = false,
    ESPZombies = false,
    ESPExtras = false,
    ESPMaxDist = 2000,

    -- Universal Movement
    SpeedBoost = false,
    WalkSpeed = 38,
    SpeedMethod = "ผสม (แนะนำ)", -- "ผสม (แนะนำ)" or "วาร์ปสเต็ป (ทะลุล็อค)"
    FastSlide = false,
    SlideSpeed = 68,
    FastCar = false,
    CarSpeed = 125,
    HighJump = false,
    JumpPower = 85,
    InfiniteJump = false,
    FlyMode = false,
    FlySpeed = 56,
    Noclip = false,

    -- Visuals, Cosmetics & Performance
    FullBright = false,
    NightVision = false,
    NoFog = false,
    UnlockSkins = false,
    NeonWeapon = false,
    CharacterAura = false,
    ReduceEffects = false,
    LowGraphics = false,
    FPSBoost = false,

    -- Security, Protection & UI
    AntiBan = true,
    AntiServerHop = true,
    HideNameAdmin = true,
    SpoofedName = "Player_Anon",
    AntiAFK = true,
    UIBlur = false,
    UITransparency = 0.04,
    ThemePreset = "เขียวมรกต",
    UIFontScale = 100
}

local ActiveESPColor = Color3.fromHex(Config.ESPColorHex)

-- Multi-Theme Palettes
local ThemePresets = {
    ["เขียวมรกต"] = {
        Background = Color3.fromRGB(13, 18, 15),
        Sidebar = Color3.fromRGB(17, 24, 20),
        ColumnBg = Color3.fromRGB(20, 29, 24),
        CardBg = Color3.fromRGB(26, 38, 31),
        CardStroke = Color3.fromRGB(40, 64, 49),
        AccentLight = Color3.fromRGB(72, 232, 134),
        AccentDark = Color3.fromRGB(38, 194, 98),
        Stroke = Color3.fromRGB(48, 86, 62),
        TextPrimary = Color3.fromRGB(242, 252, 245),
        TextSecondary = Color3.fromRGB(168, 202, 178)
    },
    ["เขียวซอฟต์"] = {
        Background = Color3.fromRGB(22, 32, 26),
        Sidebar = Color3.fromRGB(27, 40, 33),
        ColumnBg = Color3.fromRGB(31, 46, 37),
        CardBg = Color3.fromRGB(38, 56, 46),
        CardStroke = Color3.fromRGB(54, 82, 66),
        AccentLight = Color3.fromRGB(92, 242, 150),
        AccentDark = Color3.fromRGB(48, 204, 108),
        Stroke = Color3.fromRGB(64, 102, 79),
        TextPrimary = Color3.fromRGB(246, 255, 249),
        TextSecondary = Color3.fromRGB(185, 218, 195)
    },
    ["น้ำเงินไซเบอร์"] = {
        Background = Color3.fromRGB(12, 16, 24),
        Sidebar = Color3.fromRGB(16, 22, 33),
        ColumnBg = Color3.fromRGB(19, 26, 39),
        CardBg = Color3.fromRGB(25, 34, 50),
        CardStroke = Color3.fromRGB(38, 54, 80),
        AccentLight = Color3.fromRGB(68, 185, 255),
        AccentDark = Color3.fromRGB(36, 142, 225),
        Stroke = Color3.fromRGB(46, 70, 108),
        TextPrimary = Color3.fromRGB(240, 248, 255),
        TextSecondary = Color3.fromRGB(165, 190, 220)
    },
    ["ม่วงนีออน"] = {
        Background = Color3.fromRGB(17, 13, 24),
        Sidebar = Color3.fromRGB(23, 18, 33),
        ColumnBg = Color3.fromRGB(28, 22, 40),
        CardBg = Color3.fromRGB(36, 28, 52),
        CardStroke = Color3.fromRGB(58, 44, 84),
        AccentLight = Color3.fromRGB(190, 110, 255),
        AccentDark = Color3.fromRGB(145, 68, 225),
        Stroke = Color3.fromRGB(74, 54, 110),
        TextPrimary = Color3.fromRGB(248, 242, 255),
        TextSecondary = Color3.fromRGB(195, 175, 222)
    },
    ["แดงดาร์ก"] = {
        Background = Color3.fromRGB(22, 13, 15),
        Sidebar = Color3.fromRGB(30, 17, 20),
        ColumnBg = Color3.fromRGB(36, 20, 24),
        CardBg = Color3.fromRGB(46, 26, 31),
        CardStroke = Color3.fromRGB(76, 40, 48),
        AccentLight = Color3.fromRGB(255, 88, 102),
        AccentDark = Color3.fromRGB(215, 48, 64),
        Stroke = Color3.fromRGB(96, 48, 58),
        TextPrimary = Color3.fromRGB(255, 242, 244),
        TextSecondary = Color3.fromRGB(220, 172, 180)
    }
}

local Theme = {
    Background = ThemePresets["เขียวมรกต"].Background,
    Sidebar = ThemePresets["เขียวมรกต"].Sidebar,
    ColumnBg = ThemePresets["เขียวมรกต"].ColumnBg,
    CardBg = ThemePresets["เขียวมรกต"].CardBg,
    CardStroke = ThemePresets["เขียวมรกต"].CardStroke,
    AccentLight = ThemePresets["เขียวมรกต"].AccentLight,
    AccentDark = ThemePresets["เขียวมรกต"].AccentDark,
    Stroke = ThemePresets["เขียวมรกต"].Stroke,
    TextPrimary = ThemePresets["เขียวมรกต"].TextPrimary,
    TextSecondary = ThemePresets["เขียวมรกต"].TextSecondary,
    DangerBg = Color3.fromRGB(64, 22, 28),
    DangerHover = Color3.fromRGB(220, 48, 60),
    DangerStroke = Color3.fromRGB(235, 75, 85),
    DangerIcon = Color3.fromRGB(255, 105, 115)
}

-- Save & Load Configuration System
local ConfigFolder = "ProScriptHub_Configs"
local ConfigFilePath = ConfigFolder .. "/Universal_V8_Config.json"

local function SaveConfig()
    if not _writefile then return false end
    local ok = pcall(function()
        if _isfolder and _makefolder and not _isfolder(ConfigFolder) then
            _makefolder(ConfigFolder)
        end
        local encoded = HttpService:JSONEncode(Config)
        _writefile(ConfigFilePath, encoded)
    end)
    return ok
end

local function LoadConfig()
    if not (_readfile and _isfile) then return false end
    local ok, data = pcall(function()
        if _isfile(ConfigFilePath) then
            return HttpService:JSONDecode(_readfile(ConfigFilePath))
        end
        return nil
    end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if Config[k] ~= nil and type(Config[k]) == type(v) then
                Config[k] = v
            end
        end
        if Config.ESPTracerOrigin == "ล่างตัว" then Config.ESPTracerOrigin = "ล่างจอ" end
        if Config.ESPTracerOrigin == "กลางตัว" then Config.ESPTracerOrigin = "กลางจอ" end
        pcall(function() ActiveESPColor = Color3.fromHex(Config.ESPColorHex) end)
        return true
    end
    return false
end

LoadConfig()

-- Preset Color Swatches for Universal ESP
local ESPColorPresets = {
    {Name = "เขียว", Hex = "3EEB82", Color = Color3.fromRGB(62, 235, 130)},
    {Name = "เหลือง", Hex = "FFD741", Color = Color3.fromRGB(255, 215, 65)},
    {Name = "แดง", Hex = "FF4650", Color = Color3.fromRGB(255, 70, 80)},
    {Name = "ฟ้า", Hex = "37C3FF", Color = Color3.fromRGB(55, 195, 255)},
    {Name = "ม่วง", Hex = "B969FF", Color = Color3.fromRGB(185, 105, 255)},
    {Name = "ชมพู", Hex = "FF69C3", Color = Color3.fromRGB(255, 105, 195)},
    {Name = "ส้ม", Hex = "FF9132", Color = Color3.fromRGB(255, 145, 50)},
    {Name = "ขาว", Hex = "FFFFFF", Color = Color3.fromRGB(255, 255, 255)}
}

-- Typography Configuration
local Typography = {
    FontHeading = Enum.Font.GothamBlack,
    FontBold = Enum.Font.GothamBold,
    FontMedium = Enum.Font.GothamMedium,
    TitleSize = 17,
    SubTitleSize = 12,
    SectionHeader = 15,
    TabText = 14,
    ItemTitle = 14,
    ItemDesc = 12,
    ControlText = 12,
    ProfileTitle = 13,
    ProfileSub = 11
}

-- Lightweight Tween Helpers (Fast & GPU-friendly on Mobile)
local SmoothInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FastInfo = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function Tween(instance, info, properties)
    if not instance or not instance.Parent then return nil end
    local tween = TweenService:Create(instance, info, properties)
    tween:Play()
    return tween
end

-- Optional Background Blur Effect
local BlurEffect = Instance.new("BlurEffect")
BlurEffect.Name = "ProScriptBlur"
BlurEffect.Size = 12
BlurEffect.Enabled = Config.UIBlur
BlurEffect.Parent = Lighting

-- External Topmost ScreenGui (Lives in gethui/CoreGui, completely isolated from Workspace)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ProScriptHub"
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999999999
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true

pcall(function()
    if syn and syn.protect_gui then
        syn.protect_gui(ScreenGui)
    end
end)

ScreenGui.Parent = TargetGuiParent

-- Logo Configuration
local DefaultLogo = "rbxassetid://10723414902"
local LogoUrl = "https://i.postimg.cc/BQHJQMyH/loko-kemm-ng-P-re-xng-por-Hub-(1).png"

-- Viewport Boundary Clamp (Prevents Floating Button or Radar from ever going off-screen on Mobile/PC)
local function ClampWidgetToViewport(widget, margin)
    if not widget or not widget.Parent then return end
    Camera = Workspace.CurrentCamera
    local vp = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
    local absPos = widget.AbsolutePosition
    local absSize = widget.AbsoluteSize
    local pad = margin or 8
    local minX = pad
    local maxX = _mathMax(pad, vp.X - absSize.X - pad)
    local minY = pad
    local maxY = _mathMax(pad, vp.Y - absSize.Y - pad)
    local clampedX = _mathClamp(absPos.X, minX, maxX)
    local clampedY = _mathClamp(absPos.Y, minY, maxY)
    if _mathAbs(clampedX - absPos.X) > 1 or _mathAbs(clampedY - absPos.Y) > 1 then
        local anchor = widget.AnchorPoint
        widget.Position = UDim2.new(0, clampedX + absSize.X * anchor.X, 0, clampedY + absSize.Y * anchor.Y)
    end
end

-- Zero-Latency Dragging Utility for PC and Mobile (With Screen Clamp)
local function MakeDraggable(handle, targetFrame, onTapCallback, clampOnEnd)
    local dragging = false
    local dragInput = nil
    local dragStart = nil
    local startPos = nil
    local movedDistance = 0

    TrackConnection(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
            movedDistance = 0

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    if dragging then
                        dragging = false
                        if clampOnEnd then
                            ClampWidgetToViewport(targetFrame, 8)
                        end
                        if onTapCallback and movedDistance < 10 then
                            onTapCallback()
                        end
                    end
                end
            end)
        end
    end))

    TrackConnection(handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))

    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            movedDistance = delta.Magnitude
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))
end

-- Dynamic Theme, Transparency & Font Scaling Registries
local ThemeElements = {
    MainBg = {},
    SubBg = {},
    CardBg = {},
    AccentBg = {},
    AccentText = {},
    Stroke = {},
    CardStroke = {},
    TextPrimary = {},
    TextSecondary = {},
    Toggles = {},
    Sliders = {},
    Selectors = {}
}

local RegisteredTexts = {}
local function RegisterText(label, baseSize)
    label.TextSize = baseSize
    _tblInsert(RegisteredTexts, {Instance = label, BaseSize = baseSize})
end

local function ApplyFontScale(scalePercent)
    Config.UIFontScale = scalePercent
    local multiplier = scalePercent / 100
    for _, item in ipairs(RegisteredTexts) do
        if item.Instance and item.Instance.Parent then
            item.Instance.TextSize = _mathClamp(_mathFloor(item.BaseSize * multiplier + 0.5), 10, 26)
        end
    end
end

local function ApplyTransparency(val)
    Config.UITransparency = val
    local subTrans = _mathClamp(val * 0.85, 0, 0.88)
    local cardTrans = _mathClamp(val * 0.65, 0, 0.82)
    for _, frame in ipairs(ThemeElements.MainBg) do
        if frame and frame.Parent then frame.BackgroundTransparency = val end
    end
    for _, frame in ipairs(ThemeElements.SubBg) do
        if frame and frame.Parent then frame.BackgroundTransparency = subTrans end
    end
    for _, frame in ipairs(ThemeElements.CardBg) do
        if frame and frame.Parent then frame.BackgroundTransparency = cardTrans end
    end
end

local ActiveTabIndex = 1
local AllTabs = {}

local function ApplyThemePreset(presetName)
    local p = ThemePresets[presetName]
    if not p then return end
    Config.ThemePreset = presetName
    for k, v in pairs(p) do
        Theme[k] = v
    end

    for _, f in ipairs(ThemeElements.MainBg) do
        if f and f.Parent then f.BackgroundColor3 = Theme.Background end
    end
    for _, f in ipairs(ThemeElements.SubBg) do
        if f and f.Parent then f.BackgroundColor3 = Theme.Sidebar end
    end
    for _, f in ipairs(ThemeElements.CardBg) do
        if f and f.Parent then f.BackgroundColor3 = Theme.CardBg end
    end
    for _, f in ipairs(ThemeElements.AccentBg) do
        if f and f.Parent then f.BackgroundColor3 = Theme.AccentDark end
    end
    for _, lbl in ipairs(ThemeElements.AccentText) do
        if lbl and lbl.Parent then lbl.TextColor3 = Theme.AccentLight end
    end
    for _, st in ipairs(ThemeElements.Stroke) do
        if st and st.Parent then st.Color = Theme.Stroke end
    end
    for _, st in ipairs(ThemeElements.CardStroke) do
        if st and st.Parent then st.Color = Theme.CardStroke end
    end
    for _, lbl in ipairs(ThemeElements.TextPrimary) do
        if lbl and lbl.Parent then lbl.TextColor3 = Theme.TextPrimary end
    end
    for _, lbl in ipairs(ThemeElements.TextSecondary) do
        if lbl and lbl.Parent then lbl.TextColor3 = Theme.TextSecondary end
    end

    for idx, tab in ipairs(AllTabs) do
        if idx == ActiveTabIndex then
            tab.Button.BackgroundColor3 = Theme.AccentDark
            tab.Label.TextColor3 = Theme.Background
            tab.Pill.BackgroundColor3 = Theme.Background
        else
            tab.Button.BackgroundColor3 = Theme.CardBg
            tab.Label.TextColor3 = Theme.TextSecondary
            tab.Pill.BackgroundColor3 = Theme.TextSecondary
        end
    end

    for _, tog in ipairs(ThemeElements.Toggles) do
        tog.Refresh()
    end
    for _, sld in ipairs(ThemeElements.Sliders) do
        sld.Refresh()
    end
    for _, sel in ipairs(ThemeElements.Selectors) do
        sel.Refresh()
    end
end

-- Floating Toggle Button (Upper-Left-Center, Mobile & PC Touch Friendly)
local DefaultOpenBtnPos = UDim2.new(0.28, 0, 0.08, 0)
local OpenBtnSize = IsTouchDevice and 52 or 54

local OpenButton = Instance.new("TextButton")
OpenButton.Name = "OpenButton"
OpenButton.Parent = ScreenGui
OpenButton.AnchorPoint = Vector2.new(0.5, 0.5)
OpenButton.BackgroundColor3 = Theme.Background
OpenButton.BackgroundTransparency = 0.04
OpenButton.Position = DefaultOpenBtnPos
OpenButton.Size = UDim2.new(0, OpenBtnSize, 0, OpenBtnSize)
OpenButton.AutoButtonColor = false
OpenButton.Text = ""
OpenButton.ZIndex = 200
_tblInsert(ThemeElements.MainBg, OpenButton)

local OpenLogo = Instance.new("ImageLabel")
local OpenStatusDot = Instance.new("Frame")
do
    local OpenCorner = Instance.new("UICorner")
    OpenCorner.CornerRadius = UDim.new(1, 0)
    OpenCorner.Parent = OpenButton

    local OpenStroke = Instance.new("UIStroke")
    OpenStroke.Color = Theme.AccentLight
    OpenStroke.Thickness = 2.2
    OpenStroke.Transparency = 0.08
    OpenStroke.Parent = OpenButton

    OpenLogo.Parent = OpenButton
    OpenLogo.BackgroundTransparency = 1
    OpenLogo.Position = UDim2.new(0, 3, 0, 3)
    OpenLogo.Size = UDim2.new(1, -6, 1, -6)
    OpenLogo.Image = DefaultLogo
    OpenLogo.ScaleType = Enum.ScaleType.Fit
    OpenLogo.ZIndex = 201

    local OpenLogoCorner = Instance.new("UICorner")
    OpenLogoCorner.CornerRadius = UDim.new(1, 0)
    OpenLogoCorner.Parent = OpenLogo

    OpenStatusDot.Parent = OpenButton
    OpenStatusDot.BackgroundColor3 = Theme.AccentLight
    OpenStatusDot.Position = UDim2.new(1, -13, 1, -13)
    OpenStatusDot.Size = UDim2.new(0, 11, 0, 11)
    OpenStatusDot.ZIndex = 202

    local OpenDotCorner = Instance.new("UICorner")
    OpenDotCorner.CornerRadius = UDim.new(1, 0)
    OpenDotCorner.Parent = OpenStatusDot

    local OpenDotStroke = Instance.new("UIStroke")
    OpenDotStroke.Color = Theme.Background
    OpenDotStroke.Thickness = 2
    OpenDotStroke.Parent = OpenStatusDot
end

-- Main Window Frame
local DefaultW, DefaultH = 740, 455
local MinW, MinH = 540, 330
local MaxW, MaxH = 980, 620

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Theme.Background
MainFrame.BackgroundTransparency = Config.UITransparency
MainFrame.BorderSizePixel = 0
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
MainFrame.Size = UDim2.new(0, DefaultW, 0, DefaultH)
MainFrame.ClipsDescendants = true
MainFrame.Visible = true
MainFrame.Active = true
MainFrame.ZIndex = 100
_tblInsert(ThemeElements.MainBg, MainFrame)

-- Responsive Cross-Platform UIScale (Auto-fits Phone Portrait/Landscape, Tablet & Desktop)
local MainScale = Instance.new("UIScale")
MainScale.Parent = MainFrame

local function GetResponsiveBaseScale()
    local vp = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
    local margin = IsTouchDevice and 16 or 24
    local scaleX = (vp.X - margin) / DefaultW
    local scaleY = (vp.Y - margin) / DefaultH
    local minFit = _mathMin(scaleX, scaleY)
    if minFit < 1 then
        return _mathClamp(minFit, 0.44, 0.98)
    end
    return 1
end

local BaseScale = GetResponsiveBaseScale()
MainScale.Scale = BaseScale

do
    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 14)
    MainCorner.Parent = MainFrame

    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = Theme.Stroke
    MainStroke.Thickness = 1.8
    MainStroke.Transparency = 0.15
    MainStroke.Parent = MainFrame
    _tblInsert(ThemeElements.Stroke, MainStroke)
end

-- Window Visibility Controller
local isWindowOpen = true
local isMinimized = false

local function SetWindowVisible(state)
    isWindowOpen = state
    BaseScale = GetResponsiveBaseScale()
    if state then
        MainFrame.Visible = true
        MainScale.Scale = BaseScale * 0.94
        Tween(MainScale, SmoothInfo, {Scale = BaseScale})
        Tween(OpenButton, FastInfo, {Size = UDim2.new(0, OpenBtnSize, 0, OpenBtnSize)})
        OpenStatusDot.BackgroundColor3 = Theme.AccentLight
        if Config.UIBlur and not isMinimized then
            BlurEffect.Enabled = true
            BlurEffect.Size = 12
        end
    else
        Tween(MainScale, FastInfo, {Scale = BaseScale * 0.94})
        Tween(OpenButton, FastInfo, {Size = UDim2.new(0, OpenBtnSize - 6, 0, OpenBtnSize - 6)})
        OpenStatusDot.BackgroundColor3 = Theme.DangerHover
        if Config.UIBlur then
            BlurEffect.Enabled = false
        end
        task.delay(0.1, function()
            if not isWindowOpen then
                MainFrame.Visible = false
            end
        end)
    end
end

MakeDraggable(OpenButton, OpenButton, function()
    SetWindowVisible(not isWindowOpen)
end, true)

-- Top Header Bar
local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Parent = MainFrame
TopBar.BackgroundColor3 = Theme.Sidebar
TopBar.BackgroundTransparency = Config.UITransparency * 0.85
TopBar.BorderSizePixel = 0
TopBar.Size = UDim2.new(1, 0, 0, 56)
TopBar.Active = true
_tblInsert(ThemeElements.SubBg, TopBar)

local TopFix = Instance.new("Frame")
local TopDivider = Instance.new("Frame")
local HeaderLogo = Instance.new("ImageLabel")
do
    local TopCorner = Instance.new("UICorner")
    TopCorner.CornerRadius = UDim.new(0, 14)
    TopCorner.Parent = TopBar

    TopFix.Parent = TopBar
    TopFix.BackgroundColor3 = Theme.Sidebar
    TopFix.BackgroundTransparency = Config.UITransparency * 0.85
    TopFix.BorderSizePixel = 0
    TopFix.Position = UDim2.new(0, 0, 1, -14)
    TopFix.Size = UDim2.new(1, 0, 0, 14)
    _tblInsert(ThemeElements.SubBg, TopFix)

    TopDivider.Parent = TopBar
    TopDivider.BackgroundColor3 = Theme.Stroke
    TopDivider.BackgroundTransparency = 0.55
    TopDivider.BorderSizePixel = 0
    TopDivider.Position = UDim2.new(0, 0, 1, -1)
    TopDivider.Size = UDim2.new(1, 0, 0, 1)

    MakeDraggable(TopBar, MainFrame, nil, false)

    HeaderLogo.Parent = TopBar
    HeaderLogo.BackgroundColor3 = Theme.CardBg
    HeaderLogo.Position = UDim2.new(0, 14, 0.5, -19)
    HeaderLogo.Size = UDim2.new(0, 38, 0, 38)
    HeaderLogo.Image = DefaultLogo
    _tblInsert(ThemeElements.CardBg, HeaderLogo)

    local HeaderLogoCorner = Instance.new("UICorner")
    HeaderLogoCorner.CornerRadius = UDim.new(1, 0)
    HeaderLogoCorner.Parent = HeaderLogo

    local HeaderLogoStroke = Instance.new("UIStroke")
    HeaderLogoStroke.Color = Theme.AccentLight
    HeaderLogoStroke.Thickness = 1.5
    HeaderLogoStroke.Parent = HeaderLogo
end

-- Asynchronous Custom Logo Loader
task.spawn(function()
    pcall(function()
        if _getcustomasset and _writefile and _isfile then
            local fileName = "ProScript_Logo_V4.png"
            if not _isfile(fileName) then
                _writefile(fileName, game:HttpGet(LogoUrl))
            end
            local customId = _getcustomasset(fileName)
            if customId then
                OpenLogo.Image = customId
                HeaderLogo.Image = customId
            end
        end
    end)
end)

-- Header Title & Clickable Credit Subtitle
local TitleLabel = Instance.new("TextLabel")
TitleLabel.Parent = TopBar
TitleLabel.BackgroundTransparency = 1
TitleLabel.Position = UDim2.new(0, 62, 0, 8)
TitleLabel.Size = UDim2.new(1, -165, 0, 22)
TitleLabel.Font = Typography.FontHeading
TitleLabel.Text = "เรื่องโปร Hub | ProScript V8"
TitleLabel.TextColor3 = Theme.TextPrimary
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
RegisterText(TitleLabel, Typography.TitleSize)
_tblInsert(ThemeElements.TextPrimary, TitleLabel)

local CreditButton = Instance.new("TextButton")
CreditButton.Parent = TopBar
CreditButton.BackgroundTransparency = 1
CreditButton.Position = UDim2.new(0, 62, 0, 30)
CreditButton.Size = UDim2.new(1, -165, 0, 18)
CreditButton.Font = Typography.FontMedium
CreditButton.Text = "ช่องนี้เรื่องโปร | ดิสคอร์ด: https://discord.gg/gZpkSgmR8"
CreditButton.TextColor3 = Theme.AccentLight
CreditButton.TextXAlignment = Enum.TextXAlignment.Left
RegisterText(CreditButton, Typography.SubTitleSize)
_tblInsert(ThemeElements.AccentText, CreditButton)

CreditButton.MouseButton1Click:Connect(function()
    pcall(function()
        if _setclipboard then
            _setclipboard("https://discord.gg/gZpkSgmR8")
            CreditButton.Text = "คัดลอกลิงก์ดิสคอร์ดเรียบร้อยแล้ว!"
            task.wait(1.5)
            CreditButton.Text = "ช่องนี้เรื่องโปร | ดิสคอร์ด: https://discord.gg/gZpkSgmR8"
        end
    end)
end)

-- Vector Collapse/Minimize Tab Button (Larger hit area for Mobile)
local MinimizeButton = Instance.new("TextButton")
MinimizeButton.Name = "MinimizeButton"
MinimizeButton.Parent = TopBar
MinimizeButton.BackgroundColor3 = Theme.CardBg
MinimizeButton.BackgroundTransparency = 0.1
MinimizeButton.Position = UDim2.new(1, -96, 0.5, -18)
MinimizeButton.Size = UDim2.new(0, 36, 0, 36)
MinimizeButton.AutoButtonColor = false
MinimizeButton.Text = ""
_tblInsert(ThemeElements.CardBg, MinimizeButton)

local MinBarV = Instance.new("Frame")
local CloseButton = Instance.new("TextButton")
do
    local MinCorner = Instance.new("UICorner")
    MinCorner.CornerRadius = UDim.new(0, 9)
    MinCorner.Parent = MinimizeButton

    local MinStroke = Instance.new("UIStroke")
    MinStroke.Color = Theme.Stroke
    MinStroke.Thickness = 1.2
    MinStroke.Transparency = 0.25
    MinStroke.Parent = MinimizeButton
    _tblInsert(ThemeElements.Stroke, MinStroke)

    local MinBarH = Instance.new("Frame")
    MinBarH.Parent = MinimizeButton
    MinBarH.AnchorPoint = Vector2.new(0.5, 0.5)
    MinBarH.BackgroundColor3 = Theme.TextPrimary
    MinBarH.BorderSizePixel = 0
    MinBarH.Position = UDim2.new(0.5, 0, 0.5, 0)
    MinBarH.Size = UDim2.new(0, 14, 0, 2.5)

    MinBarV.Parent = MinimizeButton
    MinBarV.AnchorPoint = Vector2.new(0.5, 0.5)
    MinBarV.BackgroundColor3 = Theme.TextPrimary
    MinBarV.BorderSizePixel = 0
    MinBarV.Position = UDim2.new(0.5, 0, 0.5, 0)
    MinBarV.Size = UDim2.new(0, 2.5, 0, 0)
    MinBarV.Visible = false

    CloseButton.Name = "CloseButton"
    CloseButton.Parent = TopBar
    CloseButton.BackgroundColor3 = Theme.DangerBg
    CloseButton.BackgroundTransparency = 0.08
    CloseButton.Position = UDim2.new(1, -50, 0.5, -18)
    CloseButton.Size = UDim2.new(0, 36, 0, 36)
    CloseButton.AutoButtonColor = false
    CloseButton.Text = ""

    local CloseCorner = Instance.new("UICorner")
    CloseCorner.CornerRadius = UDim.new(0, 9)
    CloseCorner.Parent = CloseButton

    local CloseStroke = Instance.new("UIStroke")
    CloseStroke.Color = Theme.DangerStroke
    CloseStroke.Thickness = 1.3
    CloseStroke.Transparency = 0.15
    CloseStroke.Parent = CloseButton

    local XLine1 = Instance.new("Frame")
    XLine1.Parent = CloseButton
    XLine1.AnchorPoint = Vector2.new(0.5, 0.5)
    XLine1.BackgroundColor3 = Theme.DangerIcon
    XLine1.BorderSizePixel = 0
    XLine1.Position = UDim2.new(0.5, 0, 0.5, 0)
    XLine1.Size = UDim2.new(0, 16, 0, 2.5)
    XLine1.Rotation = 45

    local XLine2 = Instance.new("Frame")
    XLine2.Parent = CloseButton
    XLine2.AnchorPoint = Vector2.new(0.5, 0.5)
    XLine2.BackgroundColor3 = Theme.DangerIcon
    XLine2.BorderSizePixel = 0
    XLine2.Position = UDim2.new(0.5, 0, 0.5, 0)
    XLine2.Size = UDim2.new(0, 16, 0, 2.5)
    XLine2.Rotation = -45
end

-- Body Container
local BodyFrame = Instance.new("Frame")
BodyFrame.Name = "BodyFrame"
BodyFrame.Parent = MainFrame
BodyFrame.BackgroundTransparency = 1
BodyFrame.Position = UDim2.new(0, 0, 0, 56)
BodyFrame.Size = UDim2.new(1, 0, 1, -56)

-- Bottom-Right Corner Vector Resize Handle (Larger touch hit area on mobile)
local ResizeHandle = Instance.new("TextButton")
ResizeHandle.Name = "ResizeHandle"
ResizeHandle.Parent = MainFrame
ResizeHandle.BackgroundTransparency = 1
ResizeHandle.Position = UDim2.new(1, -28, 1, -28)
ResizeHandle.Size = UDim2.new(0, 28, 0, 28)
ResizeHandle.AutoButtonColor = false
ResizeHandle.Text = ""
ResizeHandle.ZIndex = 115

do
    local ResizeGrip1 = Instance.new("Frame")
    ResizeGrip1.Parent = ResizeHandle
    ResizeGrip1.AnchorPoint = Vector2.new(0.5, 0.5)
    ResizeGrip1.BackgroundColor3 = Theme.AccentLight
    ResizeGrip1.BorderSizePixel = 0
    ResizeGrip1.Position = UDim2.new(0.6, 0, 0.6, 0)
    ResizeGrip1.Rotation = -45
    ResizeGrip1.Size = UDim2.new(0, 13, 0, 2)

    local ResizeGrip2 = Instance.new("Frame")
    ResizeGrip2.Parent = ResizeHandle
    ResizeGrip2.AnchorPoint = Vector2.new(0.5, 0.5)
    ResizeGrip2.BackgroundColor3 = Theme.AccentLight
    ResizeGrip2.BorderSizePixel = 0
    ResizeGrip2.Position = UDim2.new(0.75, 0, 0.75, 0)
    ResizeGrip2.Rotation = -45
    ResizeGrip2.Size = UDim2.new(0, 7, 0, 2)
end

-- Minimize & Close Logic
local savedSize = UDim2.new(0, DefaultW, 0, DefaultH)

MinimizeButton.MouseButton1Click:Connect(function()
    isMinimized = not isMinimized
    if isMinimized then
        savedSize = MainFrame.Size
        BodyFrame.Visible = false
        ResizeHandle.Visible = false
        TopDivider.Visible = false
        TopFix.Visible = false
        MinBarV.Visible = true
        Tween(MinBarV, FastInfo, {Size = UDim2.new(0, 2.5, 0, 14)})
        Tween(MainFrame, SmoothInfo, {Size = UDim2.new(0, savedSize.X.Offset, 0, 56)})
        if Config.UIBlur then
            BlurEffect.Enabled = false
        end
    else
        Tween(MinBarV, FastInfo, {Size = UDim2.new(0, 2.5, 0, 0)})
        task.delay(0.1, function()
            if not isMinimized then MinBarV.Visible = false end
        end)
        TopDivider.Visible = true
        TopFix.Visible = true
        Tween(MainFrame, SmoothInfo, {Size = savedSize})
        if Config.UIBlur then
            BlurEffect.Enabled = true
            BlurEffect.Size = 12
        end
        task.delay(0.1, function()
            if not isMinimized then
                BodyFrame.Visible = true
                ResizeHandle.Visible = true
            end
        end)
    end
end)

CloseButton.MouseButton1Click:Connect(function()
    SetWindowVisible(false)
end)

-- Sidebar Navigation
local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Parent = BodyFrame
Sidebar.BackgroundColor3 = Theme.Sidebar
Sidebar.BackgroundTransparency = Config.UITransparency * 0.85
Sidebar.BorderSizePixel = 0
Sidebar.Position = UDim2.new(0, 10, 0, 10)
Sidebar.Size = UDim2.new(0, 176, 1, -20)
_tblInsert(ThemeElements.SubBg, Sidebar)

local SidebarScroll = Instance.new("ScrollingFrame")
do
    local SidebarCorner = Instance.new("UICorner")
    SidebarCorner.CornerRadius = UDim.new(0, 11)
    SidebarCorner.Parent = Sidebar

    local SidebarStroke = Instance.new("UIStroke")
    SidebarStroke.Color = Theme.Stroke
    SidebarStroke.Thickness = 1.1
    SidebarStroke.Transparency = 0.3
    SidebarStroke.Parent = Sidebar
    _tblInsert(ThemeElements.Stroke, SidebarStroke)

    SidebarScroll.Parent = Sidebar
    SidebarScroll.Active = true
    SidebarScroll.BackgroundTransparency = 1
    SidebarScroll.BorderSizePixel = 0
    SidebarScroll.Position = UDim2.new(0, 8, 0, 8)
    SidebarScroll.Size = UDim2.new(1, -16, 1, -68)
    SidebarScroll.CanvasSize = UDim2.new(0, 0, 0, 240)
    SidebarScroll.ScrollBarThickness = IsTouchDevice and 3 or 2
    SidebarScroll.ScrollBarImageColor3 = Theme.AccentLight
    SidebarScroll.ScrollingDirection = Enum.ScrollingDirection.Y
    SidebarScroll.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable

    local SidebarLayout = Instance.new("UIListLayout")
    SidebarLayout.Parent = SidebarScroll
    SidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
    SidebarLayout.Padding = UDim.new(0, 6)

    TrackConnection(SidebarLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        SidebarScroll.CanvasSize = UDim2.new(0, 0, 0, SidebarLayout.AbsoluteContentSize.Y + 12)
    end))
end

-- Bottom Player Profile Card
local ProfileFrame = Instance.new("Frame")
do
    ProfileFrame.Parent = Sidebar
    ProfileFrame.BackgroundColor3 = Theme.CardBg
    ProfileFrame.BackgroundTransparency = Config.UITransparency * 0.65
    ProfileFrame.Position = UDim2.new(0, 8, 1, -54)
    ProfileFrame.Size = UDim2.new(1, -16, 0, 46)
    _tblInsert(ThemeElements.CardBg, ProfileFrame)

    local ProfileCorner = Instance.new("UICorner")
    ProfileCorner.CornerRadius = UDim.new(0, 9)
    ProfileCorner.Parent = ProfileFrame

    local ProfileStroke = Instance.new("UIStroke")
    ProfileStroke.Color = Theme.CardStroke
    ProfileStroke.Thickness = 1
    ProfileStroke.Transparency = 0.35
    ProfileStroke.Parent = ProfileFrame
    _tblInsert(ThemeElements.CardStroke, ProfileStroke)

    local AvatarIcon = Instance.new("ImageLabel")
    AvatarIcon.Parent = ProfileFrame
    AvatarIcon.BackgroundColor3 = Theme.Background
    AvatarIcon.Position = UDim2.new(0, 7, 0.5, -16)
    AvatarIcon.Size = UDim2.new(0, 32, 0, 32)
    AvatarIcon.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150"

    local AvatarCorner = Instance.new("UICorner")
    AvatarCorner.CornerRadius = UDim.new(1, 0)
    AvatarCorner.Parent = AvatarIcon
end

local ProfileName = Instance.new("TextLabel")
ProfileName.Parent = ProfileFrame
ProfileName.BackgroundTransparency = 1
ProfileName.Position = UDim2.new(0, 46, 0, 6)
ProfileName.Size = UDim2.new(1, -52, 0, 17)
ProfileName.Font = Typography.FontBold
ProfileName.Text = Config.HideNameAdmin and (Config.SpoofedName .. "***") or (_strSub(LocalPlayer.Name, 1, 5) .. "***")
ProfileName.TextColor3 = Theme.TextPrimary
ProfileName.TextXAlignment = Enum.TextXAlignment.Left
RegisterText(ProfileName, Typography.ProfileTitle)
_tblInsert(ThemeElements.TextPrimary, ProfileName)

local ProfileStatus = Instance.new("TextLabel")
ProfileStatus.Parent = ProfileFrame
ProfileStatus.BackgroundTransparency = 1
ProfileStatus.Position = UDim2.new(0, 46, 0, 23)
ProfileStatus.Size = UDim2.new(1, -52, 0, 16)
ProfileStatus.Font = Typography.FontMedium
ProfileStatus.Text = IsTouchDevice and "Mobile + PC ลื่นๆ" or "PC + Mobile ลื่นๆ"
ProfileStatus.TextColor3 = Theme.AccentLight
ProfileStatus.TextXAlignment = Enum.TextXAlignment.Left
RegisterText(ProfileStatus, Typography.ProfileSub)
_tblInsert(ThemeElements.AccentText, ProfileStatus)

-- Pages Holder
local PagesHolder = Instance.new("Frame")
PagesHolder.Name = "PagesHolder"
PagesHolder.Parent = BodyFrame
PagesHolder.BackgroundTransparency = 1
PagesHolder.Position = UDim2.new(0, 196, 0, 10)
PagesHolder.Size = UDim2.new(1, -206, 1, -20)

local function CreateCategoryTab(tabName, orderIndex, leftHeaderTitle, rightHeaderTitle)
    local TabButton = Instance.new("TextButton")
    TabButton.Name = tabName .. "Tab"
    TabButton.Parent = SidebarScroll
    TabButton.BackgroundColor3 = Theme.CardBg
    TabButton.BackgroundTransparency = Config.UITransparency * 0.65
    TabButton.BorderSizePixel = 0
    TabButton.Size = UDim2.new(1, 0, 0, 44)
    TabButton.AutoButtonColor = false
    TabButton.Text = ""
    TabButton.LayoutOrder = orderIndex

    local TabCorner = Instance.new("UICorner")
    TabCorner.CornerRadius = UDim.new(0, 8)
    TabCorner.Parent = TabButton

    local IndicatorPill = Instance.new("Frame")
    IndicatorPill.Parent = TabButton
    IndicatorPill.AnchorPoint = Vector2.new(0, 0.5)
    IndicatorPill.BackgroundColor3 = Theme.TextSecondary
    IndicatorPill.Position = UDim2.new(0, 10, 0.5, 0)
    IndicatorPill.Size = UDim2.new(0, 4, 0, 14)

    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(1, 0)
    PillCorner.Parent = IndicatorPill

    local TabLabel = Instance.new("TextLabel")
    TabLabel.Parent = TabButton
    TabLabel.BackgroundTransparency = 1
    TabLabel.Position = UDim2.new(0, 22, 0, 0)
    TabLabel.Size = UDim2.new(1, -28, 1, 0)
    TabLabel.Font = Typography.FontBold
    TabLabel.Text = tabName
    TabLabel.TextColor3 = Theme.TextSecondary
    TabLabel.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(TabLabel, Typography.TabText)

    local PageFrame = Instance.new("Frame")
    PageFrame.Name = tabName .. "Page"
    PageFrame.Parent = PagesHolder
    PageFrame.BackgroundTransparency = 1
    PageFrame.Size = UDim2.new(1, 0, 1, 0)
    PageFrame.Visible = false

    local function BuildColumn(headerText, posScale, sizeScale)
        local ColBox = Instance.new("Frame")
        ColBox.Parent = PageFrame
        ColBox.BackgroundColor3 = Theme.ColumnBg
        ColBox.BackgroundTransparency = Config.UITransparency * 0.85
        ColBox.Position = posScale
        ColBox.Size = sizeScale
        _tblInsert(ThemeElements.SubBg, ColBox)

        local ColCorner = Instance.new("UICorner")
        ColCorner.CornerRadius = UDim.new(0, 11)
        ColCorner.Parent = ColBox

        local ColStroke = Instance.new("UIStroke")
        ColStroke.Color = Theme.Stroke
        ColStroke.Thickness = 1.1
        ColStroke.Transparency = 0.3
        ColStroke.Parent = ColBox
        _tblInsert(ThemeElements.Stroke, ColStroke)

        local HeaderLbl = Instance.new("TextLabel")
        HeaderLbl.Parent = ColBox
        HeaderLbl.BackgroundTransparency = 1
        HeaderLbl.Position = UDim2.new(0, 14, 0, 9)
        HeaderLbl.Size = UDim2.new(1, -28, 0, 22)
        HeaderLbl.Font = Typography.FontHeading
        HeaderLbl.Text = headerText
        HeaderLbl.TextColor3 = Theme.AccentLight
        HeaderLbl.TextXAlignment = Enum.TextXAlignment.Left
        RegisterText(HeaderLbl, Typography.SectionHeader)
        _tblInsert(ThemeElements.AccentText, HeaderLbl)

        local HeaderLine = Instance.new("Frame")
        HeaderLine.Parent = ColBox
        HeaderLine.BackgroundColor3 = Theme.Stroke
        HeaderLine.BackgroundTransparency = 0.55
        HeaderLine.BorderSizePixel = 0
        HeaderLine.Position = UDim2.new(0, 12, 0, 34)
        HeaderLine.Size = UDim2.new(1, -24, 0, 1)

        local Scroll = Instance.new("ScrollingFrame")
        Scroll.Parent = ColBox
        Scroll.Active = true
        Scroll.BackgroundTransparency = 1
        Scroll.BorderSizePixel = 0
        Scroll.Position = UDim2.new(0, 8, 0, 40)
        Scroll.Size = UDim2.new(1, -16, 1, -48)
        Scroll.CanvasSize = UDim2.new(0, 0, 0, 340)
        Scroll.ScrollBarThickness = IsTouchDevice and 4 or 2
        Scroll.ScrollBarImageColor3 = Theme.AccentLight
        Scroll.ScrollingDirection = Enum.ScrollingDirection.Y
        Scroll.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable

        local List = Instance.new("UIListLayout")
        List.Parent = Scroll
        List.SortOrder = Enum.SortOrder.LayoutOrder
        List.Padding = UDim.new(0, 7)

        TrackConnection(List:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            Scroll.CanvasSize = UDim2.new(0, 0, 0, List.AbsoluteContentSize.Y + 14)
        end))

        return Scroll
    end

    local LeftColumn = BuildColumn(leftHeaderTitle, UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -5, 1, 0))
    local RightColumn = BuildColumn(rightHeaderTitle, UDim2.new(0.5, 5, 0, 0), UDim2.new(0.5, -5, 1, 0))

    local tabEntry = {
        Index = orderIndex,
        Button = TabButton,
        Label = TabLabel,
        Pill = IndicatorPill,
        Page = PageFrame,
        Left = LeftColumn,
        Right = RightColumn
    }
    _tblInsert(AllTabs, tabEntry)

    TabButton.MouseButton1Click:Connect(function()
        ActiveTabIndex = orderIndex
        for _, item in ipairs(AllTabs) do
            item.Page.Visible = false
            item.Button.BackgroundColor3 = Theme.CardBg
            item.Label.TextColor3 = Theme.TextSecondary
            item.Pill.BackgroundColor3 = Theme.TextSecondary
            item.Pill.Size = UDim2.new(0, 4, 0, 14)
        end
        PageFrame.Visible = true
        TabButton.BackgroundColor3 = Theme.AccentDark
        TabLabel.TextColor3 = Theme.Background
        IndicatorPill.BackgroundColor3 = Theme.Background
        IndicatorPill.Size = UDim2.new(0, 4, 0, 22)
    end)

    return tabEntry
end

-- UI Component: Clean Toggle Card (Full-card tap friendly on Mobile + Switch button)
local function CreateToggle(parentScroll, titleText, descText, defaultState, callback)
    local Card = Instance.new("Frame")
    Card.Parent = parentScroll
    Card.BackgroundColor3 = Theme.CardBg
    Card.BackgroundTransparency = Config.UITransparency * 0.65
    Card.Size = UDim2.new(1, 0, 0, 64)
    _tblInsert(ThemeElements.CardBg, Card)

    local CardCorner = Instance.new("UICorner")
    CardCorner.CornerRadius = UDim.new(0, 8)
    CardCorner.Parent = Card

    local CardStroke = Instance.new("UIStroke")
    CardStroke.Color = Theme.CardStroke
    CardStroke.Thickness = 1
    CardStroke.Transparency = 0.4
    CardStroke.Parent = Card
    _tblInsert(ThemeElements.CardStroke, CardStroke)

    local Title = Instance.new("TextLabel")
    Title.Parent = Card
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 12, 0, 6)
    Title.Size = UDim2.new(1, -68, 0, 20)
    Title.Font = Typography.FontBold
    Title.Text = titleText
    Title.TextColor3 = Theme.TextPrimary
    Title.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(Title, Typography.ItemTitle)
    _tblInsert(ThemeElements.TextPrimary, Title)

    local Desc = Instance.new("TextLabel")
    Desc.Parent = Card
    Desc.BackgroundTransparency = 1
    Desc.Position = UDim2.new(0, 12, 0, 27)
    Desc.Size = UDim2.new(1, -68, 0, 32)
    Desc.Font = Typography.FontMedium
    Desc.Text = descText
    Desc.TextColor3 = Theme.TextSecondary
    Desc.TextWrapped = true
    Desc.TextXAlignment = Enum.TextXAlignment.Left
    Desc.TextYAlignment = Enum.TextYAlignment.Top
    RegisterText(Desc, Typography.ItemDesc)
    _tblInsert(ThemeElements.TextSecondary, Desc)

    local SwitchBtn = Instance.new("TextButton")
    SwitchBtn.Parent = Card
    SwitchBtn.BackgroundColor3 = defaultState and Theme.AccentDark or Theme.Sidebar
    SwitchBtn.Position = UDim2.new(1, -54, 0.5, -13)
    SwitchBtn.Size = UDim2.new(0, 44, 0, 26)
    SwitchBtn.AutoButtonColor = false
    SwitchBtn.Text = ""

    local SwitchCorner = Instance.new("UICorner")
    SwitchCorner.CornerRadius = UDim.new(1, 0)
    SwitchCorner.Parent = SwitchBtn

    local SwitchStroke = Instance.new("UIStroke")
    SwitchStroke.Color = defaultState and Theme.AccentLight or Theme.Stroke
    SwitchStroke.Thickness = 1
    SwitchStroke.Transparency = 0.35
    SwitchStroke.Parent = SwitchBtn

    local Circle = Instance.new("Frame")
    Circle.Parent = SwitchBtn
    Circle.BackgroundColor3 = defaultState and Theme.Background or Theme.TextSecondary
    Circle.Position = defaultState and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)
    Circle.Size = UDim2.new(0, 20, 0, 20)

    local CircleCorner = Instance.new("UICorner")
    CircleCorner.CornerRadius = UDim.new(1, 0)
    CircleCorner.Parent = Circle

    local toggled = defaultState or false
    local function RefreshVisual()
        local targetPos = toggled and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)
        local targetBg = toggled and Theme.AccentDark or Theme.Sidebar
        local targetCircle = toggled and Theme.Background or Theme.TextSecondary
        local targetStroke = toggled and Theme.AccentLight or Theme.Stroke
        SwitchBtn.BackgroundColor3 = targetBg
        SwitchStroke.Color = targetStroke
        Tween(Circle, FastInfo, {Position = targetPos})
        Circle.BackgroundColor3 = targetCircle
    end

    _tblInsert(ThemeElements.Toggles, {
        Refresh = RefreshVisual,
        SetState = function(val)
            toggled = val
            RefreshVisual()
        end
    })

    SwitchBtn.MouseButton1Click:Connect(function()
        toggled = not toggled
        RefreshVisual()
        if callback then
            callback(toggled)
        end
    end)
end

-- UI Component: Direct Smooth Slider Card (Larger touch target on Mobile)
local function CreateSlider(parentScroll, titleText, minVal, maxVal, defaultVal, callback)
    local Card = Instance.new("Frame")
    Card.Parent = parentScroll
    Card.BackgroundColor3 = Theme.CardBg
    Card.BackgroundTransparency = Config.UITransparency * 0.65
    Card.Size = UDim2.new(1, 0, 0, 60)
    _tblInsert(ThemeElements.CardBg, Card)

    local CardCorner = Instance.new("UICorner")
    CardCorner.CornerRadius = UDim.new(0, 8)
    CardCorner.Parent = Card

    local CardStroke = Instance.new("UIStroke")
    CardStroke.Color = Theme.CardStroke
    CardStroke.Thickness = 1
    CardStroke.Transparency = 0.4
    CardStroke.Parent = Card
    _tblInsert(ThemeElements.CardStroke, CardStroke)

    local Title = Instance.new("TextLabel")
    Title.Parent = Card
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 12, 0, 7)
    Title.Size = UDim2.new(0.68, 0, 0, 20)
    Title.Font = Typography.FontBold
    Title.Text = titleText
    Title.TextColor3 = Theme.TextPrimary
    Title.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(Title, Typography.ItemTitle)
    _tblInsert(ThemeElements.TextPrimary, Title)

    local ValueLbl = Instance.new("TextLabel")
    ValueLbl.Parent = Card
    ValueLbl.BackgroundTransparency = 1
    ValueLbl.Position = UDim2.new(0.68, 0, 0, 7)
    ValueLbl.Size = UDim2.new(0.32, -12, 0, 20)
    ValueLbl.Font = Typography.FontHeading
    ValueLbl.Text = tostring(defaultVal)
    ValueLbl.TextColor3 = Theme.AccentLight
    ValueLbl.TextXAlignment = Enum.TextXAlignment.Right
    RegisterText(ValueLbl, Typography.ItemTitle)
    _tblInsert(ThemeElements.AccentText, ValueLbl)

    -- Invisible expanded touch hit-box for effortless finger sliding on mobile
    local HitArea = Instance.new("TextButton")
    HitArea.Parent = Card
    HitArea.BackgroundTransparency = 1
    HitArea.Position = UDim2.new(0, 10, 0, 28)
    HitArea.Size = UDim2.new(1, -20, 0, 26)
    HitArea.AutoButtonColor = false
    HitArea.Text = ""

    local SliderTrack = Instance.new("Frame")
    SliderTrack.Parent = HitArea
    SliderTrack.AnchorPoint = Vector2.new(0, 0.5)
    SliderTrack.BackgroundColor3 = Theme.Sidebar
    SliderTrack.Position = UDim2.new(0, 2, 0.5, 0)
    SliderTrack.Size = UDim2.new(1, -4, 0, 8)

    local BarCorner = Instance.new("UICorner")
    BarCorner.CornerRadius = UDim.new(1, 0)
    BarCorner.Parent = SliderTrack

    local startPercent = _mathClamp((defaultVal - minVal) / (maxVal - minVal), 0, 1)

    local Fill = Instance.new("Frame")
    Fill.Parent = SliderTrack
    Fill.BackgroundColor3 = Theme.AccentDark
    Fill.Size = UDim2.new(startPercent, 0, 1, 0)

    local FillCorner = Instance.new("UICorner")
    FillCorner.CornerRadius = UDim.new(1, 0)
    FillCorner.Parent = Fill

    local Knob = Instance.new("Frame")
    Knob.Parent = SliderTrack
    Knob.BackgroundColor3 = Theme.AccentLight
    Knob.Position = UDim2.new(startPercent, -8, 0.5, -8)
    Knob.Size = UDim2.new(0, 16, 0, 16)

    local KnobCorner = Instance.new("UICorner")
    KnobCorner.CornerRadius = UDim.new(1, 0)
    KnobCorner.Parent = Knob

    _tblInsert(ThemeElements.Sliders, {
        Refresh = function()
            SliderTrack.BackgroundColor3 = Theme.Sidebar
            Fill.BackgroundColor3 = Theme.AccentDark
            Knob.BackgroundColor3 = Theme.AccentLight
        end
    })

    local isSliding = false
    local function UpdateFromInput(input)
        local barPos = SliderTrack.AbsolutePosition.X
        local barSize = SliderTrack.AbsoluteSize.X
        if barSize <= 0 then return end
        local ratio = _mathClamp((input.Position.X - barPos) / barSize, 0, 1)
        local currentVal = _mathFloor(minVal + (maxVal - minVal) * ratio + 0.5)
        ValueLbl.Text = tostring(currentVal)
        Fill.Size = UDim2.new(ratio, 0, 1, 0)
        Knob.Position = UDim2.new(ratio, -8, 0.5, -8)
        if callback then
            callback(currentVal)
        end
    end

    TrackConnection(HitArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isSliding = true
            parentScroll.ScrollingEnabled = false
            UpdateFromInput(input)
        end
    end))

    TrackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if isSliding then
                isSliding = false
                parentScroll.ScrollingEnabled = true
            end
        end
    end))

    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if isSliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            UpdateFromInput(input)
        end
    end))
end

-- UI Component: Dual Option Selector
local function CreateSelector(parentScroll, titleText, optionA, optionB, defaultOption, callback)
    local Card = Instance.new("Frame")
    Card.Parent = parentScroll
    Card.BackgroundColor3 = Theme.CardBg
    Card.BackgroundTransparency = Config.UITransparency * 0.65
    Card.Size = UDim2.new(1, 0, 0, 66)
    _tblInsert(ThemeElements.CardBg, Card)

    local CardCorner = Instance.new("UICorner")
    CardCorner.CornerRadius = UDim.new(0, 8)
    CardCorner.Parent = Card

    local CardStroke = Instance.new("UIStroke")
    CardStroke.Color = Theme.CardStroke
    CardStroke.Thickness = 1
    CardStroke.Transparency = 0.4
    CardStroke.Parent = Card
    _tblInsert(ThemeElements.CardStroke, CardStroke)

    local Title = Instance.new("TextLabel")
    Title.Parent = Card
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 12, 0, 6)
    Title.Size = UDim2.new(1, -24, 0, 20)
    Title.Font = Typography.FontBold
    Title.Text = titleText
    Title.TextColor3 = Theme.TextPrimary
    Title.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(Title, Typography.ItemTitle)
    _tblInsert(ThemeElements.TextPrimary, Title)

    local Holder = Instance.new("Frame")
    Holder.Parent = Card
    Holder.BackgroundColor3 = Theme.Sidebar
    Holder.Position = UDim2.new(0, 12, 0, 30)
    Holder.Size = UDim2.new(1, -24, 0, 28)

    local HolderCorner = Instance.new("UICorner")
    HolderCorner.CornerRadius = UDim.new(0, 6)
    HolderCorner.Parent = Holder

    local selectedOpt = (defaultOption == optionB) and optionB or optionA

    local BtnA = Instance.new("TextButton")
    BtnA.Parent = Holder
    BtnA.BackgroundColor3 = (selectedOpt == optionA) and Theme.AccentDark or Theme.Sidebar
    BtnA.Size = UDim2.new(0.5, 0, 1, 0)
    BtnA.AutoButtonColor = false
    BtnA.Font = Typography.FontBold
    BtnA.Text = optionA
    BtnA.TextColor3 = (selectedOpt == optionA) and Theme.Background or Theme.TextSecondary
    RegisterText(BtnA, Typography.ControlText)

    local CornerA = Instance.new("UICorner")
    CornerA.CornerRadius = UDim.new(0, 6)
    CornerA.Parent = BtnA

    local BtnB = Instance.new("TextButton")
    BtnB.Parent = Holder
    BtnB.BackgroundColor3 = (selectedOpt == optionB) and Theme.AccentDark or Theme.Sidebar
    BtnB.Position = UDim2.new(0.5, 0, 0, 0)
    BtnB.Size = UDim2.new(0.5, 0, 1, 0)
    BtnB.AutoButtonColor = false
    BtnB.Font = Typography.FontBold
    BtnB.Text = optionB
    BtnB.TextColor3 = (selectedOpt == optionB) and Theme.Background or Theme.TextSecondary
    RegisterText(BtnB, Typography.ControlText)

    local CornerB = Instance.new("UICorner")
    CornerB.CornerRadius = UDim.new(0, 6)
    CornerB.Parent = BtnB

    local function RefreshSelector()
        Holder.BackgroundColor3 = Theme.Sidebar
        if selectedOpt == optionA then
            BtnA.BackgroundColor3 = Theme.AccentDark
            BtnA.TextColor3 = Theme.Background
            BtnB.BackgroundColor3 = Theme.Sidebar
            BtnB.TextColor3 = Theme.TextSecondary
        else
            BtnB.BackgroundColor3 = Theme.AccentDark
            BtnB.TextColor3 = Theme.Background
            BtnA.BackgroundColor3 = Theme.Sidebar
            BtnA.TextColor3 = Theme.TextSecondary
        end
    end

    _tblInsert(ThemeElements.Selectors, {Refresh = RefreshSelector})

    BtnA.MouseButton1Click:Connect(function()
        selectedOpt = optionA
        RefreshSelector()
        if callback then callback(optionA) end
    end)

    BtnB.MouseButton1Click:Connect(function()
        selectedOpt = optionB
        RefreshSelector()
        if callback then callback(optionB) end
    end)
end

-- UI Component: Color Swatch Palette Selector
local function CreateColorPalette(parentScroll, titleText, presets, callback)
    local Card = Instance.new("Frame")
    Card.Parent = parentScroll
    Card.BackgroundColor3 = Theme.CardBg
    Card.BackgroundTransparency = Config.UITransparency * 0.65
    Card.Size = UDim2.new(1, 0, 0, 70)
    _tblInsert(ThemeElements.CardBg, Card)

    local CardCorner = Instance.new("UICorner")
    CardCorner.CornerRadius = UDim.new(0, 8)
    CardCorner.Parent = Card

    local CardStroke = Instance.new("UIStroke")
    CardStroke.Color = Theme.CardStroke
    CardStroke.Thickness = 1
    CardStroke.Transparency = 0.4
    CardStroke.Parent = Card
    _tblInsert(ThemeElements.CardStroke, CardStroke)

    local Title = Instance.new("TextLabel")
    Title.Parent = Card
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 12, 0, 6)
    Title.Size = UDim2.new(0.65, 0, 0, 20)
    Title.Font = Typography.FontBold
    Title.Text = titleText
    Title.TextColor3 = Theme.TextPrimary
    Title.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(Title, Typography.ItemTitle)
    _tblInsert(ThemeElements.TextPrimary, Title)

    local initialPreset = presets[1]
    for _, pr in ipairs(presets) do
        if pr.Hex == Config.ESPColorHex then
            initialPreset = pr
            break
        end
    end

    local SelectedLbl = Instance.new("TextLabel")
    SelectedLbl.Parent = Card
    SelectedLbl.BackgroundTransparency = 1
    SelectedLbl.Position = UDim2.new(0.65, 0, 0, 6)
    SelectedLbl.Size = UDim2.new(0.35, -12, 0, 20)
    SelectedLbl.Font = Typography.FontBold
    SelectedLbl.Text = initialPreset.Name
    SelectedLbl.TextColor3 = initialPreset.Color
    SelectedLbl.TextXAlignment = Enum.TextXAlignment.Right
    RegisterText(SelectedLbl, Typography.ControlText)

    local SwatchRow = Instance.new("Frame")
    SwatchRow.Parent = Card
    SwatchRow.BackgroundTransparency = 1
    SwatchRow.Position = UDim2.new(0, 12, 0, 32)
    SwatchRow.Size = UDim2.new(1, -24, 0, 28)

    local SwatchLayout = Instance.new("UIListLayout")
    SwatchLayout.Parent = SwatchRow
    SwatchLayout.FillDirection = Enum.FillDirection.Horizontal
    SwatchLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    SwatchLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    SwatchLayout.Padding = UDim.new(0, 6)

    local SwatchStrokes = {}

    for _, preset in ipairs(presets) do
        local SwatchBtn = Instance.new("TextButton")
        SwatchBtn.Parent = SwatchRow
        SwatchBtn.BackgroundColor3 = preset.Color
        SwatchBtn.Size = UDim2.new(0, 24, 0, 24)
        SwatchBtn.AutoButtonColor = false
        SwatchBtn.Text = ""

        local SwatchCorner = Instance.new("UICorner")
        SwatchCorner.CornerRadius = UDim.new(1, 0)
        SwatchCorner.Parent = SwatchBtn

        local SwatchStroke = Instance.new("UIStroke")
        SwatchStroke.Color = Color3.fromRGB(255, 255, 255)
        SwatchStroke.Thickness = (preset.Hex == initialPreset.Hex) and 2.2 or 0
        SwatchStroke.Parent = SwatchBtn
        _tblInsert(SwatchStrokes, SwatchStroke)

        SwatchBtn.MouseButton1Click:Connect(function()
            for _, st in ipairs(SwatchStrokes) do
                st.Thickness = 0
            end
            SwatchStroke.Thickness = 2.2
            SelectedLbl.Text = preset.Name
            SelectedLbl.TextColor3 = preset.Color
            if callback then
                callback(preset)
            end
        end)
    end
end

-- UI Component: Action Button Card
local function CreateButton(parentScroll, titleText, btnLabel, callback)
    local Card = Instance.new("Frame")
    Card.Parent = parentScroll
    Card.BackgroundColor3 = Theme.CardBg
    Card.BackgroundTransparency = Config.UITransparency * 0.65
    Card.Size = UDim2.new(1, 0, 0, 50)
    _tblInsert(ThemeElements.CardBg, Card)

    local CardCorner = Instance.new("UICorner")
    CardCorner.CornerRadius = UDim.new(0, 8)
    CardCorner.Parent = Card

    local CardStroke = Instance.new("UIStroke")
    CardStroke.Color = Theme.CardStroke
    CardStroke.Thickness = 1
    CardStroke.Transparency = 0.4
    CardStroke.Parent = Card
    _tblInsert(ThemeElements.CardStroke, CardStroke)

    local Title = Instance.new("TextLabel")
    Title.Parent = Card
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 12, 0, 0)
    Title.Size = UDim2.new(0.56, 0, 1, 0)
    Title.Font = Typography.FontBold
    Title.Text = titleText
    Title.TextColor3 = Theme.TextPrimary
    Title.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(Title, Typography.ItemTitle)
    _tblInsert(ThemeElements.TextPrimary, Title)

    local ActBtn = Instance.new("TextButton")
    ActBtn.Parent = Card
    ActBtn.BackgroundColor3 = Theme.AccentDark
    ActBtn.Position = UDim2.new(0.58, 0, 0.5, -15)
    ActBtn.Size = UDim2.new(0.42, -12, 0, 30)
    ActBtn.AutoButtonColor = false
    ActBtn.Font = Typography.FontBold
    ActBtn.Text = btnLabel
    ActBtn.TextColor3 = Theme.Background
    RegisterText(ActBtn, Typography.ControlText)
    _tblInsert(ThemeElements.AccentBg, ActBtn)

    local BtnCorner = Instance.new("UICorner")
    BtnCorner.CornerRadius = UDim.new(0, 6)
    BtnCorner.Parent = ActBtn

    ActBtn.MouseButton1Click:Connect(function()
        ActBtn.BackgroundColor3 = Theme.AccentLight
        task.delay(0.12, function()
            if ActBtn and ActBtn.Parent then
                ActBtn.BackgroundColor3 = Theme.AccentDark
            end
        end)
        if callback then callback(ActBtn) end
    end)
end

-- Forward Declarations & Saved Lighting State
local SyncCharacterMovement = function() end
local UpdateCharacterAura = function() end
local ApplyNeonWeapon = function() end
local ToggleMobileFlyPad = function(_) end
local UpdateWallXRay = function() end

local SavedLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows
}

-- Build All 4 Core Category Tabs
local TabEsp = CreateCategoryTab("มองทะลุ (ESP)", 1, "มองทะลุทางอ้อม (ไม่แตะ Workspace)", "ปรับแต่งสีและข้อมูลเสริม")
local TabMove = CreateCategoryTab("การเคลื่อนไหว", 2, "ระบบวิ่งไว สไลด์ และขับรถ", "กระโดดไม่จำกัด ทะลุกำแพง และบิน")
local TabSkin = CreateCategoryTab("แสง & บูสต์ FPS", 3, "ปรับแสงแมพ สว่าง และเอฟเฟกต์", "ลดหน่วง ลดกราฟิก บูสต์ FPS")
local TabSetting = CreateCategoryTab("ตั้งค่า & กันแบน", 4, "กันแบน กันย้ายเซิฟ ปกปิดชื่อ", "เซฟตั้งค่า ธีม และเครดิต")

-- ==========================================
-- TAB 1: มองทะลุ (STEALTH INDIRECT ESP + WALL X-RAY)
-- ==========================================
CreateToggle(TabEsp.Left, "เปิด/ปิด มองทะลุทั้งหมด (ทุกแมพ)", "ทำงานนอก Workspace ทั้งหมด กันแมพตรวจจับ + กรองกันส่าย", Config.ESPMaster, function(state)
    Config.ESPMaster = state
    UpdateWallXRay()
end)
CreateToggle(TabEsp.Left, "ไฮไลท์เรืองแสง Stealth Chams", "เก็บ Highlight ใน gethui() ไม่ยุ่งกับ Workspace ตรวจจับไม่เจอ", Config.ESPChams, function(state)
    Config.ESPChams = state
end)
CreateToggle(TabEsp.Left, "X-Ray กำแพงโปร่งใส (อัปเดตอัตโนมัติ)", "ปรับกำแพงในแมพให้โปร่งใส (หากแมพเข้มงวดตรวจเจอ ให้ปิดตัวนี้)", Config.ESPWallXRay, function(state)
    Config.ESPWallXRay = state
    UpdateWallXRay()
end)
CreateToggle(TabEsp.Left, "กรอบตำแหน่ง 2D HUD นิ่งสนิท", "กรอบมองทะลุบนชั้น UI ลับ พร้อมระบบล็อกกันส่าย (Deadzone)", Config.ESPBox2D, function(state)
    Config.ESPBox2D = state
end)
CreateToggle(TabEsp.Left, "จำลองหุ่นเงา 3D Viewport (ทางอ้อม)", "แสดงหุ่นเงา 3D ใน ViewportFrame ใช้ได้แม้แมพบล็อก Highlight", Config.ESPSilhouette, function(state)
    Config.ESPSilhouette = state
end)
CreateToggle(TabEsp.Left, "เรดาร์วงกลม 2D Tactical Radar", "แสดงจุดตำแหน่งและทิศทางศัตรูรอบตัวมุมขวาบน (ลากย้ายได้)", Config.ESPRadar, function(state)
    Config.ESPRadar = state
end)
CreateToggle(TabEsp.Left, "เส้นชี้ตำแหน่ง HUD Laser Tracer", "ลากเส้นบนหน้าจอลับไปยังเป้าหมาย ไม่สร้างวัตถุในตัวละคร", Config.ESPTracer, function(state)
    Config.ESPTracer = state
end)
CreateSelector(TabEsp.Left, "จุดเริ่มต้นเส้น Tracer", "ล่างจอ", "กลางจอ", Config.ESPTracerOrigin, function(opt)
    Config.ESPTracerOrigin = opt
end)
CreateToggle(TabEsp.Left, "เส้นทิศทางการมอง Look Line", "แสดงเส้นชี้ทิศทางที่ศัตรูกำลังหันหน้ามองอยู่", Config.ESPLookLine, function(state)
    Config.ESPLookLine = state
end)
CreateToggle(TabEsp.Left, "จุดเล็งศีรษะ Head Dot (กันส่าย)", "แสดงจุดเล็งบริเวณศีรษะที่ผ่านการกรองการสั่นแล้ว", Config.ESPHeadDot, function(state)
    Config.ESPHeadDot = state
end)

CreateColorPalette(TabEsp.Right, "เลือกสี ESP (ไฮไลท์/กรอบ/เส้น/ป้าย)", ESPColorPresets, function(preset)
    Config.ESPColorHex = preset.Hex
    ActiveESPColor = preset.Color
    UpdateCharacterAura()
    ApplyNeonWeapon()
end)
CreateToggle(TabEsp.Right, "โหมดสีรุ้ง Rainbow ESP (ทุกแมพ)", "ไล่เฉดสี RGB อัตโนมัติทั้งไฮไลท์ กรอบ เส้น และป้ายชื่อ", Config.ESPRainbow, function(state)
    Config.ESPRainbow = state
end)
CreateToggle(TabEsp.Right, "ใช้สีตามทีมอัตโนมัติ (เฉพาะแมพมีทีม)", "แสดงสีไฮไลท์และชื่อตามสีทีมของผู้เล่นแต่ละคน", Config.ESPUseTeamColor, function(state)
    Config.ESPUseTeamColor = state
end)
CreateSlider(TabEsp.Right, "ความหนากรอบและเส้น", 1, 5, Config.ESPThickness, function(val)
    Config.ESPThickness = val
end)
CreateToggle(TabEsp.Right, "แสดงชื่อและระยะห่างเหนือหัว", "ล็อกป้ายชื่อกับลำตัวแบบไม่ส่ายตามการหันหัว", Config.ESPNameDist, function(state)
    Config.ESPNameDist = state
end)
CreateToggle(TabEsp.Right, "แสดงหลอดเลือดและตัวเลข", "แสดงแถบพลังชีวิตใต้ชื่อเป้าหมาย", Config.ESPHealth, function(state)
    Config.ESPHealth = state
end)
CreateToggle(TabEsp.Right, "แสดงอาวุธที่ถืออยู่ (เฉพาะบางแมพ)", "แสดงชื่อปืนหรือไอเทมในมือของเป้าหมายใต้ป้ายชื่อ", Config.ESPWeapon, function(state)
    Config.ESPWeapon = state
end)
CreateToggle(TabEsp.Right, "ซ่อนเพื่อนร่วมทีม (เฉพาะแมพมีทีม)", "ไม่แสดง ESP กับผู้เล่นที่อยู่ทีมเดียวกัน", Config.ESPTeamCheck, function(state)
    Config.ESPTeamCheck = state
end)
CreateToggle(TabEsp.Right, "มองซอมบี้ / บอท / มอนสเตอร์", "แสดงไฮไลท์และป้ายชื่อซอมบี้ บอท หรือมอนสเตอร์ในแมพ", Config.ESPZombies, function(state)
    Config.ESPZombies = state
end)
CreateToggle(TabEsp.Right, "มองของดรอป / กล่องไอเทม", "แสดงตำแหน่งสิ่งของ อาวุธ และกล่องที่ตกอยู่ตามพื้น", Config.ESPItems, function(state)
    Config.ESPItems = state
end)
CreateToggle(TabEsp.Right, "มองพาหนะ / ร่างสลบ / โล่ตั้งพื้น", "แสดงตำแหน่งรถยนต์ ร่างผู้เล่น และโล่กำบังในแมพ", Config.ESPExtras, function(state)
    Config.ESPExtras = state
end)
CreateSlider(TabEsp.Right, "ระยะมองทะลุสูงสุด (เมตร)", 100, 3000, Config.ESPMaxDist, function(val)
    Config.ESPMaxDist = val
end)

-- ==========================================
-- TAB 2: การเคลื่อนไหว (UNIVERSAL MOVEMENT)
-- ==========================================
CreateToggle(TabMove.Left, "วิ่งไวพิเศษ Speed Boost (ทุกแมพ)", "เพิ่มความเร็วเดินและวิ่ง ทะลุสคริปต์ล็อคความเร็วทุกแมพ", Config.SpeedBoost, function(state)
    Config.SpeedBoost = state
    SyncCharacterMovement()
end)
CreateSlider(TabMove.Left, "ระดับความเร็ววิ่ง", 16, 150, Config.WalkSpeed, function(val)
    Config.WalkSpeed = val
    SyncCharacterMovement()
end)
CreateSelector(TabMove.Left, "โหมดเร่งความเร็ววิ่ง", "ผสม (แนะนำ)", "วาร์ปสเต็ป (ทะลุล็อค)", Config.SpeedMethod, function(opt)
    Config.SpeedMethod = opt
end)
CreateToggle(TabMove.Left, "สไลด์ไวพิเศษ (เฉพาะบางแมพ)", "เพิ่มความเร็วพุ่งตัวเวลากดย่อหรือสไลด์ (C / Ctrl)", Config.FastSlide, function(state)
    Config.FastSlide = state
end)
CreateSlider(TabMove.Left, "ความเร็วการสไลด์", 30, 180, Config.SlideSpeed, function(val)
    Config.SlideSpeed = val
end)
CreateToggle(TabMove.Left, "ขับรถไวพิเศษ (เฉพาะแมพที่มีรถ)", "เร่งความเร็วและแรงบิดเมื่อนั่งขับรถยนต์หรือพาหนะ", Config.FastCar, function(state)
    Config.FastCar = state
end)
CreateSlider(TabMove.Left, "ความเร็วรถสูงสุด", 50, 300, Config.CarSpeed, function(val)
    Config.CarSpeed = val
end)

CreateToggle(TabMove.Right, "กระโดดสูงพิเศษ High Jump (ทุกแมพ)", "ส่งแรงยกตัวละครต่อเนื่องเมื่อกดกระโดด ทะลุล็อคกระโดด", Config.HighJump, function(state)
    Config.HighJump = state
    SyncCharacterMovement()
end)
CreateSlider(TabMove.Right, "ระดับความสูงกระโดด", 50, 220, Config.JumpPower, function(val)
    Config.JumpPower = val
    SyncCharacterMovement()
end)
CreateToggle(TabMove.Right, "กระโดดไม่จำกัด Inf Jump (ทุกแมพ)", "กดกระโดดซ้ำกลางอากาศได้ต่อเนื่องทั้งมือถือและคอม", Config.InfiniteJump, function(state)
    Config.InfiniteJump = state
end)
CreateToggle(TabMove.Right, "เดินทะลุกำแพง Noclip (ทุกแมพ)", "เดินทะลุสิ่งกีดขวาง กำแพง และประตูได้ทั้งหมด", Config.Noclip, function(state)
    Config.Noclip = state
    if not state and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") and (part.Name == "HumanoidRootPart" or part.Name == "Torso" or part.Name == "UpperTorso" or part.Name == "LowerTorso") then
                part.CanCollide = true
            end
        end
    end
end)
CreateToggle(TabMove.Right, "โหมดบินอิสระ Fly (มือถือ & คอม)", "บินกลางอากาศตามทิศทางกล้อง พร้อมปุ่มขึ้น/ลงบนมือถือ", Config.FlyMode, function(state)
    Config.FlyMode = state
    ToggleMobileFlyPad(state)
end)
CreateSlider(TabMove.Right, "ความเร็วการบิน", 15, 160, Config.FlySpeed, function(val)
    Config.FlySpeed = val
end)

-- ==========================================
-- TAB 3: แสง & บูสต์ FPS
-- ==========================================
CreateToggle(TabSkin.Left, "ปรับแสงแมพสว่าง FullBright (ทุกแมพ)", "ปรับแสงแมพให้สว่างชัดเจนแม้เป็นเวลากลางคืนหรือในตึกมืด", Config.FullBright, function(state)
    Config.FullBright = state
    if not state and not Config.NightVision then
        pcall(function()
            Lighting.Ambient = SavedLighting.Ambient
            Lighting.OutdoorAmbient = SavedLighting.OutdoorAmbient
            Lighting.Brightness = SavedLighting.Brightness
            Lighting.ClockTime = SavedLighting.ClockTime
            Lighting.FogEnd = SavedLighting.FogEnd
        end)
    end
end)
CreateToggle(TabSkin.Left, "โหมดมองกลางคืน Night Vision (ทุกแมพ)", "เพิ่มความสว่างคมชัดพิเศษในที่มืดสนิทและลบหมอกทึบ", Config.NightVision, function(state)
    Config.NightVision = state
    local nvEffect = Lighting:FindFirstChild("ProScriptNightVision")
    if state then
        if not nvEffect then
            nvEffect = Instance.new("ColorCorrectionEffect")
            nvEffect.Name = "ProScriptNightVision"
            nvEffect.Brightness = 0.22
            nvEffect.Contrast = 0.15
            nvEffect.TintColor = Color3.fromRGB(220, 255, 232)
            nvEffect.Parent = Lighting
        end
        nvEffect.Enabled = true
    else
        if nvEffect then nvEffect:Destroy() end
    end
end)
CreateToggle(TabSkin.Left, "ลบหมอกในแมพ No Fog (ทุกแมพ)", "มองเห็นระยะไกลได้ชัดเจนโดยไม่มีหมอกหรือควันบดบัง", Config.NoFog, function(state)
    Config.NoFog = state
    if state then
        Lighting.FogEnd = 9e9
        for _, obj in ipairs(Lighting:GetChildren()) do
            if obj:IsA("Atmosphere") then
                obj.Density = 0
            end
        end
    else
        Lighting.FogEnd = SavedLighting.FogEnd
    end
end)
CreateToggle(TabSkin.Left, "ออร่าเรืองแสงรอบตัว (ทุกแมพ)", "สร้างวงแสงนีออนและประกายรอบตัวละครตามสี ESP", Config.CharacterAura, function(state)
    Config.CharacterAura = state
    UpdateCharacterAura()
end)
CreateToggle(TabSkin.Left, "อาวุธและมีดเรืองแสงนีออน (ทุกแมพ)", "เปลี่ยนวัสดุมีด ปืน และไอเทมในมือเป็นนีออนตามสี ESP", Config.NeonWeapon, function(state)
    Config.NeonWeapon = state
    ApplyNeonWeapon()
end)
CreateToggle(TabSkin.Left, "ปลดล็อกสกินทั้งหมด (เฉพาะบางแมพ)", "เปิดค่าสกินอาวุธและไอเทมในข้อมูลผู้เล่น", Config.UnlockSkins, function(state)
    Config.UnlockSkins = state
    if state then
        task.spawn(function()
            pcall(function()
                for idx, v in ipairs(LocalPlayer:GetDescendants()) do
                    local n = _strLower(v.Name)
                    if v:IsA("BoolValue") and (_strFind(n, "skin") or _strFind(n, "unlock") or _strFind(n, "owned")) then
                        v.Value = true
                    end
                    if idx % 200 == 0 then task.wait() end
                end
            end)
        end)
    end
end)

CreateToggle(TabSkin.Right, "ลดเอฟเฟกต์ ลดหน่วง (ทุกแมพ)", "ปิดอนุภาค ควัน ไฟ แสงแฟลช และเอฟเฟกต์ระเบิดในแมพ", Config.ReduceEffects, function(state)
    Config.ReduceEffects = state
    if state then
        task.spawn(function()
            for idx, obj in ipairs(Workspace:GetDescendants()) do
                if (obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Trail") or obj:IsA("Beam"))
                    and obj.Name ~= "ProScriptAuraSpark" then
                    obj.Enabled = false
                elseif obj:IsA("Explosion") then
                    obj.Visible = false
                end
                if idx % 350 == 0 then task.wait() end
            end
        end)
    end
end)
CreateToggle(TabSkin.Right, "ลดกราฟิกพื้นผิว Low Graphics (ทุกแมพ)", "ปรับวัสดุแมพให้เรียบเนียน ปิดเงาและลวดลายลดภาระเครื่อง", Config.LowGraphics, function(state)
    Config.LowGraphics = state
    if state then
        Lighting.GlobalShadows = false
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        task.spawn(function()
            for idx, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("BasePart") and not (LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character)) then
                    obj.Material = Enum.Material.SmoothPlastic
                    obj.Reflectance = 0
                    obj.CastShadow = false
                elseif obj:IsA("Decal") or obj:IsA("Texture") then
                    obj.Transparency = 1
                elseif obj:IsA("MeshPart") and not (LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character)) then
                    obj.TextureID = ""
                end
                if idx % 350 == 0 then task.wait() end
            end
        end)
    else
        Lighting.GlobalShadows = SavedLighting.GlobalShadows
    end
end)
CreateToggle(TabSkin.Right, "บูสต์ FPS สูงสุด Max FPS (ทุกแมพ)", "ปิด PostEffect หมอก น้ำสะท้อน และปรับแต่งเอนจินให้ลื่นสุด", Config.FPSBoost, function(state)
    Config.FPSBoost = state
    if state then
        Lighting.FogEnd = 9e9
        Lighting.GlobalShadows = false
        pcall(function()
            local Terrain = Workspace:FindFirstChildOfClass("Terrain")
            if Terrain then
                Terrain.WaterWaveSize = 0
                Terrain.WaterWaveSpeed = 0
                Terrain.WaterReflectance = 0
                Terrain.WaterTransparency = 0
            end
        end)
        for _, effect in ipairs(Lighting:GetChildren()) do
            if effect:IsA("PostEffect") and effect.Name ~= "ProScriptBlur" and effect.Name ~= "ProScriptNightVision" then
                effect.Enabled = false
            end
        end
        pcall(function()
            if type(setfpscap) == "function" then
                setfpscap(999)
            end
        end)
    end
end)
CreateButton(TabSkin.Right, "ล้างหน่วยความจำลดค้าง", "เคลียร์แคชทันที", function(btn)
    pcall(function()
        collectgarbage("collect")
        btn.Text = "ล้างแคชแล้ว!"
        task.wait(1.2)
        btn.Text = "เคลียร์แคชทันที"
    end)
end)

-- ==========================================
-- TAB 4: ตั้งค่า & กันแบน (PROTECTION & CONFIG)
-- ==========================================
CreateToggle(TabSetting.Left, "กันโดนแบน Anti-Ban (ทุกแมพ)", "บล็อกรีโมทตรวจจับความเร็ว การบิน และรายงานแอดมินอัตโนมัติ", Config.AntiBan, function(state)
    Config.AntiBan = state
end)
CreateToggle(TabSetting.Left, "กันโดนย้ายเซิฟ Anti-ServerHop", "ป้องกันสคริปต์เซิร์ฟเวอร์เตะหรือย้ายห้องอัตโนมัติ (Teleport Block)", Config.AntiServerHop, function(state)
    Config.AntiServerHop = state
end)
CreateToggle(TabSetting.Left, "ปกปิดชื่อจากแอดมิน Name Spoof", "ปลอมแปลงชื่อบนหัวตัวละคร รายชื่อ และแชทให้แอดมินตรวจไม่เจอ", Config.HideNameAdmin, function(state)
    Config.HideNameAdmin = state
    ProfileName.Text = state and (Config.SpoofedName .. "***") or (_strSub(LocalPlayer.Name, 1, 5) .. "***")
    ProfileStatus.Text = state and "Stealth ESP + ปิดชื่อ" or "ปกปิดชื่อ: ปิดอยู่"
end)
CreateToggle(TabSetting.Left, "ป้องกันหลุด Anti-AFK (ทุกแมพ)", "ขยับสถานะจำลองอัตโนมัติไม่ให้โดนเตะออกจากเซิร์ฟเวอร์", Config.AntiAFK, function(state)
    Config.AntiAFK = state
end)
CreateSlider(TabSetting.Left, "ขนาดตัวอักษร (%)", 90, 125, Config.UIFontScale, function(val)
    ApplyFontScale(val)
end)
CreateSlider(TabSetting.Left, "ความโปร่งใสพื้นหลัง (%)", 0, 80, _mathFloor(Config.UITransparency * 100), function(val)
    ApplyTransparency(val / 100)
end)
CreateToggle(TabSetting.Left, "เบลอฉากหลังขณะเปิดเมนู", "เปิดเอฟเฟกต์เบลอภาพพื้นหลังเพื่อความสมูทสบายตา", Config.UIBlur, function(state)
    Config.UIBlur = state
    BlurEffect.Enabled = state and isWindowOpen and not isMinimized
    if BlurEffect.Enabled then
        BlurEffect.Size = 12
    end
end)

CreateButton(TabSetting.Right, "เปลี่ยนธีมสีเมนู (5 สไตล์)", Config.ThemePreset, function(btn)
    local order = {"เขียวมรกต", "เขียวซอฟต์", "น้ำเงินไซเบอร์", "ม่วงนีออน", "แดงดาร์ก"}
    local nextIdx = 1
    for i, name in ipairs(order) do
        if name == Config.ThemePreset then
            nextIdx = (i % #order) + 1
            break
        end
    end
    local chosen = order[nextIdx]
    ApplyThemePreset(chosen)
    btn.Text = chosen
end)
CreateButton(TabSetting.Right, "บันทึกการตั้งค่าทั้งหมด", "เซฟลงเครื่อง", function(btn)
    if SaveConfig() then
        btn.Text = "บันทึกสำเร็จ!"
    else
        btn.Text = "ไม่รองรับเซฟไฟล์"
    end
    task.wait(1.4)
    btn.Text = "เซฟลงเครื่อง"
end)
CreateButton(TabSetting.Right, "โหลดการตั้งค่าที่บันทึกไว้", "โหลดตั้งค่า", function(btn)
    if LoadConfig() then
        ApplyThemePreset(Config.ThemePreset)
        ApplyFontScale(Config.UIFontScale)
        ApplyTransparency(Config.UITransparency)
        btn.Text = "โหลดสำเร็จ!"
    else
        btn.Text = "ไม่พบไฟล์เซฟ"
    end
    task.wait(1.4)
    btn.Text = "โหลดตั้งค่า"
end)
CreateButton(TabSetting.Right, "ดิสคอร์ดกลุ่มพูดคุย", "คัดลอกลิงก์", function(btn)
    pcall(function()
        if _setclipboard then
            _setclipboard("https://discord.gg/gZpkSgmR8")
            btn.Text = "คัดลอกแล้ว!"
            task.wait(1.5)
            btn.Text = "คัดลอกลิงก์"
        end
    end)
end)
CreateButton(TabSetting.Right, "รีเซ็ตตำแหน่งปุ่มเปิด/ปิด", "ซ้ายบนกลางๆ", function()
    Tween(OpenButton, SmoothInfo, {Position = DefaultOpenBtnPos})
end)
CreateButton(TabSetting.Right, "ปิดสคริปต์ถาวร", "ลบเมนู", function()
    Config.ESPMaster = false
    Config.ESPWallXRay = false
    Config.SpeedBoost = false
    Config.HighJump = false
    Config.FlyMode = false
    Config.Noclip = false
    Config.CharacterAura = false
    SyncCharacterMovement()
    UpdateCharacterAura()
    CleanupExistingUI()
end)

-- Activate First Tab by Default
ActiveTabIndex = 1
AllTabs[1].Page.Visible = true
AllTabs[1].Button.BackgroundColor3 = Theme.AccentDark
AllTabs[1].Label.TextColor3 = Theme.Background
AllTabs[1].Pill.BackgroundColor3 = Theme.Background
AllTabs[1].Pill.Size = UDim2.new(0, 4, 0, 22)

-- Apply Loaded Theme, Transparency & Font Scale Immediately
ApplyThemePreset(Config.ThemePreset)
ApplyFontScale(Config.UIFontScale)
ApplyTransparency(Config.UITransparency)

-- Resize Handle Interaction
local isResizing = false
local resizeInput = nil
local resizeStart = nil
local initialSize = nil

TrackConnection(ResizeHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isResizing = true
        resizeStart = input.Position
        initialSize = MainFrame.Size

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                isResizing = false
            end
        end)
    end
end))

TrackConnection(ResizeHandle.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        resizeInput = input
    end
end))

TrackConnection(UserInputService.InputChanged:Connect(function(input)
    if input == resizeInput and isResizing and not isMinimized then
        local delta = input.Position - resizeStart
        local scaleDiv = MainScale.Scale > 0 and MainScale.Scale or 1
        local newW = _mathClamp(initialSize.X.Offset + (delta.X / scaleDiv), MinW, MaxW)
        local newH = _mathClamp(initialSize.Y.Offset + (delta.Y / scaleDiv), MinH, MaxH)
        MainFrame.Size = UDim2.new(0, newW, 0, newH)
        savedSize = MainFrame.Size
    end
end))

-- ==========================================
-- MOBILE TOUCH FLY UP/DOWN CONTROLS (ERGONOMIC THUMB PAD)
-- ==========================================
local MobileFlyUpHeld = false
local MobileFlyDownHeld = false

local MobileFlyPad = Instance.new("Frame")
MobileFlyPad.Name = "MobileFlyPad"
MobileFlyPad.Parent = ScreenGui
MobileFlyPad.BackgroundTransparency = 1
MobileFlyPad.AnchorPoint = Vector2.new(1, 0.5)
MobileFlyPad.Position = UDim2.new(1, -28, 0.48, 0)
MobileFlyPad.Size = UDim2.new(0, 62, 0, 134)
MobileFlyPad.Visible = false
MobileFlyPad.ZIndex = 180

local function CreateFlyPadBtn(textStr, yPos, onHoldChange)
    local btn = Instance.new("TextButton")
    btn.Parent = MobileFlyPad
    btn.BackgroundColor3 = Theme.Background
    btn.BackgroundTransparency = 0.14
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.Size = UDim2.new(0, 60, 0, 60)
    btn.AutoButtonColor = false
    btn.Font = Typography.FontHeading
    btn.Text = textStr
    btn.TextColor3 = Theme.AccentLight
    btn.TextSize = 18
    btn.ZIndex = 181

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(1, 0)
    c.Parent = btn

    local st = Instance.new("UIStroke")
    st.Color = Theme.AccentLight
    st.Thickness = 1.8
    st.Parent = btn

    TrackConnection(btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            onHoldChange(true)
            btn.BackgroundColor3 = Theme.AccentDark
            btn.TextColor3 = Theme.Background
        end
    end))
    TrackConnection(btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            onHoldChange(false)
            btn.BackgroundColor3 = Theme.Background
            btn.TextColor3 = Theme.AccentLight
        end
    end))
end

CreateFlyPadBtn("ขึ้น", 0, function(held) MobileFlyUpHeld = held end)
CreateFlyPadBtn("ลง", 72, function(held) MobileFlyDownHeld = held end)

ToggleMobileFlyPad = function(state)
    if IsTouchDevice then
        MobileFlyPad.Visible = state
        if state then ClampWidgetToViewport(MobileFlyPad, 12) end
    else
        MobileFlyPad.Visible = false
    end
end

-- ==========================================
-- UNIVERSAL ANTI-BAN, ANTI-SERVERHOP & EVENT-DRIVEN NAME SPOOFER
-- ==========================================
local BlockedRemoteNames = {
    ["WarZFespRemote"] = true,
    ["MotionProbe"] = true,
    ["CharacterSyncProbeReport"] = true,
    ["WarZPlayerReport"] = true,
    ["Killcam_Report"] = true,
    ["WarZOwnerMovementDiagnostics"] = true,
    ["WarZLatencyDebug"] = true,
    ["WarZRemotePlayerMotionDiagnostics"] = true,
    ["WarZVisibilityDiagnostics"] = true,
    ["WarZStartupReport"] = true,
    ["WarZSwimDebug"] = true,
    ["WarZPlayerListDebug"] = true,
    ["WarZPOVCaptureDebug"] = true,
    ["WarZMobileDebug"] = true,
    ["WarZDevFlight"] = true,
    ["WarZDevSpectate"] = true,
    ["WarZDevAction"] = true,
    ["MovementCorrection"] = true,
    ["AntiCheat"] = true,
    ["ExploitReport"] = true,
    ["KickPlayer"] = true,
    ["BanPlayer"] = true,
    ["SecurityCheck"] = true,
    ["IntegrityCheck"] = true
}

local ServerHopRemoteKeywords = {"serverhop", "joinserver", "teleport", "switchserver", "transferserver", "kick", "ban", "punish"}

pcall(function()
    if _hookmetamethod and _getnamecallmethod then
        local oldNamecall
        oldNamecall = _hookmetamethod(game, "__namecall", _newcclosure(function(self, ...)
            local method = _getnamecallmethod()
            if not _checkcaller() then
                if Config.AntiBan and (method == "FireServer" or method == "InvokeServer" or method == "Fire" or method == "Invoke") then
                    if typeof(self) == "Instance" then
                        local rName = self.Name
                        if BlockedRemoteNames[rName] then
                            return nil
                        end
                        local lowerName = _strLower(rName)
                        if _strFind(lowerName, "anticheat") or _strFind(lowerName, "exploit") or _strFind(lowerName, "probe") or _strFind(lowerName, "telemetry") then
                            return nil
                        end
                        if Config.AntiServerHop then
                            for _, kw in ipairs(ServerHopRemoteKeywords) do
                                if _strFind(lowerName, kw) and not _strFind(lowerName, "fasttravel") then
                                    return nil
                                end
                            end
                        end
                    end
                end

                if Config.AntiBan and method == "Kick" and self == LocalPlayer then
                    return nil
                end

                if Config.AntiServerHop and self == TeleportService and (method == "Teleport" or method == "TeleportToPlaceInstance" or method == "TeleportAsync") then
                    return nil
                end
            end
            return oldNamecall(self, ...)
        end))
    end
end)

-- Hook TeleportService Direct Calls
pcall(function()
    if _hookfunction then
        local oldTp = TeleportService.Teleport
        _hookfunction(oldTp, _newcclosure(function(self, ...)
            if not _checkcaller() and Config.AntiServerHop then
                return nil
            end
            return oldTp(self, ...)
        end))
    end
end)

-- Event-Driven Admin Name Spoofer (Zero periodic GetDescendants stutter)
local RealName = LocalPlayer.Name
local RealDisplayName = LocalPlayer.DisplayName

local function SpoofTextLabel(gui)
    if not Config.HideNameAdmin then return end
    if (gui:IsA("TextLabel") or gui:IsA("TextBox")) and not gui:IsDescendantOf(ScreenGui) then
        local txt = gui.Text
        if txt == RealName or txt == RealDisplayName then
            gui.Text = Config.SpoofedName
        elseif _strFind(txt, RealName, 1, true) then
            gui.Text = _strGsub(txt, RealName, Config.SpoofedName)
        end
    end
end

local function ApplyAdminNameSpoofInitial()
    if not Config.HideNameAdmin then return end
    local spoof = Config.SpoofedName
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.DisplayName ~= spoof then
            pcall(function() hum.DisplayName = spoof end)
        end
        for _, desc in ipairs(char:GetDescendants()) do
            SpoofTextLabel(desc)
        end
    end
    task.spawn(function()
        for idx, gui in ipairs(PlayerGui:GetDescendants()) do
            SpoofTextLabel(gui)
            if idx % 250 == 0 then task.wait() end
        end
    end)
end

TrackConnection(PlayerGui.DescendantAdded:Connect(function(desc)
    if Config.HideNameAdmin and (desc:IsA("TextLabel") or desc:IsA("TextBox")) then
        task.defer(SpoofTextLabel, desc)
    end
end))

task.spawn(ApplyAdminNameSpoofInitial)

TrackConnection(LocalPlayer.Idled:Connect(function()
    if Config.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end))

-- ==========================================
-- TRUE VISIBLE CHARACTER RIG RESOLVER (ANTI-FESP DECOY BYPASS)
-- ==========================================
local HeadPartNames = {"Head", "HeadHB", "FakeHead", "HeadHitbox", "HitboxHead", "HeadPart", "HeadBox", "head"}
local TorsoPartNames = {"UpperTorso", "Torso", "LowerTorso", "Chest", "Body", "HumanoidRootPart", "RootPart", "Collider", "Hitbox"}

local UniversalPlayerFolders = {
    "Cosmetics", "RC55_PrivateCandidateDynamics", "Characters", "Players", "Entities", "Live", "Actors", "Bodies", "Units", "PlayerModels", "Ingame",
    "PorZHitboxes", "WarZSpatialActors_farm_colorado"
}

local function FindVisiblePartByNames(model, namesList)
    for _, name in ipairs(namesList) do
        local found = model:FindFirstChild(name)
        if found and found:IsA("BasePart") and found.Transparency < 0.85 then
            return found
        end
    end
    for _, name in ipairs(namesList) do
        local found = model:FindFirstChild(name, true)
        if found and found:IsA("BasePart") and found.Transparency < 0.85 and not found:FindFirstAncestorOfClass("Tool") and not found:FindFirstAncestorOfClass("Accessory") then
            return found
        end
    end
    for _, name in ipairs(namesList) do
        local found = model:FindFirstChild(name) or model:FindFirstChild(name, true)
        if found and found:IsA("BasePart") then
            return found
        end
    end
    return nil
end

local function EvaluateVisibleRig(model)
    if not model or not model.Parent then return 0, nil, nil, nil, nil end
    local visCount = 0
    local firstVisPart = nil

    for _, desc in ipairs(model:GetDescendants()) do
        if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" and desc.Transparency < 0.85 then
            local sz = desc.Size
            if sz.X > 0.1 and sz.Y > 0.1 and sz.Z > 0.1 and sz.X < 15 and sz.Y < 15 and sz.Z < 15 then
                visCount = visCount + 1
                if not firstVisPart then
                    firstVisPart = desc
                end
            end
        end
    end

    local hum = model:FindFirstChildOfClass("Humanoid")
    local head = FindVisiblePartByNames(model, HeadPartNames) or firstVisPart
    local torso = FindVisiblePartByNames(model, TorsoPartNames) or firstVisPart
    local hrp = model:FindFirstChild("HumanoidRootPart")

    local stableRoot = (torso and torso.Transparency < 0.85 and torso)
        or (head and head.Transparency < 0.85 and head)
        or firstVisPart
        or hrp
        or (model:IsA("Model") and model.PrimaryPart)
        or model:FindFirstChildWhichIsA("BasePart", true)

    if not head then head = stableRoot end
    if not torso then torso = stableRoot end

    return visCount, stableRoot, head, torso, hum
end

local MyCachedModel, MyCachedRoot, MyCachedHum = nil, nil, nil

local function GetLocalAnatomy()
    local char = LocalPlayer.Character
    if not char or not char.Parent then
        local wsChar = Workspace:FindFirstChild(LocalPlayer.Name)
        if wsChar and wsChar:IsA("Model") then
            char = wsChar
        else
            char = MyCachedModel
        end
    end
    if not char or not char.Parent then
        return nil, nil, nil
    end

    local hum = char:FindFirstChildOfClass("Humanoid") or MyCachedHum
    local root = char:FindFirstChild("HumanoidRootPart")
        or char.PrimaryPart
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso")
        or char:FindFirstChildWhichIsA("BasePart", true)
        or MyCachedRoot

    MyCachedModel = char
    MyCachedHum = hum
    MyCachedRoot = root
    return char, hum, root
end

local function GetActiveMoveDirection(hum)
    if hum and hum.MoveDirection.Magnitude > 0.02 then
        local md = hum.MoveDirection
        local flat = Vector3.new(md.X, 0, md.Z)
        if flat.Magnitude > 0.01 then
            return flat.Unit
        end
        return md.Unit
    end

    if not IsTouchDevice and not UserInputService:GetFocusedTextBox() and Camera then
        local fwd, right = 0, 0
        if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then fwd = fwd + 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then fwd = fwd - 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then right = right + 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then right = right - 1 end

        if fwd ~= 0 or right ~= 0 then
            local camLook = Camera.CFrame.LookVector
            local camRight = Camera.CFrame.RightVector
            local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
            local flatRight = Vector3.new(camRight.X, 0, camRight.Z)
            local combined = (flatLook.Magnitude > 0.01 and flatLook.Unit * fwd or Vector3.zero)
                + (flatRight.Magnitude > 0.01 and flatRight.Unit * right or Vector3.zero)
            if combined.Magnitude > 0.01 then
                return combined.Unit
            end
        end
    end

    return Vector3.zero
end

SyncCharacterMovement = function()
    local _, hum, _ = GetLocalAnatomy()
    if not hum then return end
    pcall(function()
        hum.WalkSpeed = Config.SpeedBoost and Config.WalkSpeed or 16
        if Config.HighJump then
            hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
            hum.UseJumpPower = true
            hum.JumpPower = Config.JumpPower
            hum.JumpHeight = _mathClamp(Config.JumpPower * 0.16, 7.2, 80)
        else
            hum.JumpPower = 50
            hum.JumpHeight = 7.2
        end
    end)
end

-- ==========================================
-- GUARANTEED MULTI-FRAME HIGH JUMP & INFINITE JUMP ENGINE
-- ==========================================
local ActiveJumpBoostUntil = 0
local ActiveJumpTargetVel = 50
local LastJumpTriggerTick = 0

local function TriggerUniversalJump(isAirJump)
    local _, hum, root = GetLocalAnatomy()
    if not root or not root.Parent then return end

    local now = _tick()
    if not isAirJump and (now - LastJumpTriggerTick < 0.18) then return end
    LastJumpTriggerTick = now

    local jumpVel = Config.HighJump and Config.JumpPower or 56
    ActiveJumpTargetVel = jumpVel
    ActiveJumpBoostUntil = now + 0.16

    pcall(function()
        if hum then
            hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
            hum.UseJumpPower = true
            hum.JumpPower = jumpVel
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
        local curVel = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(curVel.X, jumpVel, curVel.Z)
        root.CFrame = root.CFrame + Vector3.new(0, 1.25, 0)
    end)
end

TrackConnection(UserInputService.JumpRequest:Connect(function()
    local _, hum, root = GetLocalAnatomy()
    if not root then return end

    if Config.InfiniteJump then
        TriggerUniversalJump(true)
    elseif Config.HighJump then
        local isGrounded = (not hum)
            or (hum.FloorMaterial ~= Enum.Material.Air)
            or (_mathAbs(root.AssemblyLinearVelocity.Y) < 6)
        if isGrounded then
            TriggerUniversalJump(false)
        end
    end
end))

local isSlideKeyHeld = false

TrackConnection(UserInputService.InputBegan:Connect(function(input, gp)
    if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl then
        isSlideKeyHeld = true
    end
    if not gp and input.KeyCode == Enum.KeyCode.Space then
        if Config.InfiniteJump then
            TriggerUniversalJump(true)
        elseif Config.HighJump then
            local _, hum, root = GetLocalAnatomy()
            local isGrounded = (not hum)
                or (hum.FloorMaterial ~= Enum.Material.Air)
                or (root and _mathAbs(root.AssemblyLinearVelocity.Y) < 6)
            if isGrounded then
                TriggerUniversalJump(false)
            end
        end
    end
end))

TrackConnection(UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl then
        isSlideKeyHeld = false
    end
end))

local BoundJumpButtons = {}
local function TryBindJumpButton(guiObj)
    if (guiObj:IsA("ImageButton") or guiObj:IsA("TextButton")) and not BoundJumpButtons[guiObj] and not guiObj:IsDescendantOf(ScreenGui) then
        local n = _strLower(guiObj.Name)
        if n == "jumpbutton" or _strFind(n, "jump") then
            BoundJumpButtons[guiObj] = true
            TrackConnection(guiObj.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                    if Config.InfiniteJump then
                        TriggerUniversalJump(true)
                    elseif Config.HighJump then
                        TriggerUniversalJump(false)
                    end
                end
            end))
        end
    end
end

local function BindMobileJumpButtons()
    pcall(function()
        for idx, guiObj in ipairs(PlayerGui:GetDescendants()) do
            TryBindJumpButton(guiObj)
            if idx % 250 == 0 then task.wait() end
        end
    end)
end

TrackConnection(PlayerGui.DescendantAdded:Connect(function(guiObj)
    if IsTouchDevice and (guiObj:IsA("ImageButton") or guiObj:IsA("TextButton")) then
        task.defer(TryBindJumpButton, guiObj)
    end
end))

if IsTouchDevice then
    task.spawn(BindMobileJumpButtons)
end

-- ==========================================
-- GUARANTEED CROSS-MAP WALKSPEED, NOCLIP & FLY ENGINE
-- ==========================================
local MoveRayParams = RaycastParams.new()
MoveRayParams.FilterType = Enum.RaycastFilterType.Exclude
MoveRayParams.IgnoreWater = true

RunService:BindToRenderStep("ProScriptMovementOverride", Enum.RenderPriority.Character.Value + 5, function(dt)
    if not ScreenGui.Parent then return end
    local char, hum, root = GetLocalAnatomy()
    if not char or not root or not root.Parent then return end

    local clampedDt = _mathClamp(dt, 0.001, 0.05)

    -- 1. Sustained Multi-Frame HighJump / InfiniteJump Upward Lift
    if _tick() < ActiveJumpBoostUntil and not Config.FlyMode then
        pcall(function()
            local curVel = root.AssemblyLinearVelocity
            if curVel.Y < ActiveJumpTargetVel * 0.92 then
                root.AssemblyLinearVelocity = Vector3.new(curVel.X, ActiveJumpTargetVel, curVel.Z)
            end
            root.CFrame = root.CFrame + Vector3.new(0, ActiveJumpTargetVel * 0.28 * clampedDt, 0)
        end)
    end

    -- 2. Guaranteed Cross-Map WalkSpeed
    if Config.SpeedBoost and (not hum or not hum.SeatPart) and not Config.FlyMode then
        if hum then
            pcall(function() hum.WalkSpeed = Config.WalkSpeed end)
        end

        local moveDir = GetActiveMoveDirection(hum)
        if moveDir.Magnitude > 0.02 then
            local currentWalkProp = (hum and hum.WalkSpeed) or 16
            local isWarpMode = (Config.SpeedMethod == "วาร์ปสเต็ป (ทะลุล็อค)")

            local extraSpeed = 0
            if isWarpMode or currentWalkProp < (Config.WalkSpeed - 1) then
                extraSpeed = _mathMax(4, Config.WalkSpeed - 14)
            else
                extraSpeed = _mathMax(0, (Config.WalkSpeed - 16) * 0.55)
            end

            if extraSpeed > 0 then
                local stepVec = moveDir * (extraSpeed * clampedDt)
                local canStep = true

                if not Config.Noclip then
                    MoveRayParams.FilterDescendantsInstances = {char, Camera}
                    local hit = Workspace:Raycast(root.Position, moveDir * (stepVec.Magnitude + 1.6), MoveRayParams)
                    if hit and hit.Instance and hit.Instance.CanCollide then
                        canStep = false
                    end
                end

                if canStep then
                    root.CFrame = root.CFrame + stepVec
                end
            end

            if not isWarpMode and _tick() >= ActiveJumpBoostUntil then
                pcall(function()
                    local curVel = root.AssemblyLinearVelocity
                    local targetXZ = moveDir * Config.WalkSpeed
                    root.AssemblyLinearVelocity = Vector3.new(
                        curVel.X + (targetXZ.X - curVel.X) * 0.55,
                        curVel.Y,
                        curVel.Z + (targetXZ.Z - curVel.Z) * 0.55
                    )
                end)
            end
        end
    end

    -- 3. HighJump Property Enforcement
    if Config.HighJump and hum then
        pcall(function()
            hum.UseJumpPower = true
            hum.JumpPower = Config.JumpPower
        end)
    end
end)

-- Physics Stepped Loop for Noclip & FullBright
TrackConnection(RunService.Stepped:Connect(function()
    if Config.Noclip then
        local char = LocalPlayer.Character or MyCachedModel
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
    end

    if Config.FullBright or Config.NightVision then
        Lighting.Ambient = Color3.fromRGB(205, 205, 205)
        Lighting.OutdoorAmbient = Color3.fromRGB(205, 205, 205)
        Lighting.Brightness = 2.4
        Lighting.ClockTime = 14
        Lighting.FogEnd = 9e9
    elseif Config.NoFog then
        Lighting.FogEnd = 9e9
    end
end))

-- Dynamic Active ESP Color Resolver
local function GetActiveESPColor(entity)
    if Config.ESPRainbow then
        local hue = (_tick() * 0.28) % 1
        return Color3.fromHSV(hue, 0.85, 1)
    elseif entity and entity.IsNPC then
        return Color3.fromRGB(255, 80, 80)
    elseif Config.ESPUseTeamColor and entity and entity.TeamColor then
        return entity.TeamColor
    end
    return ActiveESPColor
end

-- Cosmetics: Character Aura & Neon Weapon/Knife Updater
UpdateCharacterAura = function()
    local _, _, root = GetLocalAnatomy()
    if not root then return end
    local existingLight = root:FindFirstChild("ProScriptAuraLight")
    local existingSpark = root:FindFirstChild("ProScriptAuraSpark")
    local activeCol = GetActiveESPColor(nil)

    if Config.CharacterAura then
        if not existingLight then
            existingLight = Instance.new("PointLight")
            existingLight.Name = "ProScriptAuraLight"
            existingLight.Brightness = 3.5
            existingLight.Range = 16
            existingLight.Parent = root
        end
        if not existingSpark then
            existingSpark = Instance.new("Sparkles")
            existingSpark.Name = "ProScriptAuraSpark"
            existingSpark.Parent = root
        end
        existingLight.Color = activeCol
        existingSpark.SparkleColor = activeCol
    else
        if existingLight then existingLight:Destroy() end
        if existingSpark then existingSpark:Destroy() end
    end
end

ApplyNeonWeapon = function()
    if not Config.NeonWeapon then return end
    local char = LocalPlayer.Character or MyCachedModel
    local activeCol = GetActiveESPColor(nil)

    if char then
        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Tool") or child:IsA("Model") or child:IsA("Accessory") then
                local lowerN = _strLower(child.Name)
                if child:IsA("Tool") or _strFind(lowerN, "knife") or _strFind(lowerN, "melee") or _strFind(lowerN, "sword") or _strFind(lowerN, "gun") or _strFind(lowerN, "weapon") then
                    for _, part in ipairs(child:GetDescendants()) do
                        if part:IsA("BasePart") then
                            part.Material = Enum.Material.Neon
                            part.Color = activeCol
                        end
                    end
                end
            end
        end
    end

    local weaponVisualFolders = {"TpsWeapons", "WarZClientWeaponVisuals", "WarZClientGear"}
    for _, fName in ipairs(weaponVisualFolders) do
        local folder = Workspace:FindFirstChild(fName)
        if folder then
            local myWep = folder:FindFirstChild(LocalPlayer.Name)
            if myWep then
                for _, part in ipairs(myWep:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.Material = Enum.Material.Neon
                        part.Color = activeCol
                    end
                end
            end
        end
    end
end

TrackConnection(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.3)
    SyncCharacterMovement()
    UpdateCharacterAura()
    ApplyAdminNameSpoofInitial()
end))

-- ==========================================
-- STREAMING MAP WALL X-RAY (OPTIONAL SEE-THROUGH WALLS)
-- ==========================================
local function ApplyXRayToSinglePart(obj)
    if not (Config.ESPMaster and Config.ESPWallXRay) then return end
    if not obj or not obj:IsA("BasePart") or obj:IsA("Terrain") then return end
    if obj.Transparency >= 0.65 or obj.Size.Y <= 2.2 then return end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and obj:IsDescendantOf(plr.Character) then
            return
        end
    end
    local cam = Workspace.CurrentCamera
    if cam and obj:IsDescendantOf(cam) then
        return
    end

    pcall(function()
        obj.LocalTransparencyModifier = 0.74
        XRayModifiedParts[obj] = true
    end)
end

UpdateWallXRay = function()
    if not (Config.ESPMaster and Config.ESPWallXRay) then
        RestoreWallXRay()
        return
    end

    task.spawn(function()
        for idx, obj in ipairs(Workspace:GetDescendants()) do
            if not (Config.ESPMaster and Config.ESPWallXRay) then break end
            ApplyXRayToSinglePart(obj)
            if idx % 400 == 0 then task.wait() end
        end
    end)
end

TrackConnection(Workspace.DescendantAdded:Connect(function(obj)
    if Config.ESPMaster and Config.ESPWallXRay and obj:IsA("BasePart") then
        task.defer(ApplyXRayToSinglePart, obj)
    end
end))

-- ==========================================
-- UNIVERSAL TRUE VISUAL RIG & ENTITY SCANNER (OPTIMIZED FOR ZERO STUTTER)
-- ==========================================
local IsSingleTeamServer = false
local function UpdateServerTeamMode()
    local plrs = Players:GetPlayers()
    if #plrs <= 1 or not LocalPlayer.Team then
        IsSingleTeamServer = true
        return
    end
    local sameTeamCount = 0
    for _, p in ipairs(plrs) do
        if p.Team == LocalPlayer.Team then
            sameTeamCount = sameTeamCount + 1
        end
    end
    IsSingleTeamServer = (sameTeamCount / #plrs) >= 0.85
end

local function IsPlayerEnemy(plr, charModel)
    if not plr or plr == LocalPlayer then return false end
    if not Config.ESPTeamCheck or IsSingleTeamServer then
        return true
    end
    if plr.Team ~= nil and LocalPlayer.Team ~= nil then
        return plr.Team ~= LocalPlayer.Team
    end
    if plr.TeamColor ~= nil and LocalPlayer.TeamColor ~= nil and not plr.Neutral and not LocalPlayer.Neutral then
        return plr.TeamColor ~= LocalPlayer.TeamColor
    end
    local myTeamAttr = LocalPlayer:GetAttribute("Team") or (LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Team"))
    local theirTeamAttr = plr:GetAttribute("Team") or (charModel and charModel:GetAttribute("Team"))
    if myTeamAttr ~= nil and theirTeamAttr ~= nil then
        return myTeamAttr ~= theirTeamAttr
    end
    return true
end

local function IsModelAlive(model, hum)
    if not model or not model.Parent then return false end
    if hum then
        return hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead
    end
    local hpAttr = model:GetAttribute("Health") or model:GetAttribute("HP")
    if type(hpAttr) == "number" then
        return hpAttr > 0
    end
    local hpVal = model:FindFirstChild("Health") or model:FindFirstChild("HP")
    if hpVal and (hpVal:IsA("NumberValue") or hpVal:IsA("IntValue")) then
        return hpVal.Value > 0
    end
    return true
end

local function ResolveEquippedWeapon(plr, model)
    if not model then return nil end
    local tool = model:FindFirstChildOfClass("Tool")
    if tool then return tool.Name end

    local wepAttr = model:GetAttribute("EquippedWeapon") or model:GetAttribute("Weapon") or model:GetAttribute("CurrentWeapon") or (plr and plr:GetAttribute("EquippedWeapon"))
    if type(wepAttr) == "string" and #wepAttr > 0 then
        return wepAttr
    end

    local tpsFolder = Workspace:FindFirstChild("TpsWeapons") or Workspace:FindFirstChild("WarZClientWeaponVisuals")
    if tpsFolder and plr then
        local wepObj = tpsFolder:FindFirstChild(plr.Name)
        if wepObj then
            local subModel = wepObj:FindFirstChildOfClass("Model")
            return (subModel and subModel.Name) or wepObj.Name
        end
    end

    return nil
end

local function GetObjectWorldPosition(obj, cachedPart)
    if cachedPart and cachedPart.Parent then
        return cachedPart.Position
    end
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then
        return obj.Position
    elseif obj:IsA("Model") then
        local ok, pivot = pcall(function() return obj:GetPivot() end)
        if ok and pivot then
            return pivot.Position
        end
    end
    local anyPart = obj:FindFirstChildWhichIsA("BasePart", true)
    return anyPart and anyPart.Position or nil
end

local function ModelMatchesPlayer(model, plr)
    local mName = model.Name
    local pName = plr.Name
    local dName = plr.DisplayName
    local uidStr = tostring(plr.UserId)

    if mName == pName or mName == dName or mName == uidStr then
        return true
    end
    if _strFind(mName, pName, 1, true) or _strFind(mName, uidStr, 1, true) then
        return true
    end
    local attrUid = model:GetAttribute("UserId") or model:GetAttribute("OwnerId") or model:GetAttribute("PlayerId")
    if attrUid ~= nil and tostring(attrUid) == uidStr then
        return true
    end
    local attrName = model:GetAttribute("PlayerName") or model:GetAttribute("Owner") or model:GetAttribute("Username")
    if type(attrName) == "string" and (attrName == pName or attrName == dName) then
        return true
    end
    return false
end

local ActiveEntities = {}
local DroppedItemEntries = {}
local ExtraObjectEntries = {}
local PlayerRigCache = {}

-- Background Scanner (Sleeps at 0% CPU when ESP is off; caches player rigs when ESP is on)
task.spawn(function()
    while ScreenGui.Parent do
        if Config.CharacterAura and Config.ESPRainbow then
            UpdateCharacterAura()
        end
        if Config.NeonWeapon then
            pcall(ApplyNeonWeapon)
        end

        if not Config.ESPMaster then
            if next(ActiveEntities) ~= nil then ActiveEntities = {} end
            if next(DroppedItemEntries) ~= nil then DroppedItemEntries = {} end
            if next(ExtraObjectEntries) ~= nil then ExtraObjectEntries = {} end
            task.wait(0.35)
        else
            UpdateServerTeamMode()
            local myChar, _, myHrp = GetLocalAnatomy()
            local cam = Workspace.CurrentCamera
            local now = _tick()

            local newEntities = {}
            local newItems = {}
            local newExtras = {}
            local claimedModels = {}

            if myChar then claimedModels[myChar] = true end
            if LocalPlayer.Character then claimedModels[LocalPlayer.Character] = true end

            local presentationPools = {}
            if cam then
                for _, obj in ipairs(cam:GetChildren()) do
                    if obj:IsA("Model") and not claimedModels[obj] then
                        _tblInsert(presentationPools, {Model = obj, Bonus = 60})
                    end
                end
            end
            for _, fName in ipairs(UniversalPlayerFolders) do
                local folder = Workspace:FindFirstChild(fName)
                if folder then
                    for _, obj in ipairs(folder:GetChildren()) do
                        if obj:IsA("Model") and not claimedModels[obj] then
                            _tblInsert(presentationPools, {Model = obj, Bonus = 40})
                        end
                    end
                end
            end

            -- 1. Scan All Players & Use Cached Rig Anatomy for 1.5s to Eliminate Mobile Stutter
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local cached = PlayerRigCache[plr]
                    local bestModel, bestRoot, bestHead, bestTorso, bestHum = nil, nil, nil, nil, nil

                    if cached and (now - cached.Time < 1.5) and cached.Model and cached.Model.Parent and cached.Torso and cached.Torso.Parent and IsModelAlive(cached.Model, cached.Humanoid) then
                        bestModel = cached.Model
                        bestRoot = cached.Root
                        bestHead = cached.Head
                        bestTorso = cached.Torso
                        bestHum = cached.Humanoid
                        claimedModels[bestModel] = true
                        if plr.Character then claimedModels[plr.Character] = true end
                    else
                        local candidateModels = {}

                        for _, entry in ipairs(presentationPools) do
                            if not claimedModels[entry.Model] and ModelMatchesPlayer(entry.Model, plr) then
                                _tblInsert(candidateModels, {Model = entry.Model, Bonus = entry.Bonus})
                            end
                        end

                        local wsModel = Workspace:FindFirstChild(plr.Name) or Workspace:FindFirstChild(plr.DisplayName)
                        if wsModel and wsModel:IsA("Model") and not claimedModels[wsModel] then
                            _tblInsert(candidateModels, {Model = wsModel, Bonus = 10})
                        end

                        if plr.Character and plr.Character.Parent and not claimedModels[plr.Character] then
                            _tblInsert(candidateModels, {Model = plr.Character, Bonus = 0})
                            for _, sub in ipairs(plr.Character:GetChildren()) do
                                if sub:IsA("Model") and not claimedModels[sub] then
                                    _tblInsert(candidateModels, {Model = sub, Bonus = 25})
                                end
                            end
                        end

                        local bestScore = -1
                        for _, cand in ipairs(candidateModels) do
                            local visCount, root, head, torso, hum = EvaluateVisibleRig(cand.Model)
                            if IsModelAlive(cand.Model, hum) then
                                local score = (visCount > 0) and (visCount * 10 + cand.Bonus) or 1
                                if score > bestScore then
                                    bestScore = score
                                    bestModel = cand.Model
                                    bestRoot, bestHead, bestTorso, bestHum = root, head, torso, hum
                                end
                            end
                        end

                        for _, cand in ipairs(candidateModels) do
                            claimedModels[cand.Model] = true
                        end

                        if bestModel then
                            local statHum = bestHum or (plr.Character and plr.Character:FindFirstChildOfClass("Humanoid"))
                            bestHum = statHum
                            PlayerRigCache[plr] = {
                                Time = now,
                                Model = bestModel,
                                Root = bestRoot,
                                Head = bestHead,
                                Torso = bestTorso,
                                Humanoid = statHum
                            }
                        end
                    end

                    if bestModel then
                        local wep = Config.ESPWeapon and (ResolveEquippedWeapon(plr, bestModel) or (plr.Character and ResolveEquippedWeapon(plr, plr.Character))) or nil
                        newEntities[bestModel] = {
                            Model = bestModel,
                            Player = plr,
                            Name = plr.DisplayName or plr.Name,
                            IsNPC = false,
                            IsEnemy = IsPlayerEnemy(plr, bestModel),
                            Root = bestRoot,
                            Head = bestHead,
                            Torso = bestTorso,
                            Humanoid = bestHum,
                            Weapon = wep,
                            TeamColor = plr.TeamColor and plr.TeamColor.Color or nil
                        }
                    end
                end
            end

            -- 1B. Scan Anonymous Client Presentation Rigs inside Workspace.Camera
            if cam then
                local myPos = (myHrp and myHrp.Parent and myHrp.Position) or cam.CFrame.Position
                for _, obj in ipairs(cam:GetChildren()) do
                    if obj:IsA("Model") and not claimedModels[obj] and not ModelMatchesPlayer(obj, LocalPlayer) then
                        local visCount, root, head, torso, hum = EvaluateVisibleRig(obj)
                        if visCount >= 3 and root and (root.Position - myPos).Magnitude > 5.5 and IsModelAlive(obj, hum) then
                            claimedModels[obj] = true
                            newEntities[obj] = {
                                Model = obj,
                                Player = nil,
                                Name = obj:GetAttribute("DisplayName") or obj:GetAttribute("Name") or "ผู้เล่น",
                                IsNPC = false,
                                IsEnemy = true,
                                Root = root,
                                Head = head,
                                Torso = torso,
                                Humanoid = hum,
                                Weapon = Config.ESPWeapon and ResolveEquippedWeapon(nil, obj) or nil,
                                TeamColor = nil
                            }
                        end
                    end
                end
            end

            -- 2. Scan Zombies / Bots / Monsters
            if Config.ESPZombies then
                local zombieFolders = {"BloxZZombies", "WZ_NPCs", "Zombies", "Enemies", "Mobs", "NPCs", "Monsters", "Bots"}
                for _, fName in ipairs(zombieFolders) do
                    local folder = Workspace:FindFirstChild(fName)
                    if folder then
                        for _, zObj in ipairs(folder:GetChildren()) do
                            if (zObj:IsA("Model") or zObj:IsA("BasePart")) and not claimedModels[zObj] then
                                local _, root, head, torso, hum = EvaluateVisibleRig(zObj)
                                if IsModelAlive(zObj, hum) then
                                    claimedModels[zObj] = true
                                    local cleanName = _strGsub(zObj.Name, "_rc%d+:[%w%-]+:%d+", "")
                                    newEntities[zObj] = {
                                        Model = zObj,
                                        Player = nil,
                                        Name = "ซอมบี้: " .. cleanName,
                                        IsNPC = true,
                                        IsEnemy = true,
                                        Root = root,
                                        Head = head,
                                        Torso = torso,
                                        Humanoid = hum,
                                        Weapon = nil,
                                        TeamColor = nil
                                    }
                                end
                            end
                        end
                    end
                end

                for _, obj in ipairs(Workspace:GetChildren()) do
                    if obj:IsA("Model") and not claimedModels[obj] and not Players:GetPlayerFromCharacter(obj) then
                        local lowerObjName = _strLower(obj.Name)
                        local isSafezoneNPC = _strFind(lowerObjName, "shopnpc")
                            or _strFind(lowerObjName, "vaultnpc")
                            or _strFind(lowerObjName, "merchant")
                            or _strFind(lowerObjName, "vendor")
                            or _strFind(lowerObjName, "safezone")
                            or _strFind(lowerObjName, "preview")
                            or _strFind(lowerObjName, "frontend")

                        if not isSafezoneNPC then
                            local isZombieName = _strFind(lowerObjName, "zombie") or _strFind(lowerObjName, "boss") or _strFind(lowerObjName, "npc")
                            local hum = obj:FindFirstChildOfClass("Humanoid")
                            if isZombieName or (hum and hum.Health > 0) then
                                local _, root, head, torso, resolvedHum = EvaluateVisibleRig(obj)
                                if IsModelAlive(obj, resolvedHum) then
                                    claimedModels[obj] = true
                                    local cleanName = _strGsub(obj.Name, "_rc%d+:[%w%-]+:%d+", "")
                                    newEntities[obj] = {
                                        Model = obj,
                                        Player = nil,
                                        Name = "บอท: " .. cleanName,
                                        IsNPC = true,
                                        IsEnemy = true,
                                        Root = root,
                                        Head = head,
                                        Torso = torso,
                                        Humanoid = resolvedHum,
                                        Weapon = nil,
                                        TeamColor = nil
                                    }
                                end
                            end
                        end
                    end
                end
            end

            -- 3. Scan Dropped Items / Crates / Lockboxes
            if Config.ESPItems then
                local lootFolderNames = {
                    "WarZWorldDrops", "WarZSummonCrates", "WarZPendingDrops_" .. tostring(LocalPlayer.UserId),
                    "WarzLoot", "DroppedItems", "BloxZWorldLoot", "WarZLockboxes", "Drops", "Items", "Loot"
                }

                for _, fName in ipairs(lootFolderNames) do
                    local lFolder = Workspace:FindFirstChild(fName)
                    if lFolder then
                        for _, itemObj in ipairs(lFolder:GetChildren()) do
                            if itemObj:IsA("Model") or itemObj:IsA("BasePart") or itemObj:IsA("Tool") then
                                local part = itemObj:IsA("BasePart") and itemObj or itemObj:FindFirstChild("Handle") or itemObj:FindFirstChildWhichIsA("BasePart", true)
                                local itemName = itemObj:GetAttribute("ItemName") or itemObj:GetAttribute("Name") or itemObj:GetAttribute("ItemId") or itemObj.Name
                                newItems[itemObj] = {
                                    Model = itemObj,
                                    Part = part,
                                    Name = tostring(itemName)
                                }
                            end
                        end
                    end
                end

                for _, obj in ipairs(Workspace:GetChildren()) do
                    if obj:IsA("Tool") and not newItems[obj] then
                        local part = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
                        newItems[obj] = {Model = obj, Part = part, Name = obj.Name}
                    end
                end
            end

            -- 4. Scan Map Extras (Vehicles, LogoutBodies, Shields)
            if Config.ESPExtras then
                local vehicleFolder = Workspace:FindFirstChild("WarZVehicles") or Workspace:FindFirstChild("Vehicles")
                if vehicleFolder then
                    for _, vObj in ipairs(vehicleFolder:GetChildren()) do
                        if vObj:IsA("Model") or vObj:IsA("BasePart") then
                            local part = vObj:IsA("BasePart") and vObj or vObj:FindFirstChildWhichIsA("BasePart", true)
                            newExtras[vObj] = {
                                Model = vObj,
                                Part = part,
                                Name = "รถ: " .. vObj.Name,
                                Color = Color3.fromRGB(65, 205, 255)
                            }
                        end
                    end
                end

                local logoutFolder = Workspace:FindFirstChild("LogoutBodies")
                if logoutFolder then
                    for _, bObj in ipairs(logoutFolder:GetChildren()) do
                        if bObj:IsA("Model") or bObj:IsA("BasePart") then
                            local part = bObj:IsA("BasePart") and bObj or bObj:FindFirstChildWhichIsA("BasePart", true)
                            newExtras[bObj] = {
                                Model = bObj,
                                Part = part,
                                Name = "ร่างสลบ: " .. bObj.Name,
                                Color = Color3.fromRGB(255, 145, 55)
                            }
                        end
                    end
                end

                for _, obj in ipairs(Workspace:GetChildren()) do
                    if obj.Name == "PlacedShield" and (obj:IsA("Model") or obj:IsA("BasePart")) then
                        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                        newExtras[obj] = {
                            Model = obj,
                            Part = part,
                            Name = "โล่ตั้งพื้น",
                            Color = Color3.fromRGB(185, 130, 255)
                        }
                    end
                end
            end

            ActiveEntities = newEntities
            DroppedItemEntries = newItems
            ExtraObjectEntries = newExtras
            task.wait(0.28)
        end
    end
end)

-- ==========================================
-- STEALTH INDIRECT OVERLAYS (ZERO WORKSPACE FOOTPRINT + ANTI-SWAY DEADZONE + DIRTY CACHE)
-- ==========================================

-- 1. Fullscreen ViewportFrame for 3D Silhouette Mirroring
local ViewportESP = Instance.new("ViewportFrame")
ViewportESP.Name = "ProScriptViewportESP"
ViewportESP.Parent = ScreenGui
ViewportESP.BackgroundTransparency = 1
ViewportESP.Size = UDim2.new(1, 0, 1, 0)
ViewportESP.ImageTransparency = 0.35
ViewportESP.Ambient = Color3.fromRGB(255, 255, 255)
ViewportESP.LightColor = Color3.fromRGB(255, 255, 255)
ViewportESP.LightDirection = Vector3.new(0, -1, 0)
ViewportESP.ZIndex = 10
ViewportESP.Visible = false

-- 2. Fullscreen HUD Layer for Stabilized 2D Boxes, Tracers, LookLines & HeadDots
local ESPOverlayFrame = Instance.new("Frame")
ESPOverlayFrame.Name = "ProScriptESPOverlay"
ESPOverlayFrame.Parent = ScreenGui
ESPOverlayFrame.BackgroundTransparency = 1
ESPOverlayFrame.Size = UDim2.new(1, 0, 1, 0)
ESPOverlayFrame.ZIndex = 12

-- 3. Draggable 2D Tactical Mini-Radar (Top-Right Corner, Clamped to Screen)
local RadarFrame = Instance.new("Frame")
RadarFrame.Name = "ProScriptRadar"
RadarFrame.Parent = ScreenGui
RadarFrame.BackgroundColor3 = Theme.Background
RadarFrame.BackgroundTransparency = 0.22
RadarFrame.Position = UDim2.new(1, -154, 0, 24)
RadarFrame.Size = UDim2.new(0, 132, 0, 132)
RadarFrame.Visible = false
RadarFrame.ZIndex = 90
_tblInsert(ThemeElements.MainBg, RadarFrame)

do
    local RadarCorner = Instance.new("UICorner")
    RadarCorner.CornerRadius = UDim.new(1, 0)
    RadarCorner.Parent = RadarFrame

    local RadarStroke = Instance.new("UIStroke")
    RadarStroke.Color = Theme.AccentLight
    RadarStroke.Thickness = 1.6
    RadarStroke.Transparency = 0.25
    RadarStroke.Parent = RadarFrame

    local RadarCrossH = Instance.new("Frame")
    RadarCrossH.Parent = RadarFrame
    RadarCrossH.AnchorPoint = Vector2.new(0.5, 0.5)
    RadarCrossH.Position = UDim2.new(0.5, 0, 0.5, 0)
    RadarCrossH.Size = UDim2.new(0.86, 0, 0, 1)
    RadarCrossH.BackgroundColor3 = Theme.Stroke
    RadarCrossH.BackgroundTransparency = 0.45
    RadarCrossH.BorderSizePixel = 0
    RadarCrossH.ZIndex = 91

    local RadarCrossV = Instance.new("Frame")
    RadarCrossV.Parent = RadarFrame
    RadarCrossV.AnchorPoint = Vector2.new(0.5, 0.5)
    RadarCrossV.Position = UDim2.new(0.5, 0, 0.5, 0)
    RadarCrossV.Size = UDim2.new(0, 1, 0.86, 0)
    RadarCrossV.BackgroundColor3 = Theme.Stroke
    RadarCrossV.BackgroundTransparency = 0.45
    RadarCrossV.BorderSizePixel = 0
    RadarCrossV.ZIndex = 91

    local RadarCenterDot = Instance.new("Frame")
    RadarCenterDot.Parent = RadarFrame
    RadarCenterDot.AnchorPoint = Vector2.new(0.5, 0.5)
    RadarCenterDot.Position = UDim2.new(0.5, 0, 0.5, 0)
    RadarCenterDot.Size = UDim2.new(0, 6, 0, 6)
    RadarCenterDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    RadarCenterDot.BorderSizePixel = 0
    RadarCenterDot.ZIndex = 93

    local RadarCenterCorner = Instance.new("UICorner")
    RadarCenterCorner.CornerRadius = UDim.new(1, 0)
    RadarCenterCorner.Parent = RadarCenterDot
end

MakeDraggable(RadarFrame, RadarFrame, nil, true)

-- Viewport Resize Listener (Re-scales MainFrame and keeps OpenButton/Radar inside viewport)
TrackConnection(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
    BaseScale = GetResponsiveBaseScale()
    if MainFrame.Visible then
        MainScale.Scale = BaseScale
    end
    ClampWidgetToViewport(OpenButton, 8)
    ClampWidgetToViewport(RadarFrame, 8)
end))

-- Helper: Draw a 2D Line on HUD Frame without creating Workspace objects
local function UpdateHudLine(lineFrame, x1, y1, x2, y2, thickness, color)
    local dx = x2 - x1
    local dy = y2 - y1
    local len = _mathSqrt(dx * dx + dy * dy)
    if len < 1 then
        if lineFrame.Visible then lineFrame.Visible = false end
        return
    end
    lineFrame.Position = UDim2.new(0, (x1 + x2) * 0.5, 0, (y1 + y2) * 0.5)
    lineFrame.Size = UDim2.new(0, len, 0, thickness)
    lineFrame.Rotation = _mathDeg(_mathAtan2(dy, dx))
    if lineFrame.BackgroundColor3 ~= color then
        lineFrame.BackgroundColor3 = color
    end
    if not lineFrame.Visible then
        lineFrame.Visible = true
    end
end

local OverheadCache = {}
local TagCache = {}

local function CreateStealthEntityUI(modelKey)
    local bbg = Instance.new("BillboardGui")
    bbg.Name = "ProScriptOverhead"
    bbg.Parent = ScreenGui
    bbg.AlwaysOnTop = true
    bbg.ResetOnSpawn = false
    bbg.LightInfluence = 0
    bbg.Size = UDim2.new(0, 220, 0, 44)
    bbg.StudsOffsetWorldSpace = Vector3.new(0, 3.15, 0)
    bbg.MaxDistance = Config.ESPMaxDist / 0.28
    bbg.Enabled = false

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Parent = bbg
    nameLbl.BackgroundTransparency = 1
    nameLbl.Position = UDim2.new(0, 0, 0, 0)
    nameLbl.Size = UDim2.new(1, 0, 0, 16)
    nameLbl.Font = Typography.FontBold
    nameLbl.TextColor3 = ActiveESPColor
    nameLbl.TextStrokeTransparency = 0.15
    nameLbl.TextSize = 12
    nameLbl.Visible = false

    local hbBg = Instance.new("Frame")
    hbBg.Parent = bbg
    hbBg.AnchorPoint = Vector2.new(0.5, 0)
    hbBg.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    hbBg.BorderSizePixel = 0
    hbBg.Position = UDim2.new(0.5, 0, 0, 18)
    hbBg.Size = UDim2.new(0, 62, 0, 4)
    hbBg.Visible = false

    local hbCorner = Instance.new("UICorner")
    hbCorner.CornerRadius = UDim.new(1, 0)
    hbCorner.Parent = hbBg

    local hbFill = Instance.new("Frame")
    hbFill.Parent = hbBg
    hbFill.BackgroundColor3 = Theme.AccentLight
    hbFill.BorderSizePixel = 0
    hbFill.Size = UDim2.new(1, 0, 1, 0)

    local hbFillCorner = Instance.new("UICorner")
    hbFillCorner.CornerRadius = UDim.new(1, 0)
    hbFillCorner.Parent = hbFill

    local wepLbl = Instance.new("TextLabel")
    wepLbl.Parent = bbg
    wepLbl.BackgroundTransparency = 1
    wepLbl.Position = UDim2.new(0, 0, 0, 24)
    wepLbl.Size = UDim2.new(1, 0, 0, 14)
    wepLbl.Font = Typography.FontMedium
    wepLbl.TextColor3 = Color3.fromRGB(230, 240, 235)
    wepLbl.TextStrokeTransparency = 0.2
    wepLbl.TextSize = 11
    wepLbl.Visible = false

    local boxFrame = Instance.new("Frame")
    boxFrame.Parent = ESPOverlayFrame
    boxFrame.BackgroundColor3 = ActiveESPColor
    boxFrame.BackgroundTransparency = 0.90
    boxFrame.BorderSizePixel = 0
    boxFrame.Visible = false
    boxFrame.ZIndex = 13

    local boxStroke = Instance.new("UIStroke")
    boxStroke.Color = ActiveESPColor
    boxStroke.Thickness = Config.ESPThickness
    boxStroke.Transparency = 0.05
    boxStroke.Parent = boxFrame

    local tracerLine = Instance.new("Frame")
    tracerLine.Parent = ESPOverlayFrame
    tracerLine.AnchorPoint = Vector2.new(0.5, 0.5)
    tracerLine.BorderSizePixel = 0
    tracerLine.BackgroundColor3 = ActiveESPColor
    tracerLine.BackgroundTransparency = 0.15
    tracerLine.Visible = false
    tracerLine.ZIndex = 12

    local lookLine = Instance.new("Frame")
    lookLine.Parent = ESPOverlayFrame
    lookLine.AnchorPoint = Vector2.new(0.5, 0.5)
    lookLine.BorderSizePixel = 0
    lookLine.BackgroundColor3 = Color3.fromRGB(255, 235, 90)
    lookLine.BackgroundTransparency = 0.1
    lookLine.Visible = false
    lookLine.ZIndex = 14

    local headDot = Instance.new("Frame")
    headDot.Parent = ESPOverlayFrame
    headDot.AnchorPoint = Vector2.new(0.5, 0.5)
    headDot.Size = UDim2.new(0, 7, 0, 7)
    headDot.BackgroundColor3 = ActiveESPColor
    headDot.BorderSizePixel = 0
    headDot.Visible = false
    headDot.ZIndex = 15

    local hdc = Instance.new("UICorner")
    hdc.CornerRadius = UDim.new(1, 0)
    hdc.Parent = headDot

    local hds = Instance.new("UIStroke")
    hds.Color = Color3.fromRGB(255, 255, 255)
    hds.Thickness = 1
    hds.Parent = headDot

    local radarDot = Instance.new("Frame")
    radarDot.Parent = RadarFrame
    radarDot.AnchorPoint = Vector2.new(0.5, 0.5)
    radarDot.Size = UDim2.new(0, 6, 0, 6)
    radarDot.BackgroundColor3 = ActiveESPColor
    radarDot.BorderSizePixel = 0
    radarDot.Visible = false
    radarDot.ZIndex = 92

    local rdc = Instance.new("UICorner")
    rdc.CornerRadius = UDim.new(1, 0)
    rdc.Parent = radarDot

    local silPart = Instance.new("Part")
    silPart.Name = "ProxyRig"
    silPart.Anchored = true
    silPart.CanCollide = false
    silPart.Material = Enum.Material.Neon
    silPart.Size = Vector3.new(2.2, 5.2, 1.2)
    silPart.Color = ActiveESPColor
    silPart.Transparency = 1
    silPart.Parent = ViewportESP

    OverheadCache[modelKey] = {
        BBG = bbg,
        NameLbl = nameLbl,
        HealthBG = hbBg,
        HealthFill = hbFill,
        WeaponLbl = wepLbl,
        BoxFrame = boxFrame,
        BoxStroke = boxStroke,
        TracerLine = tracerLine,
        LookLine = lookLine,
        HeadDot = headDot,
        RadarDot = radarDot,
        SilPart = silPart,
        SmoothedPos = nil,
        LastMeters = -1,
        LastColor = nil,
        LastThickness = -1
    }
end

local function DestroyStealthEntityUI(modelKey)
    local ui = OverheadCache[modelKey]
    if not ui then return end
    pcall(function() if ui.BBG then ui.BBG:Destroy() end end)
    pcall(function() if ui.BoxFrame then ui.BoxFrame:Destroy() end end)
    pcall(function() if ui.TracerLine then ui.TracerLine:Destroy() end end)
    pcall(function() if ui.LookLine then ui.LookLine:Destroy() end end)
    pcall(function() if ui.HeadDot then ui.HeadDot:Destroy() end end)
    pcall(function() if ui.RadarDot then ui.RadarDot:Destroy() end end)
    pcall(function() if ui.SilPart then ui.SilPart:Destroy() end end)
    OverheadCache[modelKey] = nil
end

local function CreateFloatingTag3D(objKey)
    local bbg = Instance.new("BillboardGui")
    bbg.Name = "ProScriptTag"
    bbg.Parent = ScreenGui
    bbg.AlwaysOnTop = true
    bbg.ResetOnSpawn = false
    bbg.LightInfluence = 0
    bbg.Size = UDim2.new(0, 220, 0, 18)
    bbg.StudsOffsetWorldSpace = Vector3.new(0, 1.35, 0)
    bbg.MaxDistance = Config.ESPMaxDist / 0.28
    bbg.Enabled = false

    local tag = Instance.new("TextLabel")
    tag.Parent = bbg
    tag.BackgroundTransparency = 1
    tag.Size = UDim2.new(1, 0, 1, 0)
    tag.Font = Typography.FontBold
    tag.TextColor3 = Color3.fromRGB(255, 215, 55)
    tag.TextStrokeTransparency = 0.15
    tag.TextSize = 12

    TagCache[objKey] = {BBG = bbg, Label = tag, LastMeters = -1}
end

-- Fast Slide, Fast Car & Fly Physics Loop
local FlyBV, FlyBG = nil, nil

TrackConnection(RunService.RenderStepped:Connect(function()
    if not ScreenGui.Parent then return end
    if not (Config.FastSlide or Config.FastCar or Config.FlyMode or FlyBV or FlyBG) then return end

    Camera = Workspace.CurrentCamera
    if not Camera then return end

    local myChar, myHum, myHrp = GetLocalAnatomy()
    if myChar and myHrp then
        if Config.FastSlide and (not myHum or not myHum.SeatPart) then
            local moveDir = GetActiveMoveDirection(myHum)
            if moveDir.Magnitude > 0.02 then
                local isSliding = isSlideKeyHeld
                    or (myHum and myHum.HipHeight < 1.2 and myHum.RigType == Enum.HumanoidRigType.R15)
                    or myHrp:FindFirstChildOfClass("BodyVelocity")
                    or myHrp:FindFirstChildOfClass("LinearVelocity")
                if isSliding then
                    local slideVec = moveDir * Config.SlideSpeed
                    myHrp.AssemblyLinearVelocity = Vector3.new(slideVec.X, myHrp.AssemblyLinearVelocity.Y, slideVec.Z)
                end
            end
        end

        local seat = myHum and myHum.SeatPart
        if Config.FastCar and seat and seat:IsA("BasePart") then
            if seat:IsA("VehicleSeat") then
                seat.MaxSpeed = Config.CarSpeed
                seat.Torque = _mathMax(seat.Torque, 55000)
                if _mathAbs(seat.ThrottleFloat) > 0.05 then
                    local forwardDir = seat.CFrame.LookVector * seat.ThrottleFloat
                    local currentVel = seat.AssemblyLinearVelocity
                    local targetVel = forwardDir * Config.CarSpeed
                    seat.AssemblyLinearVelocity = currentVel:Lerp(Vector3.new(targetVel.X, currentVel.Y, targetVel.Z), 0.18)
                end
            else
                local moveDir = GetActiveMoveDirection(myHum)
                if moveDir.Magnitude > 0.02 then
                    local moveVel = moveDir * Config.CarSpeed
                    seat.AssemblyLinearVelocity = seat.AssemblyLinearVelocity:Lerp(Vector3.new(moveVel.X, seat.AssemblyLinearVelocity.Y, moveVel.Z), 0.18)
                end
            end
        end

        if Config.FlyMode then
            if not FlyBV or FlyBV.Parent ~= myHrp then
                FlyBV = Instance.new("BodyVelocity")
                FlyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
                FlyBV.Velocity = Vector3.zero
                FlyBV.Parent = myHrp
            end
            if not FlyBG or FlyBG.Parent ~= myHrp then
                FlyBG = Instance.new("BodyGyro")
                FlyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
                FlyBG.P = 9e4
                FlyBG.Parent = myHrp
            end
            if myHum then myHum.PlatformStand = true end
            FlyBG.CFrame = Camera.CFrame

            local moveDir = GetActiveMoveDirection(myHum)
            local verticalBoost = 0
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) or MobileFlyUpHeld then
                verticalBoost = 1
            elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or MobileFlyDownHeld then
                verticalBoost = -1
            end

            if moveDir.Magnitude > 0.02 or verticalBoost ~= 0 then
                local camLook = Camera.CFrame.LookVector
                local camRight = Camera.CFrame.RightVector
                local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
                local forwardDot = (flatLook.Magnitude > 0.01) and moveDir:Dot(flatLook.Unit) or 0
                local rightDot = moveDir:Dot(Vector3.new(camRight.X, 0, camRight.Z).Unit)
                local flyDir = (camLook * forwardDot + camRight * rightDot) + Vector3.new(0, verticalBoost, 0)
                if flyDir.Magnitude > 0.01 then
                    FlyBV.Velocity = flyDir.Unit * Config.FlySpeed
                else
                    FlyBV.Velocity = moveDir.Unit * Config.FlySpeed
                end
            else
                FlyBV.Velocity = Vector3.zero
            end
        else
            if FlyBV then FlyBV:Destroy() FlyBV = nil end
            if FlyBG then FlyBG:Destroy() FlyBG = nil end
            if myHum and myHum.PlatformStand then
                myHum.PlatformStand = false
            end
        end
    end
end))

-- ==========================================
-- STEALTH INDIRECT ESP RENDERER (0% IDLE CPU + DIRTY-FLAG CACHE + PRE-ALLOCATED VECTORS)
-- ==========================================
local VEC_TOP_OFFSET = Vector3.new(0, 2.65, 0)
local VEC_BOT_OFFSET = Vector3.new(0, 2.95, 0)
local VEC_LOOK_OFFSET = Vector3.new(0, 2.1, 0)
local LOOK_COLOR = Color3.fromRGB(255, 235, 90)
local ITEM_COLOR = Color3.fromRGB(255, 215, 55)

local WasESPMasterOn = false
local TagUpdateCounter = 0

TrackConnection(RunService.Heartbeat:Connect(function()
    if not ScreenGui.Parent then return end

    -- Instant 0% CPU early exit when ESP is off
    if not Config.ESPMaster then
        if WasESPMasterOn then
            WasESPMasterOn = false
            ViewportESP.Visible = false
            RadarFrame.Visible = false
            for modelKey, _ in pairs(OverheadCache) do
                DestroyStealthEntityUI(modelKey)
            end
            for objKey, tagEntry in pairs(TagCache) do
                pcall(function() tagEntry.BBG:Destroy() end)
                TagCache[objKey] = nil
            end
        end
        return
    end
    WasESPMasterOn = true

    Camera = Workspace.CurrentCamera
    if not Camera then return end

    local _, _, myHrp = GetLocalAnatomy()
    local refOrigin = (myHrp and myHrp.Parent and myHrp.Position) or Camera.CFrame.Position
    local maxStuds = Config.ESPMaxDist / 0.28
    local vpSize = Camera.ViewportSize
    local tracerOriginX = vpSize.X * 0.5
    local tracerOriginY = (Config.ESPTracerOrigin == "กลางจอ") and (vpSize.Y * 0.5) or (vpSize.Y - 10)

    local showSil = Config.ESPSilhouette
    if ViewportESP.Visible ~= showSil then ViewportESP.Visible = showSil end
    if showSil then ViewportESP.CurrentCamera = Camera end

    local showRadar = Config.ESPRadar
    if RadarFrame.Visible ~= showRadar then RadarFrame.Visible = showRadar end

    local cosYaw, sinYaw = 0, 0
    if showRadar then
        local camLook = Camera.CFrame.LookVector
        local camYaw = _mathAtan2(-camLook.X, -camLook.Z)
        cosYaw = _mathCos(camYaw)
        sinYaw = _mathSin(camYaw)
    end

    local visitedModels = {}

    for model, entity in pairs(ActiveEntities) do
        if model and model.Parent then
            visitedModels[model] = true
            local ui = OverheadCache[model]
            if not ui then
                CreateStealthEntityUI(model)
                ui = OverheadCache[model]
            end

            local hum = entity.Humanoid
            local shouldRenderEntity = entity.IsEnemy and ((not entity.IsNPC) or Config.ESPZombies)
            local anchorPart = (entity.Torso and entity.Torso.Parent and entity.Torso)
                or (entity.Root and entity.Root.Parent and entity.Root)
                or (entity.Head and entity.Head.Parent and entity.Head)

            if shouldRenderEntity and anchorPart and IsModelAlive(model, hum) then
                local rawPos = anchorPart.Position
                if not ui.SmoothedPos or (rawPos - ui.SmoothedPos).Magnitude > 14 then
                    ui.SmoothedPos = rawPos
                elseif (rawPos - ui.SmoothedPos).Magnitude > 0.28 then
                    ui.SmoothedPos = ui.SmoothedPos:Lerp(rawPos, 0.45)
                end

                local stablePos = ui.SmoothedPos
                local worldDist = (stablePos - refOrigin).Magnitude
                local meters = _mathFloor(worldDist * 0.28)

                if meters <= Config.ESPMaxDist then
                    local activeColor = GetActiveESPColor(entity)
                    local thickness = Config.ESPThickness
                    local colorChanged = (ui.LastColor ~= activeColor)
                    local thickChanged = (ui.LastThickness ~= thickness)
                    local distChanged = (ui.LastMeters ~= meters)

                    ui.LastColor = activeColor
                    ui.LastThickness = thickness
                    ui.LastMeters = meters

                    -- 1. Stabilized WorldSpace Overhead Info
                    local showOverhead = Config.ESPNameDist or Config.ESPHealth or Config.ESPWeapon
                    if ui.BBG.Adornee ~= anchorPart then ui.BBG.Adornee = anchorPart end
                    if ui.BBG.MaxDistance ~= maxStuds then ui.BBG.MaxDistance = maxStuds end
                    if ui.BBG.Enabled ~= showOverhead then ui.BBG.Enabled = showOverhead end

                    if Config.ESPNameDist then
                        if not ui.NameLbl.Visible then ui.NameLbl.Visible = true end
                        if colorChanged then ui.NameLbl.TextColor3 = activeColor end
                        if distChanged then
                            ui.NameLbl.Text = _strFormat("%s (%d ม.)", entity.Name, meters)
                        end
                    elseif ui.NameLbl.Visible then
                        ui.NameLbl.Visible = false
                    end

                    if Config.ESPHealth then
                        if not ui.HealthBG.Visible then ui.HealthBG.Visible = true end
                        local curHp = (hum and hum.Health) or (model:GetAttribute("Health")) or (model:GetAttribute("HP")) or 100
                        local maxHp = (hum and hum.MaxHealth) or (model:GetAttribute("MaxHealth")) or 100
                        local hpRatio = _mathClamp(curHp / _mathMax(maxHp, 1), 0, 1)
                        ui.HealthFill.Size = UDim2.new(hpRatio, 0, 1, 0)
                        ui.HealthFill.BackgroundColor3 = Color3.fromRGB(255 * (1 - hpRatio), 255 * hpRatio, 65)
                    elseif ui.HealthBG.Visible then
                        ui.HealthBG.Visible = false
                    end

                    if Config.ESPWeapon and entity.Weapon then
                        if not ui.WeaponLbl.Visible then ui.WeaponLbl.Visible = true end
                        local wepStr = tostring(entity.Weapon)
                        if ui.WeaponLbl.Text ~= wepStr then ui.WeaponLbl.Text = wepStr end
                    elseif ui.WeaponLbl.Visible then
                        ui.WeaponLbl.Visible = false
                    end

                    -- 2. ViewportFrame 3D Silhouette Proxy
                    if showSil and ui.SilPart then
                        if colorChanged then ui.SilPart.Color = activeColor end
                        if ui.SilPart.Transparency ~= 0.2 then ui.SilPart.Transparency = 0.2 end
                        ui.SilPart.CFrame = CFrame.new(stablePos) * anchorPart.CFrame.Rotation
                    elseif ui.SilPart and ui.SilPart.Transparency ~= 1 then
                        ui.SilPart.Transparency = 1
                    end

                    -- 3. 2D Tactical Radar Blip
                    if showRadar then
                        local relX = stablePos.X - refOrigin.X
                        local relZ = stablePos.Z - refOrigin.Z
                        local rotX = relX * cosYaw - relZ * sinYaw
                        local rotZ = relX * sinYaw + relZ * cosYaw
                        local radarScale = 56 / _mathMax(Config.ESPMaxDist, 100)
                        local blipX = rotX * 0.28 * radarScale
                        local blipY = rotZ * 0.28 * radarScale
                        local mag = _mathSqrt(blipX * blipX + blipY * blipY)
                        if mag > 56 then
                            blipX = (blipX / mag) * 56
                            blipY = (blipY / mag) * 56
                        end
                        ui.RadarDot.Position = UDim2.new(0.5, blipX, 0.5, blipY)
                        if colorChanged then ui.RadarDot.BackgroundColor3 = activeColor end
                        if not ui.RadarDot.Visible then ui.RadarDot.Visible = true end
                    elseif ui.RadarDot.Visible then
                        ui.RadarDot.Visible = false
                    end

                    -- 4. Stabilized 2D Box, Tracer, HeadDot & LookLine
                    local needProjection = Config.ESPBox2D or Config.ESPTracer or Config.ESPHeadDot or Config.ESPLookLine
                    if needProjection then
                        local topPt, topVis = Camera:WorldToViewportPoint(stablePos + VEC_TOP_OFFSET)
                        local botPt, botVis = Camera:WorldToViewportPoint(stablePos - VEC_BOT_OFFSET)
                        local centerPt, centerVis = Camera:WorldToViewportPoint(stablePos)

                        if centerVis and centerPt.Z > 0 and (topVis or botVis) then
                            local boxH = _mathMax(_mathAbs(botPt.Y - topPt.Y), 10)
                            local boxW = boxH * 0.58

                            if Config.ESPBox2D then
                                ui.BoxFrame.Position = UDim2.new(0, centerPt.X - boxW * 0.5, 0, topPt.Y)
                                ui.BoxFrame.Size = UDim2.new(0, boxW, 0, boxH)
                                if colorChanged then
                                    ui.BoxFrame.BackgroundColor3 = activeColor
                                    ui.BoxStroke.Color = activeColor
                                end
                                if thickChanged then ui.BoxStroke.Thickness = thickness end
                                if not ui.BoxFrame.Visible then ui.BoxFrame.Visible = true end
                            elseif ui.BoxFrame.Visible then
                                ui.BoxFrame.Visible = false
                            end

                            if Config.ESPTracer then
                                UpdateHudLine(ui.TracerLine, tracerOriginX, tracerOriginY, centerPt.X, botPt.Y, thickness, activeColor)
                            elseif ui.TracerLine.Visible then
                                ui.TracerLine.Visible = false
                            end

                            if Config.ESPHeadDot then
                                local headScreenY = topPt.Y + (boxH * 0.14)
                                ui.HeadDot.Position = UDim2.new(0, centerPt.X, 0, headScreenY)
                                if colorChanged then ui.HeadDot.BackgroundColor3 = activeColor end
                                if not ui.HeadDot.Visible then ui.HeadDot.Visible = true end
                            elseif ui.HeadDot.Visible then
                                ui.HeadDot.Visible = false
                            end

                            if Config.ESPLookLine then
                                local lookOrigin = stablePos + VEC_LOOK_OFFSET
                                local lookEndWorld = lookOrigin + (anchorPart.CFrame.LookVector * 6)
                                local lookStartScreen = Camera:WorldToViewportPoint(lookOrigin)
                                local lookEndScreen, lookEndVis = Camera:WorldToViewportPoint(lookEndWorld)
                                if lookEndVis and lookEndScreen.Z > 0 then
                                    UpdateHudLine(ui.LookLine, lookStartScreen.X, lookStartScreen.Y, lookEndScreen.X, lookEndScreen.Y, _mathMax(1, thickness * 0.8), LOOK_COLOR)
                                elseif ui.LookLine.Visible then
                                    ui.LookLine.Visible = false
                                end
                            elseif ui.LookLine.Visible then
                                ui.LookLine.Visible = false
                            end
                        else
                            if ui.BoxFrame.Visible then ui.BoxFrame.Visible = false end
                            if ui.TracerLine.Visible then ui.TracerLine.Visible = false end
                            if ui.HeadDot.Visible then ui.HeadDot.Visible = false end
                            if ui.LookLine.Visible then ui.LookLine.Visible = false end
                        end
                    else
                        if ui.BoxFrame.Visible then ui.BoxFrame.Visible = false end
                        if ui.TracerLine.Visible then ui.TracerLine.Visible = false end
                        if ui.HeadDot.Visible then ui.HeadDot.Visible = false end
                        if ui.LookLine.Visible then ui.LookLine.Visible = false end
                    end
                else
                    if ui.BBG.Enabled then ui.BBG.Enabled = false end
                    if ui.BoxFrame.Visible then ui.BoxFrame.Visible = false end
                    if ui.TracerLine.Visible then ui.TracerLine.Visible = false end
                    if ui.HeadDot.Visible then ui.HeadDot.Visible = false end
                    if ui.LookLine.Visible then ui.LookLine.Visible = false end
                    if ui.RadarDot.Visible then ui.RadarDot.Visible = false end
                    if ui.SilPart and ui.SilPart.Transparency ~= 1 then ui.SilPart.Transparency = 1 end
                end
            else
                if ui.BBG.Enabled then ui.BBG.Enabled = false end
                if ui.BoxFrame.Visible then ui.BoxFrame.Visible = false end
                if ui.TracerLine.Visible then ui.TracerLine.Visible = false end
                if ui.HeadDot.Visible then ui.HeadDot.Visible = false end
                if ui.LookLine.Visible then ui.LookLine.Visible = false end
                if ui.RadarDot.Visible then ui.RadarDot.Visible = false end
                if ui.SilPart and ui.SilPart.Transparency ~= 1 then ui.SilPart.Transparency = 1 end
            end
        end
    end

    for modelKey, _ in pairs(OverheadCache) do
        if not visitedModels[modelKey] or not modelKey.Parent then
            DestroyStealthEntityUI(modelKey)
        end
    end

    -- 3D BillboardGui Tags for Dropped Items & Map Extras (Throttled every 3 frames since BillboardGui tracks 3D natively)
    TagUpdateCounter = TagUpdateCounter + 1
    if TagUpdateCounter >= 3 then
        TagUpdateCounter = 0
        local visitedTags = {}

        if Config.ESPItems then
            for itemObj, itemData in pairs(DroppedItemEntries) do
                if itemObj and itemObj.Parent then
                    local adornee = (itemData.Part and itemData.Part.Parent and itemData.Part) or itemObj
                    local pos = GetObjectWorldPosition(itemObj, itemData.Part)
                    if pos then
                        visitedTags[itemObj] = true
                        local tagEntry = TagCache[itemObj]
                        if not tagEntry then
                            CreateFloatingTag3D(itemObj)
                            tagEntry = TagCache[itemObj]
                        end
                        local distMeters = _mathFloor((pos - refOrigin).Magnitude * 0.28)
                        if distMeters <= Config.ESPMaxDist then
                            if tagEntry.BBG.Adornee ~= adornee then tagEntry.BBG.Adornee = adornee end
                            if tagEntry.BBG.MaxDistance ~= maxStuds then tagEntry.BBG.MaxDistance = maxStuds end
                            if not tagEntry.BBG.Enabled then tagEntry.BBG.Enabled = true end
                            if tagEntry.LastMeters ~= distMeters then
                                tagEntry.LastMeters = distMeters
                                tagEntry.Label.TextColor3 = ITEM_COLOR
                                tagEntry.Label.Text = _strFormat("ของดรอป: %s (%d ม.)", itemData.Name, distMeters)
                            end
                        elseif tagEntry.BBG.Enabled then
                            tagEntry.BBG.Enabled = false
                        end
                    end
                end
            end
        end

        if Config.ESPExtras then
            for extraObj, extraData in pairs(ExtraObjectEntries) do
                if extraObj and extraObj.Parent then
                    local adornee = (extraData.Part and extraData.Part.Parent and extraData.Part) or extraObj
                    local pos = GetObjectWorldPosition(extraObj, extraData.Part)
                    if pos then
                        visitedTags[extraObj] = true
                        local tagEntry = TagCache[extraObj]
                        if not tagEntry then
                            CreateFloatingTag3D(extraObj)
                            tagEntry = TagCache[extraObj]
                        end
                        local distMeters = _mathFloor((pos - refOrigin).Magnitude * 0.28)
                        if distMeters <= Config.ESPMaxDist then
                            if tagEntry.BBG.Adornee ~= adornee then tagEntry.BBG.Adornee = adornee end
                            if tagEntry.BBG.MaxDistance ~= maxStuds then tagEntry.BBG.MaxDistance = maxStuds end
                            if not tagEntry.BBG.Enabled then tagEntry.BBG.Enabled = true end
                            if tagEntry.LastMeters ~= distMeters then
                                tagEntry.LastMeters = distMeters
                                tagEntry.Label.TextColor3 = extraData.Color
                                tagEntry.Label.Text = _strFormat("%s (%d ม.)", extraData.Name, distMeters)
                            end
                        elseif tagEntry.BBG.Enabled then
                            tagEntry.BBG.Enabled = false
                        end
                    end
                end
            end
        end

        for objKey, tagEntry in pairs(TagCache) do
            if not visitedTags[objKey] or not objKey.Parent then
                pcall(function() tagEntry.BBG:Destroy() end)
                TagCache[objKey] = nil
            end
        end
    end
end))

-- ==========================================
-- STEALTH HIGHLIGHT CHAMS MANAGER (STORED IN gethui, ZERO WORKSPACE INSTANCES)
-- ==========================================
local HLFolder = Instance.new("Folder")
HLFolder.Name = "ProScriptStealthChams"
HLFolder.Parent = ScreenGui

local ActiveHighlights = {}

local function SetModelHighlight(targetModel, color, enabled)
    if not targetModel or not targetModel.Parent then return end
    local hl = ActiveHighlights[targetModel]

    if enabled then
        if not hl or not hl.Parent then
            hl = Instance.new("Highlight")
            hl.Name = "StealthHL"
            hl.FillTransparency = 0.52
            hl.OutlineTransparency = 0.0
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = targetModel
            hl.Parent = HLFolder
            ActiveHighlights[targetModel] = hl
        end
        if hl.Adornee ~= targetModel then hl.Adornee = targetModel end
        if hl.FillColor ~= color then
            hl.FillColor = color
            hl.OutlineColor = color
        end
        if not hl.Enabled then hl.Enabled = true end
    else
        if hl then pcall(function() hl:Destroy() end) end
        ActiveHighlights[targetModel] = nil
    end
end

task.spawn(function()
    while ScreenGui.Parent do
        if not Config.ESPMaster then
            if next(ActiveHighlights) ~= nil then
                for model, _ in pairs(ActiveHighlights) do
                    SetModelHighlight(model, Color3.new(1, 1, 1), false)
                end
            end
            task.wait(0.35)
        else
            local candidates = {}
            local _, _, myHrp = GetLocalAnatomy()
            local refPos = (myHrp and myHrp.Parent and myHrp.Position) or (Camera and Camera.CFrame.Position) or Vector3.zero

            for model, entity in pairs(ActiveEntities) do
                if model and model.Parent and entity.IsEnemy then
                    local wantChams = (not entity.IsNPC and Config.ESPChams) or (entity.IsNPC and Config.ESPZombies)
                    if wantChams then
                        local pos = GetObjectWorldPosition(model, entity.Root)
                        if pos then
                            _tblInsert(candidates, {
                                Model = model,
                                Color = GetActiveESPColor(entity),
                                Dist = (pos - refPos).Magnitude
                            })
                        end
                    end
                end
            end

            if Config.ESPItems then
                for itemObj, itemData in pairs(DroppedItemEntries) do
                    if itemObj and itemObj.Parent then
                        local pos = GetObjectWorldPosition(itemObj, itemData.Part)
                        if pos then
                            _tblInsert(candidates, {
                                Model = itemObj,
                                Color = Color3.fromRGB(255, 215, 0),
                                Dist = (pos - refPos).Magnitude
                            })
                        end
                    end
                end
            end

            if Config.ESPExtras then
                for extraObj, extraData in pairs(ExtraObjectEntries) do
                    if extraObj and extraObj.Parent then
                        local pos = GetObjectWorldPosition(extraObj, extraData.Part)
                        if pos then
                            _tblInsert(candidates, {
                                Model = extraObj,
                                Color = extraData.Color,
                                Dist = (pos - refPos).Magnitude
                            })
                        end
                    end
                end
            end

            _tblSort(candidates, function(a, b)
                return a.Dist < b.Dist
            end)

            local keepSet = {}
            local maxHighlights = _mathMin(#candidates, 30)
            for i = 1, maxHighlights do
                local entry = candidates[i]
                keepSet[entry.Model] = true
                SetModelHighlight(entry.Model, entry.Color, true)
            end

            for model, _ in pairs(ActiveHighlights) do
                if not keepSet[model] or not model.Parent then
                    SetModelHighlight(model, Color3.new(1, 1, 1), false)
                end
            end

            task.wait(0.28)
        end
    end
end)
