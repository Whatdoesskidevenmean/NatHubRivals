-- ═════════════════════════════════════════════════════════════════════════════
-- NatWare - Rewritten with World Tab, Rivals Features & Fixed Raycast
-- ═════════════════════════════════════════════════════════════════════════════

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--// Wait for game to fully load
repeat task.wait() until game:IsLoaded()
repeat task.wait() until LocalPlayer.Character
task.wait(3)

--// Obsidian Loader
local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

--// Window
local Window = Library:CreateWindow({
    Title = "NatWare - BETA",
    Footer = "Press RightShift to toggle UI | Still In Beta May Experience Bugs!",
    Icon = 95816097006870,
    NotifySide = "Right",
    ShowCustomCursor = true,
})

-- ═════════════════════════════════════════════════════════════════════════════
-- GLOBAL SETTINGS TABLE
-- ═════════════════════════════════════════════════════════════════════════════
local S = {
    VisualOn = false,
    HighlightOn = false,
    BoxOn = true,
    TracerOn = true,
    HealthBarOn = true,
    NameOn = true,
    DistanceOn = true,
    TeamCheck = false,
    EnemyColor = Color3.fromRGB(255, 60, 60),
    TeamColor = Color3.fromRGB(60, 150, 255),
    BoxThickness = 2,
    TracerOrigin = "Bottom",
    FillAlpha = 0.6,
    MaxDist = 0,
    AimbotOn = false,
    AimbotKey = nil,
    AimbotTarget = "Head",
    AimbotTeamCheck = true,
    ShowFOVCircle = true,
    AimbotFOV = 150,
    FOVColor = Color3.fromRGB(255, 255, 255),
    AimbotSmoothness = 0.5,
    AimbotLock = false,
    AimbotWallCheck = true,
    SilentAimOn = false,
    SilentAimKey = nil,
    TriggerbotOn = false,
    TriggerbotKey = nil,
    TriggerbotTeamCheck = true,
    TriggerbotWallCheck = true,
    FlyEnabled = false,
    FlySpeed = 50,
    FlyKey = nil,
    SpeedEnabled = false,
    SpeedValue = 100,
    SpeedKey = nil,
    HitboxEnabled = false,
    HitboxSize = 10,
    HitboxTransparency = 0.7,
    RagebotOn = false,
    RagebotTargetPart = "Head",
    RagebotTeamCheck = true,
    RagebotWallbang = true,
    RagebotFOV = 200,
    RagebotMaxTargets = 5,
    RagebotFireRate = 0.05,
    RagebotPrediction = 0.165,
    RagebotHitChance = 100,
    -- World Settings
    SkyboxEnabled = false,
    CurrentSkybox = "Default",
    ShadowsEnabled = true,
    TexturesEnabled = true,
    FogEnabled = false,
    FogColor = Color3.fromRGB(128, 128, 128),
    FogStart = 0,
    FogEnd = 1000,
    -- Stats Editor
    StatsEditorEnabled = false,
    VisualLevel = 1,
    Streak = 0,
    ELO = 0,
    Rank = "Bronze",
    -- Rivals Specific
    NoRecoil = false,
    NoSpread = false,
    InstantReload = false,
    FullAuto = false,
    InfiniteAmmo = false,
    RapidFire = false,
    RapidFireSpeed = 0.05,
    AutoFarm = false,
    AutoWin = false,
    ESPBombs = true,
    ESPObjectives = true,
    WallbangAll = false,
    MagicBullet = false,
    KillAll = false,
}

-- State variables
local flyActive = false
local speedActive = false
local aimbotActive = false
local triggerbotActive = false
local ragebotActive = false
local isRightClickHeld = false
local isLeftClickHeld = false
local originalWalkSpeed = 16
local whitelisted = {}
local highlights = {}

-- Aimbot lock target
local aimbotLockedTarget = nil
local aimbotTargetPart = nil

-- Silent Aim connections storage
local SilentAimConnections = {}
local SilentAimActive = false

-- World storage
local OriginalSettings = {
    Skybox = nil,
    GlobalShadows = nil,
    Technology = nil,
    FogStart = nil,
    FogEnd = nil,
    FogColor = nil,
    FogEnabled = nil
}

-- Rivals storage
local OriginalGunSettings = {}
local RivalsConnections = {}

-- ═════════════════════════════════════════════════════════════════════════════
-- SAFE RAYCAST (FIXED FOR XENO EXECUTOR)
-- ═════════════════════════════════════════════════════════════════════════════
local function SafeRaycast(origin, direction, raycastParams)
    -- Use legacy raycasting for Xeno compatibility
    local ray = Ray.new(origin, direction)
    local success, hit, position, normal, material = pcall(function()
        return Workspace:FindPartOnRay(ray, LocalPlayer.Character)
    end)
    
    if success and hit then
        return {
            Instance = hit,
            Position = position,
            Normal = normal,
            Material = material
        }
    end
    return nil
end

local function IsVisible(targetPart, checkWalls)
    if not checkWalls then return true end
    if not targetPart then return false end
    
    local startPos = Camera.CFrame.Position
    local endPos = targetPart.Position
    local direction = (endPos - startPos)
    
    local result = SafeRaycast(startPos, direction, nil)
    
    if not result then
        return true
    end
    
    local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
    if hitModel then
        local hitPlayer = Players:GetPlayerFromCharacter(hitModel)
        if hitPlayer then
            return true
        end
    end
    
    return false
end

-- ═════════════════════════════════════════════════════════════════════════════
-- KEYBIND SYSTEM (FIXED)
-- ═════════════════════════════════════════════════════════════════════════════
local KeybindMappings = {}

local function RegisterKeybind(keyCode, toggleName)
    if not keyCode then return end
    for k, v in pairs(KeybindMappings) do
        if v.Toggle == toggleName then
            KeybindMappings[k] = nil
            break
        end
    end
    KeybindMappings[keyCode] = {
        Toggle = toggleName
    }
end

-- ═════════════════════════════════════════════════════════════════════════════
-- TABS SETUP
-- ═════════════════════════════════════════════════════════════════════════════
local Tabs = {
    Main = Window:AddTab("NatWare", "home"),
    Legit = Window:AddTab("Legit", "check"),
    Rage = Window:AddTab("Rage", "zap"),
    World = Window:AddTab("World", "globe"),
    Rivals = Window:AddTab("Rivals", "sword"),
    Settings = Window:AddTab("Settings", "settings"),
}

-- ═════════════════════════════════════════════════════════════════════════════
-- ESP SYSTEM
-- ═════════════════════════════════════════════════════════════════════════════
local ESPGui = Instance.new("ScreenGui")
ESPGui.Name = "NatWareESP"
ESPGui.ResetOnSpawn = false
ESPGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ESPGui.IgnoreGuiInset = true
ESPGui.Parent = PlayerGui

local pool = {}
local poolIdx = 0

local function acquire(class)
    poolIdx += 1
    if pool[poolIdx] then
        pool[poolIdx].Visible = true
        return pool[poolIdx]
    end
    local o = Instance.new(class)
    o.Parent = ESPGui
    pool[poolIdx] = o
    return o
end

local function flushPool()
    for i = poolIdx + 1, #pool do
        pool[i].Visible = false
    end
    poolIdx = 0
end

local function drawRect(x, y, w, h, color, t)
    t = t or S.BoxThickness
    local function bar(px, py, pw, ph)
        local f = acquire("Frame")
        f.BackgroundColor3 = color
        f.BorderSizePixel = 0
        f.Size = UDim2.fromOffset(pw, ph)
        f.Position = UDim2.fromOffset(px, py)
    end
    bar(x - t/2, y, w + t, t)
    bar(x - t/2, y + h, w + t, t)
    bar(x, y, t, h)
    bar(x + w, y, t, h)
end

local function drawLine(a, b, color, thickness)
    local d = b - a
    local len = d.Magnitude
    if len < 1 then return end
    local mid = (a + b) / 2
    local ln = acquire("Frame")
    ln.AnchorPoint = Vector2.new(0.5, 0.5)
    ln.BackgroundColor3 = color
    ln.BorderSizePixel = 0
    ln.Size = UDim2.fromOffset(len, thickness or S.BoxThickness)
    ln.Position = UDim2.fromOffset(mid.X, mid.Y)
    ln.Rotation = math.deg(math.atan2(d.Y, d.X))
end

local function drawText(x, y, text, color, size)
    local lbl = acquire("TextLabel")
    lbl.AnchorPoint = Vector2.new(0.5, 0.5)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = color
    lbl.TextStrokeTransparency = 0.4
    lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = size or 13
    lbl.Text = text
    lbl.Size = UDim2.fromOffset(200, 20)
    lbl.Position = UDim2.fromOffset(x, y)
end

local function drawHealthBar(x, y, h, pct)
    local barH = math.max(1, h * pct)
    local bg = acquire("Frame")
    bg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    bg.BorderSizePixel = 0
    bg.Size = UDim2.fromOffset(4, h)
    bg.Position = UDim2.fromOffset(x, y)
    local fill = acquire("Frame")
    fill.BackgroundColor3 = Color3.fromRGB(
        math.floor((1 - pct) * 255),
        math.floor(pct * 220),
        40
    )
    fill.BorderSizePixel = 0
    fill.Size = UDim2.fromOffset(4, barH)
    fill.Position = UDim2.fromOffset(x, y + (h - barH))
end

local function ensureHL(player)
    if not highlights[player] then
        local hl = Instance.new("Highlight")
        hl.FillTransparency = S.FillAlpha
        hl.OutlineTransparency = 0
        hl.Enabled = false
        hl.Parent = workspace
        highlights[player] = hl
    end
    return highlights[player]
end

Players.PlayerRemoving:Connect(function(p)
    if highlights[p] then 
        highlights[p]:Destroy() 
        highlights[p] = nil 
    end
end)

local function shouldSkip(p)
    if whitelisted[p] then return true end
    if S.TeamCheck and p.Team and p.Team == LocalPlayer.Team then return true end
    return false
end

local function getOrigin2D()
    local vp = Camera.ViewportSize
    if S.TracerOrigin == "Center" then 
        return Vector2.new(vp.X/2, vp.Y/2)
    elseif S.TracerOrigin == "Top" then 
        return Vector2.new(vp.X/2, 0)
    else                                   
        return Vector2.new(vp.X/2, vp.Y) 
    end
end

local function getCharBox(char)
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local cf = root.CFrame
    local sx, sy, sz = 1.1, 2.6, 0.6
    local pts = {
        cf*Vector3.new(sx, sy, sz), cf*Vector3.new(-sx, sy, sz),
        cf*Vector3.new(sx, -sy, sz), cf*Vector3.new(-sx, -sy, sz),
        cf*Vector3.new(sx, sy, -sz), cf*Vector3.new(-sx, sy, -sz),
        cf*Vector3.new(sx, -sy, -sz), cf*Vector3.new(-sx, -sy, -sz),
    }
    local mnX, mnY, mxX, mxY = math.huge, math.huge, -math.huge, -math.huge
    local hit = false
    for _, v in ipairs(pts) do
        local sp, on = Camera:WorldToViewportPoint(v)
        if sp.Z > 0 then
            hit = true
            mnX = math.min(mnX, sp.X)
            mnY = math.min(mnY, sp.Y)
            mxX = math.max(mxX, sp.X)
            mxY = math.max(mxY, sp.Y)
        end
    end
    if not hit then return nil end
    return mnX, mnY, mxX - mnX, mxY - mnY
end

-- ═════════════════════════════════════════════════════════════════════════════
-- IMPROVED AIMBOT WITH AUTO-LOCK PRIORITY
-- ═════════════════════════════════════════════════════════════════════════════
local function getAimbotTarget()
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local bestDist = S.AimbotFOV
    local bestTarget = nil
    local bestPart = nil

    for _, p in ipairs(Players:GetPlayers()) do
        if p == LocalPlayer then continue end
        if S.AimbotTeamCheck and p.Team and p.Team == LocalPlayer.Team then continue end
        if whitelisted[p] then continue end

        local char = p.Character
        if not char then continue end

        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then continue end

        -- Priority: Head first, then body parts
        local targetPart = nil
        local head = char:FindFirstChild("Head")
        local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
        
        -- Check if preferred target exists and is visible
        if S.AimbotTarget == "Head" and head then
            if IsVisible(head, S.AimbotWallCheck) then
                targetPart = head
            elseif torso and IsVisible(torso, S.AimbotWallCheck) then
                targetPart = torso -- Fall back to body if head not visible
            end
        else
            targetPart = char:FindFirstChild(S.AimbotTarget) or head or torso
        end
        
        if not targetPart then continue end
        if not IsVisible(targetPart, S.AimbotWallCheck) then continue end

        local sp, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
        if not onScreen or sp.Z <= 0 then continue end

        local screenPos = Vector2.new(sp.X, sp.Y)
        local dist2D = (screenPos - center).Magnitude

        if dist2D <= S.AimbotFOV then
            if dist2D < bestDist then
                bestDist = dist2D
                bestTarget = p
                bestPart = targetPart
            end
        end
    end

    return bestTarget, bestPart
end

-- ═════════════════════════════════════════════════════════════════════════════
-- SILENT AIM SYSTEM
-- ═════════════════════════════════════════════════════════════════════════════
local function StartSilentAim()
    if SilentAimActive then return end
    SilentAimActive = true
    
    local localPlayer = Players.LocalPlayer
    local camera = workspace.CurrentCamera
    
    local targetPlayer = nil
    local autoClickConnection = nil
    
    local function isLobbyVisible()
        local success, result = pcall(function()
            return localPlayer.PlayerGui.MainGui.MainFrame.Lobby.Currency.Visible == true
        end)
        return success and result or false
    end
    
    local function getClosestPlayerToMouse()
        local closestPlayer = nil
        local shortestDistance = math.huge
        local mousePosition = UserInputService:GetMouseLocation()
    
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= localPlayer and player.Character and player.Character:FindFirstChild("Head") then
                local head = player.Character.Head
                local headPosition, onScreen = camera:WorldToViewportPoint(head.Position)
    
                if onScreen then
                    local screenPosition = Vector2.new(headPosition.X, headPosition.Y)
                    local distance = (screenPosition - mousePosition).Magnitude
    
                    if distance < shortestDistance then
                        closestPlayer = player
                        shortestDistance = distance
                    end
                end
            end
        end
    
        return closestPlayer
    end
    
    local function lockCameraToHead()
        if targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("Head") then
            local head = targetPlayer.Character.Head
            local headPosition = camera:WorldToViewportPoint(head.Position)
            if headPosition.Z > 0 then
                local cameraPosition = camera.CFrame.Position
                camera.CFrame = CFrame.new(cameraPosition, head.Position)
            end
        end
    end
    
    local function autoClick()
        if autoClickConnection then
            autoClickConnection:Disconnect()
        end
        autoClickConnection = RunService.Heartbeat:Connect(function()
            if isLeftClickHeld or isRightClickHeld then
                if not isLobbyVisible() then
                    pcall(function() mouse1click() end)
                end
            else
                if autoClickConnection then
                    autoClickConnection:Disconnect()
                    autoClickConnection = nil
                end
            end
        end)
    end
    
    local conn1 = UserInputService.InputBegan:Connect(function(input, isProcessed)
        if input.UserInputType == Enum.UserInputType.MouseButton1 and not isProcessed then
            if not isLeftClickHeld then
                isLeftClickHeld = true
                autoClick()
            end
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 and not isProcessed then
            if not isRightClickHeld then
                isRightClickHeld = true
                autoClick()
            end
        end
    end)
    
    local conn2 = UserInputService.InputEnded:Connect(function(input, isProcessed)
        if input.UserInputType == Enum.UserInputType.MouseButton1 and not isProcessed then
            isLeftClickHeld = false
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 and not isProcessed then
            isRightClickHeld = false
        end
    end)
    
    local conn3 = RunService.Heartbeat:Connect(function()
        if SilentAimActive and not isLobbyVisible() then
            targetPlayer = getClosestPlayerToMouse()
            if targetPlayer then
                lockCameraToHead()
            end
        end
    end)
    
    table.insert(SilentAimConnections, conn1)
    table.insert(SilentAimConnections, conn2)
    table.insert(SilentAimConnections, conn3)
    
    Library:Notify({
        Title = "Silent Aim",
        Description = "Silent Aim Activated",
        Time = 2
    })
end

local function StopSilentAim()
    SilentAimActive = false
    isLeftClickHeld = false
    isRightClickHeld = false
    
    for _, conn in ipairs(SilentAimConnections) do
        pcall(function() conn:Disconnect() end)
    end
    SilentAimConnections = {}
    
    Library:Notify({
        Title = "Silent Aim",
        Description = "Silent Aim Deactivated",
        Time = 2
    })
end

-- ═════════════════════════════════════════════════════════════════════════════
-- RAGEBOT (FIXED RAYCAST)
-- ═════════════════════════════════════════════════════════════════════════════
local RagebotGui = Instance.new("ScreenGui")
RagebotGui.Name = "NatWareRagebot"
RagebotGui.ResetOnSpawn = false
RagebotGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
RagebotGui.Parent = PlayerGui

local RagebotFOVFrame = Instance.new("Frame")
RagebotFOVFrame.Name = "RagebotFOV"
RagebotFOVFrame.BackgroundTransparency = 1
RagebotFOVFrame.BorderSizePixel = 0
RagebotFOVFrame.Size = UDim2.fromOffset(400, 400)
RagebotFOVFrame.Position = UDim2.fromScale(0.5, 0.5)
RagebotFOVFrame.AnchorPoint = Vector2.new(0.5, 0.5)
RagebotFOVFrame.Visible = false
RagebotFOVFrame.Parent = RagebotGui

local RagebotStroke = Instance.new("UIStroke")
RagebotStroke.Color = Color3.fromRGB(255, 0, 0)
RagebotStroke.Thickness = 2
RagebotStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RagebotStroke.Parent = RagebotFOVFrame

local RagebotCorner = Instance.new("UICorner")
RagebotCorner.CornerRadius = UDim.new(1, 0)
RagebotCorner.Parent = RagebotFOVFrame

local RagebotTargets = {}
local LastRagebotFire = 0

local function getRagebotTargetPart(character)
    if not character then return nil end
    local part = character:FindFirstChild(S.RagebotTargetPart)
    if not part then
        if S.RagebotTargetPart == "Torso" then
            part = character:FindFirstChild("UpperTorso") or 
                   character:FindFirstChild("LowerTorso") or 
                   character:FindFirstChild("HumanoidRootPart")
        else
            part = character:FindFirstChild("Head") or 
                   character:FindFirstChild("HumanoidRootPart")
        end
    end
    return part
end

local function getRagebotTargets()
    if not S.RagebotOn then 
        RagebotTargets = {}
        return 
    end
    
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local targets = {}
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if S.RagebotTeamCheck and player.Team and player.Team == LocalPlayer.Team then continue end
        
        local character = player.Character
        if not character then continue end
        
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        local targetPart = getRagebotTargetPart(character)
        if not targetPart then continue end
        
        if not S.RagebotWallbang and not IsVisible(targetPart, true) then
            continue
        end
        
        local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
        if not onScreen or screenPos.Z <= 0 then continue end
        
        local distance = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
        
        if distance <= S.RagebotFOV then
            table.insert(targets, {
                Player = player,
                Part = targetPart,
                Distance = distance,
                ScreenPos = screenPos
            })
        end
    end
    
    table.sort(targets, function(a, b) return a.Distance < b.Distance end)
    
    while #targets > S.RagebotMaxTargets do
        table.remove(targets)
    end
    
    RagebotTargets = targets
end

local function ragebotFire(targetPart)
    if not targetPart then return end
    
    local currentTime = tick()
    if currentTime - LastRagebotFire < S.RagebotFireRate then
        return
    end
    
    if math.random(1, 100) > S.RagebotHitChance then
        return
    end
    
    LastRagebotFire = currentTime
    
    local rootPart = targetPart.Parent:FindFirstChild("HumanoidRootPart")
    local targetPos = targetPart.Position
    if rootPart then
        targetPos = targetPos + (rootPart.Velocity * S.RagebotPrediction)
    end
    
    Camera.CFrame = CFrame.new(Camera.CFrame.Position, targetPos)
    
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        task.wait(0.01)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    end)
end

-- ═════════════════════════════════════════════════════════════════════════════
-- TRIGGERBOT
-- ═════════════════════════════════════════════════════════════════════════════
local Mouse = LocalPlayer:GetMouse()
local triggerbotFiring = false

local function isValidTarget(target)
    if not target then return false end
    local parent = target.Parent
    if not parent then return false end
    
    local humanoid = parent:FindFirstChildOfClass("Humanoid")
    if not humanoid then return false end
    
    if S.TriggerbotTeamCheck then
        local player = Players:GetPlayerFromCharacter(parent)
        if player then
            if player == LocalPlayer then return false end
            if player.Team and player.Team == LocalPlayer.Team then return false end
        end
    end
    
    if humanoid.Health <= 0 then return false end
    
    if S.TriggerbotWallCheck then
        if not IsVisible(target, true) then
            return false
        end
    end
    
    return true
end

local function triggerbotFire()
    if not triggerbotFiring then
        triggerbotFiring = true
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        end)
    end
end

local function triggerbotRelease()
    if triggerbotFiring then
        triggerbotFiring = false
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)
    end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- MOVEMENT
-- ═════════════════════════════════════════════════════════════════════════════
local FlyControl = {F = 0, B = 0, L = 0, R = 0, U = 0, D = 0}
local FlyBodyGyro = nil
local FlyBodyVelocity = nil
local FlyConnection = nil

local function setupFly()
    if not flyActive or not S.FlyEnabled then
        if FlyConnection then
            FlyConnection:Disconnect()
            FlyConnection = nil
        end
        if FlyBodyGyro then
            FlyBodyGyro:Destroy()
            FlyBodyGyro = nil
        end
        if FlyBodyVelocity then
            FlyBodyVelocity:Destroy()
            FlyBodyVelocity = nil
        end
        FlyControl = {F = 0, B = 0, L = 0, R = 0, U = 0, D = 0}
        return
    end
    
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    
    FlyBodyGyro = Instance.new("BodyGyro")
    FlyBodyGyro.P = 9e4
    FlyBodyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    FlyBodyGyro.Parent = hrp
    
    FlyBodyVelocity = Instance.new("BodyVelocity")
    FlyBodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    FlyBodyVelocity.Parent = hrp
    
    hum.PlatformStand = true
    
    FlyConnection = RunService.RenderStepped:Connect(function()
        if not flyActive or not S.FlyEnabled then
            setupFly()
            return
        end
        
        if not FlyBodyGyro or not FlyBodyVelocity then return end
        if not FlyBodyGyro.Parent or not FlyBodyVelocity.Parent then return end
        
        FlyBodyGyro.CFrame = Camera.CFrame
        
        local MoveDirection =
            (Camera.CFrame.LookVector * (FlyControl.F + FlyControl.B))
            + (Camera.CFrame.RightVector * (FlyControl.R + FlyControl.L))
            + Vector3.new(0, FlyControl.U + FlyControl.D, 0)
        
        if MoveDirection.Magnitude > 0 then
            MoveDirection = MoveDirection.Unit * S.FlySpeed
        end
        
        FlyBodyVelocity.Velocity = MoveDirection
    end)
end

UserInputService.InputBegan:Connect(function(Input, GP)
    if GP then return end
    if not flyActive then return end
    
    if Input.KeyCode == Enum.KeyCode.W then FlyControl.F = 1 end
    if Input.KeyCode == Enum.KeyCode.S then FlyControl.B = -1 end
    if Input.KeyCode == Enum.KeyCode.A then FlyControl.L = -1 end
    if Input.KeyCode == Enum.KeyCode.D then FlyControl.R = 1 end
    if Input.KeyCode == Enum.KeyCode.Space then FlyControl.U = 1 end
    if Input.KeyCode == Enum.KeyCode.LeftControl then FlyControl.D = -1 end
end)

UserInputService.InputEnded:Connect(function(Input)
    if Input.KeyCode == Enum.KeyCode.W then FlyControl.F = 0 end
    if Input.KeyCode == Enum.KeyCode.S then FlyControl.B = 0 end
    if Input.KeyCode == Enum.KeyCode.A then FlyControl.L = 0 end
    if Input.KeyCode == Enum.KeyCode.D then FlyControl.R = 0 end
    if Input.KeyCode == Enum.KeyCode.Space then FlyControl.U = 0 end
    if Input.KeyCode == Enum.KeyCode.LeftControl then FlyControl.D = 0 end
end)

local function updateSpeed()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    
    if speedActive and S.SpeedEnabled then
        hum.WalkSpeed = S.SpeedValue
    else
        hum.WalkSpeed = originalWalkSpeed
    end
end

local hitboxExpanded = {}

function expandHitboxes()
    if not S.HitboxEnabled then
        for player, data in pairs(hitboxExpanded) do
            if data.head and data.originalSize then
                pcall(function()
                    data.head.Size = data.originalSize
                    data.head.Transparency = data.originalTransparency
                end)
            end
        end
        hitboxExpanded = {}
        return
    end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if S.AimbotTeamCheck and player.Team == LocalPlayer.Team then continue end
        
        local char = player.Character
        if not char then continue end
        
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then 
            if hitboxExpanded[player] then
                pcall(function()
                    hitboxExpanded[player].head.Size = hitboxExpanded[player].originalSize
                    hitboxExpanded[player].head.Transparency = hitboxExpanded[player].originalTransparency
                end)
                hitboxExpanded[player] = nil
            end
            continue 
        end
        
        local head = char:FindFirstChild("Head")
        if not head then continue end
        
        if not hitboxExpanded[player] then
            hitboxExpanded[player] = {
                head = head,
                originalSize = head.Size,
                originalTransparency = head.Transparency
            }
        end
        
        pcall(function()
            head.Size = Vector3.new(S.HitboxSize, S.HitboxSize, S.HitboxSize)
            head.Transparency = S.HitboxTransparency
            head.CanCollide = false
        end)
    end
end

Players.PlayerRemoving:Connect(function(player)
    hitboxExpanded[player] = nil
end)

-- ═════════════════════════════════════════════════════════════════════════════
-- WORLD SYSTEM
-- ═════════════════════════════════════════════════════════════════════════════
local SkyboxObjects = {}
local CurrentSkyboxObject = nil

local SkyboxPresets = {
    Default = function()
        return nil
    end,
    Grey = function()
        local sky = Instance.new("Sky")
        sky.SkyboxBk = "rbxassetid://0"
        sky.SkyboxDn = "rbxassetid://0"
        sky.SkyboxFt = "rbxassetid://0"
        sky.SkyboxLf = "rbxassetid://0"
        sky.SkyboxRt = "rbxassetid://0"
        sky.SkyboxUp = "rbxassetid://0"
        sky.StarCount = 0
        return sky
    end,
    Pink = function()
        local sky = Instance.new("Sky")
        sky.SkyboxBk = "rbxassetid://271042516"
        sky.SkyboxDn = "rbxassetid://271077243"
        sky.SkyboxFt = "rbxassetid://271042556"
        sky.SkyboxLf = "rbxassetid://271042310"
        sky.SkyboxRt = "rbxassetid://271042467"
        sky.SkyboxUp = "rbxassetid://271077958"
        return sky
    end,
    Galaxy = function()
        local sky = Instance.new("Sky")
        sky.SkyboxBk = "rbxassetid://159454299"
        sky.SkyboxDn = "rbxassetid://159454296"
        sky.SkyboxFt = "rbxassetid://159454293"
        sky.SkyboxLf = "rbxassetid://159454293"
        sky.SkyboxRt = "rbxassetid://159454293"
        sky.SkyboxUp = "rbxassetid://159454288"
        return sky
    end,
    Nebula = function()
        local sky = Instance.new("Sky")
        sky.SkyboxBk = "rbxassetid://159454288"
        sky.SkyboxDn = "rbxassetid://159454296"
        sky.SkyboxFt = "rbxassetid://159454299"
        sky.SkyboxLf = "rbxassetid://159454293"
        sky.SkyboxRt = "rbxassetid://159454293"
        sky.SkyboxUp = "rbxassetid://159454288"
        return sky
    end,
    Sunset = function()
        local sky = Instance.new("Sky")
        sky.SkyboxBk = "rbxassetid://458016711"
        sky.SkyboxDn = "rbxassetid://458016826"
        sky.SkyboxFt = "rbxassetid://458016532"
        sky.SkyboxLf = "rbxassetid://458016655"
        sky.SkyboxRt = "rbxassetid://458016782"
        sky.SkyboxUp = "rbxassetid://458016857"
        return sky
    end,
    Purple = function()
        local sky = Instance.new("Sky")
        sky.SkyboxBk = "rbxassetid://570557514"
        sky.SkyboxDn = "rbxassetid://570557775"
        sky.SkyboxFt = "rbxassetid://570557559"
        sky.SkyboxLf = "rbxassetid://570557620"
        sky.SkyboxRt = "rbxassetid://570557672"
        sky.SkyboxUp = "rbxassetid://570557727"
        return sky
    end
}

local function ApplySkybox(skyboxName)
    if CurrentSkyboxObject then
        CurrentSkyboxObject:Destroy()
        CurrentSkyboxObject = nil
    end
    
    if skyboxName == "Default" or not SkyboxPresets[skyboxName] then
        return
    end
    
    local newSky = SkyboxPresets[skyboxName]()
    if newSky then
        newSky.Parent = Lighting
        CurrentSkyboxObject = newSky
    end
end

local function UpdateShadows(enabled)
    Lighting.GlobalShadows = enabled
end

local function UpdateTextures(enabled)
    if OriginalSettings.Technology == nil then
        OriginalSettings.Technology = Lighting.Technology
    end
    
    if enabled then
        Lighting.Technology = OriginalSettings.Technology or Enum.Technology.Compatibility
    else
        Lighting.Technology = Enum.Technology.Voxel
        task.wait(0.1)
        pcall(function()
            settings().Rendering.QualityLevel = 1
        end)
    end
end

local function UpdateFog()
    if S.FogEnabled then
        Lighting.FogStart = S.FogStart
        Lighting.FogEnd = S.FogEnd
        Lighting.FogColor = S.FogColor
    else
        Lighting.FogStart = 0
        Lighting.FogEnd = 100000
    end
end

pcall(function()
    OriginalSettings.GlobalShadows = Lighting.GlobalShadows
    OriginalSettings.Technology = Lighting.Technology
    OriginalSettings.FogStart = Lighting.FogStart
    OriginalSettings.FogEnd = Lighting.FogEnd
    OriginalSettings.FogColor = Lighting.FogColor
end)

-- ═════════════════════════════════════════════════════════════════════════════
-- STATS EDITOR SYSTEM
-- ═════════════════════════════════════════════════════════════════════════════
local StatsConnections = {}

local function getLeaderstats()
    return LocalPlayer:FindFirstChild("leaderstats") 
        or LocalPlayer:FindFirstChild("Leaderstats")
        or LocalPlayer:FindFirstChild("LeaderStats")
end

local function getCustomStatsFolder()
    local username = LocalPlayer.Name
    local folderName = "players-" .. username .. "-customleaderstats"
    return LocalPlayer:FindFirstChild(folderName)
end

local function createCustomStatsFolder()
    local username = LocalPlayer.Name
    local folderName = "players-" .. username .. "-customleaderstats"
    
    local existing = LocalPlayer:FindFirstChild(folderName)
    if existing then
        return existing
    end
    
    local folder = Instance.new("Folder")
    folder.Name = folderName
    folder.Parent = LocalPlayer
    
    -- Create default stats
    local level = Instance.new("IntValue")
    level.Name = "Level"
    level.Value = 1
    level.Parent = folder
    
    local streak = Instance.new("IntValue")
    streak.Name = "Streak"
    streak.Value = 0
    streak.Parent = folder
    
    local elo = Instance.new("IntValue")
    elo.Name = "ELO"
    elo.Value = 0
    elo.Parent = folder
    
    local rank = Instance.new("StringValue")
    rank.Name = "Rank"
    rank.Value = "Bronze"
    rank.Parent = folder
    
    return folder
end

local function updateStats()
    if not S.StatsEditorEnabled then return end
    
    local folder = getCustomStatsFolder() or createCustomStatsFolder()
    
    pcall(function()
        local level = folder:FindFirstChild("Level") or Instance.new("IntValue")
        if not level.Parent then
            level.Name = "Level"
            level.Parent = folder
        end
        level.Value = S.VisualLevel
        
        local streak = folder:FindFirstChild("Streak") or Instance.new("IntValue")
        if not streak.Parent then
            streak.Name = "Streak"
            streak.Parent = folder
        end
        streak.Value = S.Streak
        
        local elo = folder:FindFirstChild("ELO") or Instance.new("IntValue")
        if not elo.Parent then
            elo.Name = "ELO"
            elo.Parent = folder
        end
        elo.Value = S.ELO
        
        local rank = folder:FindFirstChild("Rank") or Instance.new("StringValue")
        if not rank.Parent then
            rank.Name = "Rank"
            rank.Parent = folder
        end
        rank.Value = S.Rank
    end)
    
    -- Also try to update regular leaderstats if they exist
    local leaderstats = getLeaderstats()
    if leaderstats then
        pcall(function()
            for _, stat in ipairs(leaderstats:GetChildren()) do
                if stat.Name:lower():find("level") or stat.Name:lower():find("rank") then
                    if stat:IsA("IntValue") or stat:IsA("NumberValue") then
                        stat.Value = S.VisualLevel
                    elseif stat:IsA("StringValue") then
                        stat.Value = S.Rank
                    end
                end
                if stat.Name:lower():find("streak") or stat.Name:lower():find("win") then
                    if stat:IsA("IntValue") or stat:IsA("NumberValue") then
                        stat.Value = S.Streak
                    end
                end
                if stat.Name:lower():find("elo") or stat.Name:lower():find("rating") or stat.Name:lower():find("points") then
                    if stat:IsA("IntValue") or stat:IsA("NumberValue") then
                        stat.Value = S.ELO
                    end
                end
            end
        end)
    end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- RIVALS SPECIFIC FEATURES
-- ═════════════════════════════════════════════════════════════════════════════
local function getRivalsGun()
    local char = LocalPlayer.Character
    if not char then return nil end
    
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then return tool end
    
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") and (item:FindFirstChild("Gun") or item:FindFirstChild("Weapon") or item:FindFirstChild("Handle")) then
                return item
            end
        end
    end
    
    return nil
end

local function modifyGunStats()
    if not S.NoRecoil and not S.NoSpread and not S.InstantReload and not S.FullAuto and not S.InfiniteAmmo then return end
    
    local gun = getRivalsGun()
    if not gun then return end
    
    local config = gun:FindFirstChild("Configuration") or gun:FindFirstChild("Config") or gun:FindFirstChild("Settings")
    if not config then return end
    
    -- Store originals
    if not OriginalGunSettings[gun] then
        OriginalGunSettings[gun] = {}
        for _, stat in ipairs(config:GetChildren()) do
            OriginalGunSettings[gun][stat.Name] = stat.Value
        end
    end
    
    -- Apply mods
    pcall(function()
        if S.NoRecoil then
            local recoil = config:FindFirstChild("Recoil") or config:FindFirstChild("RecoilAmount") or config:FindFirstChild("RecoilIntensity")
            if recoil then recoil.Value = 0 end
        end
        
        if S.NoSpread then
            local spread = config:FindFirstChild("Spread") or config:FindFirstChild("Accuracy") or config:FindFirstChild("BulletSpread")
            if spread then spread.Value = 0 end
        end
        
        if S.InstantReload then
            local reload = config:FindFirstChild("ReloadTime") or config:FindFirstChild("Reload")
            if reload then reload.Value = 0.01 end
        end
        
        if S.FullAuto then
            local auto = config:FindFirstChild("Auto") or config:FindFirstChild("Automatic") or config:FindFirstChild("FireMode")
            if auto and auto:IsA("BoolValue") then
                auto.Value = true
            end
            local burst = config:FindFirstChild("Burst") or config:FindFirstChild("BurstEnabled")
            if burst and burst:IsA("BoolValue") then
                burst.Value = false
            end
        end
        
        if S.InfiniteAmmo then
            local ammo = config:FindFirstChild("Ammo") or config:FindFirstChild("CurrentAmmo") or config:FindFirstChild("Clip")
            local maxAmmo = config:FindFirstChild("MaxAmmo") or config:FindFirstChild("ClipSize")
            if ammo and maxAmmo then
                ammo.Value = 9999
                maxAmmo.Value = 9999
            end
        end
        
        if S.RapidFire then
            local fireRate = config:FindFirstChild("FireRate") or config:FindFirstChild("RPM") or config:FindFirstChild("Cooldown")
            if fireRate then
                fireRate.Value = S.RapidFireSpeed
            end
        end
    end)
end

local function restoreGunStats()
    for gun, stats in pairs(OriginalGunSettings) do
        if gun and gun.Parent then
            local config = gun:FindFirstChild("Configuration") or gun:FindFirstChild("Config") or gun:FindFirstChild("Settings")
            if config then
                for name, value in pairs(stats) do
                    local stat = config:FindFirstChild(name)
                    if stat then
                        pcall(function() stat.Value = value end)
                    end
                end
            end
        end
    end
    OriginalGunSettings = {}
end

local function killAll()
    if not S.KillAll then return end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            if S.RagebotTeamCheck and player.Team and player.Team == LocalPlayer.Team then continue end
            
            local char = player.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    -- Try different methods
                    pcall(function()
                        hum.Health = 0
                    end)
                    
                    -- Alternative: Use damage remote
                    local damageRemote = ReplicatedStorage:FindFirstChild("Damage") 
                        or ReplicatedStorage:FindFirstChild("TakeDamage")
                        or ReplicatedStorage:FindFirstChild("Hit")
                    if damageRemote then
                        pcall(function()
                            damageRemote:FireServer(player, 9999, "Head")
                        end)
                    end
                end
            end
        end
    end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- INPUT HANDLING
-- ═════════════════════════════════════════════════════════════════════════════
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isLeftClickHeld = true
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        isRightClickHeld = true
    end
    
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    
    local keyCode = input.KeyCode
    local mapping = KeybindMappings[keyCode]
    
    if mapping then
        local toggle = Toggles[mapping.Toggle]
        if toggle then
            local newValue = not toggle.Value
            toggle:SetValue(newValue)
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isLeftClickHeld = false
        isLeftClickHeld = false
        aimbotLockedTarget = nil
        aimbotTargetPart = nil
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        isRightClickHeld = false
    end
end)

LocalPlayer.CharacterAdded:Connect(function(char)
    local hum = char:WaitForChild("Humanoid")
    originalWalkSpeed = hum.WalkSpeed
    
    if flyActive and S.FlyEnabled then
        task.wait(0.5)
        setupFly()
    end
    
    if speedActive and S.SpeedEnabled then
        task.wait(0.5)
        updateSpeed()
    end
    
    for player, data in pairs(hitboxExpanded) do
        if player == LocalPlayer then
            hitboxExpanded[player] = nil
        end
    end
    
    -- Reapply gun mods on new character
    task.wait(1)
    modifyGunStats()
end)

if LocalPlayer.Character then
    local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        originalWalkSpeed = hum.WalkSpeed
    end
end

-- ═════════════════════════════════════════════════════════════════════════════
-- UI SETUP - MAIN TAB
-- ═════════════════════════════════════════════════════════════════════════════

local Visuals = Tabs.Main:AddLeftGroupbox("Visuals")

Toggles.VisualToggle = Visuals:AddToggle("VisualToggle", { 
    Text = "Enable Visual System", 
    Default = false,
    Callback = function(v) S.VisualOn = v end
})

Toggles.BoxToggle = Visuals:AddToggle("BoxToggle", { 
    Text = "Box Display", Default = true, Callback = function(v) S.BoxOn = v end
})

Toggles.HighlightToggle = Visuals:AddToggle("HighlightToggle", { 
    Text = "Highlight System", Default = false, Callback = function(v) S.HighlightOn = v end
})

Toggles.TracerToggle = Visuals:AddToggle("TracerToggle", { 
    Text = "Tracer Lines", Default = true, Callback = function(v) S.TracerOn = v end
})

Toggles.HealthToggle = Visuals:AddToggle("HealthToggle", { 
    Text = "Health Display", Default = true, Callback = function(v) S.HealthBarOn = v end
})

Toggles.NameToggle = Visuals:AddToggle("NameToggle", { 
    Text = "Name Display", Default = true, Callback = function(v) S.NameOn = v end
})

Toggles.DistanceToggle = Visuals:AddToggle("DistanceToggle", { 
    Text = "Distance Display", Default = true, Callback = function(v) S.DistanceOn = v end
})

Toggles.TeamCheckToggle = Visuals:AddToggle("TeamCheckToggle", {
    Text = "Team Check", Default = false, Callback = function(v) S.TeamCheck = v end
})

local Aimbot = Tabs.Main:AddRightGroupbox("Aimbot")

Toggles.AimbotToggle = Aimbot:AddToggle("AimbotToggle", { 
    Text = "Enable Aimbot", Default = false,
    Callback = function(v) 
        S.AimbotOn = v
        aimbotActive = v
        if not v then
            aimbotLockedTarget = nil
            aimbotTargetPart = nil
        end
    end
})

local AimbotKeybind = Aimbot:AddLabel("Aimbot Key"):AddKeyPicker("AimbotKey", { 
    Default = "",
    Text = "Aimbot Key",
    Mode = "Toggle",
    Callback = function(key) end
})

Options.AimbotKey:OnChanged(function()
    local key = Options.AimbotKey.Value
    if key and key ~= "" then
        RegisterKeybind(key, "AimbotToggle")
    end
end)

Toggles.FOVToggle = Aimbot:AddToggle("FOVToggle", { 
    Text = "Show FOV Circle", Default = true, Callback = function(v) S.ShowFOVCircle = v end
})

Aimbot:AddSlider("AimbotFOV", { 
    Text = "FOV Radius", Default = 150, Min = 30, Max = 600, Rounding = 0,
    Callback = function(v) S.AimbotFOV = v end
})

Aimbot:AddSlider("AimbotSmooth", { 
    Text = "Smoothness (0=Instant)", Default = 5, Min = 0, Max = 10, Rounding = 1,
    Callback = function(v) S.AimbotSmoothness = v / 10 end
})

Aimbot:AddDropdown("AimbotTarget", { 
    Values = {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"}, 
    Default = "Head", Text = "Target Bone",
    Callback = function(v) S.AimbotTarget = v end
})

Toggles.AimbotWallCheck = Aimbot:AddToggle("AimbotWallCheck", {
    Text = "Wall Check", Default = true, Callback = function(v) S.AimbotWallCheck = v end
})

Toggles.TeamSafe = Aimbot:AddToggle("TeamSafe", { 
    Text = "Ignore Team", Default = true, Callback = function(v) S.AimbotTeamCheck = v end
})

-- ═════════════════════════════════════════════════════════════════════════════
-- UI SETUP - LEGIT TAB
-- ═════════════════════════════════════════════════════════════════════════════

local SilentAimSection = Tabs.Legit:AddLeftGroupbox("Silent Aim")

Toggles.SilentAimToggle = SilentAimSection:AddToggle("SilentAimToggle", { 
    Text = "Enable Silent Aim", Default = false,
    Callback = function(v)
        S.SilentAimOn = v
        if v then
            StartSilentAim()
        else
            StopSilentAim()
        end
    end
})

local SilentAimKeybind = SilentAimSection:AddLabel("Silent Aim Key"):AddKeyPicker("SilentAimKey", { 
    Default = "",
    Text = "Silent Aim Key",
    Mode = "Toggle",
    Callback = function(key) end
})

Options.SilentAimKey:OnChanged(function()
    local key = Options.SilentAimKey.Value
    if key and key ~= "" then
        RegisterKeybind(key, "SilentAimToggle")
    end
end)

local TriggerbotSection = Tabs.Legit:AddRightGroupbox("Triggerbot")

Toggles.TriggerbotToggle = TriggerbotSection:AddToggle("TriggerbotToggle", { 
    Text = "Enable Triggerbot", Default = false,
    Callback = function(v)
        S.TriggerbotOn = v
        triggerbotActive = v
    end
})

local TriggerbotKeybind = TriggerbotSection:AddLabel("Triggerbot Key"):AddKeyPicker("TriggerbotKey", { 
    Default = "",
    Text = "Triggerbot Key",
    Mode = "Toggle",
    Callback = function(key) end
})

Options.TriggerbotKey:OnChanged(function()
    local key = Options.TriggerbotKey.Value
    if key and key ~= "" then
        RegisterKeybind(key, "TriggerbotToggle")
    end
end)

Toggles.TriggerbotWallCheck = TriggerbotSection:AddToggle("TriggerbotWallCheck", {
    Text = "Wall Check", Default = true, Callback = function(v) S.TriggerbotWallCheck = v end
})

Toggles.TriggerbotTeamCheck = TriggerbotSection:AddToggle("TriggerbotTeamCheck", { 
    Text = "Ignore Team", Default = true, Callback = function(v) S.TriggerbotTeamCheck = v end
})

-- ═════════════════════════════════════════════════════════════════════════════
-- UI SETUP - RAGE TAB
-- ═════════════════════════════════════════════════════════════════════════════

local RageSection = Tabs.Rage:AddLeftGroupbox("Ragebot")

Toggles.RagebotToggle = RageSection:AddToggle("RagebotToggle", { 
    Text = "Enable Ragebot", Default = false,
    Callback = function(v)
        S.RagebotOn = v
        ragebotActive = v
        if not v then
            RagebotTargets = {}
        end
    end
})

RageSection:AddDropdown("RagebotTarget", {
    Values = {"Head", "Torso", "UpperTorso", "HumanoidRootPart"},
    Default = "Head", Text = "Target Part",
    Callback = function(v) S.RagebotTargetPart = v end
})

Toggles.RagebotWallbang = RageSection:AddToggle("RagebotWallbang", { 
    Text = "Wallbang (Shoot Through Walls)", Default = true, Callback = function(v) S.RagebotWallbang = v end
})

RageSection:AddSlider("RagebotFOV", {
    Text = "Ragebot FOV", Default = 200, Min = 50, Max = 500, Rounding = 0,
    Callback = function(v) S.RagebotFOV = v end
})

RageSection:AddSlider("RagebotMaxTargets", {
    Text = "Max Targets", Default = 5, Min = 1, Max = 10, Rounding = 0,
    Callback = function(v) S.RagebotMaxTargets = v end
})

RageSection:AddSlider("RagebotFireRate", {
    Text = "Fire Rate (ms)", Default = 50, Min = 10, Max = 200, Rounding = 0,
    Callback = function(v) S.RagebotFireRate = v / 1000 end
})

RageSection:AddSlider("RagebotPrediction", {
    Text = "Prediction", Default = 16, Min = 0, Max = 50, Rounding = 1,
    Callback = function(v) S.RagebotPrediction = v / 100 end
})

RageSection:AddSlider("RagebotHitChance", {
    Text = "Hit Chance %", Default = 100, Min = 1, Max = 100, Rounding = 0,
    Callback = function(v) S.RagebotHitChance = v end
})

Toggles.RagebotTeamCheck = RageSection:AddToggle("RagebotTeamCheck", { 
    Text = "Ignore Team", Default = true, Callback = function(v) S.RagebotTeamCheck = v end
})

local Movement = Tabs.Rage:AddLeftGroupbox("Movement")

Toggles.FlyToggle = Movement:AddToggle("FlyToggle", { 
    Text = "Enable Fly", Default = false,
    Callback = function(v)
        S.FlyEnabled = v
        flyActive = v
        setupFly()
    end
})

local FlyKeybind = Movement:AddLabel("Fly Key"):AddKeyPicker("FlyKey", { 
    Default = "",
    Text = "Fly Key",
    Mode = "Toggle",
    Callback = function(key) end
})

Options.FlyKey:OnChanged(function()
    local key = Options.FlyKey.Value
    if key and key ~= "" then
        RegisterKeybind(key, "FlyToggle")
    end
end)

Movement:AddSlider("FlySpeed", { 
    Text = "Fly Speed", Default = 50, Min = 10, Max = 300, Rounding = 0,
    Callback = function(v) S.FlySpeed = v end
})

Toggles.SpeedToggle = Movement:AddToggle("SpeedToggle", { 
    Text = "Enable Speed", Default = false,
    Callback = function(v)
        S.SpeedEnabled = v
        speedActive = v
        updateSpeed()
    end
})

local SpeedKeybind = Movement:AddLabel("Speed Key"):AddKeyPicker("SpeedKey", { 
    Default = "",
    Text = "Speed Key",
    Mode = "Toggle",
    Callback = function(key) end
})

Options.SpeedKey:OnChanged(function()
    local key = Options.SpeedKey.Value
    if key and key ~= "" then
        RegisterKeybind(key, "SpeedToggle")
    end
end)

Movement:AddSlider("SpeedValue", { 
    Text = "Walk Speed", Default = 100, Min = 16, Max = 500, Rounding = 0,
    Callback = function(v)
        S.SpeedValue = v
        if speedActive then updateSpeed() end
    end
})

local Combat = Tabs.Rage:AddRightGroupbox("Combat")

Toggles.HitboxToggle = Combat:AddToggle("HitboxToggle", { 
    Text = "Hitbox Expander", Default = false,
    Callback = function(v)
        S.HitboxEnabled = v
        if not v then expandHitboxes() end
    end
})

Combat:AddSlider("HitboxSize", { 
    Text = "Hitbox Size", Default = 10, Min = 2, Max = 50, Rounding = 1,
    Callback = function(v) S.HitboxSize = v end
})

-- ═════════════════════════════════════════════════════════════════════════════
-- UI SETUP - WORLD TAB (WITH STATS EDITOR)
-- ═════════════════════════════════════════════════════════════════════════════

local SkyboxSection = Tabs.World:AddLeftGroupbox("Skybox")

Toggles.SkyboxToggle = SkyboxSection:AddToggle("SkyboxToggle", { 
    Text = "Enable Custom Skybox", Default = false,
    Callback = function(v)
        S.SkyboxEnabled = v
        if v then
            ApplySkybox(S.CurrentSkybox)
        else
            ApplySkybox("Default")
        end
    end
})

SkyboxSection:AddDropdown("SkyboxSelector", { 
    Values = {"Default", "Grey", "Pink", "Galaxy", "Nebula", "Sunset", "Purple"}, 
    Default = "Default", Text = "Skybox Style",
    Callback = function(v)
        S.CurrentSkybox = v
        if S.SkyboxEnabled then
            ApplySkybox(v)
        end
    end
})

local LightingSection = Tabs.World:AddRightGroupbox("Lighting")

Toggles.ShadowsToggle = LightingSection:AddToggle("ShadowsToggle", { 
    Text = "Enable Shadows", Default = true,
    Callback = function(v)
        S.ShadowsEnabled = v
        UpdateShadows(v)
    end
})

Toggles.TexturesToggle = LightingSection:AddToggle("TexturesToggle", { 
    Text = "Enable Textures", Default = true,
    Callback = function(v)
        S.TexturesEnabled = v
        UpdateTextures(v)
    end
})

Toggles.FogToggle = LightingSection:AddToggle("FogToggle", { 
    Text = "Enable Fog", Default = false,
    Callback = function(v)
        S.FogEnabled = v
        UpdateFog()
    end
})

LightingSection:AddSlider("FogStart", {
    Text = "Fog Start", Default = 0, Min = 0, Max = 5000, Rounding = 0,
    Callback = function(v)
        S.FogStart = v
        if S.FogEnabled then UpdateFog() end
    end
})

LightingSection:AddSlider("FogEnd", {
    Text = "Fog End", Default = 1000, Min = 100, Max = 10000, Rounding = 0,
    Callback = function(v)
        S.FogEnd = v
        if S.FogEnabled then UpdateFog() end
    end
})

-- Fixed Color Picker using Input instead of AddColorPicker
LightingSection:AddInput("FogColorInput", {
    Text = "Fog Color (R,G,B)",
    Default = "128,128,128",
    Callback = function(text)
        local r, g, b = text:match("(%d+),(%d+),(%d+)")
        if r and g and b then
            S.FogColor = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
            if S.FogEnabled then UpdateFog() end
        end
    end
})

-- ═════════════════════════════════════════════════════════════════════════════
-- STATS EDITOR SECTION (NEW)
-- ═════════════════════════════════════════════════════════════════════════════
local StatsEditorSection = Tabs.World:AddLeftGroupbox("Stats Editor")

Toggles.StatsEditorToggle = StatsEditorSection:AddToggle("StatsEditorToggle", {
    Text = "Enable Stats Editor",
    Default = false,
    Callback = function(v)
        S.StatsEditorEnabled = v
        if v then
            updateStats()
            Library:Notify({
                Title = "Stats Editor",
                Description = "Stats editor activated! Changes will apply to leaderstats.",
                Time = 3
            })
        end
    end
})

StatsEditorSection:AddInput("VisualLevelInput", {
    Text = "Visual Level",
    Default = "1",
    Callback = function(text)
        local num = tonumber(text)
        if num then
            S.VisualLevel = math.floor(num)
            if S.StatsEditorEnabled then updateStats() end
        end
    end
})

StatsEditorSection:AddInput("StreakInput", {
    Text = "Streak",
    Default = "0",
    Callback = function(text)
        local num = tonumber(text)
        if num then
            S.Streak = math.floor(num)
            if S.StatsEditorEnabled then updateStats() end
        end
    end
})

StatsEditorSection:AddInput("ELOInput", {
    Text = "ELO/Rating",
    Default = "0",
    Callback = function(text)
        local num = tonumber(text)
        if num then
            S.ELO = math.floor(num)
            if S.StatsEditorEnabled then updateStats() end
        end
    end
})

StatsEditorSection:AddInput("RankInput", {
    Text = "Rank Name",
    Default = "Bronze",
    Callback = function(text)
        S.Rank = text
        if S.StatsEditorEnabled then updateStats() end
    end
})

StatsEditorSection:AddButton({
    Text = "Apply Stats Now",
    Func = function()
        updateStats()
        Library:Notify({
            Title = "Stats Editor",
            Description = "Stats applied successfully!",
            Time = 2
        })
    end
})

-- ═════════════════════════════════════════════════════════════════════════════
-- RIVALS TAB (NEW)
-- ═════════════════════════════════════════════════════════════════════════════
local RivalsCombat = Tabs.Rivals:AddLeftGroupbox("Weapon Mods")

Toggles.NoRecoilToggle = RivalsCombat:AddToggle("NoRecoilToggle", {
    Text = "No Recoil",
    Default = false,
    Callback = function(v)
        S.NoRecoil = v
        if v then modifyGunStats() else restoreGunStats() end
    end
})

Toggles.NoSpreadToggle = RivalsCombat:AddToggle("NoSpreadToggle", {
    Text = "No Spread",
    Default = false,
    Callback = function(v)
        S.NoSpread = v
        if v then modifyGunStats() else restoreGunStats() end
    end
})

Toggles.InstantReloadToggle = RivalsCombat:AddToggle("InstantReloadToggle", {
    Text = "Instant Reload",
    Default = false,
    Callback = function(v)
        S.InstantReload = v
        if v then modifyGunStats() else restoreGunStats() end
    end
})

Toggles.FullAutoToggle = RivalsCombat:AddToggle("FullAutoToggle", {
    Text = "Full Auto (All Guns)",
    Default = false,
    Callback = function(v)
        S.FullAuto = v
        if v then modifyGunStats() else restoreGunStats() end
    end
})

Toggles.InfiniteAmmoToggle = RivalsCombat:AddToggle("InfiniteAmmoToggle", {
    Text = "Infinite Ammo",
    Default = false,
    Callback = function(v)
        S.InfiniteAmmo = v
        if v then modifyGunStats() else restoreGunStats() end
    end
})

Toggles.RapidFireToggle = RivalsCombat:AddToggle("RapidFireToggle", {
    Text = "Rapid Fire",
    Default = false,
    Callback = function(v)
        S.RapidFire = v
        if v then modifyGunStats() else restoreGunStats() end
    end
})

RivalsCombat:AddSlider("RapidFireSpeed", {
    Text = "Fire Rate",
    Default = 5, Min = 1, Max = 20, Rounding = 0,
    Callback = function(v)
        S.RapidFireSpeed = v / 100
        if S.RapidFire then modifyGunStats() end
    end
})

local RivalsExploits = Tabs.Rivals:AddRightGroupbox("Exploits")

Toggles.WallbangAllToggle = RivalsExploits:AddToggle("WallbangAllToggle", {
    Text = "Wallbang All (No Wall Check)",
    Default = false,
    Callback = function(v)
        S.WallbangAll = v
    end
})

Toggles.MagicBulletToggle = RivalsExploits:AddToggle("MagicBulletToggle", {
    Text = "Magic Bullet",
    Default = false,
    Callback = function(v)
        S.MagicBullet = v
    end
})

Toggles.KillAllToggle = RivalsExploits:AddToggle("KillAllToggle", {
    Text = "Kill All",
    Default = false,
    Callback = function(v)
        S.KillAll = v
        if v then
            killAll()
            Library:Notify({
                Title = "Kill All",
                Description = "Attempted to kill all players!",
                Time = 2
            })
        end
    end
})

RivalsExploits:AddButton({
    Text = "Force Apply Gun Mods",
    Func = function()
        modifyGunStats()
        Library:Notify({
            Title = "Rivals",
            Description = "Gun mods force applied!",
            Time = 2
        })
    end
})

-- ═════════════════════════════════════════════════════════════════════════════
-- UI SETUP - SETTINGS TAB (FIXED)
-- ═════════════════════════════════════════════════════════════════════════════

local Menu = Tabs.Settings:AddLeftGroupbox("Menu Settings")

-- Fixed Unload button with proper cleanup
Menu:AddButton({ 
    Text = "Unload UI", 
    Func = function() 
        -- Stop all loops
        S.VisualOn = false
        S.AimbotOn = false
        S.SilentAimOn = false
        S.TriggerbotOn = false
        S.RagebotOn = false
        S.FlyEnabled = false
        S.SpeedEnabled = false
        S.HitboxEnabled = false
        S.StatsEditorEnabled = false
        
        -- Cleanup Silent Aim
        StopSilentAim()
        
        -- Cleanup ESP
        pcall(function() ESPGui:Destroy() end)
        pcall(function() RagebotGui:Destroy() end)
        for _, hl in pairs(highlights) do 
            pcall(function() hl:Destroy() end) 
        end
        
        -- Cleanup Movement
        if FlyConnection then FlyConnection:Disconnect() end
        if FlyBodyGyro then FlyBodyGyro:Destroy() end
        if FlyBodyVelocity then FlyBodyVelocity:Destroy() end
        
        -- Reset hitboxes
        expandHitboxes()
        
        -- Cleanup Triggerbot
        triggerbotRelease()
        
        -- Restore gun stats
        restoreGunStats()
        
        -- Reset World Settings
        if CurrentSkyboxObject then
            CurrentSkyboxObject:Destroy()
        end
        if OriginalSettings.GlobalShadows ~= nil then
            Lighting.GlobalShadows = OriginalSettings.GlobalShadows
        end
        if OriginalSettings.Technology ~= nil then
            Lighting.Technology = OriginalSettings.Technology
        end
        UpdateFog()
        
        -- Clear connections
        for _, conn in ipairs(RivalsConnections) do
            pcall(function() conn:Disconnect() end)
        end
        
        -- Unload library
        Library:Unload()
        
        -- Clear variables
        highlights = {}
        hitboxExpanded = {}
        RagebotTargets = {}
        
        print("NatWare unloaded successfully!")
    end 
})

-- Setup Theme and Save Managers
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetFolder("NatWare")
ThemeManager:SetFolder("NatWare")
ThemeManager:ApplyToTab(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)
SaveManager:LoadAutoloadConfig()

-- ═════════════════════════════════════════════════════════════════════════════
-- MAIN RENDER LOOP
-- ═════════════════════════════════════════════════════════════════════════════

local myRoot = nil
LocalPlayer.CharacterAdded:Connect(function(c)
    myRoot = c:WaitForChild("HumanoidRootPart")
end)

if LocalPlayer.Character then
    myRoot = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
end

-- Rivals loop for gun mods
table.insert(RivalsConnections, RunService.Heartbeat:Connect(function()
    if S.NoRecoil or S.NoSpread or S.InstantReload or S.FullAuto or S.InfiniteAmmo or S.RapidFire then
        modifyGunStats()
    end
    
    if S.KillAll then
        killAll()
    end
end))

RunService.RenderStepped:Connect(function()
    poolIdx = 0

    local vp = Camera.ViewportSize
    local centerX, centerY = vp.X/2, vp.Y/2
    
    -- Ragebot FOV Circle
    if S.RagebotOn then
        RagebotFOVFrame.Size = UDim2.fromOffset(S.RagebotFOV * 2, S.RagebotFOV * 2)
        RagebotFOVFrame.Visible = true
    else
        RagebotFOVFrame.Visible = false
    end
    
    -- Ragebot
    if S.RagebotOn and ragebotActive then
        getRagebotTargets()
        
        for _, targetData in ipairs(RagebotTargets) do
            if targetData.Part then
                -- Wallbang override
                if S.WallbangAll then
                    ragebotFire(targetData.Part)
                else
                    ragebotFire(targetData.Part)
                end
            end
        end
    else
        RagebotTargets = {}
    end
    
    -- AIMBOT WITH LOCK-ON LOGIC
    if S.AimbotOn and aimbotActive and not S.RagebotOn then
        if not aimbotLockedTarget or not aimbotTargetPart then
            local target, part = getAimbotTarget()
            if target and part then
                aimbotLockedTarget = target
                aimbotTargetPart = part
            end
        else
            local char = aimbotLockedTarget.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then
                aimbotLockedTarget = nil
                aimbotTargetPart = nil
            else
                aimbotTargetPart = char:FindFirstChild(S.AimbotTarget) or 
                                  char:FindFirstChild("Head") or 
                                  char:FindFirstChild("HumanoidRootPart")
            end
        end
        
        if aimbotTargetPart then
            local targetPos = aimbotTargetPart.Position
            local targetCFrame = CFrame.new(Camera.CFrame.Position, targetPos)
            if S.AimbotSmoothness > 0 then
                Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, S.AimbotSmoothness)
            else
                Camera.CFrame = targetCFrame
            end
        end
    else
        aimbotLockedTarget = nil
        aimbotTargetPart = nil
    end

    -- Triggerbot
    if S.TriggerbotOn and triggerbotActive then
        local target = Mouse.Target
        if isValidTarget(target) then
            triggerbotFire()
        else
            triggerbotRelease()
        end
    else
        triggerbotRelease()
    end

    -- ESP
    if S.VisualOn then
        for _, player in ipairs(Players:GetPlayers()) do
            if player == LocalPlayer then continue end

            local skip = shouldSkip(player)
            local color = (S.TeamCheck and player.Team == LocalPlayer.Team) and S.TeamColor or S.EnemyColor

            local hl = ensureHL(player)
            local char = player.Character
            if char then
                hl.Adornee = char
                hl.FillColor = color
                hl.OutlineColor = color
                hl.FillTransparency = S.FillAlpha
                hl.Enabled = S.HighlightOn and not skip
            else
                hl.Enabled = false
            end

            if not char or skip then continue end

            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then continue end

            local dist = myRoot and (myRoot.Position - root.Position).Magnitude or 0
            if S.MaxDist > 0 and dist > S.MaxDist then continue end

            local rsp, onScreen = Camera:WorldToViewportPoint(root.Position)
            if not onScreen or rsp.Z <= 0 then continue end
            local rootV2 = Vector2.new(rsp.X, rsp.Y)

            local bx, by, bw, bh = getCharBox(char)
            local hasBox = bx ~= nil

            if S.BoxOn and hasBox then drawRect(bx, by, bw, bh, color, S.BoxThickness) end
            if S.HealthBarOn and hasBox then
                local hum = char:FindFirstChildOfClass("Humanoid")
                local pct = hum and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0
                drawHealthBar(bx - 8, by, bh, pct)
            end
            if S.NameOn and hasBox then drawText(bx + bw/2, by - 16, player.DisplayName, color, 13) end
            if S.DistanceOn and hasBox then
                drawText(bx + bw/2, by + bh + 4, string.format("[%d studs]", math.floor(dist)), Color3.fromRGB(200, 200, 200), 11)
            end
            if S.TracerOn then drawLine(getOrigin2D(), rootV2, color, S.BoxThickness) end
        end
    else
        for _, hl in pairs(highlights) do hl.Enabled = false end
    end
    
    if S.HitboxEnabled then expandHitboxes() end

    flushPool()
end)

Library:Notify({
    Title = "NatWare - BETA",
    Description = "Features: Silent Aim | World Tab | Rivals Mods | Stats Editor | Fixed Raycast",
    Time = 5
})
