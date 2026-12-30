-- Neoel Hub | Spear and Hatch Auto Perfect
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Env = {}
pcall(function() Env = getgenv() end)
local State = Env.NEOEL_SPEAR or {}
Env.NEOEL_SPEAR = State
State.Generation = (State.Generation or 0) + 1
local Generation = State.Generation
local Enabled = false
local Threshold = 99

local gui = Instance.new("ScreenGui")
gui.Name = "NeoelSpearPerfect"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local parent = nil
if type(gethui) == "function" then local ok,g = pcall(gethui); if ok then parent = g end end
gui.Parent = parent or PlayerGui
for _, old in ipairs((parent or PlayerGui):GetChildren()) do
    if old.Name == "NeoelSpearPerfect" and old ~= gui then old:Destroy() end
end

local button = Instance.new("TextButton")
button.Size = UDim2.new(0, 170, 0, 44)
button.Position = UDim2.new(0, 16, 0.5, -22)
button.BackgroundColor3 = Color3.fromRGB(20,20,28)
button.TextColor3 = Color3.fromRGB(255,255,255)
button.Text = "Auto Perfect: OFF"
button.TextSize = 15
button.Font = Enum.Font.GothamBold
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(0,10)

local dash = Instance.new("TextButton")
dash.Size = UDim2.new(0, 36, 0, 44)
dash.Position = UDim2.new(0, 190, 0.5, -22)
dash.BackgroundColor3 = Color3.fromRGB(20,20,28)
dash.TextColor3 = Color3.fromRGB(255,255,255)
dash.Text = "-"
dash.TextSize = 18
dash.Font = Enum.Font.GothamBold
dash.Parent = gui
Instance.new("UICorner", dash).CornerRadius = UDim.new(0,10)

local icon = Instance.new("TextButton")
icon.Size = UDim2.new(0, 52, 0, 52)
icon.Position = UDim2.new(0, 16, 0.5, -26)
icon.BackgroundColor3 = Color3.fromRGB(20,20,28)
icon.Text = "AP"
icon.TextSize = 24
icon.Visible = false
icon.Parent = gui
Instance.new("UICorner", icon).CornerRadius = UDim.new(1,0)

dash.MouseButton1Click:Connect(function()
    button.Visible = false
    dash.Visible = false
    icon.Visible = true
end)
icon.MouseButton1Click:Connect(function()
    button.Visible = true
    dash.Visible = true
    icon.Visible = false
end)

local function tapCenter()
    local camera = workspace.CurrentCamera
    local size = camera and camera.ViewportSize or Vector2.new(800,600)
    local x, y = size.X/2, size.Y/2
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(0.05)
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
    pcall(function() VirtualInputManager:SendTouchEvent(0, 0, x, y) end)
end

local function readPercent()
    local best = nil
    for _, descendant in ipairs(PlayerGui:GetDescendants()) do
        if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and descendant.Visible
            and not descendant:IsDescendantOf(gui) then
            local n = string.match(descendant.Text or "", "(%d+)%%")
            if n then
                local value = tonumber(n)
                if value and value <= 100 and (not best or value > best) then best = value end
            end
        end
    end
    return best
end

button.MouseButton1Click:Connect(function()
    Enabled = not Enabled
    button.Text = "Auto Perfect: " .. (Enabled and "ON" or "OFF")
    if Enabled then
        task.spawn(function()
            local lastTap = 0
            local prev = nil
            while Enabled and Generation == State.Generation do
                local percent = readPercent()
                button.Text = "Auto Perfect: ON " .. tostring(percent or "-") .. "%" 
                if percent and prev and prev >= 85 and prev < 99 and percent >= Threshold and os.clock() - lastTap > 1 then
                    lastTap = os.clock()
                    tapCenter()
                end
                prev = percent
                task.wait()
            end
        end)
    end
end)
