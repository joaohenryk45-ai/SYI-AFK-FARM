--[[
  Anime Crusaders X — Auto Reroll (Crusader) + Rejoin  [autoexec]
  Gira a trait, lê o slot ACTIVE e reentra se não vier Crusader.
  O rejoin usa a entrada normal na experiência. A preservação dos Remnants
  depende do salvamento feito pelo próprio jogo e não pode ser garantida pelo script.

  INSTALAÇÃO
  1. Salve como ACX_crusader.lua na pasta de autoexec do Delta.
  2. Ajuste só CONFIG.Unit.
  3. No jogo: Filter → LOCK DESLIGADO na Crusader (com Lock ligado o jogo
     pede confirmação e substitui a trait). Cutscenes desligadas.
  4. Entre. O script espera o spawn e começa sozinho.

  Ao achar Crusader ele encerra e não gira mais. RESET para nova rodada.
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players     = game:GetService("Players")
local TPS         = game:GetService("TeleportService")
local VIM         = game:GetService("VirtualInputManager")
local GuiService  = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local player      = Players.LocalPlayer

--=========================== CONFIG ===========================--
local CONFIG = {
    Unit            = "Giu",     -- <<< TROQUE pela sua unidade
    Wanted          = { "Crusader" },
    RollsPerSession = 200,
    MaxSessions     = 500,
    SpawnDelay      = 16,
    ResultWait      = 6,
    RollCooldown    = 0.5,
    RejoinDelay     = 1.5,
    AutoRejoin      = true,
    ConfirmReplace  = true,
    AutoOpenUI      = true,
    AutoStart       = true,
    MaxFalhas       = 8,             -- sessões seguidas sem conseguir girar
    ClickMode       = "auto",        -- "auto" | "fire" | "mouse"
    ScriptFile      = "",            -- deixe vazio com autoexec
    StateFile       = "ACX_crusader_state.json",
}
--==============================================================--

local TRAIT_NAMES = {
    "Tactician + Fierce I", "Focus III + Focus II",
    "Crusader", "Omniscient", "Radiant", "Aurora", "Eclipse",
    "Overdrive", "Hawkeye", "Gilded", "Tactician",
    "Fierce III", "Fierce II", "Fierce I", "Fierce",
    "Agile III", "Agile II", "Agile I", "Agile",
    "Focus III", "Focus II", "Focus I", "Focus",
    "The One", "Shining", "Sunspot", "Seven Sins",
}
table.sort(TRAIT_NAMES, function(a, b) return #a > #b end)

local norm = function(s)
    s = tostring(s or ""):lower():gsub("<.->", "")
    return (s:gsub("%s+", ""))
end

local GENV = (type(getgenv) == "function" and getgenv()) or _G
local function api(name)
    local ok, fn = pcall(function() return GENV[name] end)
    if ok and type(fn) == "function" then return fn end
    ok, fn = pcall(function() return _G[name] end)
    if ok and type(fn) == "function" then return fn end
    return nil
end
local function has(name) return api(name) ~= nil end

local running, busy, killed = false, false, false
local state = { sessions = 0, rolls = 0, fails = 0, log = {}, paused = false, done = false }
local UI

--========================== INSTÂNCIA ==========================--
local function shutdown()
    killed = true
    running = false
    if UI and UI.gui then pcall(function() UI.gui:Destroy() end) end
end
if type(getgenv) == "function" then
    local g = getgenv()
    if type(g.__ACX_shutdown) == "function" then pcall(g.__ACX_shutdown) end
    g.__ACX_shutdown = shutdown
end
--==============================================================--

--=========================== ESTADO ===========================--
local function loadState()
    local isf, rf = api("isfile"), api("readfile")
    if not isf or not rf or not isf(CONFIG.StateFile) then return end
    local ok, data = pcall(rf, CONFIG.StateFile)
    if not ok or not data then return end
    local ok2, obj = pcall(HttpService.JSONDecode, HttpService, data)
    if ok2 and type(obj) == "table" then
        state.sessions = tonumber(obj.sessions) or 0
        state.rolls    = tonumber(obj.rolls) or 0
        state.log      = obj.log or {}
        state.paused   = obj.paused == true
        state.done     = obj.done == true
    end
end

local function saveState()
    local wf = api("writefile")
    if not wf then return end
    if #state.log > 60 then
        local t = {}
        for i = #state.log - 59, #state.log do t[#t + 1] = state.log[i] end
        state.log = t
    end
    pcall(wf, CONFIG.StateFile, HttpService:JSONEncode(state))
end
--==============================================================--

--============================= GUI ============================--
local function guiParent()
    local gh = api("gethui")
    if gh then
        local ok, g = pcall(gh)
        if ok and g then return g end
    end
    return game:GetService("CoreGui")
end

local function makeGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "ACX_Crusader"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = guiParent()

    local win = Instance.new("Frame")
    win.Size = UDim2.fromOffset(238, 168)
    win.Position = UDim2.new(0, 10, 1, -188)
    win.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    win.BorderSizePixel = 0
    win.Active = true
    win.Draggable = true
    win.Parent = gui
    Instance.new("UICorner", win).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", win)
    st.Color = Color3.fromRGB(120, 90, 40); st.Thickness = 1

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -12, 0, 22)
    title.Position = UDim2.fromOffset(8, 4)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.fromRGB(255, 215, 140)
    title.Text = "Crusader → " .. CONFIG.Unit
    title.Parent = win

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 50)
    status.Position = UDim2.fromOffset(8, 26)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextYAlignment = Enum.TextYAlignment.Top
    status.TextColor3 = Color3.fromRGB(225, 225, 225)
    status.Text = "Pronto."
    status.Parent = win

    local stats = Instance.new("TextLabel")
    stats.Size = UDim2.new(1, -16, 0, 16)
    stats.Position = UDim2.fromOffset(8, 78)
    stats.BackgroundTransparency = 1
    stats.Font = Enum.Font.Code
    stats.TextSize = 11
    stats.TextXAlignment = Enum.TextXAlignment.Left
    stats.TextColor3 = Color3.fromRGB(150, 200, 150)
    stats.Text = "sessões: 0 | rolls: 0"
    stats.Parent = win

    local function mkBtn(text, x, w, color, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(w, 30)
        b.Position = UDim2.fromOffset(x, 126)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Text = text
        b.Parent = win
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(cb)
        b.TouchTap:Connect(cb)
    end

    mkBtn("INICIAR", 8, 52, Color3.fromRGB(40, 130, 70), function() start() end)
    mkBtn("PAUSAR", 64, 52, Color3.fromRGB(120, 90, 30), function() pause() end)
    mkBtn("REJOIN", 120, 52, Color3.fromRGB(60, 70, 130), function() rejoin("manual") end)
    mkBtn("RESET", 176, 52, Color3.fromRGB(130, 45, 45), function() reset() end)

    return { gui = gui, status = status, stats = stats }
end

UI = makeGui()
local function setStatus(m)
    if UI and UI.status then UI.status.Text = m end
    if UI and UI.stats then UI.stats.Text = ("sessões: %d | rolls: %d"):format(state.sessions, state.rolls) end
end
--==============================================================--

--=========================== CLIQUE ============================--
local function fireSignal(sig)
    local gc = api("getconnections")
    if not gc then return false end
    local ok, conns = pcall(gc, sig)
    if not ok or type(conns) ~= "table" or #conns == 0 then return false end
    local n = 0
    for _, c in ipairs(conns) do
        if c.Fire then pcall(function() c:Fire() end); n = n + 1 end
    end
    return n > 0
end

local function click(btn)
    if not btn then return false end
    if CONFIG.ClickMode ~= "mouse" then
        if fireSignal(btn.MouseButton1Click) then return true end
        if CONFIG.ClickMode == "fire" then
            if fireSignal(btn.Activated) then return true end
            pcall(function() btn:Fire("MouseButton1Click") end)
            return true
        end
    end
    local inset = GuiService:GetGuiInset()
    local p = btn.AbsolutePosition + btn.AbsoluteSize / 2 + inset
    pcall(function()
        VIM:SendMouseMoveEvent(p.X, p.Y, game)
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
        task.wait(0.04)
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
    end)
    return true
end
--==============================================================--

--=========================== UTIL =============================--
local function isVisible(i)
    if not i or not i.Visible then return false end
    local p = i
    while p and p ~= game do
        if p:IsA("GuiObject") and not p.Visible then return false end
        p = p.Parent
    end
    return true
end

local function findButton(root, keys, prefix)
    for _, d in ipairs(root:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("ImageButton")) and isVisible(d) then
            local label = d:IsA("TextButton") and d.Text or ""
            local n = norm(d.Name .. " " .. label)
            for _, k in ipairs(keys) do
                local nk = norm(k)
                if (prefix and n:sub(1, #nk) == nk) or (not prefix and n:find(nk, 1, true)) then
                    return d
                end
            end
        end
    end
end

local function waitButton(root, keys, timeout, prefix)
    local t0 = os.clock()
    repeat
        if killed then return nil end
        local b = findButton(root, keys, prefix)
        if b then return b end
        task.wait(0.2)
    until os.clock() - t0 > timeout
end

local function inSlot2(inst, root)
    local p = inst
    local depth = 0
    while p and p ~= root and depth < 4 do
        for _, x in ipairs(p:GetChildren()) do
            if x:IsA("TextLabel") and norm(x.Text):find("^slot2") then return true end
        end
        p = p.Parent
        depth = depth + 1
    end
    return false
end

local function matchTraitIn(inst, root, allowSlot2)
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("TextLabel") and isVisible(d) and (allowSlot2 or not inSlot2(d, root)) then
            local t = norm(d.Text)
            for _, nm in ipairs(TRAIT_NAMES) do
                if t:find(norm(nm), 1, true) then return nm end
            end
        end
    end
end

local function readActiveTrait(root)
    local anchors = {}
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("TextLabel") and isVisible(d) and norm(d.Text):find("^active") then
            anchors[#anchors + 1] = d
        end
    end

    for _, a in ipairs(anchors) do
        local c = a.Parent
        for _ = 1, 3 do
            if not c or c == root then break end
            local hit = matchTraitIn(c, root, false)
            if hit then return hit end
            c = c.Parent
        end
    end

    return matchTraitIn(root, root, false)
end

local function findRerollGui()
    local best, bestSize
    local roots = {}
    local pg = player:FindFirstChild("PlayerGui")
    if pg then roots[#roots + 1] = pg end
    local gh = api("gethui")
    if gh then
        local ok, g = pcall(gh)
        if ok and g then roots[#roots + 1] = g end
    end

    for _, root in ipairs(roots) do
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("TextButton") and isVisible(d) and norm(d.Name .. " " .. d.Text):find("^reroll") then
                local a = d.Parent
                while a and a ~= root do
                    local found = false
                    for _, x in ipairs(a:GetDescendants()) do
                        if x:IsA("TextLabel") and norm(x.Text):find("^active") then found = true; break end
                    end
                    if found then
                        local sz = #a:GetDescendants()
                        if not bestSize or sz < bestSize then best, bestSize = a, sz end
                        break
                    end
                    a = a.Parent
                end
            end
        end
    end
    return best
end

local function isWanted(t)
    if not t then return false end
    local n = norm(t)
    for _, w in ipairs(CONFIG.Wanted) do
        if n:find(norm(w), 1, true) then return true end
    end
    return false
end

local function unitVerified(gui)
    -- O nome da unidade pode aparecer na Collection mesmo quando o painel
    -- está oculto ou fora da janela do Trait Reroll. Procura em toda a UI.
    local wanted = norm(CONFIG.Unit)
    local roots = {}
    local pg = player:FindFirstChild("PlayerGui")
    if gui then roots[#roots + 1] = gui end
    if pg and pg ~= gui then roots[#roots + 1] = pg end

    local checked = {}
    for _, root in ipairs(roots) do
        if root and not checked[root] then
            checked[root] = true
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    local value = ""
                    pcall(function() value = d.Text end)
                    if norm(value) == wanted then return true end
                    -- ContentText é o texto efetivamente exibido quando há RichText.
                    pcall(function()
                        if norm(d.ContentText) == wanted then
                            value = CONFIG.Unit
                        end
                    end)
                    if norm(value) == wanted then return true end
                end
            end
        end
    end
    return false
end

local function handleDialogs(root)
    if not CONFIG.ConfirmReplace then return end
    local b = findButton(root, { "confirm", "confirmar", "replace", "yes", "sim", "ok" })
    if b then click(b); task.wait(0.3) end
end
--==============================================================--

--========================== REJOIN ============================--
function rejoin(reason)
    if busy then return end
    busy = true
    running = false
    saveState()
    setStatus("Entrando novamente na experiência…")

    -- Mantém o autoexec opcional, mas não tenta forçar retorno ao mesmo
    -- JobId: servidores reservados/restritos podem bloquear esse teleporte.
    local qot, rf, isf = api("queue_on_teleport"), api("readfile"), api("isfile")
    if qot and CONFIG.ScriptFile ~= "" and rf and isf and isf(CONFIG.ScriptFile) then
        local ok, d = pcall(rf, CONFIG.ScriptFile)
        if ok and type(d) == "string" and #d > 200 then
            pcall(qot, d)
        end
    end

    task.wait(CONFIG.RejoinDelay)

    local ok, err = pcall(function()
        TPS:Teleport(game.PlaceId, player)
    end)

    if not ok then
        busy = false
        setStatus("O jogo bloqueou o rejoin: " .. tostring(err))
        return
    end

    -- Não dispara um segundo teleporte automaticamente. Se o jogo retornar
    -- TeleportInitFailed/Local restrito, evita um ciclo de tentativas.
    setStatus("Pedido de reentrada enviado. Se aparecer Local restrito, entre manualmente.")
end
--==============================================================--

--========================== NAVEGAÇÃO ==========================--
local function openRerollWindow()
    if not CONFIG.AutoOpenUI then return nil end
    local pg = player:FindFirstChild("PlayerGui")
    if not pg then return nil end

    setStatus("Abrindo Areas…")
    local areas = waitButton(pg, { "areas", "area" }, 15)
    if not areas then return nil end
    click(areas); task.wait(0.9)

    setStatus("Abrindo Enhancements…")
    local enh = waitButton(pg, { "enhance" }, 9)
    if enh then click(enh); task.wait(1.3) end

    setStatus("Entrando no Trait Reroll…")
    local station = waitButton(pg, { "traitreroll", "reroll" }, 9)
    if station then click(station) end

    local t0 = os.clock()
    repeat
        if killed then return nil end
        local g = findRerollGui()
        if g then return g end
        task.wait(0.4)
    until os.clock() - t0 > 18
    return nil
end

local function prepareUnit(gui)
    -- Se o nome da unidade já está visível no painel do Trait Reroll,
    -- ela já está selecionada; não precisa abrir a Collection.
    if unitVerified(gui) then
        setStatus(CONFIG.Unit .. " já selecionado")
        return gui, true
    end

    setStatus("Selecionando " .. CONFIG.Unit .. "…")

    local preview
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("TextLabel") and norm(d.Text):find("^active") then
            local p = d.Parent
            while p and p ~= gui do
                if p:IsA("GuiButton") then preview = p; break end
                p = p.Parent
            end
        end
        if preview then break end
    end
    if preview then click(preview); task.wait(1) end

    local pg = player:FindFirstChild("PlayerGui")
    if not pg then return gui, false end

    local unitBtn = waitButton(pg, { CONFIG.Unit }, 9)
    if unitBtn then click(unitBtn); task.wait(0.8) end

    local sel = waitButton(pg, { "select", "selecionar" }, 7)
    if sel then click(sel); task.wait(0.8) end

    local cur = waitButton(pg, { "remnant" }, 7)
    if cur then click(cur); task.wait(0.5) end

    gui = findRerollGui() or gui
    return gui, unitVerified(gui)
end
--==============================================================--

--============================ LOOP =============================--
local function rollOnce(gui)
    local before = readActiveTrait(gui)
    local btn = findButton(gui, { "reroll" }, true) or findButton(gui, { "reroll" })
    if not btn then return nil, "sem botão" end

    click(btn)
    local t0 = os.clock()
    local got
    while os.clock() - t0 < CONFIG.ResultWait do
        task.wait(0.15)
        if killed then return nil, "encerrado" end
        local cur = readActiveTrait(gui)
        if cur and cur ~= before then
            got = cur
            break
        end
        handleDialogs(gui)
    end

    task.wait(CONFIG.RollCooldown)
    local final = readActiveTrait(gui)
    return final, got and nil or "sem mudança"
end

local function runLoop()
    if running then return end
    running = true
    state.paused = false
    saveState()

    local gui = findRerollGui()
    if not gui then gui = openRerollWindow() end
    if not gui then
        running = false
        setStatus("Não achei a janela do Trait Reroll. Abra na mão e toque em INICIAR.")
        return
    end

    local verified
    gui, verified = prepareUnit(gui)
    if not verified then
        running = false
        setStatus("Não confirmei a unidade " .. CONFIG.Unit .. ". Confira a Collection e tente de novo.")
        return
    end

    for _ = 1, CONFIG.RollsPerSession do
        if not running or killed then break end
        setStatus("Girando…")
        local trait, err = rollOnce(gui)
        state.rolls = state.rolls + 1
        state.log[#state.log + 1] = tostring(trait) .. " (" .. tostring(err) .. ")"
        saveState()

        if trait then
            state.fails = 0
            setStatus("Resultado: " .. trait)
        else
            state.fails = (state.fails or 0) + 1
            setStatus("Sem resultado (" .. state.fails .. "/" .. CONFIG.MaxFalhas .. ").")
        end

        if isWanted(trait) then
            running = false
            state.done = true
            saveState()
            setStatus("CRUSADER! Encerrado — confirme a trait no jogo.")
            return
        end

        if state.fails >= CONFIG.MaxFalhas then
            running = false
            saveState()
            setStatus("Várias sessões sem girar. Abra a UI na mão e toque em INICIAR.")
            return
        end

        if state.sessions >= CONFIG.MaxSessions then
            running = false
            saveState()
            setStatus("Limite de sessões. Última: " .. tostring(trait))
            return
        end
    end

    if CONFIG.AutoRejoin and running and not killed then
        state.sessions = state.sessions + 1
        saveState()
        rejoin(state.sessions .. "/" .. CONFIG.MaxSessions)
    else
        running = false
        saveState()
    end
end

function start()
    if running then return end
    if state.done then
        setStatus("Já concluído (Crusader). RESET para girar de novo.")
        return
    end
    task.spawn(runLoop)
end

function pause()
    running = false
    state.paused = true
    saveState()
    setStatus("Pausado. Não retoma sozinho até INICIAR.")
end

function reset()
    running = false
    state.done = false
    state.paused = false
    state.sessions = 0
    state.rolls = 0
    state.fails = 0
    state.log = {}
    saveState()
    setStatus("Estado zerado.")
    task.wait(0.5)
    start()
end
--==============================================================--

--=========================== INÍCIO ============================--
local caps = {}
for _, f in ipairs({ "writefile", "readfile", "isfile", "getconnections", "queue_on_teleport" }) do
    caps[#caps + 1] = f .. (has(f) and ":ok" or ":X")
end
print("[ACX] caps:", table.concat(caps, " "))

loadState()
setStatus(("Alvo: Crusader | unidade: %s"):format(CONFIG.Unit))

if not player.Character then
    pcall(function() player.CharacterAdded:Wait() end)
end
pcall(function() player:WaitForChild("PlayerGui", 25) end)

if state.done then
    setStatus("Concluído antes (Crusader). RESET para girar de novo.")
elseif state.paused then
    setStatus("Pausado. Toque em INICIAR.")
elseif CONFIG.AutoStart then
    setStatus(("Aguardando spawn (%ds)…"):format(CONFIG.SpawnDelay))
    task.wait(CONFIG.SpawnDelay)
    start()
else
    setStatus("Pronto. Toque em INICIAR.")
end

pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "ACX Crusader",
        Text = "Auto reroll carregado",
        Duration = 5,
    })
end)