-- ============================================
-- DIAMOND BRINGER - V4 AUTO FARM LOOP (by billierxz)
-- Detecta VARIOS tipos de diamonds por MeshId + Nombre
-- Recoge con firetouchinterest (como Larp Spy)
-- Auto-Rejoin al MISMO privado con JobId + Auto-ON
-- Auto-Farm: cuando ya no hay diamonds -> rejoin -> loop
-- ============================================

if getgenv().DB_Conn then getgenv().DB_Conn:Disconnect() end
if getgenv().DB_Gui then getgenv().DB_Gui:Destroy() end

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local GuiService   = game:GetService("GuiService")
local LocalPlayer  = Players.LocalPlayer

getgenv().DB_Enabled = true -- AUTO-ON al entrar
getgenv().DB_AutoFarm = true -- AUTO FARM ON al entrar, apágalo para que no haga loop
getgenv().DB_Speed   = 60
getgenv().DB_Range   = 800
getgenv().DB_GrabDist = 4
getgenv().DB_AutoRejoin = true -- true = rejoin solo al kick, false = solo con boton
getgenv().DB_Rejoining = false

-- Tiempo que espera sin diamantes antes de hacer rejoin, para no hacer rejoin por lag de carga
getgenv().DB_EmptyWait = 5
-- Tiempo de gracia al entrar, para que carguen los diamantes y no haga rejoin instantaneo
getgenv().DB_StartTime = tick()
getgenv().DB_GraceTime = 10
getgenv().DB_EmptySince = nil
getgenv().DB_SeenDiamonds = false

local SCRIPT_URL = "https://raw.githubusercontent.com/billierxz/Scripts/main/Farmrh.lua"
local QUEUE_FUNC = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport) or getgenv().queue_on_teleport

-- ============================================
-- AQUI METES LOS OTROS TIPOS DE DIAMANTE
-- ============================================
local DIAMOND_MESH_IDS = {
    ["rbxassetid://13119449049"] = true, -- Diamante viejo / original
    -- ["rbxassetid://TU_NUEVO_MESHID"] = true,
}

local DIAMOND_FOLDER  = "CollectibleDiamonds"

-- ============ AUTO REJOIN ============
local function doRejoin(reason)
    if getgenv().DB_Rejoining then return end
    getgenv().DB_Rejoining = true
    print("[DiamondBringer] Rejoin al mismo privado... Motivo:", reason or "manual", "JobId:", game.JobId)
    if QUEUE_FUNC then
        pcall(function()
            QUEUE_FUNC('loadstring(game:HttpGet("'..SCRIPT_URL..'"))()')
        end)
    end
    task.wait(0.5)
    local ok, err = pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, {LocalPlayer})
    end)
    if not ok then
        print("[DiamondBringer] Fallo rejoin con JobId, intento normal:", err)
        pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    end
    task.wait(2)
    getgenv().DB_Rejoining = false
end
getgenv().DB_DoRejoin = doRejoin

-- Detecta cuando te kickean / te saca por error
pcall(function()
    GuiService.ErrorMessageChanged:Connect(function(msg)
        if not getgenv().DB_AutoRejoin then return end
        if getgenv().DB_Rejoining then return end
        local m = tostring(msg):lower()
        if m:find("kicked") or m:find("disconnected") or m:find("desconectado") or m:find("lost connection") or m:find("connection lost") or m:find("you have been") or m:find("reconnect") or m:find("error code") then
            print("[DiamondBringer] Detectado kick/error, rejoin en 2s:", msg)
            task.wait(2)
            doRejoin("kick")
        end
    end)
end)

LocalPlayer.OnTeleport:Connect(function(state)
    if state == Enum.TeleportState.Failed then
        if getgenv().DB_AutoRejoin and not getgenv().DB_Rejoining then
            task.wait(2)
            doRejoin("teleport-failed")
        end
    end
end)

-- ============ UTIL ============
local function getParent()
    local s, h = pcall(function() return gethui() end)
    if s and h then return h end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function getnil(name, class)
    for _, v in getnilinstances() do
        if v.Name == name and v.ClassName == class then
            return v
        end
    end
    return nil
end

local function isDiamond(obj)
    if not obj:IsA("MeshPart") then return false end
    if DIAMOND_MESH_IDS[obj.MeshId] then
        return true
    end
    local lowerName = obj.Name:lower()
    if lowerName:find("diamond") then
        local p = obj
        while p do
            if p.Name == DIAMOND_FOLDER then return true end
            p = p.Parent
        end
        return true
    end
    return false
end

local function findDiamonds()
    local list = {}
    local folder = workspace:FindFirstChild(DIAMOND_FOLDER)
    local root = folder or workspace
    for _, obj in ipairs(root:GetDescendants()) do
        if isDiamond(obj) then
            table.insert(list, obj)
        end
    end
    return list
end

local function collectDiamond(diamond)
    local char = LocalPlayer.Character
    if not char then return end
    local toucher = char:FindFirstChild("RightLowerArm") or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("RightHand")
    if not toucher then return end
    if not diamond or not diamond:IsDescendantOf(workspace) then return end
    pcall(function()
        firetouchinterest(diamond, toucher, 0)
        task.wait()
        firetouchinterest(diamond, toucher, 1)
    end)
end

-- ============ ANIMACIONES ============
local rotatingGradients = {}
local shimmerGradients  = {}
local pulseBoost        = 0

local function attachOrbitLine(parentObj, colorSeq, thickness, baseSpeed)
    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.LineJoinMode = Enum.LineJoinMode.Round
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Thickness = thickness or 1.6
    stroke.Parent = parentObj
    local grad = Instance.new("UIGradient")
    grad.Color = colorSeq
    grad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.00, 0.00),
        NumberSequenceKeypoint.new(0.22, 0.15),
        NumberSequenceKeypoint.new(0.45, 0.88),
        NumberSequenceKeypoint.new(0.55, 0.88),
        NumberSequenceKeypoint.new(0.78, 0.15),
        NumberSequenceKeypoint.new(1.00, 0.00)
    })
    grad.Rotation = math.random(0, 360)
    grad.Parent = stroke
    local entry = { stroke = stroke, grad = grad, speed = baseSpeed or 140 }
    table.insert(rotatingGradients, entry)
    return entry
end

local function attachTextGradient(textObj, colorSeq, speed)
    textObj.TextColor3 = Color3.fromRGB(255, 255, 255)
    local grad = Instance.new("UIGradient")
    grad.Color = colorSeq
    grad.Offset = Vector2.new(-1, 0)
    grad.Parent = textObj
    local entry = { grad = grad, speed = speed or 0.75, phase = math.random() * math.pi * 2 }
    table.insert(shimmerGradients, entry)
    return entry
end

local THEMES = {
    ON = {
        main = Color3.fromRGB(0, 235, 165),
        sec  = Color3.fromRGB(0, 155, 255),
        bg   = Color3.fromRGB(16, 48, 42),
        seq  = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, Color3.fromRGB(0, 255, 180)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 170, 255)),
            ColorSequenceKeypoint.new(1.0, Color3.fromRGB(0, 255, 180))
        })
    },
    OFF = {
        main = Color3.fromRGB(255, 65, 95),
        sec  = Color3.fromRGB(145, 45, 255),
        bg   = Color3.fromRGB(48, 18, 28),
        seq  = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 65, 95)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 50, 255)),
            ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 65, 95))
        })
    },
    SEARCH = {
        main = Color3.fromRGB(120, 185, 255),
        sec  = Color3.fromRGB(190, 110, 255),
        bg   = Color3.fromRGB(22, 24, 34),
        seq  = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, Color3.fromRGB(110, 190, 255)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(205, 115, 255)),
            ColorSequenceKeypoint.new(1.0, Color3.fromRGB(110, 190, 255))
        })
    }
}

local function tweenObj(obj, info, props)
    local t = TweenService:Create(obj, info, props)
    t:Play()
    return t
end

-- ============ GUI ============
local gui = Instance.new("ScreenGui")
gui.Name = "BillierxzDiamondGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = getParent()
getgenv().DB_Gui = gui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 316, 0, 184)
main.Position = UDim2.new(0.4, 0, 0.2, 0)
main.BackgroundTransparency = 1
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui

Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local uiScale = Instance.new("UIScale")
uiScale.Scale = 0.85
uiScale.Parent = main
tweenObj(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })

local mainOrbit = attachOrbitLine(main, THEMES.ON.seq, 1.8, 130)

local innerCard = Instance.new("Frame")
innerCard.Size = UDim2.new(1, 0, 1, 0)
innerCard.BackgroundColor3 = Color3.fromRGB(12, 13, 19)
innerCard.BorderSizePixel = 0
innerCard.ClipsDescendants = true
innerCard.Parent = main
Instance.new("UICorner", innerCard).CornerRadius = UDim.new(0, 10)

local mainBgGrad = Instance.new("UIGradient")
mainBgGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 24, 36)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 11, 16))
})
mainBgGrad.Rotation = 135
mainBgGrad.Parent = innerCard

-- Header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 32)
header.BackgroundColor3 = Color3.fromRGB(19, 21, 31)
header.BorderSizePixel = 0
header.Parent = innerCard
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local headerBottomFill = Instance.new("Frame")
headerBottomFill.Position = UDim2.new(0, 0, 1, -10)
headerBottomFill.Size = UDim2.new(1, 0, 0, 10)
headerBottomFill.BackgroundColor3 = Color3.fromRGB(19, 21, 31)
headerBottomFill.BorderSizePixel = 0
headerBottomFill.Parent = header

local headerDivider = Instance.new("Frame")
headerDivider.Position = UDim2.new(0, 0, 1, -1)
headerDivider.Size = UDim2.new(1, 0, 0, 1)
headerDivider.BackgroundColor3 = Color3.fromRGB(32, 36, 52)
headerDivider.BorderSizePixel = 0
headerDivider.ZIndex = 2
headerDivider.Parent = header

-- Drag
local dragging, dragInput, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UIS.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local accentDot = Instance.new("Frame")
accentDot.AnchorPoint = Vector2.new(0.5, 0.5)
accentDot.Position = UDim2.new(0, 14, 0.5, 0)
accentDot.Size = UDim2.new(0, 8, 0, 8)
accentDot.BackgroundColor3 = THEMES.ON.main
accentDot.BorderSizePixel = 0
accentDot.ZIndex = 2
accentDot.Parent = header
Instance.new("UICorner", accentDot).CornerRadius = UDim.new(1, 0)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -86, 1, 0)
title.Position = UDim2.new(0, 24, 0, 0)
title.BackgroundTransparency = 1
title.Text = "by billierxz • diamond bringer"
title.Font = Enum.Font.GothamBold
title.TextSize = 11
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 2
title.Parent = header
local titleGradEntry = attachTextGradient(title, THEMES.ON.seq, 0.85)

local function createTopBtn(text, posOffset, baseColor, hoverColor, orbitSeq)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 20, 0, 18)
    btn.Position = UDim2.new(1, posOffset, 0.5, -9)
    btn.BackgroundColor3 = baseColor
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.AutoButtonColor = false
    btn.ZIndex = 2
    btn.Parent = header
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    local orbit = attachOrbitLine(btn, orbitSeq, 1.2, 120)
    attachTextGradient(btn, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 215, 235))
    }), 0.4)
    btn.MouseEnter:Connect(function()
        orbit.speed = 260
        tweenObj(btn, TweenInfo.new(0.16), { BackgroundColor3 = hoverColor })
    end)
    btn.MouseLeave:Connect(function()
        orbit.speed = 120
        tweenObj(btn, TweenInfo.new(0.16), { BackgroundColor3 = baseColor })
    end)
    return btn
end

local btnMin = createTopBtn("-", -53, Color3.fromRGB(28, 42, 68), Color3.fromRGB(45, 75, 125), THEMES.SEARCH.seq)
local btnX   = createTopBtn("X", -27, Color3.fromRGB(68, 24, 34), Color3.fromRGB(165, 38, 58), THEMES.OFF.seq)

-- Body
local body = Instance.new("Frame")
body.Position = UDim2.new(0, 0, 0, 32)
body.Size = UDim2.new(1, 0, 1, -32)
body.BackgroundTransparency = 1
body.Parent = innerCard

-- Botón principal BRING
local toggleBtn = Instance.new("TextButton")
toggleBtn.Position = UDim2.new(0, 12, 0, 8)
toggleBtn.Size = UDim2.new(1, -24, 0, 30)
toggleBtn.BackgroundColor3 = THEMES.OFF.bg
toggleBtn.Text = "BRING: OFF"
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.AutoButtonColor = false
toggleBtn.Parent = body
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 6)

local toggleOrbit = attachOrbitLine(toggleBtn, THEMES.OFF.seq, 1.4, 140)
local toggleTextGrad = attachTextGradient(toggleBtn, THEMES.OFF.seq, 0.7)

local toggleBar = Instance.new("Frame")
toggleBar.AnchorPoint = Vector2.new(0.5, 1)
toggleBar.Position = UDim2.new(0.5, 0, 1, -2)
toggleBar.Size = UDim2.new(0.25, 0, 0, 2)
toggleBar.BackgroundColor3 = THEMES.OFF.main
toggleBar.BorderSizePixel = 0
toggleBar.Parent = toggleBtn
Instance.new("UICorner", toggleBar).CornerRadius = UDim.new(1, 0)

-- Boton AUTO FARM - NUEVO
local autoFarmBtn = Instance.new("TextButton")
autoFarmBtn.Position = UDim2.new(0, 12, 0, 44)
autoFarmBtn.Size = UDim2.new(1, -24, 0, 30)
autoFarmBtn.BackgroundColor3 = THEMES.ON.bg
autoFarmBtn.Text = "AUTO FARM: ON"
autoFarmBtn.Font = Enum.Font.GothamBold
autoFarmBtn.TextSize = 13
autoFarmBtn.AutoButtonColor = false
autoFarmBtn.Parent = body
Instance.new("UICorner", autoFarmBtn).CornerRadius = UDim.new(0, 6)
local autoFarmOrbit = attachOrbitLine(autoFarmBtn, THEMES.ON.seq, 1.4, 140)
local autoFarmTextGrad = attachTextGradient(autoFarmBtn, THEMES.ON.seq, 0.7)
local autoFarmBar = Instance.new("Frame")
autoFarmBar.AnchorPoint = Vector2.new(0.5, 1)
autoFarmBar.Position = UDim2.new(0.5, 0, 1, -2)
autoFarmBar.Size = UDim2.new(0.65, 0, 0, 2)
autoFarmBar.BackgroundColor3 = THEMES.ON.main
autoFarmBar.BorderSizePixel = 0
autoFarmBar.Parent = autoFarmBtn
Instance.new("UICorner", autoFarmBar).CornerRadius = UDim.new(1, 0)

-- Boton REJOIN
local rejoinBtn = Instance.new("TextButton")
rejoinBtn.Position = UDim2.new(0, 12, 0, 80)
rejoinBtn.Size = UDim2.new(1, -24, 0, 30)
rejoinBtn.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
rejoinBtn.Text = "REJOIN MISMO PRIVADO"
rejoinBtn.Font = Enum.Font.GothamBold
rejoinBtn.TextSize = 12
rejoinBtn.AutoButtonColor = false
rejoinBtn.Parent = body
Instance.new("UICorner", rejoinBtn).CornerRadius = UDim.new(0, 6)
local rejoinOrbit = attachOrbitLine(rejoinBtn, THEMES.SEARCH.seq, 1.4, 140)
attachTextGradient(rejoinBtn, THEMES.SEARCH.seq, 0.7)
rejoinBtn.MouseButton1Click:Connect(function()
    rejoinBtn.Text = "REJOIN..."
    doRejoin("manual")
end)

-- Status box
local statusBox = Instance.new("Frame")
statusBox.Position = UDim2.new(0, 12, 0, 116)
statusBox.Size = UDim2.new(1, -24, 0, 30)
statusBox.BackgroundColor3 = Color3.fromRGB(17, 19, 27)
statusBox.BorderSizePixel = 0
statusBox.Parent = body
Instance.new("UICorner", statusBox).CornerRadius = UDim.new(0, 6)
local statusOrbit = attachOrbitLine(statusBox, THEMES.SEARCH.seq, 1.25, 100)

local statusLbl1 = Instance.new("TextLabel")
statusLbl1.Position = UDim2.new(0, 8, 0, 2)
statusLbl1.Size = UDim2.new(1, -16, 0, 13)
statusLbl1.BackgroundTransparency = 1
statusLbl1.Text = "Diamonds: 0 • OFF"
statusLbl1.Font = Enum.Font.Code
statusLbl1.TextSize = 10
statusLbl1.TextXAlignment = Enum.TextXAlignment.Left
statusLbl1.Parent = statusBox

local statusLbl2 = Instance.new("TextLabel")
statusLbl2.Position = UDim2.new(0, 8, 0, 15)
statusLbl2.Size = UDim2.new(1, -16, 0, 12)
statusLbl2.BackgroundTransparency = 1
statusLbl2.Text = "[B] toggle • [K] GUI • Auto-Farm ON"
statusLbl2.Font = Enum.Font.Code
statusLbl2.TextSize = 9
statusLbl2.TextColor3 = Color3.fromRGB(155, 165, 190)
statusLbl2.TextXAlignment = Enum.TextXAlignment.Left
statusLbl2.Parent = statusBox

-- ============ REFRESH VISUAL ============
local function refreshVisualState()
    local isOn = getgenv().DB_Enabled
    local theme = isOn and THEMES.ON or THEMES.OFF
    mainOrbit.grad.Color = theme.seq
    statusOrbit.grad.Color = theme.seq
    tweenObj(accentDot, TweenInfo.new(0.25), { BackgroundColor3 = theme.main })
    titleGradEntry.grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.4, theme.main),
        ColorSequenceKeypoint.new(0.75, theme.sec),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 255, 255))
    })
    toggleOrbit.grad.Color = theme.seq
    toggleOrbit.speed = isOn and 220 or 120
    toggleBtn.Text = isOn and "BRING: ON" or "BRING: OFF"
    tweenObj(toggleBtn, TweenInfo.new(0.2), { BackgroundColor3 = theme.bg })
    tweenObj(toggleBar, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        BackgroundColor3 = theme.main,
        Size = isOn and UDim2.new(0.65, 0, 0, 2) or UDim2.new(0.25, 0, 0, 2)
    })
    toggleTextGrad.grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, theme.main),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 255, 255))
    })
    -- Auto Farm visual
    local afOn = getgenv().DB_AutoFarm
    local afTheme = afOn and THEMES.ON or THEMES.OFF
    autoFarmOrbit.grad.Color = afTheme.seq
    autoFarmBtn.Text = afOn and "AUTO FARM: ON" or "AUTO FARM: OFF"
    tweenObj(autoFarmBtn, TweenInfo.new(0.2), { BackgroundColor3 = afTheme.bg })
    tweenObj(autoFarmBar, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        BackgroundColor3 = afTheme.main,
        Size = afOn and UDim2.new(0.65, 0, 0, 2) or UDim2.new(0.25, 0, 0, 2)
    })
    autoFarmTextGrad.grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, afTheme.main),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 255, 255))
    })
    statusLbl2.Text = "[B] toggle • [K] GUI • Auto-Farm " .. (afOn and "ON" or "OFF")
end

local function triggerActionPulse()
    pulseBoost = 420
    local theme = getgenv().DB_Enabled and THEMES.ON or THEMES.OFF
    mainOrbit.stroke.Thickness = 2.6
    tweenObj(mainOrbit.stroke, TweenInfo.new(0.35), { Thickness = 1.8 })
    accentDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    accentDot.Size = UDim2.new(0, 10, 0, 10)
    tweenObj(accentDot, TweenInfo.new(0.35, Enum.EasingStyle.Back), {
        BackgroundColor3 = theme.main, Size = UDim2.new(0, 8, 0, 8)
    })
end

-- ============ TOGGLES ============
toggleBtn.MouseButton1Click:Connect(function()
    getgenv().DB_Enabled = not getgenv().DB_Enabled
    refreshVisualState()
    triggerActionPulse()
end)

autoFarmBtn.MouseButton1Click:Connect(function()
    getgenv().DB_AutoFarm = not getgenv().DB_AutoFarm
    -- Si lo prendes de nuevo, resetea el contador de vacio para que no haga rejoin instantaneo
    if getgenv().DB_AutoFarm then
        getgenv().DB_EmptySince = nil
        getgenv().DB_SeenDiamonds = false
        getgenv().DB_StartTime = tick()
    end
    refreshVisualState()
    triggerActionPulse()
end)

-- ============ MIN / CLOSE ============
local minimized = false
btnMin.MouseButton1Click:Connect(function()
    minimized = not minimized
    btnMin.Text = minimized and "+" or "-"
    body.Visible = not minimized
    headerBottomFill.Visible = not minimized
    headerDivider.Visible = not minimized
    tweenObj(main, TweenInfo.new(0.25, Enum.EasingStyle.Quart), {
        Size = UDim2.new(0, 316, 0, minimized and 32 or 184)
    })
end)

btnX.MouseButton1Click:Connect(function()
    if getgenv().DB_Conn then getgenv().DB_Conn:Disconnect() end
    gui:Destroy()
end)

-- ============ TECLA B / K ============
UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.B then
        getgenv().DB_Enabled = not getgenv().DB_Enabled
        refreshVisualState()
        triggerActionPulse()
    elseif i.KeyCode == Enum.KeyCode.K then
        main.Visible = not main.Visible
    end
end)

-- ============ LOOP PRINCIPAL ============
local lastCount = -1
local lastCollect = 0

getgenv().DB_Conn = RunService.Heartbeat:Connect(function(dt)
    if pulseBoost > 0 then pulseBoost = math.max(0, pulseBoost - dt * 950) end
    for _, item in ipairs(rotatingGradients) do
        if item.grad and item.grad.Parent then
            item.grad.Rotation = (item.grad.Rotation + (item.speed + pulseBoost) * dt) % 360
        end
    end
    local now = tick()
    for _, item in ipairs(shimmerGradients) do
        if item.grad and item.grad.Parent then
            local wave = math.sin(now * item.speed * 2 + item.phase) * 0.45
            item.grad.Offset = Vector2.new(wave, 0)
        end
    end

    if not getgenv().DB_Enabled then
        if lastCount ~= -2 then
            statusLbl1.Text = "Diamonds: 0 • OFF"
            statusLbl1.TextColor3 = Color3.fromRGB(200, 205, 220)
            lastCount = -2
        end
        return
    end

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local diamonds = findDiamonds()
    if #diamonds ~= lastCount then
        statusLbl1.Text = string.format("Diamonds: %d • ON", #diamonds)
        statusLbl1.TextColor3 = THEMES.ON.main
        lastCount = #diamonds
    end

    -- ============ AUTO FARM LOGICA: SI YA NO HAY DIAMONDS -> REJOIN ============
    if getgenv().DB_AutoFarm and not getgenv().DB_Rejoining then
        -- No hacer rejoin en los primeros segundos, deja que cargue el mapa
        if now - getgenv().DB_StartTime > getgenv().DB_GraceTime then
            if #diamonds > 0 then
                getgenv().DB_SeenDiamonds = true
                getgenv().DB_EmptySince = nil
                statusLbl2.Text = "[B] toggle • [K] GUI • Auto-Farm ON"
            else
                -- Solo hace rejoin si ya vio diamantes antes, o si ya paso bastante tiempo sin ver ninguno
                -- Asi si entras a un server vacio tambien hace rejoin y no se queda atorado
                if getgenv().DB_SeenDiamonds then
                    if not getgenv().DB_EmptySince then
                        getgenv().DB_EmptySince = now
                    end
                    local waiting = now - getgenv().DB_EmptySince
                    statusLbl2.Text = string.format("Sin diamonds... rejoin en %.0fs", math.max(0, getgenv().DB_EmptyWait - waiting))
                    if waiting >= getgenv().DB_EmptyWait then
                        print("[DiamondBringer] Ya no hay diamonds, rejoin para nuevo loop")
                        statusLbl2.Text = "Rejoin..."
                        doRejoin("sin-diamonds")
                        return
                    end
                else
                    -- Nunca vio diamantes, espera mas tiempo por si estan cargando lento
                    if not getgenv().DB_EmptySince then
                        getgenv().DB_EmptySince = now
                    end
                    local waiting = now - getgenv().DB_EmptySince
                    statusLbl2.Text = string.format("Buscando... rejoin en %.0fs", math.max(0, 15 - waiting))
                    if waiting >= 15 then
                        print("[DiamondBringer] Nunca aparecieron diamonds, rejoin")
                        doRejoin("sin-diamonds-nunca")
                        return
                    end
                end
            end
        else
            statusLbl2.Text = "Cargando mapa..."
        end
    end

    if tick() - lastCollect < 0.15 then return end
    lastCollect = tick()

    for _, dia in ipairs(diamonds) do
        if dia:IsDescendantOf(workspace) then
            local dist = (dia.Position - root.Position).Magnitude
            if dist <= getgenv().DB_Range then
                collectDiamond(dia)
            end
        end
    end
end)

refreshVisualState()
print("[DiamondBringer V4] Listo. Auto-Farm ON + Auto-Rejoin mismo privado. [B] toggle, [K] GUI.")
