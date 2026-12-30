-- Neoel Hub | Remote Spy (log remote calls + arguments)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local logs = {}
local function fmt(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "table" and depth < 3 then
        local parts = {}
        for k, val in pairs(v) do
            parts[#parts + 1] = tostring(k) .. "=" .. fmt(val, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    elseif t == "Instance" then
        return v:GetFullName()
    else
        return tostring(v)
    end
end
local egg = ReplicatedStorage:WaitForChild("EggGame")
local remotes = egg:WaitForChild("Remotes")
for _, remote in ipairs(remotes:GetChildren()) do
    if remote:IsA("RemoteEvent") then
        local old = remote.FireServer
        remote.FireServer = function(self, ...)
            local args = {...}
            local parts = {}
            for i, a in ipairs(args) do parts[i] = fmt(a) end
            logs[#logs + 1] = "FireServer " .. remote.Name .. "(" .. table.concat(parts, ", ") .. ")"
            return old(self, ...)
        end
        remote.OnClientEvent:Connect(function(...)
            local args = {...}
            local parts = {}
            for i, a in ipairs(args) do parts[i] = fmt(a) end
            logs[#logs + 1] = "OnClientEvent " .. remote.Name .. "(" .. table.concat(parts, ", ") .. ")"
        end)
    elseif remote:IsA("RemoteFunction") then
        local old = remote.InvokeServer
        remote.InvokeServer = function(self, ...)
            local args = {...}
            local parts = {}
            for i, a in ipairs(args) do parts[i] = fmt(a) end
            logs[#logs + 1] = "InvokeServer " .. remote.Name .. "(" .. table.concat(parts, ", ") .. ")"
            local result = old(self, ...)
            logs[#logs + 1] = "InvokeResult " .. remote.Name .. " = " .. fmt(result)
            return result
        end
    end
end
local gui = Instance.new("ScreenGui")
gui.Name = "NeoelRemoteSpy"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local parent = nil
if type(gethui) == "function" then local ok, g = pcall(gethui); if ok then parent = g end end
gui.Parent = parent or PlayerGui
local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 220, 0, 44)
btn.Position = UDim2.new(0, 16, 0, 16)
btn.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Text = "Copy Remote Log (0)"
btn.Font = Enum.Font.GothamBold
btn.TextSize = 14
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
task.spawn(function()
    while gui.Parent do
        btn.Text = "Copy Remote Log (" .. tostring(#logs) .. ")"
        task.wait(0.5)
    end
end)
btn.MouseButton1Click:Connect(function()
    if type(setclipboard) == "function" then
        pcall(setclipboard, table.concat(logs, "\n"))
    end
    btn.Text = "Copied " .. tostring(#logs) .. " lines"
end)
