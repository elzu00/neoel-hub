-- Neoel Hub | Chop a Tree and Grow an Egg (from structure scan 2026-12-30)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Env = {}
pcall(function() Env = getgenv() end)
local State = Env.NEOEL_HUB or {}
Env.NEOEL_HUB = State
State.Generation = (State.Generation or 0) + 1
local Generation = State.Generation

local Settings = {
    AutoChop = false, MutationOnly = true, AutoCollect = false,
    AutoTrain = false, EquipBest = false, AntiAFK = false,
    NoCollision = false, Zone = "Auto", MinGiant = 1000,
    Target = "Any", MaxChop = 40,
}
local Mutations = {"Shiny","Wet","Bloom","Electric","Chocolate","Gold","Toxic","Candy Cane","Diamond","Rainbow","Volcanic","Dark Matter","Frozen","Void","Astral","Nebula","Divine","Jolly","Glitched","Aurora","Sugarplum","Gingerbread"}
local Rank = {}
for i, name in ipairs(Mutations) do Rank[name] = i end

local function parseMutations(obj)
    local list, best, bestRank = {}, nil, 0
    local raw = nil
    pcall(function() raw = obj:GetAttribute("Mutation") end)
    if type(raw) == "string" and raw ~= "Normal" and raw ~= "" then
        for part in string.gmatch(raw, "[^+]+") do
            local name = string.match(part, "^%s*(.-)%s*$")
            list[#list + 1] = name
            local r = Rank[name] or 0
            if r > bestRank then bestRank, best = r, name end
        end
    end
    local giant = 0
    pcall(function() giant = obj:GetAttribute("Giant") or obj:GetAttribute("EggGiant") or 0 end)
    if giant >= Settings.MinGiant and giant > 0 then
        list[#list + 1] = "Giant " .. tostring(giant) .. "%"
        if bestRank < 13 then best, bestRank = "Giant " .. tostring(giant) .. "%", 13 end
    end
    return list, best, bestRank, giant
end

local function getTrees()
    local out = {}
    local lobby = Workspace:FindFirstChild("Lobby")
    local zones = lobby and lobby:FindFirstChild("TreeZones")
    if not zones then return out end
    for _, zone in ipairs(zones:GetChildren()) do
        if Settings.Zone == "Auto" or zone.Name == Settings.Zone then
            local folder = zone:FindFirstChild("Trees")
            if folder then
                for _, tree in ipairs(folder:GetChildren()) do
                    if tree:IsA("Model") then
                        local hitbox = tree:FindFirstChild("Hitbox")
                        local part = hitbox or tree:FindFirstChildWhichIsA("BasePart", true)
                        if part then
                            local list, best, rank, giant = parseMutations(tree)
                            out[#out + 1] = {Model = tree, Part = part, Zone = zone.Name,
                                Mutations = list, Best = best, Rank = rank, Giant = giant}
                        end
                    end
                end
            end
        end
    end
    return out
end

local function rootPart()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function moveBeside(part)
    local root = rootPart()
    if root and part then
        root.CFrame = part.CFrame * CFrame.new(0, 3, 4)
        root.AssemblyLinearVelocity = Vector3.zero
    end
end

local function equipAxe()
    local char = LocalPlayer.Character
    if not char then return end
    for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if tool:IsA("Tool") and CollectionService:HasTag(tool, "EggGameAxe") then
            tool.Parent = char
            return tool
        end
    end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then return tool end
    end
end

local StatusText = "Status: ready"
local function setStatus(s) StatusText = s end

local function chopLoop()
    while Settings.AutoChop and Generation == State.Generation do
        local trees = getTrees()
        table.sort(trees, function(a, b)
            if a.Rank ~= b.Rank then return a.Rank > b.Rank end
            local root = rootPart()
            if root then
                return (a.Part.Position - root.Position).Magnitude < (b.Part.Position - root.Position).Magnitude
            end
            return false
        end)
        local target = nil
        for _, t in ipairs(trees) do
            if Settings.Target == "Any" then
                if not Settings.MutationOnly or t.Best then target = t break end
            else
                for _, m in ipairs(t.Mutations) do
                    if m == Settings.Target then target = t break end
                end
                if target then break end
            end
        end
        if not target and #trees > 0 and not Settings.MutationOnly then target = trees[1] end
        if target then
            setStatus("Chop: " .. target.Zone .. " " .. tostring(target.Best or "Plain"))
            moveBeside(target.Part)
            task.wait(0.3)
            local tool = equipAxe()
            local started = os.clock()
            while Settings.AutoChop and target.Model.Parent
                and os.clock() - started < Settings.MaxChop do
                if tool then pcall(function() tool:Activate() end) end
                for _, d in ipairs(target.Model:GetDescendants()) do
                    if d:IsA("ProximityPrompt") then
                        pcall(function() fireproximityprompt(d, d.HoldDuration) end)
                    end
                end
                task.wait(0.35)
            end
        else
            setStatus("Chop: no target, trees=" .. tostring(#trees))
            task.wait(1)
        end
    end
end

local function collectLoop()
    while Settings.AutoCollect and Generation == State.Generation do
        local folder = Workspace:FindFirstChild("GroundFruits")
        if folder then
            for _, fruit in ipairs(folder:GetChildren()) do
                if not Settings.AutoCollect then break end
                if fruit:IsA("Model") then
                    local part = fruit:FindFirstChildWhichIsA("BasePart", true)
                    if part then
                        moveBeside(part)
                        task.wait(0.3)
                        for _, d in ipairs(fruit:GetDescendants()) do
                            if d:IsA("ProximityPrompt") then
                                pcall(function() fireproximityprompt(d, d.HoldDuration) end)
                            end
                        end
                    end
                end
                task.wait(0.5)
            end
        end
        task.wait(1)
    end
end

local function fireRemote(name)
    pcall(function()
        local egg = ReplicatedStorage:FindFirstChild("EggGame")
        local remotes = egg and egg:FindFirstChild("Remotes")
        local remote = remotes and remotes:FindFirstChild(name)
        if remote then
            if remote:IsA("RemoteEvent") then remote:FireServer()
            elseif remote:IsA("RemoteFunction") then remote:InvokeServer() end
        end
    end)
end

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "NeoelHub"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local parent = nil
if type(gethui) == "function" then local ok, g = pcall(gethui); if ok then parent = g end end
gui.Parent = parent or PlayerGui
for _, old in ipairs((parent or PlayerGui):GetChildren()) do
    if old.Name == "NeoelHub" and old ~= gui then old:Destroy() end
end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 430)
frame.Position = UDim2.new(0, 16, 0.5, -215)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -44, 0, 36)
title.BackgroundTransparency = 1
title.Text = "Neoel Hub"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = frame

local dash = Instance.new("TextButton")
dash.Size = UDim2.new(0, 36, 0, 36)
dash.Position = UDim2.new(1, -40, 0, 0)
dash.BackgroundTransparency = 1
dash.Text = "-"
dash.TextColor3 = Color3.fromRGB(255, 255, 255)
dash.Font = Enum.Font.GothamBold
dash.TextSize = 20
dash.Parent = frame

local icon = Instance.new("TextButton")
icon.Size = UDim2.new(0, 52, 0, 52)
icon.Position = UDim2.new(0, 16, 0.5, -26)
icon.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
icon.Text = "NH"
icon.TextColor3 = Color3.fromRGB(255, 255, 255)
icon.Font = Enum.Font.GothamBold
icon.Visible = false
icon.Parent = gui
Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)
dash.MouseButton1Click:Connect(function() frame.Visible = false icon.Visible = true end)
icon.MouseButton1Click:Connect(function() frame.Visible = true icon.Visible = false end)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 30)
status.Position = UDim2.new(0, 8, 0, 38)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(180, 255, 180)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextWrapped = true
status.Parent = frame
task.spawn(function()
    while Generation == State.Generation do
        status.Text = StatusText
        task.wait(0.5)
    end
end)

local y = 74
local function addToggle(name, key, onEnable)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 34)
    btn.Position = UDim2.new(0, 8, 0, y)
    y = y + 40
    btn.BackgroundColor3 = Color3.fromRGB(32, 32, 44)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Text = name .. ": OFF"
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(function()
        Settings[key] = not Settings[key]
        btn.Text = name .. ": " .. (Settings[key] and "ON" or "OFF")
        if Settings[key] and onEnable then task.spawn(onEnable) end
    end)
    return btn
end

addToggle("Auto Chop", "AutoChop", chopLoop)
addToggle("Mutation Only", "MutationOnly")
Settings.MutationOnly = true
addToggle("Auto Collect Fruit", "AutoCollect", collectLoop)
addToggle("Auto Train", "AutoTrain", function()
    while Settings.AutoTrain and Generation == State.Generation do
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                local n = string.lower(d.Name .. d.ActionText .. d.ObjectText)
                if string.find(n, "train", 1, true) or string.find(n, "bubble", 1, true) then
                    pcall(function() fireproximityprompt(d, d.HoldDuration) end)
                end
            end
        end
        task.wait(1)
    end
end)
addToggle("Equip Best Pets", "EquipBest", function()
    while Settings.EquipBest and Generation == State.Generation do
        fireRemote("EquipBestPets")
        task.wait(1.5)
    end
end)
addToggle("No Collision", "NoCollision", function()
    while Settings.NoCollision and Generation == State.Generation do
        local char = LocalPlayer.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
        task.wait(0.5)
    end
end)
addToggle("Anti-AFK", "AntiAFK", function()
    while Settings.AntiAFK and Generation == State.Generation do
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new(0, 0))
        end)
        task.wait(60)
    end
end)

local scanBtn = Instance.new("TextButton")
scanBtn.Size = UDim2.new(1, -16, 0, 34)
scanBtn.Position = UDim2.new(0, 8, 0, y)
scanBtn.BackgroundColor3 = Color3.fromRGB(40, 90, 40)
scanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
scanBtn.Font = Enum.Font.GothamBold
scanBtn.TextSize = 13
scanBtn.Text = "Scan Trees"
scanBtn.Parent = frame
Instance.new("UICorner", scanBtn).CornerRadius = UDim.new(0, 8)
scanBtn.MouseButton1Click:Connect(function()
    local trees = getTrees()
    local mutated = 0
    local best = nil
    for _, t in ipairs(trees) do
        if t.Best then mutated = mutated + 1 end
        if not best or t.Rank > best.Rank then best = t end
    end
    setStatus("Trees=" .. #trees .. " mutated=" .. mutated
        .. " best=" .. tostring(best and best.Best or "-")
        .. " " .. tostring(best and best.Zone or ""))
end)

setStatus("Status: ready, press Scan Trees")
