-- Neoel Hub | Structure Scan
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local lines = {}
local function add(s) lines[#lines + 1] = s end
add("PlaceId=" .. tostring(game.PlaceId))
add("GameId=" .. tostring(game.GameId))

local function scan(root, label, maxDepth)
    add("== " .. label .. " ==")
    local function walk(obj, depth)
        if depth > maxDepth then return end
        for _, child in ipairs(obj:GetChildren()) do
            add(string.rep("  ", depth) .. child.Name .. " [" .. child.ClassName .. "]")
            if child:IsA("RemoteEvent") or child:IsA("RemoteFunction")
                or child:IsA("ProximityPrompt") or child:IsA("ClickDetector") then
                add(string.rep("  ", depth) .. "  ^ " .. child:GetFullName())
            end
            walk(child, depth + 1)
        end
    end
    walk(root, 0)
end

scan(Workspace, "Workspace", 3)
scan(ReplicatedStorage, "ReplicatedStorage", 3)
add("== PlayerGui text ==")
for _, d in ipairs(PlayerGui:GetDescendants()) do
    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
        add(d:GetFullName() .. " = " .. d.Text)
    end
end
add("== Character ==")
local char = LocalPlayer.Character
if char then
    for _, d in ipairs(char:GetChildren()) do
        add(d.Name .. " [" .. d.ClassName .. "]")
    end
end
add("== Backpack ==")
for _, d in ipairs(LocalPlayer.Backpack:GetChildren()) do
    add(d.Name .. " [" .. d.ClassName .. "]")
end

local dump = table.concat(lines, "\n")
if type(setclipboard) == "function" then pcall(setclipboard, dump) end
local gui = Instance.new("ScreenGui")
gui.Name = "NeoelScan"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local parent = nil
if type(gethui) == "function" then local ok, g = pcall(gethui); if ok then parent = g end end
gui.Parent = parent or PlayerGui
local label = Instance.new("TextLabel")
label.Size = UDim2.new(0, 320, 0, 60)
label.Position = UDim2.new(0, 16, 0, 16)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
label.TextColor3 = Color3.fromRGB(255, 255, 255)
label.Text = "Scan selesai: " .. tostring(#lines) .. " baris, ke-copy. Paste ke Muse."
label.TextWrapped = true
label.Font = Enum.Font.GothamBold
label.TextSize = 14
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 10)
task.delay(8, function() gui:Destroy() end)
