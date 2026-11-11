loadstring([==[
--=============================================================
--  SURVIVE YOUR IDEAS — AFK FARM v6 (comando único)
--  Delta / mobile. Cole tudo e execute. Save automático.
--=============================================================

local PLACE_ID   = 77900175935766
local FORCAR_EM_QUALQUER_JOGO = false
local SAVE_DIR   = "SYI_AFK"
local SAVE_FILE  = SAVE_DIR .. "/config.txt"

if not FORCAR_EM_QUALQUER_JOGO and game.PlaceId ~= PLACE_ID then return end

getgenv().SYI_GEN = (getgenv().SYI_GEN or 0) + 1
local GEN = getgenv().SYI_GEN
pcall(function() if getgenv().SYI_AFK_GUI then getgenv().SYI_AFK_GUI:Destroy() end end)

local PADRAO = {
    Perfil = 1,
    Humanizar = true, AutoDigitar = true, ChatAleatorio = false,
    MorrerAsVezes = false, AntiVoid = true, AntiAfk = true,
    AutoPlay = true, AutoRejoin = true, FloatHeight = 165,
}

local CONFIG = {}
for k, v in pairs(PADRAO) do CONFIG[k] = v end

local temFS = (type(writefile) == "function" and type(readfile) == "function"
    and type(isfile) == "function" and type(isfolder) == "function"
    and type(makefolder) == "function")

local function carregar()
    if not temFS then
        local s = getgenv().SYI_CFG
        if s then
            for k, v in pairs(s) do
                if PADRAO[k] ~= nil and type(v) == type(PADRAO[k]) then CONFIG[k] = v end
            end
        end
        return
    end
    pcall(function()
        if not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
        if isfile(SAVE_FILE) then
            for linha in readfile(SAVE_FILE):gmatch("[^\r\n]+") do
                local k, v = linha:match("^([%w_]+)=(.*)$")
                if k and PADRAO[k] ~= nil then
                    local t = type(PADRAO[k])
                    if t == "boolean" then CONFIG[k] = (v == "true")
                    elseif t == "number" then CONFIG[k] = tonumber(v) or CONFIG[k]
                    else CONFIG[k] = v end
                end
            end
        end
    end)
    CONFIG.Perfil = math.clamp(tonumber(CONFIG.Perfil) or 1, 1, 3)
    CONFIG.FloatHeight = math.clamp(tonumber(CONFIG.FloatHeight) or 165, 40, 400)
end

local function salvar()
    if temFS then
        pcall(function()
            if not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
            local out = {}
            for k in pairs(PADRAO) do out[#out + 1] = k .. "=" .. tostring(CONFIG[k]) end
            writefile(SAVE_FILE, table.concat(out, "\n"))
        end)
    else
        getgenv().SYI_CFG = CONFIG
    end
end

local fila = false
local function salvarDepois()
    if fila then return end
    fila = true
    task.delay(0.6, function() fila = false; salvar() end)
end

carregar()

local Players = game:GetService("Players")
local VirtualUser     = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local TextChatService = game:GetService("TextChatService")

local t0 = os.clock()
while not game:IsLoaded() and os.clock() - t0 < 90 do task.wait(0.5) end
local player = Players.LocalPlayer
t0 = os.clock()
while not player and os.clock() - t0 < 60 do task.wait(0.3); player = Players.LocalPlayer end
if not player then return end
local playerGui = player:WaitForChild("PlayerGui", 60)
local alive = function() return getgenv().SYI_GEN == GEN and not CONFIG.Pausado end
CONFIG.Pausado = false

player.Idled:Connect(function()
    if not CONFIG.AntiAfk then return end
    pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
end)
task.spawn(function()
    while getgenv().SYI_GEN == GEN do
        if CONFIG.AntiAfk and not CONFIG.Pausado then
            pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
        end
        task.wait(38)
    end
end)

task.spawn(function()
    local travado = 0
    while getgenv().SYI_GEN == GEN do
        task.wait(5)
        local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if h then travado = 0
        elseif not CONFIG.Pausado then
            travado = travado + 5
            if CONFIG.AutoRejoin and travado >= 120 then
                travado = 0
                task.wait(math.random(15, 35))
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end)
            end
        end
    end
end)

local farmPos, lastPos, ragdollDone, godOff, descendo = nil, nil, false, 0, false

local function onCharacter(char)
    farmPos, lastPos, ragdollDone = nil, nil, false
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end
    hum.Died:Connect(function()
        farmPos, lastPos = nil, nil
        task.delay(6, function()
            local c = player.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h and h.Health <= 0 then pcall(function() player:LoadCharacter() end) end
        end)
    end)
end
if player.Character then task.spawn(onCharacter, player.Character) end
player.CharacterAdded:Connect(onCharacter)

task.spawn(function()
    while getgenv().SYI_GEN == GEN do
        task.wait(math.random(420, 780))
        if CONFIG.MorrerAsVezes and CONFIG.Perfil >= 2 then godOff = os.clock() + 12 end
    end
end)

task.spawn(function()
    while getgenv().SYI_GEN == GEN do
        task.wait(math.random(20, 50))
        if not (CONFIG.Humanizar and alive() and not descendo) then continue end
        local char = player.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp and hrp.Anchored == false) then continue end
        local fim = os.clock() + math.random(50, 140) / 10
        while os.clock() < fim and alive() do
            pcall(function()
                if math.random(1, 10) <= 3 then
                    hum.Jump = true
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                else
                    local a = math.rad(math.random(0, 359))
                    hum:Move(Vector3.new(math.cos(a), 0, math.sin(a)))
                    task.wait(math.random(3, 9) / 10)
                    hum:Move(Vector3.zero)
                end
                local cam = workspace.CurrentCamera
                if cam then cam.CFrame = cam.CFrame * CFrame.Angles(0, math.rad(math.random(-40, 40)), 0) end
            end)
            task.wait(math.random(4, 12) / 10)
        end
        pcall(function() hum:Move(Vector3.zero) end)
    end
end)

local WORDS = {
    "nuke","tsunami","lava","t-rex","tornado","meteoro","enchente","terremoto",
    "ufo","bomba","chuva de meteoros","lava subindo","vento forte","black hole",
    "taco","pizza","gelo","neve","alien","vulcão","onda gigante","raios",
    "areia movediça","céu caindo","dino","tsunami gigante","buraco negro","sol",
}
local lastBox, lastType = nil, 0

local function findBox()
    for _, d in ipairs(playerGui:GetDescendants()) do
        if d:IsA("TextBox") and d.Visible and d.AbsoluteSize.Y > 0 then return d end
    end
end

task.spawn(function()
    while getgenv().SYI_GEN == GEN do
        task.wait(1.2)
        if CONFIG.AutoDigitar and alive() and os.clock() - lastType > 3 then
            local box = findBox()
            if box and box ~= lastBox then
                lastBox, lastType = box, os.clock()
                pcall(function()
                    task.wait(math.random(8, 25) / 10)
                    box:CaptureFocus()
                    task.wait(0.2)
                    box.Text = WORDS[math.random(1, #WORDS)]
                    task.wait(math.random(2, 6) / 10)
                    VirtualUser:KeyPress(0.06, Enum.KeyCode.Return)
                    task.wait(0.15)
                    if box:IsFocused() then box:ReleaseFocus() end
                end)
            elseif not box then lastBox = nil end
        end
    end
end)

local MSGS = {"gg","ez","boa","kk","mlk kkk","fui de novo","sorte","que isso","kkkk","de boa"}
local function say(msg)
    if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
        pcall(function()
            local ch = TextChatService:FindFirstChild("TextChannels")
            ch = ch and ch:FindFirstChild("RBXGeneral")
            if ch then ch:SendAsync(msg) end
        end)
    else
        pcall(function()
            game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents
                .SayMessageRequest:FireServer(msg, "All")
        end)
    end
end
task.spawn(function()
    while getgenv().SYI_GEN == GEN do
        task.wait(math.random(180, 400))
        if CONFIG.ChatAleatorio and alive() then pcall(say, MSGS[math.random(1, #MSGS)]) end
    end
end)

local function clickButtons(patterns, cooldown)
    for _, d in ipairs(playerGui:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible and d.Active then
            local label = string.lower(d:IsA("TextButton") and d.Text or d.Name)
            for _, p in ipairs(patterns) do
                if string.find(label, p, 1, true) then
                    pcall(function() firesignal(d.MouseButton1Click) end)
                    task.wait(cooldown)
                    break
                end
            end
        end
    end
end
task.spawn(function()
    while getgenv().SYI_GEN == GEN do
        if CONFIG.AutoPlay and alive() then
            pcall(clickButtons, {"play","ready","start","join","survive"}, 0.6)
        end
        task.wait(6)
    end
end)

local function descerSuave()
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not (hrp and hrp.Anchored) then return end
    descendo = true
    local base = hrp.Position
    local alvo = base.Y - (CONFIG.FloatHeight + 6)
    for i = 1, 20 do
        if not hrp.Parent then break end
        hrp.CFrame = CFrame.new(base.X, base.Y + (alvo - base.Y) * (i / 20), base.Z)
        task.wait(0.04)
    end
    pcall(function() hrp.Anchored = false end)
    descendo = false
end

task.spawn(function()
    while getgenv().SYI_GEN == GEN do
        task.wait(0.35)
        if not CONFIG.Pausado and not descendo then
            pcall(function()
                local char = player.Character
                local hrp  = char and char:FindFirstChild("HumanoidRootPart")
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                if not (hrp and hum) then return end

                if CONFIG.Perfil == 3 then
                    if hum.MaxHealth < 1e8 then hum.MaxHealth = 1e9 end
                    if hum.Health < 1e8 then hum.Health = 1e9 end
                elseif CONFIG.Perfil == 2 then
                    if hum.MaxHealth > 1e8 then hum.MaxHealth = 100; hum.Health = 100 end
                    if os.clock() > godOff and hum.Health < hum.MaxHealth * 0.45 then hum.Health = hum.MaxHealth end
                else
                    if hum.MaxHealth > 1e8 then hum.MaxHealth = 100; hum.Health = 100 end
                end

                if CONFIG.Perfil >= 2 and not ragdollDone then
                    ragdollDone = true
                    pcall(function()
                        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                        hum:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
                    end)
                end

                if lastPos and (hrp.Position - lastPos).Magnitude > 90 then farmPos = hrp.Position end
                farmPos = farmPos or hrp.Position

                if CONFIG.Perfil == 3 then
                    hrp.Anchored = true
                    local bob = math.sin(os.clock() * 1.3) * 4
                    hrp.CFrame = CFrame.new(farmPos.X, farmPos.Y + CONFIG.FloatHeight + bob, farmPos.Z)
                    lastPos = hrp.Position
                else
                    hrp.Anchored = false
                    if CONFIG.AntiVoid and hrp.Position.Y < farmPos.Y - 65 then
                        hrp.CFrame = CFrame.new(farmPos.X, farmPos.Y + 3, farmPos.Z)
                    end
                end
            end)
        end
    end
end)

local parent
pcall(function() parent = gethui() end)
parent = parent or playerGui

local gui = Instance.new("ScreenGui")
gui.Name = "SYI_AFK_GUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = parent
getgenv().SYI_AFK_GUI = gui

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.fromOffset(54, 54)
openBtn.Position = UDim2.fromOffset(14, 90)
openBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
openBtn.Text = "AFK"
openBtn.TextColor3 = Color3.fromRGB(90, 230, 140)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 14
openBtn.BorderSizePixel = 0
openBtn.AutoButtonColor = false
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 12)
local openStroke = Instance.new("UIStroke", openBtn)
openStroke.Color = Color3.fromRGB(90, 230, 140)

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(212, 512)
panel.Position = UDim2.fromOffset(14, 150)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 22)
title.Position = UDim2.fromOffset(12, 5)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 11
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(90, 230, 140)
title.Text = "AFK v6 — PERFIL DE RISCO"
title.Parent = panel

local saveLabel = Instance.new("TextLabel")
saveLabel.Size = UDim2.new(1, -20, 0, 16)
saveLabel.Position = UDim2.fromOffset(12, 25)
saveLabel.BackgroundTransparency = 1
saveLabel.Font = Enum.Font.GothamMedium
saveLabel.TextSize = 10
saveLabel.TextXAlignment = Enum.TextXAlignment.Left
saveLabel.TextColor3 = Color3.fromRGB(110, 110, 130)
saveLabel.Text = temFS and "save: SYI_AFK/config.txt" or "sem filesystem: so sessao"
saveLabel.Parent = panel

local aviso = Instance.new("TextLabel")
aviso.Size = UDim2.new(1, -20, 0, 14)
aviso.Position = UDim2.fromOffset(12, 42)
aviso.BackgroundTransparency = 1
aviso.Font = Enum.Font.GothamBold
aviso.TextSize = 10
aviso.TextXAlignment = Enum.TextXAlignment.Left
aviso.TextColor3 = Color3.fromRGB(120, 220, 160)
aviso.Text = ""
aviso.Parent = panel

local PERFIS = {
    {nome = "1 · SEGURO",  desc = "chao, sem god, ragdoll normal", risco = "risco: muito baixo",
     cor = Color3.fromRGB(120, 220, 160), fundo = Color3.fromRGB(26, 74, 52), borda = Color3.fromRGB(90, 230, 140)},
    {nome = "2 · MEDIO",   desc = "cura + anti-ragdoll, sem voar", risco = "risco: baixo",
     cor = Color3.fromRGB(230, 210, 120), fundo = Color3.fromRGB(74, 66, 26), borda = Color3.fromRGB(230, 210, 120)},
    {nome = "3 · BRUTO",   desc = "vida infinita + flutuando", risco = "risco: medio",
     cor = Color3.fromRGB(235, 140, 120), fundo = Color3.fromRGB(74, 34, 30), borda = Color3.fromRGB(235, 140, 120)},
}

local refPerfil = {}
local riskLabel = Instance.new("TextLabel")
riskLabel.Size = UDim2.new(1, -20, 0, 14)
riskLabel.BackgroundTransparency = 1
riskLabel.Font = Enum.Font.GothamBold
riskLabel.TextSize = 10
riskLabel.TextXAlignment = Enum.TextXAlignment.Left
riskLabel.Parent = panel

local function pintarPerfis()
    for i, ref in pairs(refPerfil) do
        local ativo = (i == CONFIG.Perfil)
        ref.btn.BackgroundColor3 = ativo and PERFIS[i].fundo or Color3.fromRGB(40, 40, 50)
        ref.stroke.Color = PERFIS[i].borda
        ref.stroke.Thickness = ativo and 1.6 or 0
        ref.btn.TextColor3 = ativo and PERFIS[i].cor or Color3.fromRGB(160, 160, 175)
        ref.btn.Text = PERFIS[i].nome .. "\n" .. PERFIS[i].desc
    end
    local p = PERFIS[CONFIG.Perfil]
    riskLabel.Text = p.risco
    riskLabel.TextColor3 = p.cor
    openBtn.Text = "AFK " .. CONFIG.Perfil
    openStroke.Color = p.borda
    openBtn.TextColor3 = p.cor
end

local py = 60
for i = 1, 3 do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -20, 0, 38)
    b.Position = UDim2.fromOffset(10, py)
    b.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.TextWrapped = true
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.TextYAlignment = Enum.TextYAlignment.Center
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.Parent = panel
    local pad = Instance.new("UIPadding", b)
    pad.PaddingLeft = UDim.new(0, 10)
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 9)
    local stroke = Instance.new("UIStroke", b)
    stroke.Thickness = 0
    refPerfil[i] = {btn = b, stroke = stroke}

    b.MouseButton1Click:Connect(function()
        if CONFIG.Perfil == i then return end
        local anterior = CONFIG.Perfil
        CONFIG.Perfil = i
        ragdollDone = false
        godOff = 0
        pintarPerfis()
        salvarDepois()
        aviso.Text = "perfil " .. i .. " aplicado e salvo"
        aviso.TextColor3 = PERFIS[i].cor
        task.delay(2, function() if aviso then aviso.Text = "" end end)
        if anterior == 3 and i ~= 3 then task.spawn(descerSuave) end
    end)
    py = py + 42
end

riskLabel.Position = UDim2.fromOffset(12, py)
pintarPerfis()

local y = py + 18
local togRefs = {}
local function toggle(nome, chave)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -20, 0, 27)
    b.Position = UDim2.fromOffset(10, y)
    b.TextColor3 = Color3.fromRGB(240, 240, 240)
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 11
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.Parent = panel
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    togRefs[chave] = {btn = b, nome = nome}
    b.MouseButton1Click:Connect(function()
        CONFIG[chave] = not CONFIG[chave]
        b.BackgroundColor3 = CONFIG[chave] and Color3.fromRGB(40, 130, 90) or Color3.fromRGB(40, 40, 50)
        b.Text = nome .. ": " .. (CONFIG[chave] and "ON" or "OFF")
        salvarDepois()
    end)
    y = y + 29
end

for _, par in ipairs({
    {"Humanizar", "Humanizar"}, {"Auto digitar", "AutoDigitar"},
    {"Chat aleatorio", "ChatAleatorio"}, {"Morrer as vezes", "MorrerAsVezes"},
    {"Anti-void", "AntiVoid"}, {"Anti-idle", "AntiAfk"},
    {"Auto play", "AutoPlay"}, {"Auto rejoin", "AutoRejoin"},
}) do toggle(par[1], par[2]) end

local function pintarToggles()
    for chave, ref in pairs(togRefs) do
        ref.btn.BackgroundColor3 = CONFIG[chave] and Color3.fromRGB(40, 130, 90) or Color3.fromRGB(40, 40, 50)
        ref.btn.Text = ref.nome .. ": " .. (CONFIG[chave] and "ON" or "OFF")
    end
end
pintarToggles()

local pausar = Instance.new("TextButton")
pausar.Size = UDim2.new(1, -20, 0, 28)
pausar.Position = UDim2.fromOffset(10, y)
pausar.BackgroundColor3 = Color3.fromRGB(120, 100, 40)
pausar.Text = "PAUSAR TUDO"
pausar.TextColor3 = Color3.fromRGB(255, 255, 255)
pausar.Font = Enum.Font.GothamBold
pausar.TextSize = 11
pausar.BorderSizePixel = 0
pausar.Parent = panel
Instance.new("UICorner", pausar).CornerRadius = UDim.new(0, 8)
pausar.MouseButton1Click:Connect(function()
    CONFIG.Pausado = not CONFIG.Pausado
    pausar.Text = CONFIG.Pausado and "RETOMAR" or "PAUSAR TUDO"
    pausar.BackgroundColor3 = CONFIG.Pausado and Color3.fromRGB(40, 130, 90) or Color3.fromRGB(120, 100, 40)
    if CONFIG.Pausado then
        task.spawn(descerSuave)
    end
end)

local restaurar = Instance.new("TextButton")
restaurar.Size = UDim2.new(1, -20, 0, 26)
restaurar.Position = UDim2.fromOffset(10, y + 32)
restaurar.BackgroundColor3 = Color3.fromRGB(70, 45, 45)
restaurar.Text = "Restaurar padrao (apaga save)"
restaurar.TextColor3 = Color3.fromRGB(255, 255, 255)
restaurar.Font = Enum.Font.GothamMedium
restaurar.TextSize = 10
restaurar.BorderSizePixel = 0
restaurar.Parent = panel
Instance.new("UICorner", restaurar).CornerRadius = UDim.new(0, 8)
restaurar.MouseButton1Click:Connect(function()
    for k, v in pairs(PADRAO) do CONFIG[k] = v end
    if temFS and type(delfile) == "function" then pcall(function() delfile(SAVE_FILE) end) end
    getgenv().SYI_CFG = nil
    ragdollDone = false
    godOff = 0
    pintarPerfis()
    pintarToggles()
    salvar()
    aviso.Text = "padrao restaurado"
    aviso.TextColor3 = Color3.fromRGB(200, 200, 200)
end)

openBtn.MouseButton1Click:Connect(function() panel.Visible = not panel.Visible end)

salvar()
print(("[SYI AFK v6] carregado — perfil %d"):format(CONFIG.Perfil))
]==])()