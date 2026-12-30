-- Neoel Hub | Recorder Chop: UI first, then hooks
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local logs = {}
local gui = Instance.new("ScreenGui")
gui.Name = "NeoelRecorder"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = PlayerGui
local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 240, 0, 44)
btn.Position = UDim2.new(0, 16, 0, 16)
btn.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Text = "Recording... Copy All (0)"
btn.Font = Enum.Font.GothamBold
btn.TextSize = 14
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
local function fmt(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "table" and depth < 3 then
        local parts = {}
        for k, val in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. fmt(val, depth + 1) end
        return "{" .. table.concat(parts, ", ") .. "}"
    elseif t == "Instance" then
        return v:GetFullName()
    else
        return tostring(v)
    end
end
local function deepScan()
    local lines = {}
    local function add(s) lines[#lines + 1] = s end
    add("PlaceId=" .. tostring(game.PlaceId))
    add("== Remotes ==")
    for _, root in ipairs({ReplicatedStorage, Workspace}) do
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
                add(d.ClassName .. " " .. d:GetFullName())
            end
        end
    end
    add("== Prompts ==")
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            add(d:GetFullName() .. " action=" .. d.ActionText .. " object=" .. d.ObjectText .. " hold=" .. tostring(d.HoldDuration))
        elseif d:IsA("ClickDetector") then
            add("ClickDetector " .. d:GetFullName())
        end
    end
    add("== Attributes ==")
    local seen = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        pcall(function()
            for k, v in pairs(d:GetAttributes()) do
                local key = k .. "=" .. tostring(v)
                if not seen[key] then seen[key] = true add(d:GetFullName() .. " @" .. k .. " = " .. tostring(v)) end
            end
        end)
    end
    add("== Tags ==")
    for _, d in ipairs(Workspace:GetDescendants()) do
        for _, tag in ipairs(CollectionService:GetTags(d)) do add("#" .. tag .. " " .. d:GetFullName()) end
    end
    add("== PlayerGui ==")
    for _, d in ipairs(PlayerGui:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then add(d:GetFullName() .. " = " .. d.Text) end
    end
    return table.concat(lines, "\n")
end
pcall(function()
    local egg = ReplicatedStorage:FindFirstChild("EggGame")
    local remotes = egg and egg:FindFirstChild("Remotes")
    if remotes then
        for _, remote in ipairs(remotes:GetChildren()) do
            if remote:IsA("RemoteEvent") then
                local old = remote.FireServer
                remote.FireServer = function(self, ...)
                    local parts = {}
                    for i, a in ipairs({...}) do parts[i] = fmt(a) end
                    logs[#logs + 1] = "FireServer " .. remote.Name .. "(" .. table.concat(parts, ", ") .. ")"
                    return old(self, ...)
                end
                remote.OnClientEvent:Connect(function(...)
                    local parts = {}
                    for i, a in ipairs({...}) do parts[i] = fmt(a) end
                    logs[#logs + 1] = "OnClientEvent " .. remote.Name .. "(" .. table.concat(parts, ", ") .. ")"
                end)
            elseif remote:IsA("RemoteFunction") then
                local old = remote.InvokeServer
                remote.InvokeServer = function(self, ...)
                    local parts = {}
                    for i, a in ipairs({...}) do parts[i] = fmt(a) end
                    logs[#logs + 1] = "InvokeServer " .. remote.Name .. "(" .. table.concat(parts, ", ") .. ")"
                    local result = old(self, ...)
                    logs[#logs + 1] = "InvokeResult " .. remote.Name .. " = " .. fmt(result)
                    return result
                end
            end
        end
    end
end)
task.spawn(function()
    while gui.Parent do
        btn.Text = "Recording... Copy All (" .. tostring(#logs) .. ")"
        task.wait(0.5)
    end
end)
btn.MouseButton1Click:Connect(function()
    btn.Text = "Scanning..."
    local ok, dump = pcall(function()
        return deepScan() .. "\n== Remote Log ==\n" .. table.concat(logs, "\n")
    end)
    if not ok then
        btn.Text = "Scan error: " .. tostring(dump)
        return
    end
    local copied = false
    if type(setclipboard) == "function" then copied = pcall(setclipboard, dump) end
    if not copied and type(writefile) == "function" then
        copied = pcall(writefile, "neoel-recorder.txt", dump)
        btn.Text = copied and "Saved neoel-recorder.txt" or "Copy failed"
    else
        btn.Text = copied and ("Copied " .. tostring(#logs) .. " logs, paste to Muse") or "Copy failed"
    end
end)
