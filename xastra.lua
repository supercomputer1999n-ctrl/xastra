-- ===== XASTRA V3 + PLAYERS ACTIONS =====
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local IsDrawingSupported = pcall(function() local t = Drawing.new("Text"); t:Remove() end)

-- ====================== STYLE ======================
local Style = {
    Bg = Color3.fromRGB(18, 5, 12),
    Sidebar = Color3.fromRGB(29, 7, 18),
    Panel = Color3.fromRGB(43, 10, 26),
    Text = Color3.fromRGB(255, 239, 246),
    TextDim = Color3.fromRGB(183, 133, 154),
    Accent = Color3.fromRGB(218, 0, 83),
    AccentSoft = Color3.fromRGB(255, 54, 125),
    Stroke = Color3.fromRGB(91, 20, 52),
    ToggleOff = Color3.fromRGB(75, 30, 50),
    SelectedPlayer = Color3.fromRGB(91, 13, 48)
}

local Config = {
    MenuKey=Enum.KeyCode.P,
    TriggerKey=Enum.KeyCode.T,
    Trigger={Active=false,MaxDist=500,Delay=0.08,LastShot=0,WallCheck=false,KnifeCheck=false},
    Targeting={TargetAll=false,Selected={}},
    BoxESP={Enabled=false}, 
    NameESP={Enabled=false}, 
    KnockCheck={Enabled=true},
    AutoShot={ 
        Active=false, 
        WeaponsEnabled={ 
            ["[Knife]"]=false, ["[Shotgun]"]=true, ["[TacticalShotgun]"]=true,
            ["[Revolver]"]=true, ["[Double-Barrel SG]"]=true, ["[Pistol]"]=true,
            ["[SMG]"]=true, ["[Rifle]"]=true, ["[Sniper]"]=true, ["[Deagle]"]=true,
        }, 
        AmmoName="Ammo", 
        MinDelay=0.01, 
        MaxDelay=0.05, 
        BurstShots=6, 
        BurstDelay=0.005, 
        DelayBeforeShot=0.01, 
        TripleShotEnabled=false, 
        LastAmmoPerTool={},
        MissChance = 0,
        HoldDelay = 0.005,
        RandomDelay = true
    },
    AdminList={Enabled=false}
}

local UIElements = {
    Trigger = { Active = {}, Keybind = {}, MaxDist = {}, Delay = {}, WallCheck = {}, KnifeCheck = {} },
    AutoShot = { Active = {}, MinDelay = {}, MaxDelay = {}, BurstShots = {}, BurstDelay = {}, DelayBeforeShot = {}, TripleShotEnabled = {}, WpnRevolver = {}, WpnDoubleBarrel = {}, MissChance = {}, HoldDelay = {} },
    ESP = { Box = {}, Name = {}, Knock = {} },
    Players = { TargetAll = {} },
    AdminList = { Active = {} }
}

-- ====================== ADMIN SPECTATE GLOBALS ======================
local _adminGroup = nil
local _adminContainer = nil
local _adminScroll = nil
local _adminGlow = nil
local _adminTitle = nil
local _adminStroke = nil
local _adminBackground = nil
local _spectatorLabel = nil
local currentSpectator = nil
local modCache = {}

local SHADOW_ASSET = "rbxassetid://6015897843"
local SHADOW_SLICE = Rect.new(49, 49, 450, 450)

-- ====================== UTILS ======================
local function Create(className, props, parent)
    local inst = Instance.new(className)
    for k, v in pairs(props) do inst[k] = v end
    if parent then inst.Parent = parent end
    return inst
end

local function AddCorner(el, r)
    Create("UICorner", { CornerRadius = UDim.new(0, r or 8) }, el)
end

local function AddStroke(el, color, thickness, transparency)
    Create("UIStroke", { Color = color or Style.Stroke, Thickness = thickness or 1, Transparency = transparency or 0 }, el)
end

local function AddGradient(el, topColor, bottomColor, rotation)
    Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, topColor),
            ColorSequenceKeypoint.new(1, bottomColor)
        }),
        Rotation = rotation or 90
    }, el)
end

local function Notify(text)
    local notif = Create("TextLabel", {
        Size = UDim2.fromOffset(300, 40),
        Position = UDim2.new(1, -320, 1, -60),
        BackgroundColor3 = Style.Accent,
        Text = text,
        TextColor3 = Color3.new(1,1,1),
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        Parent = ScreenGui
    })
    AddCorner(notif, 8)
    TweenService:Create(notif, TweenInfo.new(0.3), {Position = UDim2.new(1, -320, 1, -100)}):Play()
    task.delay(2, function()
        TweenService:Create(notif, TweenInfo.new(0.3), {Position = UDim2.new(1, -320, 1, -60)}):Play()
        task.delay(0.3, function() notif:Destroy() end)
    end)
end

-- ====================== МОДЕРАТОРЫ ======================
local MOD_GROUPS = {
    {id = 605595634, label = "BH STAFF TEAM"},
}

local function IsModerator(player)
    if not player or player == LocalPlayer then return false end
    for _, group in ipairs(MOD_GROUPS) do
        local s, rank = pcall(function() return player:GetRankInGroup(group.id) end)
        if s and rank and rank > 2 then return true end
    end
    return false
end

local function updateModCacheForPlayer(player)
    if not player or player == LocalPlayer then return end
    task.spawn(function()
        local isMod = IsModerator(player)
        modCache[player.UserId] = isMod
        if _adminGroup then pcall(UpdateAdminList) end
    end)
end

local function refreshModCache()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then updateModCacheForPlayer(player) end
    end
end

task.spawn(function()
    while true do
        task.wait(30)
        refreshModCache()
        if _adminGroup then pcall(UpdateAdminList) end
    end
end)

Players.PlayerAdded:Connect(function(player)
    if player == LocalPlayer then return end
    task.wait(0.5)
    updateModCacheForPlayer(player)
end)

Players.PlayerRemoving:Connect(function(player)
    if player == LocalPlayer then return end
    modCache[player.UserId] = nil
    if currentSpectator == player.Name then currentSpectator = nil end
    if _adminGroup then pcall(UpdateAdminList) end
end)

-- ====================== ОБНОВЛЕНИЕ СПИСКА АДМИНОВ ======================
local function UpdateAdminList()
    if not _adminGroup or not _adminScroll then return end
    pcall(function()
        for _, child in ipairs(_adminScroll:GetChildren()) do
            if not child:IsA("UIListLayout") and child ~= _spectatorLabel then child:Destroy() end
        end

        local staffCount = 0
        for _, player in ipairs(Players:GetPlayers()) do
            if player == LocalPlayer then continue end
            if modCache[player.UserId] then
                staffCount = staffCount + 1
                local row = Instance.new("TextLabel")
                row.Size = UDim2.new(1, -16, 0, 20)
                row.Position = UDim2.new(0, 16, 0, 0)
                row.BackgroundTransparency = 1
                row.Font = Enum.Font.GothamBold
                row.TextSize = 13
                
                if currentSpectator and (currentSpectator == player.Name or currentSpectator == player.DisplayName) then
                    row.TextColor3 = Color3.fromRGB(100, 255, 100)
                else
                    row.TextColor3 = Style.Text
                end
                
                row.Text = player.Name .. " (" .. player.DisplayName .. ")"
                row.TextXAlignment = Enum.TextXAlignment.Left
                row.Parent = _adminScroll
            end
        end

        if staffCount == 0 then
            local empty = Instance.new("TextLabel")
            empty.Size = UDim2.new(1, 0, 0, 40)
            empty.Position = UDim2.new(0, 0, 0, 0)
            empty.BackgroundTransparency = 1
            empty.Font = Enum.Font.GothamBold
            empty.TextSize = 14
            empty.TextColor3 = Style.TextDim
            empty.Text = "No staff online."
            empty.TextXAlignment = Enum.TextXAlignment.Center
            empty.Parent = _adminScroll
        end

        if _spectatorLabel then
            if currentSpectator and currentSpectator ~= "" then
                _spectatorLabel.Text = "🔍 Spectating: " .. currentSpectator
                _spectatorLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
                _spectatorLabel.Visible = true
            else
                _spectatorLabel.Text = "No one is spectating"
                _spectatorLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
                _spectatorLabel.Visible = true
            end
        end
    end)
end

-- ====================== СОЗДАНИЕ ОКНА АДМИНОВ ======================
local function CreateAdminWindow()
    if _adminGroup then return end
    pcall(function()
        local gui = Instance.new("ScreenGui")
        gui.Name = "XastraAdminWindow"
        gui.Parent = CoreGui
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.DisplayOrder = 9991

        local group = Instance.new("Frame")
        group.Name = "AdminGroup"
        group.BackgroundTransparency = 1
        group.BorderSizePixel = 0
        group.Position = UDim2.new(0.01, 0, 0.35, 0)
        group.Size = UDim2.new(0, 200, 0, 250)
        group.ClipsDescendants = false
        group.Parent = gui
        _adminGroup = group

        local glow = Instance.new("ImageLabel")
        glow.Name = "Glow"
        glow.AnchorPoint = Vector2.new(0.5, 0.5)
        glow.Position = UDim2.fromScale(0.5, 0.5)
        glow.Size = UDim2.new(1, 43, 1, 43)
        glow.BackgroundTransparency = 1
        glow.Image = SHADOW_ASSET
        glow.ImageColor3 = Style.Accent
        glow.ImageTransparency = 0.15
        glow.ScaleType = Enum.ScaleType.Slice
        glow.SliceCenter = SHADOW_SLICE
        glow.ZIndex = 0
        glow.Parent = group
        _adminGlow = glow

        local background = Instance.new("Frame")
        background.Name = "Background"
        background.BackgroundColor3 = Style.Panel
        background.BorderSizePixel = 0
        background.Size = UDim2.fromScale(1, 1)
        background.ZIndex = 1
        background.Parent = group
        Create("UICorner", {CornerRadius = UDim.new(0, 10)}, background)
        _adminBackground = background

        local container = Instance.new("Frame")
        container.Name = "Container"
        container.BackgroundColor3 = Style.Panel
        container.BackgroundTransparency = 0.4
        container.BorderSizePixel = 0
        container.Size = UDim2.fromScale(1, 1)
        container.ZIndex = 2
        container.Parent = group
        Create("UICorner", {CornerRadius = UDim.new(0, 10)}, container)
        _adminStroke = Create("UIStroke", {Color = Style.Stroke, Thickness = 1.5}, container)
        _adminContainer = container

        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Size = UDim2.new(1, 0, 0, 22)
        title.Position = UDim2.new(0, 0, 0, 8)
        title.Font = Enum.Font.GothamBlack
        title.TextSize = 15
        title.TextColor3 = Style.Text
        title.Text = "Admins List"
        title.TextXAlignment = Enum.TextXAlignment.Center
        title.ZIndex = 2
        title.Parent = container
        _adminTitle = title

        _spectatorLabel = Instance.new("TextLabel")
        _spectatorLabel.BackgroundTransparency = 1
        _spectatorLabel.Size = UDim2.new(1, 0, 0, 18)
        _spectatorLabel.Position = UDim2.new(0, 0, 0, 34)
        _spectatorLabel.Font = Enum.Font.GothamBold
        _spectatorLabel.TextSize = 12
        _spectatorLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        _spectatorLabel.TextXAlignment = Enum.TextXAlignment.Center
        _spectatorLabel.Text = "No one is spectating"
        _spectatorLabel.Visible = true
        _spectatorLabel.ZIndex = 2
        _spectatorLabel.Parent = container

        _adminScroll = Instance.new("ScrollingFrame")
        _adminScroll.Size = UDim2.new(1, 0, 1, -56)
        _adminScroll.Position = UDim2.new(0, 0, 0, 54)
        _adminScroll.BackgroundTransparency = 1
        _adminScroll.BorderSizePixel = 0
        _adminScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        _adminScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        _adminScroll.ScrollBarThickness = 4
        _adminScroll.ScrollBarImageColor3 = Style.Accent
        _adminScroll.ScrollBarImageTransparency = 0.3
        _adminScroll.ZIndex = 2
        _adminScroll.Parent = container

        Create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, _adminScroll)

        refreshModCache()
        task.wait(0.5)
        UpdateAdminList()

        task.spawn(function()
            while _adminGroup do
                task.wait(0.5)
                pcall(UpdateAdminList)
            end
        end)

        local dragging = false
        local dragStart, startPos
        container.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = group.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then dragging = false end
                end)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                group.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
    end)
end

-- ====================== ДЕТЕКТОР СПЕКТАТОРА ======================
local function spectateDetect()
    local remotes = ReplicatedStorage:FindFirstChild("AdminRemotes")
    if not remotes then return end
    local player = LocalPlayer

    local spec = remotes:FindFirstChild("AdminSpectateNew")
    if spec and spec:IsA("RemoteEvent") then
        spec.OnClientEvent:Connect(function(...)
            local args = {...}
            local spectator = "Unknown"
            for _, v in ipairs(args) do
                if type(v) == "string" and v ~= player.Name then
                    spectator = v; break
                end
            end
            currentSpectator = spectator
            if _adminGroup then pcall(UpdateAdminList) end
        end)
    end

    local view = remotes:FindFirstChild("AdminView")
    if view and view:IsA("RemoteEvent") then
        view.OnClientEvent:Connect(function(...)
            currentSpectator = "AdminView"
            if _adminGroup then pcall(UpdateAdminList) end
        end)
    end

    local tracer = remotes:FindFirstChild("ViewAdminNewTracer")
    if tracer and tracer:IsA("RemoteEvent") then
        tracer.OnClientEvent:Connect(function(...)
            currentSpectator = "AimViewer"
            if _adminGroup then pcall(UpdateAdminList) end
        end)
    end

    task.spawn(function()
        while true do
            task.wait(1)
            if remotes and remotes:GetAttribute("SpecActive") then
                local subject = workspace.CurrentCamera.CameraSubject
                local myChar = LocalPlayer.Character
                if myChar then
                    if subject == myChar or subject == myChar:FindFirstChild("Humanoid") then
                        if currentSpectator ~= "За вами!" then
                            currentSpectator = "За вами!"
                            if _adminGroup then pcall(UpdateAdminList) end
                        end
                    else
                        if currentSpectator == "За вами!" then
                            currentSpectator = nil
                            if _adminGroup then pcall(UpdateAdminList) end
                        end
                    end
                end
            else
                if currentSpectator == "За вами!" then
                    currentSpectator = nil
                    if _adminGroup then pcall(UpdateAdminList) end
                end
            end
        end
    end)
end

-- ====================== MAIN WINDOW ======================
local ScreenGui = Create("ScreenGui", { Name = "XastraUI", ResetOnSpawn = false, Parent = PlayerGui, IgnoreGuiInset = true })

local MainFrame = Create("Frame", {
    Size = UDim2.fromOffset(820, 580),
    Position = UDim2.new(0.5, -410, 0.5, -290),
    BackgroundColor3 = Style.Bg,
    BorderSizePixel = 0,
    Parent = ScreenGui
})
AddCorner(MainFrame, 14)
AddStroke(MainFrame, Style.Stroke, 1.2, 0)
AddGradient(MainFrame, Color3.fromRGB(45, 7, 26), Color3.fromRGB(15, 4, 10), 35)

-- Top Bar
local TopBar = Create("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = Color3.fromRGB(54, 6, 30), BorderSizePixel = 0, Parent = MainFrame })
AddCorner(TopBar, 14)
AddGradient(TopBar, Color3.fromRGB(139, 0, 57), Color3.fromRGB(55, 5, 30), 0)
local DragBtn = Create("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = TopBar })
local Title = Create("TextLabel", {
    Size = UDim2.new(1, -100, 1, 0), Position = UDim2.fromOffset(22, 0),
    BackgroundTransparency = 1, Text = "XASTRA", TextColor3 = Style.Text,
    Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Parent = TopBar
})
local CloseBtn = Create("TextButton", {
    Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -46, 0.5, -16),
    BackgroundColor3 = Color3.fromRGB(91, 12, 47), Text = "×", TextColor3 = Style.Text,
    Font = Enum.Font.GothamMedium, TextSize = 20, Parent = TopBar
})
AddCorner(CloseBtn, 9)
CloseBtn.MouseEnter:Connect(function() TweenService:Create(CloseBtn, TweenInfo.new(0.2), {BackgroundColor3 = Style.Accent}):Play() end)
CloseBtn.MouseLeave:Connect(function() TweenService:Create(CloseBtn, TweenInfo.new(0.2), {BackgroundColor3 = Style.Panel}):Play() end)
CloseBtn.MouseButton1Click:Connect(function() MainFrame.Visible = false end)

-- Dragging
local dragging, dragStart, startPos
DragBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true; dragStart = input.Position; startPos = MainFrame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

-- ====================== TOP NAVIGATION / NEW LAYOUT ======================
local NavBar = Create("Frame", {
    Name = "NavBar",
    Size = UDim2.new(1, -36, 0, 48),
    Position = UDim2.fromOffset(18, 70),
    BackgroundColor3 = Color3.fromRGB(31, 6, 19),
    BorderSizePixel = 0,
    Parent = MainFrame
})
AddCorner(NavBar, 11)
AddStroke(NavBar, Style.Stroke, 1, 0.25)

local SideBtns = Create("Frame", {
    Name = "NavigationButtons",
    Size = UDim2.new(1, -12, 1, -10),
    Position = UDim2.fromOffset(6, 5),
    BackgroundTransparency = 1,
    Parent = NavBar
})
local SideLayout = Create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = SideBtns
})

local ContentArea = Create("Frame", {
    Name = "ContentArea",
    Size = UDim2.new(1, -36, 1, -142),
    Position = UDim2.fromOffset(18, 130),
    BackgroundTransparency = 1,
    Parent = MainFrame
})

local Pages = {}
local PageButtons = {}

local function CreatePage(name, parentFrame)
    local Page = Create("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = false,
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = Style.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingEnabled = false,
        Parent = ContentArea
    })
    Create("UIPadding", {
        PaddingTop = UDim.new(0, 3),
        PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 2),
        PaddingRight = UDim.new(0, 6),
        Parent = Page
    })
    Create("UIListLayout", {
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Page
    })

    local function updateScroll()
        local canScroll = Page.AbsoluteCanvasSize.Y > Page.AbsoluteSize.Y
        Page.ScrollBarThickness = canScroll and 4 or 0
        Page.ScrollingEnabled = canScroll
    end
    Page:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(updateScroll)
    Page:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScroll)
    Page.Changed:Connect(function(prop)
        if prop == "Visible" and Page.Visible then updateScroll() end
    end)

    local Btn = Create("TextButton", {
        Name = name .. "Tab",
        Size = UDim2.new(1 / 6, -6, 1, 0),
        BackgroundColor3 = Style.Panel,
        BackgroundTransparency = 1,
        Text = string.upper(name),
        TextColor3 = Style.TextDim,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Center,
        Parent = parentFrame or SideBtns
    })
    AddCorner(Btn, 8)

    local Ind = Create("Frame", {
        Size = UDim2.new(0.52, 0, 0, 3),
        Position = UDim2.new(0.24, 0, 1, -3),
        BackgroundColor3 = Style.AccentSoft,
        Visible = false,
        Parent = Btn
    })
    AddCorner(Ind, 2)

    Btn.MouseEnter:Connect(function()
        if not Page.Visible then
            TweenService:Create(Btn, TweenInfo.new(0.16), {
                BackgroundTransparency = 0.45,
                BackgroundColor3 = Style.SelectedPlayer,
                TextColor3 = Style.Text
            }):Play()
        end
    end)
    Btn.MouseLeave:Connect(function()
        if not Page.Visible then
            TweenService:Create(Btn, TweenInfo.new(0.16), {
                BackgroundTransparency = 1,
                TextColor3 = Style.TextDim
            }):Play()
        end
    end)

    Btn.MouseButton1Click:Connect(function()
        if Page.Visible then return end

        for _, pg in ipairs(Pages) do
            if pg.Visible then
                TweenService:Create(pg, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    Position = UDim2.fromOffset(-12, 0)
                }):Play()
                task.delay(0.10, function()
                    if pg and pg.Parent then
                        pg.Visible = false
                        pg.Position = UDim2.fromOffset(12, 0)
                    end
                end)
            end
        end

        for _, item in ipairs(PageButtons) do
            TweenService:Create(item.btn, TweenInfo.new(0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                BackgroundTransparency = 1,
                TextColor3 = Style.TextDim
            }):Play()
            TweenService:Create(item.ind, TweenInfo.new(0.16), {
                BackgroundTransparency = 1,
                Size = UDim2.new(0.15, 0, 0, 3)
            }):Play()
            item.ind.Visible = false
            item.ind.BackgroundTransparency = 0
            item.ind.Size = UDim2.new(0.52, 0, 0, 3)
        end

        Page.Visible = true
        Page.Position = UDim2.fromOffset(12, 0)
        TweenService:Create(Page, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(0, 0)
        }):Play()

        TweenService:Create(Btn, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.08,
            BackgroundColor3 = Style.SelectedPlayer,
            TextColor3 = Style.Text
        }):Play()
        Ind.Visible = true
        Ind.Size = UDim2.new(0.15, 0, 0, 3)
        TweenService:Create(Ind, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = UDim2.new(0.52, 0, 0, 3)
        }):Play()
        task.delay(0.25, updateScroll)
    end)

    table.insert(Pages, Page)
    table.insert(PageButtons, { btn = Btn, ind = Ind })
    return Page
end

-- ====================== COMPONENTS ======================
local function CreateToggle(parent, text, desc, default, cb, uiRef)
    local F = Create("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = Color3.fromRGB(37, 8, 23), Parent = parent })
    AddCorner(F, 11)
    AddStroke(F, Style.Stroke, 1, 0.55)
    local Rail = Create("Frame", { Size = UDim2.new(0, 3, 0, 30), Position = UDim2.new(0, 0, 0.5, -15), BackgroundColor3 = Style.Accent, Parent = F })
    AddCorner(Rail, 2)
    local L = Create("TextLabel", { Size = UDim2.new(1, -100, 0, 22), Position = UDim2.fromOffset(18, 8), BackgroundTransparency = 1, Text = text, TextColor3 = Style.Text, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = F })
    local D = Create("TextLabel", { Size = UDim2.new(1, -100, 0, 15), Position = UDim2.fromOffset(18, 35), BackgroundTransparency = 1, Text = desc or "", TextColor3 = Style.TextDim, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = F })
    local B = Create("TextButton", { Size = UDim2.fromOffset(44, 25), Position = UDim2.new(1, -64, 0.5, -12.5), BackgroundColor3 = default and Style.Accent or Style.ToggleOff, Text = "", Parent = F })
    AddCorner(B, 12)
    local K = Create("Frame", { Size = UDim2.fromOffset(18, 18), Position = default and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9), BackgroundColor3 = Color3.new(1,1,1), Parent = B })
    AddCorner(K, 9)

    local S = default
    local function set(v, silent)
        S = v
        local targetPos = S and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
        TweenService:Create(B, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            BackgroundColor3 = S and Style.Accent or Style.ToggleOff
        }):Play()
        TweenService:Create(K, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = targetPos,
            Size = UDim2.fromOffset(19, 19)
        }):Play()
        TweenService:Create(Rail, TweenInfo.new(0.20, Enum.EasingStyle.Quad), {
            BackgroundColor3 = S and Style.AccentSoft or Style.Accent
        }):Play()
        TweenService:Create(F, TweenInfo.new(0.12), {
            BackgroundColor3 = S and Color3.fromRGB(55, 9, 33) or Color3.fromRGB(37, 8, 23)
        }):Play()
        task.delay(0.12, function()
            if F and F.Parent then
                TweenService:Create(F, TweenInfo.new(0.18), {
                    BackgroundColor3 = Color3.fromRGB(37, 8, 23)
                }):Play()
            end
        end)
        if not silent then cb(S) end
    end
    B.MouseButton1Click:Connect(function() set(not S) end)
    
    if uiRef then uiRef.Set = set end
    return { Set = function(v) set(v); cb(v) end }
end

local function CreateSlider(parent, text, desc, min, max, default, cb, isFloat, uiRef)
    local F = Create("Frame", { Size = UDim2.new(1, 0, 0, 84), BackgroundColor3 = Color3.fromRGB(37, 8, 23), Parent = parent })
    AddCorner(F, 11)
    AddStroke(F, Style.Stroke, 1, 0.55)
    local Rail = Create("Frame", { Size = UDim2.new(0, 3, 0, 36), Position = UDim2.new(0, 0, 0.5, -18), BackgroundColor3 = Style.Accent, Parent = F })
    AddCorner(Rail, 2)
    local L = Create("TextLabel", { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(18, 8), BackgroundTransparency = 1, Text = text .. ": " .. (isFloat and string.format("%.2f", default) or tostring(default)), TextColor3 = Style.Text, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = F })
    local D = Create("TextLabel", { Size = UDim2.new(1, -20, 0, 14), Position = UDim2.fromOffset(18, 29), BackgroundTransparency = 1, Text = desc or "", TextColor3 = Style.TextDim, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Parent = F })
    local Track = Create("Frame", { Size = UDim2.new(1, -40, 0, 6), Position = UDim2.fromOffset(20, 66), BackgroundColor3 = Style.ToggleOff, Parent = F })
    AddCorner(Track, 3)
    local Fill = Create("Frame", { Size = UDim2.new((default - min) / (max - min), 0, 1, 0), BackgroundColor3 = Style.Accent, Parent = Track })
    AddCorner(Fill, 3)

    local Val = default; local Sliding = false
    local function setV(v, fire)
        Val = v
        TweenService:Create(Fill, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
        }):Play()
        L.Text = text .. ": " .. (isFloat and string.format("%.2f", v) or tostring(math.floor(v)))
        if fire then cb(v) end
    end
    local function upd(i)
        local p = math.clamp((i.Position.X - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
        local v = min + (max - min) * p
        if isFloat then v = math.floor(v * 100) / 100 else v = math.floor(v) end
        setV(v, true)
    end
    F.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then Sliding = true; upd(i) end end)
    UserInputService.InputChanged:Connect(function(i) if Sliding and i.UserInputType == Enum.UserInputType.MouseMovement then upd(i) end end)
    UserInputService.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then Sliding = false end end)
    
    if uiRef then uiRef.Set = setV end
    return { Set = function(v) setV(v, false) end }
end

local function CreateKeybind(parent, text, default, cb, uiRef)
    local F = Create("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = Color3.fromRGB(37, 8, 23), Parent = parent })
    AddCorner(F, 11)
    AddStroke(F, Style.Stroke, 1, 0.55)
    local Rail = Create("Frame", { Size = UDim2.new(0, 3, 0, 30), Position = UDim2.new(0, 0, 0.5, -15), BackgroundColor3 = Style.Accent, Parent = F })
    AddCorner(Rail, 2)
    local L = Create("TextLabel", { Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(18, 0), BackgroundTransparency = 1, Text = text, TextColor3 = Style.Text, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = F })
    
    local B = Create("TextButton", { Size = UDim2.fromOffset(104, 32), Position = UDim2.new(1, -120, 0.5, -16), BackgroundColor3 = Style.ToggleOff, Text = "None", TextColor3 = Style.Text, Font = Enum.Font.GothamBold, TextSize = 13, Parent = F })
    AddCorner(B, 8)
    AddStroke(B, Style.Stroke, 1, 0.25)
    
    local Cur = default
    local function setK(k) 
        Cur = k
        if not k then B.Text = "None"
        elseif type(k) == "table" and k.Type == "Mouse" then B.Text = "Mouse" .. k.Button
        elseif typeof(k) == "EnumItem" then B.Text = k.Name
        else B.Text = tostring(k) end
    end
    setK(Cur)
    local Listening = false
    
    B.MouseButton1Click:Connect(function()
        if Listening then return end
        Listening = true
        B.Text = "PRESS KEY"
        TweenService:Create(B, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Style.Accent,
            Size = UDim2.fromOffset(110, 34)
        }):Play()
        _G.XASTRA_BINDING_ACTIVE = true
        
        local c; c = UserInputService.InputBegan:Connect(function(i, gp)
            if gp then return end
            if i.UserInputType == Enum.UserInputType.Keyboard then
                if i.KeyCode == Enum.KeyCode.Delete or i.KeyCode == Enum.KeyCode.Backspace then setK(nil)
                else setK(i.KeyCode) end
                TweenService:Create(B, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    BackgroundColor3 = Style.ToggleOff,
                    Size = UDim2.fromOffset(104, 32)
                }):Play()
                cb(Cur); Listening = false; _G.XASTRA_BINDING_ACTIVE = false; c:Disconnect()
            elseif i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseButton2 or i.UserInputType == Enum.UserInputType.MouseButton3 then
                setK(i.UserInputType)
                TweenService:Create(B, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    BackgroundColor3 = Style.ToggleOff,
                    Size = UDim2.fromOffset(104, 32)
                }):Play()
                cb(Cur); Listening = false; _G.XASTRA_BINDING_ACTIVE = false; c:Disconnect()
            end
        end)
    end)
    
    local function bindMouse(btnNum)
        setK({Type = "Mouse", Button = btnNum})
        TweenService:Create(B, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Style.ToggleOff,
            Size = UDim2.fromOffset(104, 32)
        }):Play()
        cb(Cur)
        Listening = false
        _G.XASTRA_BINDING_ACTIVE = false
    end
    
    if uiRef then uiRef.Set = setK; uiRef.BindMouse = bindMouse end
    return { Set = setK, BindMouse = bindMouse }
end

-- ====================== TABS ======================
local TabTrigger = CreatePage("Trigger")
CreateToggle(TabTrigger, "Enable Triggerbot", "Auto shoot", false, function(v) Config.Trigger.Active = v end, UIElements.Trigger.Active)
CreateKeybind(TabTrigger, "Trigger Key", Enum.KeyCode.T, function(v) Config.TriggerKey = v or Enum.KeyCode.T end, UIElements.Trigger.Keybind)
CreateSlider(TabTrigger, "Max Distance", "Max distance", 0, 500, 500, function(v) Config.Trigger.MaxDist = v end, false, UIElements.Trigger.MaxDist)
CreateSlider(TabTrigger, "Delay (ms)", "Delay", 10, 500, 80, function(v) Config.Trigger.Delay = v / 1000 end, false, UIElements.Trigger.Delay)
CreateToggle(TabTrigger, "Wall Check", "Check walls", false, function(v) Config.Trigger.WallCheck = v end, UIElements.Trigger.WallCheck)
CreateToggle(TabTrigger, "Ignore Knife", "Don't shoot if holding knife", false, function(v) Config.Trigger.KnifeCheck = v end, UIElements.Trigger.KnifeCheck)

local TabAutoShot = CreatePage("AutoShot")
CreateToggle(TabAutoShot, "Enable AutoShot", "Auto shoot", false, function(v) Config.AutoShot.Active = v end, UIElements.AutoShot.Active)
CreateSlider(TabAutoShot, "Min Delay (ms)", "Min delay", 1, 2000, 10, function(v) Config.AutoShot.MinDelay = v / 1000 end, false, UIElements.AutoShot.MinDelay)
CreateSlider(TabAutoShot, "Max Delay (ms)", "Max delay", 1, 2000, 50, function(v) Config.AutoShot.MaxDelay = v / 1000 end, false, UIElements.AutoShot.MaxDelay)
CreateSlider(TabAutoShot, "Burst Shots", "Burst shots", 1, 20, 6, function(v) Config.AutoShot.BurstShots = v end, false, UIElements.AutoShot.BurstShots)
CreateSlider(TabAutoShot, "Burst Delay (s)", "Burst delay", 0.001, 0.1, 0.005, function(v) Config.AutoShot.BurstDelay = v end, true, UIElements.AutoShot.BurstDelay)
CreateSlider(TabAutoShot, "Delay Before Shot", "Delay before shot", 0.01, 1.0, 0.01, function(v) Config.AutoShot.DelayBeforeShot = v end, true, UIElements.AutoShot.DelayBeforeShot)
CreateToggle(TabAutoShot, "TripleShot", "Triple shot", false, function(v) Config.AutoShot.TripleShotEnabled = v end, UIElements.AutoShot.TripleShotEnabled)

for _, wpn in ipairs({"[Revolver]", "[Double-Barrel SG]", "[Shotgun]", "[TacticalShotgun]", "[Pistol]", "[SMG]", "[Rifle]", "[Sniper]", "[Deagle]", "[Knife]"}) do
    CreateToggle(TabAutoShot, "Weapon: "..wpn, "", Config.AutoShot.WeaponsEnabled[wpn], function(v)
        Config.AutoShot.WeaponsEnabled[wpn] = v
    end)
end

local TabESP = CreatePage("ESP")
CreateToggle(TabESP, "Enable Box ESP", "Boxes", false, function(v) Config.BoxESP.Enabled = v end, UIElements.ESP.Box)
CreateToggle(TabESP, "Enable Name ESP", "Names", false, function(v) Config.NameESP.Enabled = v end, UIElements.ESP.Name)
CreateToggle(TabESP, "Knock Check", "Hide knocked", true, function(v) Config.KnockCheck.Enabled = v end, UIElements.ESP.Knock)

-- ====================== PLAYERS TAB (Спектейт, ТП, АимТрек) ======================
local TabPlayers = CreatePage("Players")
CreateToggle(TabPlayers, "Target All Players", "Target all", false, function(v) Config.Targeting.TargetAll = v end, UIElements.Players.TargetAll)

local PlayerList = Create("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 250), BackgroundTransparency = 1, AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = TabPlayers })
Create("UIListLayout", { Padding = UDim.new(0, 6), Parent = PlayerList })

local SpectateTarget = nil
local AimTracks = {}

local function TeleportToPlayer(plr)
    if not plr or not plr.Character or not LocalPlayer.Character then return end
    local root = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local target = plr.Character:FindFirstChild("HumanoidRootPart")
    if root and target then
        root.CFrame = target.CFrame * CFrame.new(0, 0, 3)
        root.AssemblyLinearVelocity = Vector3.zero
        Notify("Teleported to " .. plr.Name)
    end
end

local function StartSpectate(plr)
    if not plr or not plr.Character then return end
    local hum = plr.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        SpectateTarget = plr
        workspace.CurrentCamera.CameraSubject = hum
        Notify("Spectating " .. plr.Name)
    end
end

local function StopSpectate()
    SpectateTarget = nil
    if LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then workspace.CurrentCamera.CameraSubject = hum end
    end
    Notify("Stopped spectating")
end

local function ToggleAimTrack(plr)
    if AimTracks[plr.UserId] then
        pcall(function() AimTracks[plr.UserId]:Destroy() end)
        AimTracks[plr.UserId] = nil
        Notify("Aim Track OFF: " .. plr.Name)
    else
        if not plr.Character then return end
        local head = plr.Character:FindFirstChild("Head")
        if not head then return end
        local beam = Instance.new("Beam")
        beam.Parent = plr.Character
        local a0 = Instance.new("Attachment", head)
        local a1 = Instance.new("Attachment", workspace.Terrain)
        beam.Attachment0 = a0
        beam.Attachment1 = a1
        beam.Width0 = 0.1
        beam.Width1 = 0.1
        beam.Color = ColorSequence.new(Color3.fromRGB(255, 50, 50))
        beam.FaceCamera = true
        AimTracks[plr.UserId] = beam
        
        task.spawn(function()
            while AimTracks[plr.UserId] and plr.Character do
                local bodyEffects = plr.Character:FindFirstChild("BodyEffects")
                local mousePos = bodyEffects and bodyEffects:FindFirstChild("MousePos")
                if mousePos then
                    a1.WorldPosition = mousePos.Value
                else
                    local lookVector = head.CFrame.LookVector
                    a1.WorldPosition = head.Position + (lookVector * 100)
                end
                task.wait(0.05)
            end
        end)
        Notify("Aim Track ON: " .. plr.Name)
    end
end

local function RefreshPlayers()
    for _, c in pairs(PlayerList:GetChildren()) do 
        if c:IsA("Frame") then c:Destroy() end 
    end
    
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local isSelected = Config.Targeting.Selected[plr.Name] == true
            
            local row = Create("Frame", { 
                Size = UDim2.new(1, 0, 0, 40), 
                BackgroundColor3 = isSelected and Style.SelectedPlayer or Style.Panel, 
                Parent = PlayerList 
            })
            AddCorner(row, 6)

            local nameBtn = Create("TextButton", { 
                Size = UDim2.new(1, -140, 1, 0), 
                BackgroundTransparency = 1, 
                Text = "  " .. plr.DisplayName, 
                TextColor3 = Style.Text, 
                Font = Enum.Font.GothamBold, 
                TextSize = 13, 
                TextXAlignment = Enum.TextXAlignment.Left, 
                Parent = row 
            })
            
            nameBtn.MouseButton1Click:Connect(function()
                Config.Targeting.Selected[plr.Name] = not Config.Targeting.Selected[plr.Name]
                TweenService:Create(row, TweenInfo.new(0.18), {
                    BackgroundColor3 = Config.Targeting.Selected[plr.Name] and Style.SelectedPlayer or Style.Bg
                }):Play()
            end)

            -- 🎯 Aim Track
            local trackBtn = Create("TextButton", { 
                Size = UDim2.fromOffset(30, 30), 
                Position = UDim2.new(1, -110, 0.5, -15), 
                BackgroundColor3 = AimTracks[plr.UserId] and Color3.fromRGB(255, 50, 50) or Style.Bg, 
                Text = "🎯", TextSize = 14, Parent = row 
            })
            AddCorner(trackBtn, 6)
            trackBtn.MouseButton1Click:Connect(function()
                ToggleAimTrack(plr)
                trackBtn.BackgroundColor3 = AimTracks[plr.UserId] and Color3.fromRGB(255, 50, 50) or Style.Bg
            end)

            -- 👁️ Spectate
            local specBtn = Create("TextButton", { 
                Size = UDim2.fromOffset(30, 30), 
                Position = UDim2.new(1, -75, 0.5, -15), 
                BackgroundColor3 = SpectateTarget == plr and Color3.fromRGB(50, 200, 50) or Style.Bg, 
                Text = "👁️", TextSize = 14, Parent = row 
            })
            AddCorner(specBtn, 6)
            specBtn.MouseButton1Click:Connect(function()
                if SpectateTarget == plr then
                    StopSpectate()
                else
                    StartSpectate(plr)
                end
                RefreshPlayers()
            end)

            -- ➔ Teleport
            local tpBtn = Create("TextButton", { 
                Size = UDim2.fromOffset(30, 30), 
                Position = UDim2.new(1, -40, 0.5, -15), 
                BackgroundColor3 = Style.Bg, 
                Text = "➔", TextSize = 14, Parent = row 
            })
            AddCorner(tpBtn, 6)
            tpBtn.MouseButton1Click:Connect(function()
                TeleportToPlayer(plr)
            end)
        end
    end
end

Players.PlayerAdded:Connect(function() task.wait(0.5) RefreshPlayers() end)
Players.PlayerRemoving:Connect(function(plr) 
    if AimTracks[plr.UserId] then pcall(function() AimTracks[plr.UserId]:Destroy() end) end
    RefreshPlayers() 
end)
RefreshPlayers()

-- ====================== SETTINGS TAB ======================
local TabSettings = CreatePage("Settings")
CreateToggle(TabSettings, "Enable Admins List", "Show staff and spectators", false, function(v) 
    Config.AdminList.Enabled = v
    if v then
        pcall(CreateAdminWindow)
    else
        if _adminGroup then
            _adminGroup.Parent:Destroy()
            _adminGroup = nil
        end
    end
end, UIElements.AdminList.Active)
CreateKeybind(TabSettings, "Menu Toggle Bind", Config.MenuKey, function(v)
    Config.MenuKey = v or Enum.KeyCode.P
end)

-- ====================== CONFIGS ======================
local TabConfigs = CreatePage("Configs", SideBtns)
local CONFIG_FOLDER = "XastraV3_Configs"
pcall(function() if not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end end)

local CurrentName = ""
local Selected = ""

local NameFrame = Create("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Style.Panel, Parent = TabConfigs })
AddCorner(NameFrame, 6)
local NameInput = Create("TextBox", { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Style.Bg, Text = "", PlaceholderText = "Config Name...", TextColor3 = Style.Text, Font = Enum.Font.Gotham, TextSize = 14, ClearTextOnFocus = false, Parent = NameFrame })
AddCorner(NameInput, 5)
NameInput:GetPropertyChangedSignal("Text"):Connect(function() CurrentName = NameInput.Text end)

local BtnRow = Create("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = TabConfigs })
local BtnLayout = Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = BtnRow })

local function MakeBtn(t, cb)
    local b = Create("TextButton", { Size = UDim2.new(0, 85, 1, 0), BackgroundColor3 = Style.Panel, Text = t, TextColor3 = Style.Text, Font = Enum.Font.GothamBold, TextSize = 12, Parent = BtnRow })
    AddCorner(b, 8); AddStroke(b, Style.Stroke, 1, 0.5)
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.14), {
            BackgroundColor3 = Style.SelectedPlayer,
            TextColor3 = Style.AccentSoft
        }):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.14), {
            BackgroundColor3 = Style.Panel,
            TextColor3 = Style.Text
        }):Play()
    end)
    b.MouseButton1Click:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.08), {Size = UDim2.new(0, 81, 1, 0)}):Play()
        task.delay(0.08, function()
            if b and b.Parent then
                TweenService:Create(b, TweenInfo.new(0.16, Enum.EasingStyle.Back), {Size = UDim2.new(0, 85, 1, 0)}):Play()
            end
        end)
        cb()
    end)
end

local CList = Create("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 200), BackgroundTransparency = 1, AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = TabConfigs })
local CLL = Create("UIListLayout", { Padding = UDim.new(0, 4), Parent = CList })

local function RefreshConfigs()
    for _, c in pairs(CList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    local ok, files = pcall(listfiles, CONFIG_FOLDER)
    if not ok or not files then return end
    for _, fp in pairs(files) do
        local fn = fp:match("([^/\\]+)%.json$") or fp
        local b = Create("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = (fn==Selected) and Style.SelectedPlayer or Style.Panel, Text = "  " .. fn, TextColor3 = Style.Text, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = CList })
        AddCorner(b, 6)
        b.MouseButton1Click:Connect(function() Selected = fn; NameInput.Text = fn; RefreshConfigs() end)
    end
end

local function SyncUI()
    if UIElements.Trigger.Active.Set then UIElements.Trigger.Active.Set(Config.Trigger.Active, true) end
    if UIElements.Trigger.MaxDist.Set then UIElements.Trigger.MaxDist.Set(Config.Trigger.MaxDist, false) end
    if UIElements.Trigger.Delay.Set then UIElements.Trigger.Delay.Set(Config.Trigger.Delay * 1000, false) end
    if UIElements.Trigger.WallCheck.Set then UIElements.Trigger.WallCheck.Set(Config.Trigger.WallCheck, true) end
    if UIElements.Trigger.KnifeCheck.Set then UIElements.Trigger.KnifeCheck.Set(Config.Trigger.KnifeCheck, true) end
    if UIElements.Trigger.Keybind.Set then UIElements.Trigger.Keybind.Set(Config.TriggerKey) end
    
    if UIElements.AutoShot.Active.Set then UIElements.AutoShot.Active.Set(Config.AutoShot.Active, true) end
    if UIElements.AutoShot.MinDelay.Set then UIElements.AutoShot.MinDelay.Set(Config.AutoShot.MinDelay * 1000, false) end
    if UIElements.AutoShot.MaxDelay.Set then UIElements.AutoShot.MaxDelay.Set(Config.AutoShot.MaxDelay * 1000, false) end
    if UIElements.AutoShot.BurstShots.Set then UIElements.AutoShot.BurstShots.Set(Config.AutoShot.BurstShots, false) end
    if UIElements.AutoShot.BurstDelay.Set then UIElements.AutoShot.BurstDelay.Set(Config.AutoShot.BurstDelay, false) end
    if UIElements.AutoShot.DelayBeforeShot.Set then UIElements.AutoShot.DelayBeforeShot.Set(Config.AutoShot.DelayBeforeShot, false) end
    if UIElements.AutoShot.TripleShotEnabled.Set then UIElements.AutoShot.TripleShotEnabled.Set(Config.AutoShot.TripleShotEnabled, true) end
    
    if UIElements.ESP.Box.Set then UIElements.ESP.Box.Set(Config.BoxESP.Enabled, true) end
    if UIElements.ESP.Name.Set then UIElements.ESP.Name.Set(Config.NameESP.Enabled, true) end
    if UIElements.ESP.Knock.Set then UIElements.ESP.Knock.Set(Config.KnockCheck.Enabled, true) end
    
    if UIElements.Players.TargetAll.Set then UIElements.Players.TargetAll.Set(Config.Targeting.TargetAll, true) end
    if UIElements.AdminList.Active.Set then UIElements.AdminList.Active.Set(Config.AdminList.Enabled, true) end
    
    RefreshPlayers()
end

MakeBtn("SAVE", function()
    if CurrentName == "" then Notify("Enter config name!") return end
    local p = CONFIG_FOLDER .. "/" .. CurrentName .. ".json"
    
    local saveData = {}
    for k, v in pairs(Config) do
        if typeof(v) == "EnumItem" then
            saveData[k] = tostring(v)
        elseif typeof(v) == "table" then
            local subTable = {}
            for sk, sv in pairs(v) do
                if typeof(sv) == "EnumItem" then 
                    subTable[sk] = tostring(sv)
                elseif typeof(sv) ~= "Instance" and typeof(sv) ~= "function" then 
                    subTable[sk] = sv 
                end
            end
            saveData[k] = subTable
        else
            saveData[k] = v
        end
    end
    
    if saveData.AutoShot then
        saveData.AutoShot.LastAmmoPerTool = nil
    end
    
    local success = pcall(function() writefile(p, HttpService:JSONEncode(saveData)) end)
    if success then 
        Notify("Config saved: " .. CurrentName) 
        RefreshConfigs() 
    else 
        Notify("Save error!") 
    end
end)

MakeBtn("LOAD", function()
    if Selected == "" then Notify("Select config first!") return end
    local p = CONFIG_FOLDER .. "/" .. Selected .. ".json"
    if isfile(p) then
        local success = pcall(function()
            local content = readfile(p)
            local data = HttpService:JSONDecode(content)
            
            for k, v in pairs(data) do
                if k == "MenuKey" or k == "TriggerKey" then
                    local keyName = tostring(v):match("Enum%.KeyCode%.(.+)")
                    if keyName and Enum.KeyCode[keyName] then Config[k] = Enum.KeyCode[keyName] end
                elseif typeof(v) == "table" then
                    for sk, sv in pairs(v) do
                        if typeof(sv) == "string" and sv:find("Enum%.") then
                            local enumName = sv:match("Enum%.KeyCode%.(.+)")
                            if enumName and Enum.KeyCode[enumName] then v[sk] = Enum.KeyCode[enumName] end
                        end
                    end
                    Config[k] = v
                else
                    Config[k] = v
                end
            end
            SyncUI()
        end)
        if success then Notify("Config loaded: " .. Selected) else Notify("Load error!") end
    else
        Notify("File not found!")
    end
end)

MakeBtn("DELETE", function()
    if Selected == "" then return end
    pcall(delfile, CONFIG_FOLDER .. "/" .. Selected .. ".json")
    Selected = ""; NameInput.Text = ""; RefreshConfigs(); Notify("Config deleted")
end)
RefreshConfigs()

-- ====================== LOGIC (CORE) ======================
local function IsPlayerAlive(plr)
    if not plr or not plr.Character then return false end
    local char = plr.Character
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if hum:GetState() == Enum.HumanoidStateType.Dead or hum:GetState() == Enum.HumanoidStateType.Physics then return false end

    local bodyEffects = char:FindFirstChild("BodyEffects")
    if bodyEffects then
        local ko = bodyEffects:FindFirstChild("K.O") or bodyEffects:FindFirstChild("Knocked") or bodyEffects:FindFirstChild("Grabbed")
        if ko and ((ko:IsA("BoolValue") and ko.Value) or (ko:IsA("IntValue") and ko.Value ~= 0)) then return false end
    end

    if char:FindFirstChild("Knocked") or char:FindFirstChild("Downed") or char:FindFirstChild("IsDown") then return false end
    if char:FindFirstChild("GRABBING_CONSTRAINT") then return false end
    if hum.WalkSpeed == 0 and hum.Health > 0 then return false end

    return true
end

local function GetTargetPart(character)
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
end

local function IsTargeted(plr)
    if Config.Targeting.TargetAll then return true end
    return Config.Targeting.Selected[plr.Name] == true
end

local function GetCamera() return workspace.CurrentCamera end

-- ====================== ESP (DRAWING API) ======================
local ESP_Cache = {}

local function CreateDrawingESP(plr)
    if not IsDrawingSupported then return end
    if ESP_Cache[plr] then return end
    local drawings = {}
    
    pcall(function()
        drawings.Box = Drawing.new("Square")
        drawings.Box.Thickness = 1
        drawings.Box.Filled = false
        drawings.Box.Color = Style.Accent
        
        drawings.Name = Drawing.new("Text")
        drawings.Name.Size = 13
        drawings.Name.Center = true
        drawings.Name.Outline = true
        drawings.Name.Color = Color3.new(1, 1, 1)
        
        drawings.Distance = Drawing.new("Text")
        drawings.Distance.Size = 12
        drawings.Distance.Center = true
        drawings.Distance.Outline = true
        drawings.Distance.Color = Color3.fromRGB(200, 200, 200)
    end)
    
    ESP_Cache[plr] = drawings
end

local function RemoveDrawingESP(plr)
    if ESP_Cache[plr] then
        pcall(function()
            for _, drawing in pairs(ESP_Cache[plr]) do
                if drawing and drawing.Remove then drawing:Remove() end
            end
        end)
        ESP_Cache[plr] = nil
    end
end

if IsDrawingSupported then
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then CreateDrawingESP(plr) end
    end
    Players.PlayerAdded:Connect(function(plr) if plr ~= LocalPlayer then CreateDrawingESP(plr) end end)
    Players.PlayerRemoving:Connect(RemoveDrawingESP)
else
    task.spawn(function()
        task.wait(2)
        Notify("Ваш инжектор не поддерживает Drawing (ESP отключен).")
    end)
end

RunService.RenderStepped:Connect(function()
    if not IsDrawingSupported then return end
    local Camera = workspace.CurrentCamera
    if not Camera then return end

    for plr, drawings in pairs(ESP_Cache) do
        if not drawings.Box then continue end
        
        local char = plr.Character
        if not char or not IsTargeted(plr) or (Config.KnockCheck.Enabled and not IsPlayerAlive(plr)) then
            drawings.Box.Visible = false
            drawings.Name.Visible = false
            drawings.Distance.Visible = false
            continue
        end

        local head = char:FindFirstChild("Head")
        local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso")

        if not head or not root then
            drawings.Box.Visible = false
            drawings.Name.Visible = false
            drawings.Distance.Visible = false
            continue
        end

        local headPos, onScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
        local feetPos = Camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))

        if not onScreen then
            drawings.Box.Visible = false
            drawings.Name.Visible = false
            drawings.Distance.Visible = false
            continue
        end

        local height = math.abs(headPos.Y - feetPos.Y)
        local width = height / 2
        local x = headPos.X - width / 2
        local y = headPos.Y
        local dist = (Camera.CFrame.Position - root.Position).Magnitude

        if Config.BoxESP.Enabled then
            drawings.Box.Size = Vector2.new(width, height)
            drawings.Box.Position = Vector2.new(x, y)
            drawings.Box.Visible = true
        else
            drawings.Box.Visible = false
        end

        if Config.NameESP.Enabled then
            drawings.Name.Text = plr.DisplayName
            drawings.Name.Position = Vector2.new(headPos.X, y - 15)
            drawings.Name.Visible = true
            
            drawings.Distance.Text = string.format("%.0fm", dist / 3)
            drawings.Distance.Position = Vector2.new(x, y + height + 2)
            drawings.Distance.Visible = true
        else
            drawings.Name.Visible = false
            drawings.Distance.Visible = false
        end
    end
end)

-- ====================== TRIGGERBOT (SAFE) ======================
local function HasLineOfSight(targetPart)
    local char = LocalPlayer.Character
    if not char or not targetPart then return false end
    local head = char:FindFirstChild("Head")
    if not head then return false end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {char}
    
    local success, result = pcall(function()
        return workspace:Raycast(head.Position, targetPart.Position - head.Position, params)
    end)
    
    if not success then return false end
    return not result or result.Instance:IsDescendantOf(targetPart.Parent)
end

local function IsHoldingKnife()
    local char = LocalPlayer.Character
    if not char then return false end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return false end
    local n = tool.Name:lower()
    for _, k in ipairs({"knife","нож","blade","melee"}) do if string.find(n, k) then return true end end
    return false
end

local function IsMouseOverTarget(targetPart, ignoreList)
    local Camera = GetCamera()
    if not Camera then return false end
    local mousePos = UserInputService:GetMouseLocation()
    local ray = Camera:ViewportPointToRay(mousePos.X, mousePos.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignoreList
    
    local success, result = pcall(function()
        return workspace:Raycast(ray.Origin, ray.Direction * 500, params)
    end)
    
    if not success then return false end
    return result and result.Instance and result.Instance:IsDescendantOf(targetPart.Parent)
end

local function Shoot()
    local mp = UserInputService:GetMouseLocation()
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(mp.X, mp.Y, 0, true, game, 1)
        task.wait(0.035)
        VirtualInputManager:SendMouseButtonEvent(mp.X, mp.Y, 0, false, game, 1)
    end)
end

RunService.RenderStepped:Connect(function()
    if not Config.Trigger.Active then return end
    if (tick() - Config.Trigger.LastShot) < Config.Trigger.Delay then return end
    if Config.Trigger.KnifeCheck and IsHoldingKnife() then return end

    local ignoreList = {}
    if LocalPlayer.Character then
        table.insert(ignoreList, LocalPlayer.Character)
        for _, t in ipairs(LocalPlayer.Character:GetChildren()) do 
            if t:IsA("Tool") then table.insert(ignoreList, t) end 
        end
    end

    local Camera = GetCamera()
    if not Camera then return end

    for _, plr in pairs(Players:GetPlayers()) do
        if plr == LocalPlayer or not IsTargeted(plr) then continue end
        if Config.KnockCheck.Enabled and not IsPlayerAlive(plr) then continue end
        
        local char = plr.Character
        if not char then continue end
        
        local targetPart = GetTargetPart(char)
        if not targetPart then continue end
        
        if (Camera.CFrame.Position - targetPart.Position).Magnitude > Config.Trigger.MaxDist then continue end
        if Config.Trigger.WallCheck and not HasLineOfSight(targetPart) then continue end
        
        if IsMouseOverTarget(targetPart, ignoreList) then
            Config.Trigger.LastShot = tick()
            Shoot()
            break
        end
    end
end)

-- ====================== AUTOSHOT (FROM FILE) ======================
local function SimulateAutoClick()
    pcall(function()
        local mp = UserInputService:GetMouseLocation()
        VirtualInputManager:SendMouseButtonEvent(mp.X, mp.Y, 0, true, game, 1)
        task.wait(0.001)
        VirtualInputManager:SendMouseButtonEvent(mp.X, mp.Y, 0, false, game, 1)
    end)
end

local function CheckAutoShot()
    if not Config.AutoShot.Active then return end
    local char = LocalPlayer.Character; if not char then return end
    for _, plr in pairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        if not IsTargeted(plr) then continue end
        if Config.KnockCheck.Enabled and not IsPlayerAlive(plr) then continue end
        local tch = plr.Character; if not tch then continue end
        local tool = tch:FindFirstChildOfClass("Tool")
        if not tool then continue end
        if not Config.AutoShot.WeaponsEnabled[tool.Name] then continue end
        local ammo = tool:FindFirstChild(Config.AutoShot.AmmoName)
        if not ammo or not ammo:IsA("IntValue") then continue end
        local curr = ammo.Value
        local prev = Config.AutoShot.LastAmmoPerTool[tool]
        if prev ~= nil and curr < prev then
            if Config.AutoShot.BurstShots > 1 then
                task.spawn(function()
                    for i = 1, Config.AutoShot.BurstShots do
                        SimulateAutoClick()
                        if i < Config.AutoShot.BurstShots then task.wait(Config.AutoShot.BurstDelay) end
                    end
                end)
            else
                SimulateAutoClick()
            end
        end
        Config.AutoShot.LastAmmoPerTool[tool] = curr
    end
end

local function CheckTripleShot()
    if not Config.AutoShot.TripleShotEnabled then return end
    local char = LocalPlayer.Character; if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool or tool.Name ~= "[Double-Barrel SG]" then return end
    local ammo = tool:FindFirstChild(Config.AutoShot.AmmoName)
    if not ammo or not ammo:IsA("IntValue") then return end
    local curr = ammo.Value
    local prev = Config.AutoShot.LastAmmoPerTool[tool] or curr
    if prev ~= nil and curr < prev then
        local hum = char:FindFirstChild("Humanoid"); if not hum then return end
        local backpack = LocalPlayer.Backpack
        local weapons = {"[Shotgun]","[TacticalShotgun]","[Revolver]"}
        for _, wpnName in ipairs(weapons) do
            local wpn = backpack:FindFirstChild(wpnName)
            if wpn then hum:EquipTool(wpn); task.wait(); SimulateAutoClick() end
        end
        local dbl = backpack:FindFirstChild("[Double-Barrel SG]")
        if dbl then hum:EquipTool(dbl) end
    end
    Config.AutoShot.LastAmmoPerTool[tool] = curr
end

RunService.Heartbeat:Connect(CheckAutoShot)
RunService.Heartbeat:Connect(function() if Config.AutoShot.TripleShotEnabled then CheckTripleShot() end end)

-- ====================== HOTKEYS & MOUSE SUPPORT ======================
UserInputService.InputBegan:Connect(function(i, gp)
    if gp then return end
    
    -- Обработка бинда МЕНЮ (поддерживает и клавиши, и мышку)
    if (i.KeyCode and i.KeyCode == Config.MenuKey) or (i.UserInputType and i.UserInputType == Config.MenuKey) then 
        MainFrame.Visible = not MainFrame.Visible 
    end

    -- Обработка бинда ТРИГГЕРА
    if i.KeyCode == Config.TriggerKey then
        Config.Trigger.Active = not Config.Trigger.Active
        if UIElements.Trigger.Active.Set then UIElements.Trigger.Active.Set(Config.Trigger.Active, true) end
    end

    -- Обработка мыши (ЛКМ/ПКМ/Боковые кнопки)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseButton2 or i.UserInputType == Enum.UserInputType.MouseButton3 then
        if i.UserInputType == Config.MenuKey then MainFrame.Visible = not MainFrame.Visible end
        if i.UserInputType == Config.TriggerKey then
            Config.Trigger.Active = not Config.Trigger.Active
            if UIElements.Trigger.Active.Set then UIElements.Trigger.Active.Set(Config.Trigger.Active, true) end
        end
    end
end)

-- ====================== INIT ======================
task.spawn(function()
    task.wait(1)
    refreshModCache()
    task.wait(1)
    spectateDetect()
end)

for _, b in pairs(PageButtons) do
    b.btn.BackgroundTransparency = 1
    b.ind.Visible = false
end
PageButtons[1].btn.BackgroundTransparency = 0.08
PageButtons[1].btn.TextColor3 = Style.Text
PageButtons[1].ind.Visible = true
Pages[1].Visible = true

print("XASTRA V3 READY")
