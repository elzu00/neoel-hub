-- Neoel Hub | Spear and Hatch Auto Perfect
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local State = getgenv().NEOEL_SPEAR or {}
getgenv().NEOEL_SPEAR = State
State.Generation = (State.Generation or 0) + 1
local Generation = State.Generation
local Enabled = false
local Threshold = 98

local gui = Instance.new("ScreenGui")
gui.Name = "NeoelSpearPerfect"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local parent = nil
if type(gethui) == "function" then local ok,g = pcall(gethui); if ok then parent = g end end
gui.Parent = parent or PlayerGui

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

local function tapCenter()
    local camera = workspace.CurrentCamera
    local size = camera and camera.ViewportSize or Vector2.new(800,600)
    local x, y = size.X/2, size.Y/2
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(0.05)
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
end

local function readPercent()
    local best = nil
    for _, descendant in ipairs(PlayerGui:GetDescendants()) do
        if descendant:IsA("TextLabel") or descendant:IsA("TextButton") then
            local n = string.match(descendant.Text or "", "(%d+)%%")
            if n then
                local value = tonumber(n)
                if value and value <= 100 and (not best or value > best) then best = value end
            end
        end
        -- Cadangan: bar pengisi dengan Scale Y/X mendekati penuh.
        if descendant:IsA("Frame") and descendant.Visible then
            local name = string.lower(descendant.Name)
            if string.find(name, "fill", 1, true) or string.find(name, "bar", 1, true)
                or string.find(name, "power", 1, true) then
                local scale = math.max(descendant.Size.Y.Scale, descendant.Size.X.Scale)
                if scale > 0.5 and scale <= 1 then
                    local value = math.floor(scale * 100)
                    if not best or value > best then best = value end
                end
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
            while Enabled and Generation == State.Generation do
                local percent = readPercent()
                if percent and percent >= Threshold and os.clock() - lastTap > 1 then
                    lastTap = os.clock()
                    tapCenter()
                end
                task.wait(0.03)
            end
        end)
    end
end)
