-- Neoel Hub | Chop a Tree and Grow an Egg (from recorder 2026-12-31)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("EggGame"):WaitForChild("Remotes")
local Settings = {AutoChop=false, MutationOnly=true, AutoCollect=false, EquipBest=false, AntiAFK=false, NoCollision=false, AutoHop=false, HoverCarry=false, AutoTrain=false, AutoBubble=false, MinGiant=1000, MaxChop=40, Target="Any", Zone="Auto"}
local Rank = {Shiny=1,Wet=2,Bloom=3,Electric=4,Chocolate=5,Gold=6,Toxic=7,["Candy Cane"]=8,Diamond=9,Rainbow=10,Volcanic=11,["Dark Matter"]=12,Frozen=13,Void=14,Astral=15,Nebula=16,Divine=17,Jolly=18,Glitched=19,Aurora=20,Sugarplum=21,Gingerbread=22}
local gui = Instance.new("ScreenGui"); gui.Name="NeoelHub"; gui.ResetOnSpawn=false; gui.DisplayOrder=999; gui.Parent=PlayerGui
local frame = Instance.new("Frame"); frame.Size=UDim2.new(0,420,0,420); frame.Position=UDim2.new(0,16,0.5,-210); frame.BackgroundColor3=Color3.fromRGB(24,5,8); frame.Parent=gui
Instance.new("UICorner",frame).CornerRadius=UDim.new(0,12); local glow=Instance.new("UIStroke",frame); glow.Color=Color3.fromRGB(255,40,50); glow.Thickness=2; glow.Transparency=0.35
local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-44,0,36); title.BackgroundTransparency=1; title.Text="Neoel Hub"; title.TextColor3=Color3.new(1,1,1); title.Font=Enum.Font.GothamBold; title.TextSize=18; title.Parent=frame
local dash=Instance.new("TextButton"); dash.Size=UDim2.new(0,36,0,36); dash.Position=UDim2.new(1,-40,0,0); dash.BackgroundTransparency=1; dash.Text="-"; dash.TextColor3=Color3.new(1,1,1); dash.Font=Enum.Font.GothamBold; dash.TextSize=20; dash.Parent=frame
local icon=Instance.new("ImageButton"); icon.Size=UDim2.new(0,52,0,52); icon.Position=UDim2.new(0,16,0.5,-26); icon.BackgroundColor3=Color3.fromRGB(24,5,8); icon.Image="rbxassetid://90414991684071"; icon.Visible=false; icon.Parent=gui
Instance.new("UICorner",icon).CornerRadius=UDim.new(1,0); local iglow=Instance.new("UIStroke",icon); iglow.Color=Color3.fromRGB(255,40,50); iglow.Thickness=2; iglow.Transparency=0.35
dash.MouseButton1Click:Connect(function() frame.Visible=false; icon.Visible=true end)
icon.MouseButton1Click:Connect(function() frame.Visible=true; icon.Visible=false end)

local UIS=game:GetService("UserInputService")
local function drag(obj)
 local dragging=false; local startPos; local startObj
 obj.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=true; startPos=i.Position; startObj=obj.Position end end)
 UIS.InputChanged:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then local d=i.Position-startPos; obj.Position=UDim2.new(startObj.X.Scale,startObj.X.Offset+d.X,startObj.Y.Scale,startObj.Y.Offset+d.Y) end end)
 UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end end)
end
title.Active=true; drag(title); drag(icon)
local status=Instance.new("TextLabel"); status.Size=UDim2.new(1,-16,0,40); status.Position=UDim2.new(0,8,0,36); status.BackgroundTransparency=1; status.Text="Status: ready"; status.TextColor3=Color3.fromRGB(255,90,90); status.Font=Enum.Font.Gotham; status.TextSize=13; status.TextWrapped=true; status.Parent=frame
local function setStatus(s) status.Text="Status: "..s end
local scroll=Instance.new("ScrollingFrame"); scroll.Size=UDim2.new(1,-110,1,-84); scroll.Position=UDim2.new(0,110,0,84); scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.ScrollBarThickness=6; scroll.CanvasSize=UDim2.new(0,0,0,700); scroll.Parent=frame

local tabs={"⌂","🌲","🏋","🌐","🎯"}
for i,name in ipairs(tabs) do local t=Instance.new("TextButton"); t.Size=UDim2.new(0,102,0,36); t.Position=UDim2.new(0,4,0,84+(i-1)*42); t.BackgroundColor3=i==2 and Color3.fromRGB(34,7,11) or Color3.fromRGB(20,8,11); t.TextColor3=Color3.new(1,1,1); t.Font=Enum.Font.GothamBold; t.TextSize=22; t.ZIndex=10; t.Text=name; t.Parent=frame; Instance.new("UICorner",t).CornerRadius=UDim.new(0,8); t.MouseButton1Click:Connect(function() local pages={"Home","Farm","Training","Server","Filter"}; curPage=pages[i]; local yy=0; for _,b in ipairs(pageBtns) do if b:GetAttribute("Page")==curPage then b.Visible=true; b.Position=UDim2.new(0,8,0,yy); yy=yy+42 else b.Visible=false end end; setStatus(curPage) end) end
local y=0; local pageBtns={}; local curPage="Farm"
local nextPage="Farm"
local function toggle(name,key,fn)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-16,0,36); b.Position=UDim2.new(0,8,0,y); y=y+42
    b.BackgroundColor3=Color3.fromRGB(20,8,11); b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.GothamBold; b.TextSize=14
    b.Text=name..": "..(Settings[key] and "ON" or "OFF"); b.Parent=scroll; b:SetAttribute("Page",nextPage); pageBtns[#pageBtns+1]=b; Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    b.MouseButton1Click:Connect(function() Settings[key]=not Settings[key]; b.Text=name..": "..(Settings[key] and "ON" or "OFF"); if fn then fn(Settings[key]) end end)
    return b
end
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
            setStatus("Chop "..target.Zone.." "..(target.Best or "Plain"))
            moveBeside(target.Model); task.wait(0.3)
            local start=os.clock()
            while Settings.AutoChop and target.Model.Parent and os.clock()-start<Settings.MaxChop do
                pcall(function() Remotes.TreeChop:FireServer(target.Model) end)
                task.wait(0.35)
            end
        else setStatus("Chop no target trees="..tostring(#trees)); task.wait(1) end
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
nextPage="Farm"; toggle("Auto Chop","AutoChop",function(on) if on then task.spawn(chopLoop) end end)
toggle("Mutation Only","MutationOnly")
toggle("Auto Collect Fruit","AutoCollect",function(on) if on then task.spawn(collectLoop) end end)
nextPage="Farm"; toggle("Equip Best Pets","EquipBest",function(on) if on then task.spawn(function() while Settings.EquipBest do pcall(function() Remotes.EquipBestPets:FireServer() end); task.wait(1.5) end end) end end)
nextPage="Farm"; toggle("No Collision","NoCollision",function(on) if on then task.spawn(function() while Settings.NoCollision do local c=LocalPlayer.Character; if c then for _,d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then d.CanCollide=false end end end; task.wait(0.5) end end) end end)
nextPage="Home"; toggle("Anti-AFK","AntiAFK",function(on) if on then task.spawn(function() local vu=game:GetService("VirtualUser"); while Settings.AntiAFK do pcall(function() vu:CaptureController(); vu:ClickButton2(Vector2.new()) end); task.wait(60) end end) end end)

nextPage="Server"; toggle("Auto Server Hop","AutoHop",function(on) if on then task.spawn(function() local empty=0; while Settings.AutoHop do local trees=getTrees(); local found=false; for _,t in ipairs(trees) do if t.Rank>0 then found=true end end; if found then empty=0 else empty=empty+1 end; if empty>=3 then setStatus("Hop server"); pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId,LocalPlayer) end); break end; task.wait(5) end end) end end)
nextPage="Farm"; toggle("Hover Carry","HoverCarry",function(on) if on then task.spawn(function() while Settings.HoverCarry do local r=root(); if r then r.CFrame=r.CFrame*CFrame.new(0,2,0) end; task.wait(0.5) end end) end end)
local function cycle(name,options,key)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-16,0,36); b.Position=UDim2.new(0,8,0,y); y=y+42
    b.BackgroundColor3=Color3.fromRGB(20,8,11); b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.GothamBold; b.TextSize=14
    b.Text=name..": "..Settings[key]; b.Parent=scroll; b:SetAttribute("Page",nextPage); pageBtns[#pageBtns+1]=b; Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    local i=1; b.MouseButton1Click:Connect(function() i=i%#options+1; Settings[key]=options[i]; b.Text=name..": "..Settings[key] end)
end
nextPage="Filter"; cycle("Target",{"Any","Shiny","Wet","Bloom","Electric","Chocolate","Gold","Toxic","Candy Cane","Diamond","Rainbow","Volcanic","Dark Matter","Frozen","Void","Astral","Nebula","Divine","Jolly","Glitched","Aurora","Sugarplum","Gingerbread"},"Target")
cycle("Zone",{"Auto","Zone1","Zone2","Zone3","Zone4","Zone5","Zone6","Zone7","Zone8","Zone9","Zone10","Zone11","Zone12","Zone13","Zone14","Zone15","Zone16","Zone17","Zone18","Zone19","Zone20","Zone21","Zone22","Zone23","Zone24","Zone25","Zone26","Zone27","Zone28","Zone29"},"Zone")
local bubbleId=0
Remotes.TrainPop.OnClientEvent:Connect(function(a,b) if a=="Show" and type(b)=="number" then bubbleId=b; if Settings.AutoBubble then pcall(function() Remotes.TrainPop:FireServer(b) end) end end end)
nextPage="Training"; toggle("Auto Training","AutoTrain",function(on) if on then task.spawn(function() while Settings.AutoTrain do pcall(function() Remotes.BatSwing:FireServer() end); task.wait(0.35) end end) end end)
toggle("Auto Bubble","AutoBubble",function(on) if on and bubbleId>0 then pcall(function() Remotes.TrainPop:FireServer(bubbleId) end) end end)
local scan=Instance.new("TextButton"); scan.Size=UDim2.new(1,-16,0,36); scan.Position=UDim2.new(0,8,0,y); scan.BackgroundColor3=Color3.fromRGB(160,20,35); scan.TextColor3=Color3.new(1,1,1); scan.Font=Enum.Font.GothamBold; scan.Text="Scan Trees"; scan.Parent=scroll; scan:SetAttribute("Page","Home"); pageBtns[#pageBtns+1]=scan
Instance.new("UICorner",scan).CornerRadius=UDim.new(0,8)
scan.MouseButton1Click:Connect(function() local trees=getTrees(); local mutated=0; local best=nil; local rank=0; for _,t in ipairs(trees) do if t.Rank>0 then mutated=mutated+1 end; if t.Rank>rank then rank=t.Rank; best=t end end; setStatus("Trees="..tostring(#trees).." mutated="..tostring(mutated).." best="..(best and (best.Best.." "..best.Zone) or "none")) end)
setStatus("Farm"); do local yy=0; for _,b in ipairs(pageBtns) do if b:GetAttribute("Page")=="Farm" then b.Visible=true; b.Position=UDim2.new(0,8,0,yy); yy=yy+42 else b.Visible=false end end end
