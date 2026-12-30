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
                remote.OnClientEvent:Connect(function(...)
                    local parts = {}
                    for i, a in ipairs({...}) do parts[i] = fmt(a) end
                    logs[#logs + 1] = "OnClientEvent " .. remote.Name .. "(" .. table.concat(parts, ", ") .. ")"
                end)
            end
        end
    end
    if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
                local parts = {}
                for i, a in ipairs({...}) do parts[i] = fmt(a) end
                logs[#logs + 1] = method .. " " .. self:GetFullName() .. "(" .. table.concat(parts, ", ") .. ")"
            end
            return oldNamecall(self, ...)
        end)
    end
end)
task.spawn(function()
    while gui.Parent do
        btn.Text = "Recording... Copy All (" .. tostring(#logs) .. ")"
        task.wait(0.5)
    end
end)
local chunkIndex = 0
local chunks = nil
btn.MouseButton1Click:Connect(function()
    if chunks and chunkIndex < #chunks then
        chunkIndex = chunkIndex + 1
        if type(setclipboard) == "function" then pcall(setclipboard, chunks[chunkIndex]) end
        btn.Text = "Copied part " .. tostring(chunkIndex) .. "/" .. tostring(#chunks)
        return
    end
    btn.Text = "Scanning..."
    local ok, dump = pcall(function()
        return deepScan() .. "\n== Remote Log ==\n" .. table.concat(logs, "\n")
    end)
    if not ok then
        btn.Text = "Scan error: " .. tostring(dump)
        return
    end
    chunks = {}
    for i = 1, #dump, 30000 do chunks[#chunks + 1] = string.sub(dump, i, i + 29999) end
    chunkIndex = 1
    local copied = false
    if type(setclipboard) == "function" then copied = pcall(setclipboard, chunks[1]) end
    if not copied and type(writefile) == "function" then
        copied = pcall(writefile, "neoel-recorder.txt", dump)
        btn.Text = copied and "Saved neoel-recorder.txt" or "Copy failed"
    else
        btn.Text = copied and ("Copied part 1/" .. tostring(#chunks)) or "Copy failed"
    end
end)
