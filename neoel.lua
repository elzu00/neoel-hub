-- Neoel Hub | Chop a Tree and Grow an Egg (from recorder 2026-12-31)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("EggGame"):WaitForChild("Remotes")
local Settings = {AutoChop=false, MutationOnly=true, AutoCollect=false, EquipBest=false, AntiAFK=false, NoCollision=false, AutoHop=false, HoverCarry=false, AutoTrain=false, AutoBubble=false, MinGiant=1000, MaxChop=40, Target="Any", Zone="Auto"}
local Rank = {Shiny=1,Wet=2,Bloom=3,Electric=4,Chocolate=5,Gold=6,Toxic=7,["Candy Cane"]=8,Diamond=9,Rainbow=10,Volcanic=11,["Dark Matter"]=12,Frozen=13,Void=14,Astral=15,Nebula=16,Divine=17,Jolly=18,Glitched=19,Aurora=20,Sugarplum=21,Gingerbread=22}

local WindUI
local ok,lib=pcall(function() return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))() end)
if ok and lib then WindUI=lib else WindUI=loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))() end
local Window=WindUI:CreateWindow({Title="Neoel Hub",Icon="rbxassetid://90414991684071",Author="neoel",Folder="NeoelHub",Size=UDim2.fromOffset(560,420),Theme="Dark",SideBarWidth=170,HasOutline=true,HideSearchBar=true,OpenButton={Title="Neoel Hub",Icon="rbxassetid://90414991684071",CornerRadius=UDim.new(1,0),StrokeThickness=2,Enabled=true,Draggable=true,OnlyMobile=false,Color=ColorSequence.new(Color3.fromRGB(160,20,35),Color3.fromRGB(24,5,8))}})
local function notify(t) pcall(function() WindUI:Notify({Title="Neoel Hub",Content=tostring(t),Duration=3}) end) end
local function parse(obj)
    local mut=obj:GetAttribute("Mutation"); local list={}; local best=nil; local rank=0
    if mut and mut~="Normal" and mut~="" then
        for part in string.gmatch(mut,"[^+]+") do part=string.gsub(part,"^%s*(.-)%s*$","%1"); list[#list+1]=part; local r=Rank[part] or 0; if r>rank then rank=r; best=part end end
    end
    local giant=obj:GetAttribute("Giant") or obj:GetAttribute("EggGiant") or 0
    if giant>=Settings.MinGiant and giant>0 then list[#list+1]="Giant "..tostring(giant).."%"; if rank<13 then rank=13; best="Giant "..tostring(giant).."%" end end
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
local Home=Window:Tab({Title="Home",Icon="home"})
local Farm=Window:Tab({Title="Farm",Icon="tree-pine"})
local Training=Window:Tab({Title="Training",Icon="dumbbell"})
local Server=Window:Tab({Title="Server",Icon="globe"})
local Filter=Window:Tab({Title="Filter",Icon="target"})
Home:Paragraph({Title="Neoel Hub",Desc="Chop a Tree and Grow an Egg"})
Home:Button({Title="Scan Trees",Callback=function() local trees=getTrees(); local mutated=0; local best=nil; local rank=0; for _,t in ipairs(trees) do if t.Rank>0 then mutated=mutated+1 end; if t.Rank>rank then rank=t.Rank; best=t end end; notify("Trees="..tostring(#trees).." mutated="..tostring(mutated).." best="..(best and (best.Best.." "..best.Zone) or "none")) end})
Home:Toggle({Title="Anti-AFK",Value=false,Callback=function(on) Settings.AntiAFK=on; if on then task.spawn(function() local vu=game:GetService("VirtualUser"); while Settings.AntiAFK do pcall(function() vu:CaptureController(); vu:ClickButton2(Vector2.new()) end); task.wait(60) end end) end end})
Farm:Toggle({Title="Auto Chop",Value=false,Callback=function(on) Settings.AutoChop=on; if on then task.spawn(chopLoop) end end})
Farm:Toggle({Title="Mutation Only",Value=true,Callback=function(on) Settings.MutationOnly=on end})
Farm:Toggle({Title="Auto Collect Fruit",Value=false,Callback=function(on) Settings.AutoCollect=on; if on then task.spawn(collectLoop) end end})
Farm:Toggle({Title="Equip Best Pets",Value=false,Callback=function(on) Settings.EquipBest=on; if on then task.spawn(function() while Settings.EquipBest do pcall(function() Remotes.EquipBestPets:FireServer() end); task.wait(1.5) end end) end end})
Farm:Toggle({Title="Hover Carry",Value=false,Callback=function(on) Settings.HoverCarry=on; if on then task.spawn(function() while Settings.HoverCarry do local r=root(); if r then r.CFrame=r.CFrame*CFrame.new(0,2,0) end; task.wait(0.5) end end) end end})
Farm:Toggle({Title="No Collision",Value=false,Callback=function(on) Settings.NoCollision=on; if on then task.spawn(function() while Settings.NoCollision do local c=LocalPlayer.Character; if c then for _,d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then d.CanCollide=false end end end; task.wait(0.5) end end) end end})
local bubbleId=0
Remotes.TrainPop.OnClientEvent:Connect(function(a,b) if a=="Show" and type(b)=="number" then bubbleId=b; if Settings.AutoBubble then pcall(function() Remotes.TrainPop:FireServer(b) end) end end end)
Training:Toggle({Title="Auto Training",Value=false,Callback=function(on) Settings.AutoTrain=on; if on then task.spawn(function() while Settings.AutoTrain do pcall(function() Remotes.BatSwing:FireServer() end); task.wait(0.35) end end) end end})
Training:Toggle({Title="Auto Bubble",Value=false,Callback=function(on) Settings.AutoBubble=on; if on and bubbleId>0 then pcall(function() Remotes.TrainPop:FireServer(bubbleId) end) end end})
Server:Toggle({Title="Auto Server Hop",Value=false,Callback=function(on) Settings.AutoHop=on; if on then task.spawn(function() local empty=0; while Settings.AutoHop do local trees=getTrees(); local found=false; for _,t in ipairs(trees) do if t.Rank>0 then found=true end end; if found then empty=0 else empty=empty+1 end; if empty>=3 then notify("Hop server"); pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId,LocalPlayer) end); break end; task.wait(5) end end) end end})
Filter:Dropdown({Title="Target",Values={"Any","Shiny","Wet","Bloom","Electric","Chocolate","Gold","Toxic","Candy Cane","Diamond","Rainbow","Volcanic","Dark Matter","Frozen","Void","Astral","Nebula","Divine","Jolly","Glitched","Aurora","Sugarplum","Gingerbread"},Value="Any",Callback=function(v) Settings.Target=v end})
Filter:Dropdown({Title="Zone",Values={"Auto","Zone1","Zone2","Zone3","Zone4","Zone5","Zone6","Zone7","Zone8","Zone9","Zone10","Zone11","Zone12","Zone13","Zone14","Zone15","Zone16","Zone17","Zone18","Zone19","Zone20","Zone21","Zone22","Zone23","Zone24","Zone25","Zone26","Zone27","Zone28","Zone29"},Value="Auto",Callback=function(v) Settings.Zone=v end})
notify("ready, press Scan Trees")
