-- Neoel Hub | Deep Scan (remotes, prompts, attributes)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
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
add("== Attributes sample ==")
local seen = {}
for _, d in ipairs(Workspace:GetDescendants()) do
    pcall(function()
        for k, v in pairs(d:GetAttributes()) do
            local key = k .. "=" .. tostring(v)
            if not seen[key] then
                seen[key] = true
                add(d:GetFullName() .. " @" .. k .. " = " .. tostring(v))
            end
        end
    end)
end
add("== Tags ==")
for _, d in ipairs(Workspace:GetDescendants()) do
    for _, tag in ipairs(CollectionService:GetTags(d)) do
        add("#" .. tag .. " " .. d:GetFullName())
    end
end
add("== PlayerGui ==")
for _, d in ipairs(PlayerGui:GetDescendants()) do
    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
        add(d:GetFullName() .. " = " .. d.Text)
    end
end
local dump = table.concat(lines, "\n")
if type(setclipboard) == "function" then pcall(setclipboard, dump) end
local gui = Instance.new("ScreenGui")
gui.Name = "NeoelDeepScan"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local parent = nil
if type(gethui) == "function" then local ok, g = pcall(gethui); if ok then parent = g end end
gui.Parent = parent or PlayerGui
local label = Instance.new("TextLabel")
label.Size = UDim2.new(0, 340, 0, 60)
label.Position = UDim2.new(0, 16, 0, 16)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
label.TextColor3 = Color3.fromRGB(255, 255, 255)
label.Text = "Deep scan selesai: " .. tostring(#lines) .. " baris, ke-copy. Paste ke Muse."
label.TextWrapped = true
label.Font = Enum.Font.GothamBold
label.TextSize = 14
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 10)
task.delay(8, function() gui:Destroy() end)
