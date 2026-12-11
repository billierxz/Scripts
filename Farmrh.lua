-- ==========================================
-- Auto Diamond Farm v1.0 (by billierxz)
-- Como Auto Chest Farm v26.0 pero para diamantes
-- Boton AUTO FARM -> agarra todos -> rejoin -> loop
-- ==========================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

-- // 0. URL DEL SCRIPT PARA REJOIN / AUTO-EXECUTE
-- CAMBIA ESTA URL POR LA TUYA REAL
local SCRIPT_URL = "https://raw.githubusercontent.com/billierxz/Bewitched-/main/DiamondFarm.lua"
local TARGET_PLACE_ID = 96958214162336

-- // 1. CONFIG DIAMANTES
-- Mete aqui los MeshId de los otros tipos de diamante
local DIAMOND_MESH_IDS = {
    ["rbxassetid://13119449049"] = true, -- Diamante original
    -- ["rbxassetid://TU_NUEVO_MESHID"] = true, -- Otro tipo - quita el -- y pon el id
}
local DIAMOND_FOLDER = "CollectibleDiamonds"

local isFarming = false

-- // 2. MEMORIA (Para saber si estaba activo antes del Rejoin)
if getgenv().DiamondFarm_Active == nil then getgenv().DiamondFarm_Active = false end

-- // 3. DISEÑO DE LA GUI (igual estilo Chest Farm)
local bgColor = Color3.fromRGB(20, 22, 25)
local topBarColor = Color3.fromRGB(15, 17, 20)
local accentColor = Color3.fromRGB(0, 235, 165)
local textColorBase = Color3.fromRGB(180, 180, 180)
local textColorActive = Color3.fromRGB(255, 255, 255)

if CoreGui:FindFirstChild("AutoDiamondFarm_GUI") then CoreGui.AutoDiamondFarm_GUI:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoDiamondFarm_GUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = CoreGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 400, 0, 240)
mainFrame.Position = UDim2.new(0.5, -200, 0.5, -120)
mainFrame.BackgroundColor3 = bgColor
mainFrame.ClipsDescendants = true
mainFrame.Active = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 8)

local mainStroke = Instance.new("UIStroke", mainFrame)
mainStroke.Color = Color3.fromRGB(40, 42, 45)
mainStroke.Thickness = 1

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 45)
topBar.BackgroundColor3 = topBarColor
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -100, 1, 0)
title.Position = UDim2.new(0, 20, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Auto Diamond Farm • by billierxz"
title.TextColor3 = textColorActive
title.Font = Enum.Font.GothamMedium
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local windowControls = Instance.new("Frame")
windowControls.Size = UDim2.new(0, 70, 1, 0)
windowControls.Position = UDim2.new(1, -80, 0, 0)
windowControls.BackgroundTransparency = 1
windowControls.Parent = topBar

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 25, 0, 25)
minimizeBtn.Position = UDim2.new(0, 0, 0, 10)
minimizeBtn.BackgroundTransparency = 1
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = textColorBase
minimizeBtn.Font = Enum.Font.GothamMedium
minimizeBtn.TextSize = 18
minimizeBtn.Parent = windowControls

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 25, 0, 25)
closeBtn.Position = UDim2.new(0, 40, 0, 10)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = textColorBase
closeBtn.Font = Enum.Font.GothamMedium
closeBtn.TextSize = 14
closeBtn.Parent = windowControls

local contentArea = Instance.new("Frame")
contentArea.Size = UDim2.new(1, -40, 1, -70)
contentArea.Position = UDim2.new(0, 20, 0, 60)
contentArea.BackgroundTransparency = 1
contentArea.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 12)
layout.Parent = contentArea

local infoLbl = Instance.new("TextLabel")
infoLbl.Size = UDim2.new(1, 0, 0, 42)
infoLbl.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
infoLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
infoLbl.Text = "Place: 96958214162336 • Rejoin en loop"
infoLbl.TextSize = 13
infoLbl.Font = Enum.Font.Gotham
infoLbl.LayoutOrder = 1
infoLbl.Parent = contentArea
Instance.new("UICorner", infoLbl).CornerRadius = UDim.new(0, 6)

local FarmStatus = Instance.new("TextLabel")
FarmStatus.Size = UDim2.new(1, 0, 0, 40)
FarmStatus.BackgroundTransparency = 1
FarmStatus.Text = "Listo para iniciar."
FarmStatus.TextColor3 = textColorBase
FarmStatus.TextSize = 13
FarmStatus.Font = Enum.Font.Gotham
FarmStatus.TextWrapped = true
FarmStatus.LayoutOrder = 2
FarmStatus.Parent = contentArea

local ToggleFarmBtn = Instance.new("TextButton")
ToggleFarmBtn.Size = UDim2.new(1, 0, 0, 42)
ToggleFarmBtn.BackgroundColor3 = Color3.fromRGB(25, 27, 30)
ToggleFarmBtn.Text = "ACTIVAR AUTO FARM"
ToggleFarmBtn.TextColor3 = textColorActive
ToggleFarmBtn.Font = Enum.Font.GothamMedium
ToggleFarmBtn.TextSize = 14
ToggleFarmBtn.LayoutOrder = 3
ToggleFarmBtn.Parent = contentArea
Instance.new("UICorner", ToggleFarmBtn).CornerRadius = UDim.new(0, 6)
local btnStroke = Instance.new("UIStroke", ToggleFarmBtn)
btnStroke.Color = Color3.fromRGB(50, 52, 55)
btnStroke.Transparency = 0.6

local isMinimized = false
minimizeBtn.MouseButton1Click:Connect(function()
    isMinimized = not isMinimized
    minimizeBtn.Text = isMinimized and "+" or "-"
    if isMinimized then
        contentArea.Visible = false
        TweenService:Create(mainFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.new(0, 400, 0, 45)}):Play()
    else
        contentArea.Visible = true
        TweenService:Create(mainFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.new(0, 400, 0, 240)}):Play()
    end
end)
closeBtn.MouseButton1Click:Connect(function()
    getgenv().DiamondFarm_Active = false
    isFarming = false
    screenGui:Destroy()
end)

local dragging, dragInput, dragStart, startPos
topBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPos = mainFrame.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end)
topBar.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- // 4. FUNCIONES DIAMANTES
local function isDiamond(obj)
    if not obj:IsA("MeshPart") then return false end
    if DIAMOND_MESH_IDS[obj.MeshId] then return true end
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

local function getCharParts()
    return LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
end

local function scanDiamonds()
    local found = {}
    local folder = workspace:FindFirstChild(DIAMOND_FOLDER)
    local root = folder or workspace
    for _, obj in ipairs(root:GetDescendants()) do
        if isDiamond(obj) then
            table.insert(found, { part = obj, pos = obj.Position, name = obj.Name })
        end
    end
    local hrp = getCharParts()
    if hrp then
        table.sort(found, function(a, b)
            return (a.pos - hrp.Position).Magnitude < (b.pos - hrp.Position).Magnitude
        end)
    end
    return found
end

local function tpToDiamond(data)
    local hrp = getCharParts()
    if not hrp or not data or not data.part or not data.part.Parent then return false end
    local part = data.part
    local targetCF = CFrame.new(part.Position + Vector3.new(0, 3, 0))
    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        LocalPlayer.Character:PivotTo(targetCF)
    end)
    return true
end

local function grabDiamond(data)
    if not data or not data.part or not data.part.Parent then return false end
    local char = LocalPlayer.Character
    if not char then return false end
    -- Como tu Larp Spy: RightLowerArm
    local toucher = char:FindFirstChild("RightLowerArm") or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("RightHand")
    if not toucher then return false end

    local ok = pcall(function()
        firetouchinterest(data.part, toucher, 0)
        task.wait()
        firetouchinterest(data.part, toucher, 1)
    end)
    return ok
end

-- // 5. REJOIN / SERVER HOP
local function doRejoin()
    FarmStatus.Text = "✅ Todos agarrados. Rejoin..."
    FarmStatus.TextColor3 = Color3.fromRGB(0, 235, 165)

    -- Guardamos que estaba activo
    getgenv().DiamondFarm_Active = true

    -- Esto es lo que hace que vuelva a ejecutarse al entrar
    pcall(function()
        queue_on_teleport([[
            task.wait(2)
            if getgenv().DiamondFarm_Active then
                getgenv().NeedToStartDiamondFarm = true
                loadstring(game:HttpGet("]] .. SCRIPT_URL .. [[") )()
            end
        ]])
    end)

    task.wait(1)
    -- Rejoin al mismo PlaceId que me diste
    pcall(function()
        TeleportService:Teleport(TARGET_PLACE_ID, LocalPlayer)
    end)
end

-- // 6. BUCLE PRINCIPAL
local function startFarmLoop()
    task.spawn(function()
        local emptyChecks = 0
        local lastCount = -1

        while isFarming do
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildWhichIsA("Humanoid")

            -- Si está muerto, espera a respawn
            if not char or not hum or hum.Health <= 0 then
                FarmStatus.Text = "☠️ Muerto. Esperando respawn..."
                FarmStatus.TextColor3 = Color3.fromRGB(255, 50, 50)
                task.wait(0.6)
            else
                local diamonds = scanDiamonds()

                if #diamonds > 0 then
                    emptyChecks = 0
                    lastCount = #diamonds

                    for i, dia in ipairs(diamonds) do
                        if not isFarming then break end
                        -- Si ya desapareció (otro lo agarró o ya lo agarramos) saltar
                        if dia.part and dia.part.Parent then
                            FarmStatus.Text = "💎 Agarrando " .. i .. "/" .. #diamonds .. " • " .. dia.name
                            FarmStatus.TextColor3 = Color3.fromRGB(68, 206, 91)

                            if tpToDiamond(dia) then
                                task.wait(0.12)
                                -- Grab varias veces para asegurar como en tu ejemplo
                                grabDiamond(dia)
                                task.wait(0.05)
                                grabDiamond(dia)
                                task.wait(0.12)
                            end
                        end
                    end
                else
                    -- No hay diamantes
                    FarmStatus.Text = "🔍 Sin diamantes... verificando (" .. (emptyChecks + 1) .. "/3)"
                    FarmStatus.TextColor3 = Color3.fromRGB(255, 200, 0)

                    emptyChecks = emptyChecks + 1
                    task.wait(1)

                    -- 3 chequeos seguidos sin diamantes = ya agarramos todos = rejoin
                    if emptyChecks >= 3 then
                        doRejoin()
                        break
                    end
                end
            end
            task.wait(0.1)
        end
    end)
end

-- // 7. BOTÓN Y AUTO-START
ToggleFarmBtn.MouseButton1Click:Connect(function()
    isFarming = not isFarming
    getgenv().DiamondFarm_Active = isFarming

    if isFarming then
        ToggleFarmBtn.Text = "DETENER AUTO FARM"
        ToggleFarmBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        startFarmLoop()
    else
        ToggleFarmBtn.Text = "ACTIVAR AUTO FARM"
        ToggleFarmBtn.BackgroundColor3 = Color3.fromRGB(25, 27, 30)
        FarmStatus.Text = "Auto Farm DETENIDO."
        FarmStatus.TextColor3 = textColorBase
    end
end)

-- AUTO INICIAR (Se ejecuta al cargar el script en el nuevo server)
task.spawn(function()
    task.wait(2)
    if getgenv().DiamondFarm_Active == true then
        ToggleFarmBtn:Fire("MouseButton1Click")
    end
end)
