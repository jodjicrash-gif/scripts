-- 2K | Auto Tune ECU + Auto Farm (นักขี่มอเตอร์ไซค์)
if getgenv().TwoK then pcall(getgenv().TwoK.Stop) end
local Hub = { Running = true, Flags = {}, Conns = {} }
getgenv().TwoK = Hub

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI

function Hub.Stop()
    Hub.Running = false
    for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
    Hub.Conns = {}
    pcall(function() UI:Destroy() end)
end
local function track(c) table.insert(Hub.Conns, c) return c end

-- ===== flags default =====
Hub.Flags.TuneSave = true
Hub.Flags.TuneMin = 1.0
Hub.Flags.TuneMax = 1.4
Hub.Flags.TuneStep = 0.05
Hub.Flags.Claim = true

-- ===== remotes (verified paths) =====
local DevEvent = RS:FindFirstChild("DevEvent")
local EngineTune = DevEvent and DevEvent:FindFirstChild("EngineTuneEvent")
local RemoteFolder = RS:FindFirstChild("Remotes")
local QuestR = RemoteFolder and RemoteFolder:FindFirstChild("QuestSystemRemotes")
local RubberTapComplete = RemoteFolder and RemoteFolder:FindFirstChild("RubberTapComplete")

-- ===== helpers =====
local function getChar()
    local ch = LP.Character
    if not ch then return nil, nil end
    return ch, ch:FindFirstChild("HumanoidRootPart")
end

local function tpTo(pos)
    local ch, root = getChar()
    if not (ch and root) then return false end
    pcall(function() ch:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0))) end)
    return true
end

local function triggerPrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") then return false end
    local ok = pcall(function() fireproximityprompt(prompt) end)
    if not ok then
        pcall(function()
            prompt:InputHoldBegin()
            task.wait((prompt.HoldDuration or 0) + 0.1)
            prompt:InputHoldEnd()
        end)
    end
    return true
end

local function usePrompt(prompt)
    if not prompt then return false end
    local part = prompt.Parent
    if part and part:IsA("BasePart") then
        tpTo(part.Position)
        task.wait(0.2)
    end
    return triggerPrompt(prompt)
end

local function getMoney()
    local ls = LP:FindFirstChild("leaderstats")
    local m = ls and ls:FindFirstChild("Money")
    if m and m:IsA("ValueBase") then return m.Value end
    return 0
end

-- ===== farm: กล้วย =====
local function farmBanana()
    local farm = WS:FindFirstChild("Farm")
    local bf = farm and farm:FindFirstChild("BananaFarm")
    if not bf then return 0 end
    local count = 0
    for _, m in ipairs(bf:GetChildren()) do
        if not Hub.Running or not Hub.Flags.Banana then break end
        if m:IsA("Model") then
            local part = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
            if part then
                tpTo(part.Position)
                task.wait(0.22)
                local pr = m:FindFirstChildWhichIsA("ProximityPrompt", true)
                if pr then triggerPrompt(pr) end
                count += 1
            end
        end
    end
    return count
end

-- ===== farm: ยางพารา (ทดลอง) =====
local function tapRubber()
    local farm = WS:FindFirstChild("Farm")
    local yang = farm and farm:FindFirstChild("Yang")
    if not yang then return 0 end
    local count = 0
    for _, m in ipairs(yang:GetChildren()) do
        if not Hub.Running or not Hub.Flags.Rubber then break end
        if m:IsA("Model") then
            local part = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
            if part then
                tpTo(part.Position)
                task.wait(0.35)
                if RubberTapComplete then
                    pcall(function() RubberTapComplete:FireServer() end)
                    task.wait(0.12)
                    pcall(function() RubberTapComplete:FireServer(1, 10) end)
                end
                local pr = m:FindFirstChildWhichIsA("ProximityPrompt", true)
                if pr then triggerPrompt(pr) end
                count += 1
            end
        end
    end
    return count
end

-- ===== ขายของ =====
local function sellAll()
    local farm = WS:FindFirstChild("Farm")
    if not farm then return end
    for _, name in ipairs({ "BananaSeller", "YangSeller" }) do
        local npc = farm:FindFirstChild(name)
        local pr = npc and npc:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pr then
            usePrompt(pr)
            task.wait(0.5)
        end
    end
end

-- ===== ส่งของ Carrier (ทดลอง) =====
local function carrierRun()
    local farm = WS:FindFirstChild("Farm")
    local carrier = farm and farm:FindFirstChild("Carrier")
    if not carrier then return end
    local point = carrier:FindFirstChild("CarrierPoint")
    local pp = point and point:FindFirstChildWhichIsA("ProximityPrompt", true)
    if pp then
        usePrompt(pp)
        task.wait(0.8)
    end
    local dest = carrier:FindFirstChild("Destination")
    if not dest then return end
    for _, d in ipairs(dest:GetChildren()) do
        if not Hub.Running or not Hub.Flags.Carrier then break end
        local p = d:FindFirstChildWhichIsA("ProximityPrompt", true)
        if p then
            usePrompt(p)
            task.wait(0.6)
        end
    end
end

-- ===== เควส (GetState / ClaimQuest ยืนยันแล้วว่าเรียกได้) =====
local function claimQuests()
    if not QuestR then return end
    local ok, state = pcall(function() return QuestR.GetState:InvokeServer() end)
    if not ok or type(state) ~= "table" then return end
    for _, group in pairs(state) do
        if type(group) == "table" and type(group.Quests) == "table" then
            for _, q in pairs(group.Quests) do
                if type(q) == "table" and q.Completed == true and q.Claimed ~= true and q.Id then
                    pcall(function() QuestR.ClaimQuest:InvokeServer(q.Id) end)
                    task.wait(0.4)
                end
            end
        end
    end
end

-- ===== AUTO TUNE ECU =====
local tuneReq = 0
local tuneInbox = {}

if EngineTune then
    track(EngineTune.OnClientEvent:Connect(function(data)
        if type(data) ~= "table" then return end
        local id = data.requestId
        if type(id) == "number" then tuneInbox[id] = data end
    end))
end

local function waitTune(id, timeout)
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 3) do
        if tuneInbox[id] then
            local d = tuneInbox[id]
            tuneInbox[id] = nil
            return d
        end
        task.wait(0.05)
    end
    return nil
end

local AXIS = { rpm = true, x = true, angle = true, time = true, deg = true, rpmv = true }

local function scaleCurve(v, mult, key)
    if type(v) == "number" then
        local k = string.lower(tostring(key))
        if AXIS[k] then return v end
        return v * mult
    elseif type(v) == "table" then
        local out = {}
        for k2, v2 in pairs(v) do out[k2] = scaleCurve(v2, mult, k2) end
        return out
    end
    return v
end

local function findCurves(t, depth)
    depth = depth or 0
    if type(t) ~= "table" or depth > 5 then return nil end
    local found, any = {}, false
    for k, v in pairs(t) do
        if type(v) == "table" and v.Factory ~= nil then
            found[k] = v
            any = true
        end
    end
    if any then return found end
    for _, v in pairs(t) do
        local r = findCurves(v, depth + 1)
        if r then return r end
    end
    return nil
end

local function autoTune()
    if not EngineTune then
        UI:Notify({ Title = "จูน", Text = "ไม่พบ EngineTuneEvent", Duration = 4 })
        return
    end
    Hub.Flags.Tune = true
    tuneReq += 1
    local cid = tuneReq
    pcall(function() EngineTune:FireServer({ action = "GetConfig", requestId = cid }) end)
    local cfg = waitTune(cid, 4)
    if not cfg then
        UI:Notify({ Title = "จูน", Text = "ไม่ได้ค่า ECU — ต้องอยู่หน้ารถ/เปิดเมนูจูนก่อน", Duration = 6 })
        Hub.Flags.Tune = false
        return
    end
    local curves = findCurves(cfg)
    if not curves then
        UI:Notify({ Title = "จูน", Text = "อ่านกราฟ ECU ไม่ได้ (โครงสร้างไม่ตรง)", Duration = 6 })
        Hub.Flags.Tune = false
        return
    end
    local base = {}
    for k, v in pairs(curves) do
        if type(v.Factory) == "table" then base[k] = v.Factory end
    end
    local minM = Hub.Flags.TuneMin or 1.0
    local maxM = math.max(Hub.Flags.TuneMax or 1.4, minM)
    local step = math.max(Hub.Flags.TuneStep or 0.05, 0.01)
    local bestCurves, bestScore, bestMult = nil, -math.huge, minM
    local m = minM
    while m <= maxM + 1e-6 and Hub.Flags.Tune and Hub.Running do
        tuneReq += 1
        local rid = tuneReq
        local userCurves = {}
        for k, f in pairs(base) do userCurves[k] = scaleCurve(f, m, k) end
        pcall(function()
            EngineTune:FireServer({ action = "FlashECU", requestId = rid, userCurves = userCurves })
        end)
        local res = waitTune(rid, 3)
        local score, pd, hp = -math.huge, nil, nil
        if res then
            pd = tonumber(res.percentDelta)
            hp = tonumber(res.hp)
            score = (pd or -1e9) + ((hp or 0) * 0.001)
            print(string.format("[2K][TUNE] x%.2f | delta=%s | hp=%s | finalDrive=%s",
                m, tostring(pd), tostring(hp), tostring(res.finalDrive)))
        end
        if score > bestScore then
            bestScore, bestCurves, bestMult = score, userCurves, m
        end
        pcall(function() UI:SetStatus(string.format("จูน x%.2f | delta %s%%", m, tostring(pd or "?"))) end)
        m += step
        task.wait(0.15)
    end
    if bestCurves then
        if Hub.Flags.TuneSave then
            tuneReq += 1
            pcall(function()
                EngineTune:FireServer({ action = "SaveECU", requestId = tuneReq, userCurves = bestCurves })
            end)
            UI:Notify({ Title = "จูนเสร็จ", Text = string.format("บันทึกค่าดีสุด x%.2f แล้ว", bestMult), Duration = 6 })
        else
            UI:Notify({ Title = "จูนเสร็จ", Text = string.format("ค่าดีสุด x%.2f (ยังไม่บันทึก)", bestMult), Duration = 6 })
        end
    else
        UI:Notify({ Title = "จูน", Text = "ECU ไม่ตอบกลับ", Duration = 5 })
    end
    Hub.Flags.Tune = false
end

-- ===== ค้นหา "ลูก90" =====
local function searchLuc90()
    local hits = 0
    local lines = {}
    local function scan(container)
        for _, d in ipairs(container:GetDescendants()) do
            local n = d.Name
            if string.find(n, "ลูก", 1, true) or string.find(n, "90", 1, true) then
                hits += 1
                if hits <= 80 then
                    table.insert(lines, d.ClassName .. " | " .. d:GetFullName())
                end
            end
        end
    end
    pcall(function() scan(WS) end)
    pcall(function() scan(RS) end)
    print("[2K][ค้นหา ลูก/90] เจอ " .. hits .. " รายการ")
    print(table.concat(lines, "\n"))
    pcall(function()
        UI:Notify({ Title = "ค้นหา ลูก90", Text = "เจอ " .. hits .. " รายการ (ดูใน console)", Duration = 6 })
    end)
end

-- ===== UI =====
UI:SetTitle("2K | นักขี่มอเตอร์ไซค์")

local TabTune = UI:Tab("จูนรถ")
local sTune = TabTune:Section("AUTO TUNE ECU")
sTune:Label("ยิง FlashECU ไล่ตัวคูณ แล้วเลือกผลดีสุดเอง")
sTune:Toggle({ Name = "บันทึกค่าดีสุด (SaveECU)", Default = true, Callback = function(v) Hub.Flags.TuneSave = v end })
sTune:Slider({ Name = "ตัวคูณเริ่ม", Min = 0.8, Max = 2.0, Step = 0.01, Default = 1.0, Callback = function(v) Hub.Flags.TuneMin = v end })
sTune:Slider({ Name = "ตัวคูณสูงสุด", Min = 0.8, Max = 3.0, Step = 0.01, Default = 1.4, Callback = function(v) Hub.Flags.TuneMax = v end })
sTune:Slider({ Name = "สเต็ปไล่ค่า", Min = 0.01, Max = 0.3, Step = 0.01, Default = 0.05, Callback = function(v) Hub.Flags.TuneStep = v end })
sTune:Button({ Name = "เริ่มจูนอัตโนมัติ", Desc = "อยู่หน้ารถ/เปิดเมนูจูนค้างไว้", Callback = function() task.spawn(autoTune) end })
sTune:Button({ Name = "หยุดจูน", Callback = function() Hub.Flags.Tune = false end })

local TabFarm = UI:Tab("ฟาร์ม")
local sFarm = TabFarm:Section("เก็บ + ขาย")
sFarm:Toggle({ Name = "ฟาร์มกล้วย", Default = false, Callback = function(v) Hub.Flags.Banana = v end })
sFarm:Toggle({ Name = "ขาย BananaSeller / YangSeller", Default = false, Callback = function(v) Hub.Flags.Sell = v end })
sFarm:Toggle({ Name = "ยางพารา (ทดลอง)", Default = false, Callback = function(v) Hub.Flags.Rubber = v end })
sFarm:Toggle({ Name = "ส่งของ Carrier (ทดลอง)", Default = false, Callback = function(v) Hub.Flags.Carrier = v end })
sFarm:Toggle({ Name = "เก็บเควสอัตโนมัติ", Default = true, Callback = function(v) Hub.Flags.Claim = v end })
sFarm:Button({ Name = "ขายของทันที", Callback = function() task.spawn(sellAll) end })

local TabTool = UI:Tab("อื่นๆ")
local sTool = TabTool:Section("ค้นหา / ข้อมูล")
sTool:Button({ Name = "ค้นหา 'ลูก90'", Desc = "สแกนชื่อใน workspace + ReplicatedStorage ลง console", Callback = function() task.spawn(searchLuc90) end })
sTool:Button({ Name = "เงินที่มี", Callback = function() UI:Notify({ Title = "เงิน", Text = tostring(getMoney()), Duration = 4 }) end })
sTool:Button({ Name = "หยุดสคริปต์", Callback = function() Hub.Stop() end })

-- ===== loops =====
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Banana then pcall(farmBanana) end
        if Hub.Flags.Rubber then pcall(tapRubber) end
        if Hub.Flags.Sell then pcall(sellAll) end
        task.wait(0.2)
    end
end)

task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Carrier then pcall(carrierRun) end
        task.wait(1)
    end
end)

task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Claim then pcall(claimQuests) end
        task.wait(20)
    end
end)

task.spawn(function()
    while Hub.Running do
        local ok, money = pcall(getMoney)
        pcall(function() UI:SetStatus("เงิน: " .. tostring(ok and money or "?")) end)
        task.wait(3)
    end
end)

local vu = game:GetService("VirtualUser")
track(LP.Idled:Connect(function()
    pcall(function()
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end)
end))

UI:Toggle(true)
