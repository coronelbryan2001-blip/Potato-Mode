
--==================================================
-- POTATO MODE ULTRA V11 OPTIMIZED
-- Optimizador visual local para DOORS
--==================================================

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

-- LIMPIAR INTERFAZ ANTERIOR
local OldGui = PlayerGui:FindFirstChild("PotatoModeUltra")
if OldGui then OldGui:Destroy() end

--==================================================
-- CONFIGURACION
--==================================================

local Config = {
    Particles = false,
    Shadows = false,
    Trails = false,
    Beams = false,
    PostEffects = false,
    LowMaterials = false,

    EntityOptimizer = false,
    EntityEffectsCleaner = false,
    GloombatEffects = false,

    RoomOptimizer = false,
    DecorationOptimizer = false,
    DecorativeBooks = false,

    SmartPerformance = false
}

local Saved = {}
local SmartActive = false
local LastFPS = 60
local Buttons = {}
local RoomQueue = {}

--==================================================
-- GUARDAR Y RESTAURAR
--==================================================

local function change(obj, property, value)
    if not obj or not obj.Parent then return end

    Saved[obj] = Saved[obj] or {}

    if Saved[obj][property] == nil then
        local success, original = pcall(function()
            return obj[property]
        end)

        if not success then return end
        Saved[obj][property] = original
    end

    pcall(function()
        obj[property] = value
    end)
end

local function restoreAll()
    for obj, properties in pairs(Saved) do
        if obj and obj.Parent then
            for property, original in pairs(properties) do
                pcall(function()
                    obj[property] = original
                end)
            end
        end
    end

    table.clear(Saved)
end

--==================================================
-- ENTIDADES
--==================================================

local EntityNames = {
    "seek", "rush", "ambush", "eyes",
    "figure", "screech", "halt", "dupe",
    "dread", "snare", "giggle", "grumble"
}

local GloombatNames = {
    "gloombat", "gloom_bat", "gloom bat"
}

local function nameMatches(obj, names)
    local current = obj

    for _ = 1, 6 do
        if not current then break end

        local name = current.Name:lower()

        for _, word in ipairs(names) do
            if name:find(word, 1, true) then
                return true
            end
        end

        current = current.Parent
    end

    return false
end

local function isEffect(obj)
    return obj:IsA("ParticleEmitter")
        or obj:IsA("Trail")
        or obj:IsA("Beam")
end

--==================================================
-- OPTIMIZAR EFECTOS
--==================================================

local function optimizeEffects(obj)
    if not isEffect(obj) then return end

    local entity = nameMatches(obj, EntityNames)
    local gloombat = nameMatches(obj, GloombatNames)

    if obj:IsA("ParticleEmitter") then
        if Config.Particles then
            change(obj, "Enabled", false)
        elseif Config.EntityOptimizer and entity then
            change(obj, "Enabled", false)
        end
    end

    if obj:IsA("Trail") then
        if Config.Trails then
            change(obj, "Enabled", false)
        elseif Config.EntityEffectsCleaner and entity then
            change(obj, "Enabled", false)
        end
    end

    if obj:IsA("Beam") then
        if Config.Beams then
            change(obj, "Enabled", false)
        elseif Config.EntityEffectsCleaner and entity then
            change(obj, "Enabled", false)
        end
    end

    if Config.GloombatEffects and gloombat then
        change(obj, "Enabled", false)
    end
end

--==================================================
-- HABITACIONES
--==================================================

local function getRoom(obj)
    local current = obj

    while current and current ~= Workspace do
        if current.Parent
        and current.Parent.Name == "CurrentRooms" then
            return current
        end

        current = current.Parent
    end

    return nil
end

--==================================================
-- OPTIMIZADOR PRINCIPAL
--==================================================

local function optimize(obj)
    if not obj or not obj.Parent then return end

    optimizeEffects(obj)

    if obj:IsA("BasePart") then
        if Config.Shadows or SmartActive then
            change(obj, "CastShadow", false)
        end

        if Config.LowMaterials then
            change(obj, "Material", Enum.Material.Plastic)
            change(obj, "Reflectance", 0)
        end
    end

    if Config.PostEffects then
        if obj:IsA("BlurEffect")
        or obj:IsA("BloomEffect")
        or obj:IsA("SunRaysEffect")
        or obj:IsA("ColorCorrectionEffect")
        or obj:IsA("DepthOfFieldEffect") then
            change(obj, "Enabled", false)
        end
    end
end

local function optimizeRoom(room)
    if not Config.RoomOptimizer then return end
    if not room or not room.Parent then return end

    for _, obj in ipairs(room:GetDescendants()) do
        optimize(obj)
    end
end

-- COLA DE HABITACIONES CON ESPERA
local function queueRoom(obj)
    if not Config.RoomOptimizer then return end

    local room = getRoom(obj)
    if not room or RoomQueue[room] then return end

    RoomQueue[room] = true

    task.delay(0.6, function()
        RoomQueue[room] = nil

        if Config.RoomOptimizer and room.Parent then
            optimizeRoom(room)
        end
    end)
end

--==================================================
-- DECORACIONES
--==================================================

local ProtectedNames = {
    "door", "key", "lever", "book",
    "chest", "lock", "switch"
}

local function hasInteractivePrompt(obj)
    local current = obj

    while current and current ~= Workspace do
        if current:FindFirstChildWhichIsA(
            "ProximityPrompt", true
        ) then
            return true
        end

        current = current.Parent
    end

    return false
end

local function optimizeDecoration(obj)
    if not Config.DecorationOptimizer then return end
    if not obj:IsA("BasePart") then return end
    if not getRoom(obj) then return end
    if hasInteractivePrompt(obj) then return end

    local name = obj.Name:lower()

    for _, word in ipairs(ProtectedNames) do
        if name:find(word, 1, true) then
            return
        end
    end

    change(obj, "CastShadow", false)
    change(obj, "Reflectance", 0)
end

--==================================================
-- ESTANTERIAS Y LIBROS
--==================================================

local ShelfNames = {
    Bookshelf = true,
    Bookshelf_Tall = true,
    Bookshelf_Small = true,
    LibraryBookshelf = true,
    BookshelfNew = true
}

local function findShelf(obj)
    local current = obj

    while current and current ~= Workspace do
        if ShelfNames[current.Name] then
            return current
        end

        current = current.Parent
    end

    return nil
end

local function isRealBook(obj)
    local current = obj

    while current and current ~= Workspace do
        if current.Name == "LiveHintBook"
        or current.Name == "Book" then
            if current:IsA("Model")
            and current:FindFirstChildWhichIsA(
                "ProximityPrompt", true
            ) then
                return true
            end
        end

        current = current.Parent
    end

    return false
end

local function optimizeBooks(obj)
    if not Config.DecorativeBooks then return end
    if not findShelf(obj) then return end
    if isRealBook(obj) then return end

    if obj:IsA("BasePart") then
        change(obj, "CastShadow", false)
        change(obj, "Reflectance", 0)
    end
end

--==================================================
-- APLICAR TODO
--==================================================

local function applyAll()
    restoreAll()

    if Config.Shadows or SmartActive then
        change(Lighting, "GlobalShadows", false)
    end

    for _, obj in ipairs(Workspace:GetDescendants()) do
        optimize(obj)
        optimizeDecoration(obj)
        optimizeBooks(obj)
    end

    for _, obj in ipairs(Lighting:GetDescendants()) do
        optimize(obj)
    end
end

--==================================================
-- INTERFAZ
--==================================================

local Gui = Instance.new("ScreenGui")
Gui.Name = "PotatoModeUltra"
Gui.ResetOnSpawn = false
Gui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 285, 0, 390)
Main.Position = UDim2.new(0.5, -142, 0.5, -195)
Main.BackgroundColor3 = Color3.fromRGB(23, 23, 31)
Main.BorderSizePixel = 0
Main.Parent = Gui

Instance.new("UICorner", Main).CornerRadius =
    UDim.new(0, 12)

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(110, 80, 180)
Stroke.Thickness = 1.5
Stroke.Parent = Main

-- CABECERA

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 45)
Header.BackgroundColor3 = Color3.fromRGB(37, 32, 53)
Header.BorderSizePixel = 0
Header.Parent = Main

Instance.new("UICorner", Header).CornerRadius =
    UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -85, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "🥔 POTATO MODE V11"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.TextSize = 14
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Hide = Instance.new("TextButton")
Hide.Size = UDim2.new(0, 32, 0, 30)
Hide.Position = UDim2.new(1, -38, 0, 7)
Hide.Text = "X"
Hide.TextColor3 = Color3.new(1, 1, 1)
Hide.BackgroundColor3 = Color3.fromRGB(170, 55, 65)
Hide.Font = Enum.Font.GothamBold
Hide.TextSize = 14
Hide.Parent = Header

Instance.new("UICorner", Hide).CornerRadius =
    UDim.new(0, 7)

-- FPS

local FPSLabel = Instance.new("TextLabel")
FPSLabel.Size = UDim2.new(1, -20, 0, 25)
FPSLabel.Position = UDim2.new(0, 10, 0, 47)
FPSLabel.BackgroundTransparency = 1
FPSLabel.Text = "FPS: --"
FPSLabel.TextColor3 = Color3.fromRGB(160, 220, 160)
FPSLabel.Font = Enum.Font.GothamBold
FPSLabel.TextSize = 12
FPSLabel.Parent = Main

-- SCROLL

local Scroll = Instance.new("ScrollingFrame")
Scroll.Position = UDim2.new(0, 8, 0, 75)
Scroll.Size = UDim2.new(1, -16, 1, -83)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 5
Scroll.ScrollBarImageColor3 =
    Color3.fromRGB(150, 110, 220)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 7)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Scroll

local Padding = Instance.new("UIPadding")
Padding.PaddingTop = UDim.new(0, 5)
Padding.PaddingBottom = UDim.new(0, 10)
Padding.PaddingLeft = UDim.new(0, 3)
Padding.PaddingRight = UDim.new(0, 3)
Padding.Parent = Scroll

--==================================================
-- INTERRUPTORES
--==================================================

local function createToggle(key, label)
    local button = Instance.new("TextButton")

    button.Size = UDim2.new(1, -5, 0, 39)
    button.BackgroundColor3 = Color3.fromRGB(43, 43, 56)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 12
    button.Parent = Scroll

    Instance.new("UICorner", button).CornerRadius =
        UDim.new(0, 8)

    local function update()
        button.Text = label ..
            (Config[key] and "   [ON]" or "   [OFF]")

        button.BackgroundColor3 = Config[key]
            and Color3.fromRGB(75, 115, 85)
            or Color3.fromRGB(43, 43, 56)
    end

    Buttons[key] = update
    update()

    button.MouseButton1Click:Connect(function()
        Config[key] = not Config[key]
        update()
        applyAll()
    end)
end

createToggle("Particles", "Reducir particulas")
createToggle("Shadows", "Desactivar sombras")
createToggle("Trails", "Reducir estelas")
createToggle("Beams", "Reducir haces de luz")
createToggle("PostEffects", "Efectos visuales")
createToggle("LowMaterials", "Materiales simples")

createToggle("EntityOptimizer", "Entity Optimizer")
createToggle("EntityEffectsCleaner", "Entity Effects Cleaner")
createToggle("GloombatEffects", "Gloombat Effects")

createToggle("RoomOptimizer", "Anti-Lag Rooms")
createToggle("DecorationOptimizer", "Decoration Optimizer")
createToggle("DecorativeBooks", "Optimizar estanterias")

createToggle("SmartPerformance", "Smart Performance")

--==================================================
-- SAFE MODE
--==================================================

local Safe = Instance.new("TextButton")
Safe.Size = UDim2.new(1, -5, 0, 42)
Safe.BackgroundColor3 = Color3.fromRGB(160, 65, 65)
Safe.Text = "SAFE MODE - RESTAURAR TODO"
Safe.TextColor3 = Color3.new(1, 1, 1)
Safe.Font = Enum.Font.GothamBold
Safe.TextSize = 11
Safe.Parent = Scroll

Instance.new("UICorner", Safe).CornerRadius =
    UDim.new(0, 8)

Safe.MouseButton1Click:Connect(function()
    for key in pairs(Config) do
        Config[key] = false

        if Buttons[key] then
            Buttons[key]()
        end
    end

    SmartActive = false
    restoreAll()

    FPSLabel.Text = "FPS: " .. tostring(LastFPS) ..
        " | SAFE MODE"
end)

--==================================================
-- OCULTAR Y RECUPERAR
--==================================================

local Reopen = Instance.new("TextButton")
Reopen.Size = UDim2.new(0, 48, 0, 48)
Reopen.Position = UDim2.new(0, 15, 0.5, -24)
Reopen.BackgroundColor3 = Color3.fromRGB(85, 65, 130)
Reopen.Text = "🥔"
Reopen.TextSize = 23
Reopen.Visible = false
Reopen.Parent = Gui

Instance.new("UICorner", Reopen).CornerRadius =
    UDim.new(1, 0)

Hide.MouseButton1Click:Connect(function()
    Main.Visible = false
    Reopen.Visible = true
end)

Reopen.MouseButton1Click:Connect(function()
    Main.Visible = true
    Reopen.Visible = false
end)

--==================================================
-- MOVER VENTANA
--==================================================

local Dragging = false
local DragStart
local StartPosition

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        Dragging = true
        DragStart = input.Position
        StartPosition = Main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if Dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local delta = input.Position - DragStart

        Main.Position = UDim2.new(
            StartPosition.X.Scale,
            StartPosition.X.Offset + delta.X,
            StartPosition.Y.Scale,
            StartPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        Dragging = false
    end
end)

--==================================================
-- OBJETOS NUEVOS
--==================================================

Workspace.DescendantAdded:Connect(function(obj)
    task.defer(function()
        if not obj.Parent then return end

        optimize(obj)
        optimizeDecoration(obj)
        optimizeBooks(obj)
        queueRoom(obj)
    end)
end)

Lighting.DescendantAdded:Connect(function(obj)
    task.defer(function()
        if obj.Parent then
            optimize(obj)
        end
    end)
end)

--==================================================
-- SMART PERFORMANCE
--==================================================

local elapsed = 0
local fpsTotal = 0
local fpsSamples = 0

RunService.RenderStepped:Connect(function(dt)
    if dt <= 0 then return end

    fpsTotal = fpsTotal + (1 / dt)
    fpsSamples = fpsSamples + 1
    elapsed = elapsed + dt

    if elapsed < 1 then return end

    LastFPS = math.floor(
        fpsTotal / math.max(fpsSamples, 1)
    )

    elapsed = 0
    fpsTotal = 0
    fpsSamples = 0

    FPSLabel.Text = "FPS: " .. LastFPS

    if not Config.SmartPerformance then
        return
    end

    local previous = SmartActive

    if LastFPS < 25 then
        SmartActive = true
    elseif LastFPS > 32 then
        SmartActive = false
    end

    if previous ~= SmartActive then
        applyAll()
    end

    if SmartActive then
        FPSLabel.Text = "FPS: " .. LastFPS ..
            " | SMART: ACTIVE"
    end
end)

print("POTATO MODE ULTRA V11 iniciado 🥔")
