-- Neoel Hub | Chop a Tree and Grow an Egg (from recorder 2026-12-31)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("EggGame"):WaitForChild("Remotes")
local Settings = {AutoChop=false, MutationOnly=true, AutoCollect=false, EquipBest=false, AntiAFK=false, NoCollision=false, AutoHop=false, HoverCarry=false, AutoTrain=false, AutoBubble=false, MinGiant=1000, MaxChop=40, Target="Any", Zone="Auto"}
local Rank = {Shiny=1,Wet=2,Bloom=3,Electric=4,Chocolate=5,Gold=6,Toxic=7,["Candy Cane"]=8,Diamond=9,Rainbow=10,Volcanic=11,["Dark Matter"]=12,Frozen=13,Void=14,Astral=15,Nebula=16,Divine=17,Jolly=18,Glitched=19,Aurora=20,Sugarplum=21,Gingerbread=22}


local Library=loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua"))()
local Window=Library:CreateWindow({Title="Neoel Hub",Footer="Chop a Tree and Grow an Egg",Icon=90414991684071,NotifySide="Right",ShowCustomCursor=false,AutoShow=true})
Library:SetWatermark("Neoel Hub | Chop a Tree and Grow an Egg")
local function notify(t) pcall(function() Library:Notify(tostring(t),3) end) end
local function parse(obj)
    local mut=obj:GetAttribute("Mutation"); local list={}; local best=nil; local rank=0
    if mut and mut~="Normal" and mut~="" then
        for part in string.gmatch(mut,"[^+]+") do part=string.gsub(part,"^%s*(.-)%s*$","%1"); list[#list+1]=part; local r=Rank[part] or 0; if r>rank then rank=r; best=part end end
    end
    local giant=obj:GetAttribute("Giant") or obj:GetAttribute("EggGiant") or 0
    if giant>=Settings.MinGiant and giant>0 then list[#list+1]="Giant "..tostring(giant).."%"; if giant>=1000 then list[#list+1]="Giant 1000%" end; if rank<13 then rank=13; best="Giant "..tostring(giant).."%" end end
    return list,best,rank,giant
end
local function getTrees()
    local out={}; local zones=Workspace:FindFirstChild("Lobby") and Workspace.Lobby:FindFirstChild("TreeZones")
    if not zones then return out end
    for _,zone in ipairs(zones:GetChildren()) do if Settings.Zone=="Auto" or zone.Name==Settings.Zone then
        local trees=zone:FindFirstChild("Trees")
        if trees then for _,tree in ipairs(trees:GetChildren()) do
            if tree:IsA("Model") then local list,best,rank,giant=parse(tree); out[#out+1]={Model=tree,Zone=zone.Name,Mutations=list,Best=best,Rank=rank,Giant=giant} end
        end end
    end end
    return out
end
local function root() local c=LocalPlayer.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function moveBeside(model)
    local r=root(); if not r then return end
    local part=model:FindFirstChild("Hitbox") or model:FindFirstChildWhichIsA("BasePart",true)
    if part then r.CFrame=part.CFrame*CFrame.new(0,3,4); r.AssemblyLinearVelocity=Vector3.zero end
end
local function chopLoop()
    while Settings.AutoChop do
        local trees=getTrees(); table.sort(trees,function(a,b) return a.Rank>b.Rank end)
        local target=nil
        for _,t in ipairs(trees) do
            local ok = (not Settings.MutationOnly or t.Rank>0)
            if Settings.Target~="Any" then ok=false; for _,m in ipairs(t.Mutations) do if m==Settings.Target then ok=true end end end
            if ok then target=t; break end
        end
        if target then
            notify("Chop "..target.Zone.." "..(target.Best or "Plain"))
            moveBeside(target.Model); task.wait(0.3)
            local start=os.clock()
            while Settings.AutoChop and target.Model.Parent and os.clock()-start<Settings.MaxChop do
                pcall(function() Remotes.TreeChop:FireServer(target.Model) end)
                task.wait(0.35)
            end
        else notify("Chop no target trees="..tostring(#trees)); task.wait(1) end
    end
end
local function collectLoop()
    while Settings.AutoCollect do
        local gf=Workspace:FindFirstChild("GroundFruits")
        if gf then for _,fruit in ipairs(gf:GetChildren()) do
            if not Settings.AutoCollect then break end
            moveBeside(fruit); task.wait(0.3)
            for _,d in ipairs(fruit:GetDescendants()) do if d:IsA("ProximityPrompt") then pcall(function() fireproximityprompt(d,d.HoldDuration) end) end end
            task.wait(0.5)
        end end
        task.wait(1)
    end
end
nextPage="Farm"; 

local Home=Window:AddTab("Home","home")
local Farm=Window:AddTab("Farm",104203120429693)
local Training=Window:AddTab("Training",90325747044218)
local Server=Window:AddTab("Server",71070303277624)
local Filter=Window:AddTab("Filter",85071566120018)
local SettingsTab=Window:AddTab("Settings","settings")
local HomeLeft=Home:AddLeftGroupbox("Neoel Hub")
HomeLeft:AddButton({Text="Scan Trees",Func=function() local trees=getTrees(); local mutated=0; local best=nil; local rank=0; for _,t in ipairs(trees) do if t.Rank>0 then mutated=mutated+1 end; if t.Rank>rank then rank=t.Rank; best=t end end; notify("Trees="..tostring(#trees).." mutated="..tostring(mutated).." best="..(best and (best.Best.." "..best.Zone) or "none")) end})
local HomeRight=Home:AddRightGroupbox("Player")
HomeRight:AddToggle("AntiAFK",{Text="Anti-AFK",Default=false,Callback=function(on) Settings.AntiAFK=on; if on then task.spawn(function() local vu=game:GetService("VirtualUser"); while Settings.AntiAFK do pcall(function() vu:CaptureController(); vu:ClickButton2(Vector2.new()) end); task.wait(60) end end) end end})
local FarmLeft=Farm:AddLeftGroupbox("Farm")
FarmLeft:AddToggle("AutoChop",{Text="Auto Chop",Default=false,Callback=function(on) Settings.AutoChop=on; if on then task.spawn(chopLoop) end end})
FarmLeft:AddToggle("MutationOnly",{Text="Mutation Only",Default=true,Callback=function(on) Settings.MutationOnly=on end})
FarmLeft:AddToggle("AutoCollect",{Text="Auto Collect Fruit",Default=false,Callback=function(on) Settings.AutoCollect=on; if on then task.spawn(collectLoop) end end})
local FarmRight=Farm:AddRightGroupbox("Pets and Movement")
FarmRight:AddToggle("EquipBest",{Text="Equip Best Pets",Default=false,Callback=function(on) Settings.EquipBest=on; if on then task.spawn(function() while Settings.EquipBest do pcall(function() Remotes.EquipBestPets:FireServer() end); task.wait(1.5) end end) end end})
FarmRight:AddToggle("HoverCarry",{Text="Hover Carry",Default=false,Callback=function(on) Settings.HoverCarry=on; if on then task.spawn(function() local r0=root(); local holdY=r0 and (r0.Position.Y+6) or 0; while Settings.HoverCarry do local r=root(); if r then local cf=r.CFrame; r.CFrame=CFrame.new(cf.Position.X,holdY,cf.Position.Z)*cf.Rotation; r.AssemblyLinearVelocity=Vector3.zero end; task.wait(0.1) end end) end end})
FarmRight:AddToggle("NoCollision",{Text="No Collision",Default=false,Callback=function(on) Settings.NoCollision=on; if on then task.spawn(function() while Settings.NoCollision do local c=LocalPlayer.Character; if c then for _,d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then d.CanCollide=false end end end; task.wait(0.5) end end) end end})
local bubbleId=0
Remotes.TrainPop.OnClientEvent:Connect(function(a,b) if a=="Show" and type(b)=="number" then bubbleId=b; if Settings.AutoBubble then pcall(function() Remotes.TrainPop:FireServer(b) end) end end end)
local TrainLeft=Training:AddLeftGroupbox("Training")
TrainLeft:AddToggle("AutoTrain",{Text="Auto Training",Default=false,Callback=function(on) Settings.AutoTrain=on; if on then task.spawn(function() while Settings.AutoTrain do pcall(function() Remotes.BatSwing:FireServer() end); task.wait(0.35) end end) end end})
TrainLeft:AddToggle("AutoBubble",{Text="Auto Bubble",Default=false,Callback=function(on) Settings.AutoBubble=on; if on and bubbleId>0 then pcall(function() Remotes.TrainPop:FireServer(bubbleId) end) end end})
local ServerLeft=Server:AddLeftGroupbox("Server")
ServerLeft:AddToggle("AutoHop",{Text="Auto Server Hop",Default=false,Callback=function(on) Settings.AutoHop=on; if on then task.spawn(function() local empty=0; while Settings.AutoHop do local trees=getTrees(); local found=false; for _,t in ipairs(trees) do if t.Rank>0 then found=true end end; if found then empty=0 else empty=empty+1 end; if empty>=3 then notify("Hop server"); pcall(function() local q=queue_on_teleport or (syn and syn.queue_on_teleport); if q then q('loadstring(game:HttpGet("https://raw.githubusercontent.com/elzu00/neoel-hub/main/neoel.lua"))()') end end); pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId,LocalPlayer) end); break end; task.wait(5) end end) end end})
local FilterLeft=Filter:AddLeftGroupbox("Filter")
FilterLeft:AddDropdown("Target",{Values={"Any","Shiny","Wet","Bloom","Electric","Chocolate","Gold","Toxic","Candy Cane","Diamond","Rainbow","Volcanic","Dark Matter","Frozen","Void","Astral","Nebula","Divine","Jolly","Glitched","Aurora","Sugarplum","Gingerbread","Giant 1000%"},Default="Any",Text="Target",Callback=function(v) Settings.Target=v end})
FilterLeft:AddDropdown("Zone",{Values={"Auto","Zone1","Zone2","Zone3","Zone4","Zone5","Zone6","Zone7","Zone8","Zone9","Zone10","Zone11","Zone12","Zone13","Zone14","Zone15","Zone16","Zone17","Zone18","Zone19","Zone20","Zone21","Zone22","Zone23","Zone24","Zone25","Zone26","Zone27","Zone28","Zone29"},Default="Auto",Text="Zone",Callback=function(v) Settings.Zone=v end})
local SetLeft=SettingsTab:AddLeftGroupbox("Settings")
SetLeft:AddLabel("Menu key: RightShift")
SetLeft:AddToggle("Watermark",{Text="Watermark",Default=true,Callback=function(on) Library:SetWatermarkVisibility(on) end})
local SetRight=SettingsTab:AddRightGroupbox("Credits")
SetRight:AddLabel("Neoel Hub")

local logoGui=Instance.new("ScreenGui"); logoGui.Name="NeoelLogo"; logoGui.ResetOnSpawn=false; logoGui.DisplayOrder=998; logoGui.Parent=PlayerGui
local logoBtn=Instance.new("ImageButton"); logoBtn.Size=UDim2.new(0,56,0,56); logoBtn.Position=UDim2.new(0,16,0.5,-28); logoBtn.BackgroundColor3=Color3.fromRGB(24,5,8); logoBtn.Image="rbxassetid://90414991684071"; logoBtn.ImageColor3=Color3.fromRGB(180,10,25); logoBtn.Parent=logoGui
Instance.new("UICorner",logoBtn).CornerRadius=UDim.new(0,14); local lglow=Instance.new("UIStroke",logoBtn); lglow.Color=Color3.fromRGB(160,0,20); lglow.Thickness=3; lglow.Transparency=0.15
local dragging=false; local dragMoved=false; local dragStart=nil; local btnStart=nil
logoBtn.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=true; dragMoved=false; dragStart=i.Position; btnStart=logoBtn.Position end end)
game:GetService("UserInputService").InputChanged:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then local d=i.Position-dragStart; if d.Magnitude>8 then dragMoved=true end; logoBtn.Position=UDim2.new(btnStart.X.Scale,btnStart.X.Offset+d.X,btnStart.Y.Scale,btnStart.Y.Offset+d.Y) end end)
game:GetService("UserInputService").InputEnded:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1) then dragging=false; if not dragMoved then pcall(function() Library:Toggle() end) end end end)
notify("ready, press Scan Trees")
