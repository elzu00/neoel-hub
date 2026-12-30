-- [[ NEOEL HUB - TREE FINDER ]]
-- Game: Chop a Tree and Grow an Egg (CloudyHouse Studio)
-- Daftar mutasi mengikuti data game per 28-29 Desember 2026.
-- Auto Teleport dan Auto Server Hop selalu mati saat script baru dijalankan.

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local LocalPlayer = Players.LocalPlayer

-- Isi URL raw script ini kalau script di-host online. Dipakai agar script
-- bisa jalan lagi otomatis setelah server hop melalui queue_on_teleport.
-- Kosongkan bila script hanya dijalankan manual dari Delta.
local SCRIPT_URL = "https://raw.githubusercontent.com/elzu00/neoel-hub/main/tree-finder.lua"

-- Matikan loop dari run sebelumnya kalau script dijalankan ulang.
local State = getgenv().NEOEL_TREE_FINDER or {}
getgenv().NEOEL_TREE_FINDER = State
State.Generation = (State.Generation or 0) + 1
local Generation = State.Generation

local WindUI = nil
for _, url in ipairs({
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
}) do
    local ok, result = pcall(function()
        return loadstring(game:HttpGet(url))()
    end)
    if ok and result then
        WindUI = result
        break
    end
end
assert(WindUI, "WindUI failed to load")

local WindWindow = WindUI:CreateWindow({
    Title = "Neoel Hub | Tree Finder v2",
    Icon = "tree-pine",
    Author = "neoel",
    Folder = "NeoelHub",
    Theme = "Dark",
    Size = UDim2.fromOffset(560, 420),
    Transparent = true,
    SideBarWidth = 170,
    HideSearchBar = false,
    OpenButton = {
        Title = "Neoel Hub",
        Enabled = true,
        Draggable = true,
    },
})

-- Adapter kecil supaya logika lama tetap jalan di atas WindUI.
local Library = {}
function Library:Notify(options)
    pcall(function()
        WindUI:Notify({
            Title = options.Title,
            Content = options.Content,
            Duration = options.Duration or 3,
        })
    end)
end

local function WrapTab(tab)
    local wrapped = {}
    function wrapped:CreateSection(title)
        return tab:Section({ Title = title })
    end
    function wrapped:CreateLabel(text)
        local paragraph = tab:Paragraph({ Title = text, Desc = "" })
        local label = {}
        function label:Set(newText)
            pcall(function() paragraph:SetTitle(newText) end)
        end
        return label
    end
    function wrapped:CreateButton(options)
        local button = tab:Button({
            Title = options.Name,
            Callback = options.Callback,
        })
        local handle = {}
        function handle:Set(newText)
            pcall(function() button:SetTitle(newText) end)
        end
        return handle
    end
    function wrapped:CreateToggle(options)
        return tab:Toggle({
            Title = options.Name,
            Value = options.CurrentValue == true,
            Flag = options.Flag,
            Callback = options.Callback,
        })
    end
    function wrapped:CreateSlider(options)
        return tab:Slider({
            Title = options.Name,
            Step = options.Increment or 1,
            Value = {
                Min = options.Range[1],
                Max = options.Range[2],
                Default = options.CurrentValue,
            },
            Flag = options.Flag,
            Callback = options.Callback,
        })
    end
    function wrapped:CreateDropdown(options)
        local current = options.CurrentOption
        if type(current) == "table" and not options.MultipleOptions then
            current = current[1]
        end
        return tab:Dropdown({
            Title = options.Name,
            Values = options.Options,
            Value = current,
            Multi = options.MultipleOptions == true,
            Flag = options.Flag,
            Callback = options.Callback,
        })
    end
    return wrapped
end

local Window = {}
function Window:CreateTab(title)
    local cleanTitle = string.gsub(title, "^[^%w]+", "")
    return WrapTab(WindWindow:Tab({ Title = cleanTitle }))
end

-- Urutan dari multiplier terendah ke tertinggi.
-- Jolly, Aurora, dan Sugarplum dimasukkan sebagai target sesuai update
-- Christmas Part 2. Giant 1000% juga target mutasi.
-- Giant 1000% dimasukkan sebagai target mutasi sesuai tampilan di game.
local MutationData = {
    { Name = "Shiny", Multiplier = 1.4, Odds = "1 in 50" },
    { Name = "Wet", Multiplier = 1.4, Odds = "1 in 60" },
    { Name = "Bloom", Multiplier = 1.6, Odds = "1 in 65" },
    { Name = "Electric", Multiplier = 1.8, Odds = "1 in 75" },
    { Name = "Chocolate", Multiplier = 1.9, Odds = "1 in 62, Christmas" },
    { Name = "Gold", Multiplier = 2, Odds = "1 in 125" },
    { Name = "Toxic", Multiplier = 2.5, Odds = "1 in 100" },
    { Name = "Candy Cane", Multiplier = 3, Odds = "Giant Tree / gifts" },
    { Name = "Diamond", Multiplier = 4, Odds = "1 in 300" },
    { Name = "Rainbow", Multiplier = 6, Odds = "1 in 600" },
    { Name = "Volcanic", Multiplier = 10, Odds = "1 in 250" },
    { Name = "Dark Matter", Multiplier = 10, Odds = "1 in 733" },
    { Name = "Giant 1000%", Multiplier = 10, Odds = "Giant 1000%" },
    { Name = "Frozen", Multiplier = 12, Odds = "1 in 300" },
    { Name = "Void", Multiplier = 20, Odds = "1 in 960" },
    { Name = "Astral", Multiplier = 40, Odds = "1 in 11,520" },
    { Name = "Nebula", Multiplier = 45, Odds = "1 in 16,320" },
    { Name = "Divine", Multiplier = 50, Odds = "1 in 23,040" },
    { Name = "Jolly", Multiplier = 75, Odds = "Save the Snowman reward" },
    { Name = "Glitched", Multiplier = 100, Odds = "1 in 10,000,000, secret" },
    { Name = "Aurora", Multiplier = 150, Odds = "Cosmic Aurora Whale exclusive" },
    { Name = "Sugarplum", Multiplier = 0, Odds = "Christmas Part 2, multiplier unpublished" },
}

local MutationByKey = {}
for index, data in ipairs(MutationData) do
    data.Rank = (data.Multiplier > 0 and data.Multiplier or 160) * 100 + index
    MutationByKey[string.lower(data.Name)] = data
    MutationByKey[string.lower((data.Name:gsub("%s+", "")))] = data
end

local Settings = {
    TargetMutation = "Any",
    Searching = false,
    AutoTeleport = false,
    AutoHop = false,
    AutoChop = false,
    MutationOnly = true,
    MaxChopTime = 40,
    HoverCarry = false,
    HoverSpeed = 120,
    Priority1 = "Any mutation",
    Priority2 = "None",
    Priority3 = "None",
    WantedMutations = {},
    MinGiantPercent = 1000,
    Zone = "Auto",
    AutoChopChocolate = false,
    SwingCooldown = 0.35,
    AntiAFK = false,
    HideDecoration = false,
    NotifyTree = true,
    ScanInterval = 1.5,
    LogClickJoins = false,
    AutoBubble = false,
}

-- Lanjutkan sesi berburu setelah server hop bila script di-queue.
local ResumeSearch = false
pcall(function()
    local joinData = LocalPlayer:GetJoinData()
    local teleportData = joinData and joinData.TeleportData
    if type(teleportData) == "table" and teleportData.NEOEL_TREE_FINDER then
        Settings.TargetMutation = teleportData.TargetMutation or Settings.TargetMutation
        Settings.AutoTeleport = teleportData.AutoTeleport == true
        Settings.AutoHop = teleportData.AutoHop == true
        Settings.ScanInterval = teleportData.ScanInterval or Settings.ScanInterval
        ResumeSearch = teleportData.Searching == true
    end
end)

local Candidates = {}
local CacheReady = false
local LastTarget = nil
local LastNotifiedKey = nil
local EmptyScans = 0
local LastHopAt = 0
local Hopping = false
local ServerLog = {}
local LogButtons = {}
local CurrentServerLabel = nil
local LastLogSaveAt = 0
local NextServerCandidates = {}
local PrefetchingServers = false
local Chopping = false
local HoverLoopRunning = false

local LOG_FOLDER = "NeoelHub"
local LOG_FILE = "NeoelHub/server-log.json"
local MAX_LOG_ENTRIES = 30
local VISIBLE_LOG_ENTRIES = 15

local function Notify(title, content, duration)
    Library:Notify({
        Title = title,
        Content = content,
        Duration = duration or 3,
    })
end

local function ShortJobId(jobId)
    if not jobId or jobId == "" then
        return "unknown"
    end
    return string.sub(jobId, 1, 8)
end

local function NormalizeMutation(value, allowUnknown)
    if type(value) ~= "string" then
        return nil
    end

    local cleaned = value:match("^%s*(.-)%s*$")
    if cleaned == "" then
        return nil
    end

    local direct = MutationByKey[string.lower(cleaned)]
        or MutationByKey[string.lower((cleaned:gsub("%s+", "")))]
    if direct then
        return direct.Name
    end

    local lowerCleaned = string.lower(cleaned)
    if string.find(lowerCleaned, "giant", 1, true) then
        local percent = tonumber(string.match(cleaned, "(%d+)%s*%%"))
        if percent and percent >= (Settings and Settings.MinGiantPercent or 1000) then
            return "Giant 1000%"
        end
        return nil
    end

    -- Nama object sering berbentuk "Divine Pineapple" atau "Mutation: Void".
    local lower = string.lower(cleaned)
    local bestName = nil
    local bestLength = 0
    for _, data in ipairs(MutationData) do
        local nameLower = string.lower(data.Name)
        if string.find(lower, nameLower, 1, true)
            and #nameLower > bestLength then
            bestName = data.Name
            bestLength = #nameLower
        end
    end
    if bestName then
        return bestName
    end

    local ignored = {
        none = true,
        normal = true,
        common = true,
        mutation = true,
        mutations = true,
    }
    if ignored[lower] then
        return nil
    end

    -- Mutasi baru dari update game tetap ditampilkan sebagai Unknown,
    -- tapi hanya dari field mutasi, bukan dari nama object biasa.
    if allowUnknown then
        return cleaned
    end
    return nil
end

local function MutationInfo(name)
    local data = MutationByKey[string.lower(name or "")]
    if data then
        return data
    end
    return {
        Name = name,
        Multiplier = 0,
        Odds = "Unknown / update baru",
        Rank = 100000,
    }
end

local function ParseGiantPercent(value)
    if type(value) == "number" then
        -- Nilai bisa disimpan sebagai 1000, 10, atau 10.0 tergantung game.
        if value >= 100 then
            return value
        elseif value >= 10 then
            return value * 100
        end
        return nil
    end

    if type(value) == "string" then
        local percent = tonumber(string.match(value, "(%d+%.?%d*)%s*%%"))
        if percent then
            return percent
        end
        return ParseGiantPercent(tonumber(value))
    end

    return nil
end

local function GetGiantPercent(instance)
    local best = ParseGiantPercent(instance.Name)

    local ok, attributes = pcall(function()
        return instance:GetAttributes()
    end)
    if ok and type(attributes) == "table" then
        for key, value in pairs(attributes) do
            local keyLower = string.lower(tostring(key))
            if string.find(keyLower, "giant", 1, true)
                or string.find(keyLower, "size", 1, true)
                or string.find(keyLower, "scale", 1, true) then
                local percent = ParseGiantPercent(value)
                if percent and (not best or percent > best) then
                    best = percent
                end
            end
        end
    end

    for _, childName in ipairs({
        "Giant", "GiantPercent", "GiantSize", "Size", "Scale",
    }) do
        local child = instance:FindFirstChild(childName)
        if child and child:IsA("ValueBase") then
            local percent = ParseGiantPercent(child.Value)
            if percent and (not best or percent > best) then
                best = percent
            end
        end
    end

    return best
end

local function CollectMutations(instance)
    local found = {}
    local seen = {}

    local function add(value, allowUnknown)
        local name = NormalizeMutation(value, allowUnknown)
        if name and not seen[name] then
            seen[name] = true
            table.insert(found, name)
        end
    end

    add(instance.Name)

    local giantPercent = GetGiantPercent(instance)
    if giantPercent and giantPercent >= Settings.MinGiantPercent then
        add("Giant 1000%")
    end

    local ok, attributes = pcall(function()
        return instance:GetAttributes()
    end)
    if ok and type(attributes) == "table" then
        for key, value in pairs(attributes) do
            local keyLower = string.lower(tostring(key))
            if string.find(keyLower, "mutation", 1, true) then
                add(value, true)
            else
                add(value)
            end
        end
    end

    for _, childName in ipairs({ "Mutation", "Mutations", "MutationName" }) do
        local child = instance:FindFirstChild(childName)
        if child and child:IsA("ValueBase") then
            add(child.Value, true)
        end
    end

    for _, descendant in ipairs(instance:GetDescendants()) do
        if descendant:IsA("StringValue") then
            add(descendant.Value, true)
        elseif descendant:IsA("TextLabel") then
            add(descendant.Text)
        end
        if descendant:IsA("ValueBase") then
            add(descendant.Value)
        end
        local dOk, dAttributes = pcall(function()
            return descendant:GetAttributes()
        end)
        if dOk and type(dAttributes) == "table" then
            for key, value in pairs(dAttributes) do
                local keyLower = string.lower(tostring(key))
                if string.find(keyLower, "mutation", 1, true)
                    or string.find(keyLower, "giant", 1, true) then
                    add(value, true)
                else
                    add(value)
                end
            end
        end
        local dTagOk, dTags = pcall(function()
            return CollectionService:GetTags(descendant)
        end)
        if dTagOk and type(dTags) == "table" then
            for _, tag in ipairs(dTags) do
                add(tag)
            end
        end
    end

    local tagOk, tags = pcall(function()
        return CollectionService:GetTags(instance)
    end)
    if tagOk and type(tags) == "table" then
        for _, tag in ipairs(tags) do
            add(tag)
        end
    end

    return found
end

local function BestMutationOf(instance)
    local bestName = nil
    local bestInfo = nil

    for _, name in ipairs(CollectMutations(instance)) do
        local info = MutationInfo(name)
        if not bestInfo or info.Rank > bestInfo.Rank then
            bestName = name
            bestInfo = info
        end
    end

    return bestName, bestInfo
end

local function IsCandidate(instance)
    if not (instance:IsA("Model") or instance:IsA("BasePart")) then
        return false
    end

    local nameLower = string.lower(instance.Name)
    if nameLower == "tree"
        or string.find(nameLower, "tree", 1, true)
        or string.find(nameLower, "fruit", 1, true) then
        return true
    end

    if instance:FindFirstChild("Mutation")
        or instance:FindFirstChild("Mutations") then
        return true
    end

    return false
end

local function AddCandidate(instance)
    if Candidates[instance] or not IsCandidate(instance) then
        return
    end

    Candidates[instance] = true
    instance.AncestryChanged:Connect(function(_, parent)
        if parent == nil then
            Candidates[instance] = nil
            if LastTarget == instance then
                LastTarget = nil
                LastNotifiedKey = nil
            end
        end
    end)
end

local function BuildCandidateCache()
    local descendants = Workspace:GetDescendants()
    for index, instance in ipairs(descendants) do
        AddCandidate(instance)
        if index % 2000 == 0 then
            task.wait()
        end
    end
    CacheReady = true
end

Workspace.DescendantAdded:Connect(function(instance)
    AddCandidate(instance)
    if instance.Parent then
        AddCandidate(instance.Parent)
    end

end)

local function GetPosition(instance)
    if instance:IsA("BasePart") then
        return instance.Position
    end

    if instance:IsA("Model") then
        local ok, pivot = pcall(function()
            return instance:GetPivot()
        end)
        if ok and pivot then
            return pivot.Position
        end

        local part = instance.PrimaryPart
            or instance:FindFirstChildWhichIsA("BasePart", true)
        if part then
            return part.Position
        end
    end

    return nil
end

local function GetRootPart()
    local character = LocalPlayer.Character
    if not character then
        return nil
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
end


local function MutationScore(mutationName, info)
    local score = info.Rank
    if Settings.Priority1 == mutationName then
        score += 10000
    elseif Settings.Priority2 == mutationName then
        score += 9000
    elseif Settings.Priority3 == mutationName then
        score += 8000
    end
    if Settings.WantedMutations[mutationName] then
        score += 5000
    end
    if Settings.AutoChopChocolate and mutationName == "Chocolate" then
        score += 20000
    end
    return score
end

local function IsWantedMutation(mutationName)
    if Settings.AutoChopChocolate and mutationName == "Chocolate" then
        return true
    end
    if next(Settings.WantedMutations) ~= nil then
        return Settings.WantedMutations[mutationName] == true
            or Settings.Priority1 == mutationName
            or Settings.Priority2 == mutationName
            or Settings.Priority3 == mutationName
    end
    return Settings.TargetMutation == "Any"
        or Settings.TargetMutation == mutationName
end

local function TreeZone(tree)
    local ok, attributes = pcall(function() return tree:GetAttributes() end)
    if ok and type(attributes) == "table" then
        for key, value in pairs(attributes) do
            if string.find(string.lower(tostring(key)), "zone", 1, true) then
                return tostring(value)
            end
        end
    end
    local zoneValue = tree:FindFirstChild("Zone")
    if zoneValue and zoneValue:IsA("ValueBase") then
        return tostring(zoneValue.Value)
    end
    return nil
end

local function GetTreeModels()
    local models = {}
    local lobby = Workspace:FindFirstChild("Lobby")
    local treeZones = lobby and lobby:FindFirstChild("TreeZones")
    if treeZones then
        for _, zoneFolder in ipairs(treeZones:GetChildren()) do
            local treesFolder = zoneFolder:FindFirstChild("Trees")
            if treesFolder then
                for _, tree in ipairs(treesFolder:GetChildren()) do
                    if tree:IsA("Model") and tree:FindFirstChild("Hitbox") then
                        table.insert(models, {
                            Instance = tree,
                            Zone = zoneFolder.Name,
                        })
                    end
                end
            end
        end
    end
    if #models == 0 then
        for tree in pairs(Candidates) do
            if tree:IsDescendantOf(Workspace) then
                table.insert(models, { Instance = tree, Zone = nil })
            end
        end
    end
    return models
end

local function ScanTrees()
    local rootPart = GetRootPart()
    local playerPosition = rootPart and rootPart.Position or Vector3.zero
    local bestMatch = nil
    local bestOverall = nil

    for _, item in ipairs(GetTreeModels()) do
        local tree = item.Instance
        if Settings.Zone ~= "Auto" and item.Zone
            and item.Zone ~= "Zone" .. Settings.Zone then
            continue
        end

        local hitbox = tree:FindFirstChild("Hitbox")
        local position = hitbox and hitbox.Position or GetPosition(tree)
        if not position then
            continue
        end

        local mutationName, info = BestMutationOf(tree)
        local entry = {
            Instance = tree,
            Mutation = mutationName or "Plain",
            Info = info,
            Position = position,
            Zone = item.Zone,
            Distance = (position - playerPosition).Magnitude,
        }

        if mutationName and info then
            if not bestOverall
                or info.Rank > bestOverall.Info.Rank
                or (info.Rank == bestOverall.Info.Rank
                    and entry.Distance < bestOverall.Distance) then
                bestOverall = entry
            end

            entry.Score = MutationScore(mutationName, info)
            if IsWantedMutation(mutationName) then
                if not bestMatch
                    or entry.Score > bestMatch.Score
                    or (entry.Score == bestMatch.Score
                        and entry.Distance < bestMatch.Distance) then
                    bestMatch = entry
                end
            end
        end
    end

    return bestMatch, bestOverall
end

local function SaveServerLog()
    if type(writefile) ~= "function" then
        return
    end

    pcall(function()
        if type(isfolder) == "function"
            and type(makefolder) == "function"
            and not isfolder(LOG_FOLDER) then
            makefolder(LOG_FOLDER)
        end
        writefile(LOG_FILE, HttpService:JSONEncode(ServerLog))
    end)
end

local function LoadServerLog()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then
        return
    end

    local ok, decoded = pcall(function()
        if not isfile(LOG_FILE) then
            return nil
        end
        return HttpService:JSONDecode(readfile(LOG_FILE))
    end)

    if ok and type(decoded) == "table" then
        ServerLog = decoded
    end
end

local function FormatLogEntry(entry)
    local status = entry.FoundTarget and "✅" or "❌"
    local best = entry.BestMutation or "Belum ada mutasi"
    local multiplier = entry.BestMultiplier and entry.BestMultiplier > 0
        and (" x" .. tostring(entry.BestMultiplier))
        or ""
    local timeText = entry.TimeText or "--:--"

    return string.format(
        "%s %s | %s%s | %s pemain | %s",
        status,
        ShortJobId(entry.JobId),
        best,
        multiplier,
        tostring(entry.Players or "?"),
        timeText
    )
end

local function RefreshLogUI()
    if CurrentServerLabel then
        pcall(function()
            CurrentServerLabel:Set(
                "Server sekarang: " .. ShortJobId(game.JobId)
                    .. " | " .. tostring(#Players:GetPlayers()) .. " pemain"
            )
        end)
    end

    for index, button in ipairs(LogButtons) do
        local entry = ServerLog[index]
        pcall(function()
            button:Set(entry and FormatLogEntry(entry) or "— kosong —")
        end)
    end
end

local function UpdateCurrentServerLog(bestOverall, foundTarget)
    local now = os.time()
    local entry = nil

    for _, item in ipairs(ServerLog) do
        if item.JobId == game.JobId then
            entry = item
            break
        end
    end

    if not entry then
        entry = {
            JobId = game.JobId,
            PlaceId = game.PlaceId,
            FirstSeenAt = now,
        }
        table.insert(ServerLog, 1, entry)
    end

    entry.PlaceId = game.PlaceId
    entry.Players = #Players:GetPlayers()
    entry.TargetMutation = Settings.TargetMutation
    entry.FoundTarget = foundTarget == true
    entry.LastScanAt = now
    entry.TimeText = os.date("%H:%M", now)

    if bestOverall then
        local oldRank = entry.BestRank or 0
        if bestOverall.Info.Rank >= oldRank then
            entry.BestMutation = bestOverall.Mutation
            entry.BestMultiplier = bestOverall.Info.Multiplier
            entry.BestRank = bestOverall.Info.Rank
        end
    end

    while #ServerLog > MAX_LOG_ENTRIES do
        table.remove(ServerLog)
    end

    RefreshLogUI()

    if os.clock() - LastLogSaveAt >= 5 then
        LastLogSaveAt = os.clock()
        SaveServerLog()
    end
end

local function TeleportBesideTree(treePosition)
    local rootPart = GetRootPart()
    if not rootPart then
        return false
    end

    local offset = rootPart.Position - treePosition
    offset = Vector3.new(offset.X, 0, offset.Z)
    if offset.Magnitude < 0.1 then
        offset = Vector3.new(4, 0, 0)
    else
        offset = offset.Unit * 4
    end

    local destination = treePosition + offset + Vector3.new(0, 3, 0)
    local lookAt = Vector3.new(treePosition.X, destination.Y, treePosition.Z)
    rootPart.CFrame = CFrame.lookAt(destination, lookAt)
    rootPart.AssemblyLinearVelocity = Vector3.zero
    return true
end

local function QueueScriptAfterTeleport()
    if SCRIPT_URL == "" then
        return false
    end

    local queueFunction = queue_on_teleport
        or (syn and syn.queue_on_teleport)
    if type(queueFunction) ~= "function" then
        return false
    end

    local ok = pcall(function()
        queueFunction(
            'loadstring(game:HttpGet("' .. SCRIPT_URL .. '"))()'
        )
    end)
    return ok
end

local function FetchServerCandidates()
    local visited = {}
    for _, entry in ipairs(ServerLog) do
        if entry.JobId then
            visited[entry.JobId] = true
        end
    end

    local fresh = {}
    local alreadyVisited = {}
    local cursor = ""
    local pages = 3

    for _ = 1, pages do
        local api = "https://games.roblox.com/v1/games/"
            .. game.PlaceId
            .. "/servers/Public?sortOrder=Asc&limit=100"
        if cursor ~= "" then
            api ..= "&cursor=" .. cursor
        end

        local ok, result = pcall(function()
            return HttpService:JSONDecode(game:HttpGet(api))
        end)
        if not ok or type(result) ~= "table"
            or type(result.data) ~= "table" then
            break
        end

        for _, server in ipairs(result.data) do
            if server.id ~= game.JobId
                and server.playing < server.maxPlayers then
                if visited[server.id] then
                    table.insert(alreadyVisited, server)
                else
                    table.insert(fresh, server)
                end
            end
        end

        cursor = result.nextPageCursor or ""
        if cursor == "" then
            break
        end
    end

    local function byFewestPlayers(a, b)
        return a.playing < b.playing
    end
    table.sort(fresh, byFewestPlayers)
    table.sort(alreadyVisited, byFewestPlayers)

    -- Utamakan server yang belum pernah di-scan dan pemainnya paling sedikit,
    -- supaya peluang mutasi diambil orang lain lebih kecil.
    if #fresh > 0 then
        return fresh
    end
    return alreadyVisited
end

local function PrefetchNextServers()
    if PrefetchingServers or #NextServerCandidates > 0 then
        return
    end

    PrefetchingServers = true
    task.spawn(function()
        local ok, candidates = pcall(FetchServerCandidates)
        if ok and type(candidates) == "table" then
            NextServerCandidates = candidates
        end
        PrefetchingServers = false
    end)
end

local function ServerHop()
    if Hopping then
        return
    end
    if os.clock() - LastHopAt < 15 then
        Notify("Neoel Hub", "Tunggu cooldown hop...", 2)
        return
    end

    Hopping = true
    LastHopAt = os.clock()
    SaveServerLog()

    task.spawn(function()
        -- Pakai daftar server yang sudah disiapkan selagi scan berjalan,
        -- jadi hop tidak menunggu request API dulu.
        local bestServer = table.remove(NextServerCandidates, 1)
        if not bestServer then
            local ok, candidates = pcall(FetchServerCandidates)
            if ok and type(candidates) == "table" then
                NextServerCandidates = candidates
                bestServer = table.remove(NextServerCandidates, 1)
            end
        end

        if bestServer then
            QueueScriptAfterTeleport()

            local options = Instance.new("TeleportOptions")
            options:SetTeleportData({
                NEOEL_TREE_FINDER = true,
                TargetMutation = Settings.TargetMutation,
                AutoTeleport = Settings.AutoTeleport,
                AutoHop = Settings.AutoHop,
                ScanInterval = Settings.ScanInterval,
                Searching = Settings.Searching,
            })

            Notify(
                "Neoel Hub",
                "Pindah ke server " .. ShortJobId(bestServer.id) .. "...",
                2
            )
            local ok, err = pcall(function()
                TeleportService:TeleportToPlaceInstance(
                    game.PlaceId,
                    bestServer.id,
                    LocalPlayer,
                    nil,
                    options
                )
            end)
            if not ok then
                warn("[Neoel Hub] ServerHop:", err)
                Notify("Neoel Hub", "Hop gagal, coba server acak...", 3)
                pcall(function()
                    TeleportService:Teleport(game.PlaceId, LocalPlayer, options)
                end)
                Hopping = false
            end
        else
            Notify("Neoel Hub", "Server kosong tidak ditemukan.", 3)
            Hopping = false
        end
    end)
end


local function EquipAxe()
    local character = LocalPlayer.Character
    if not character then return nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return nil end

    local equipped = character:FindFirstChildOfClass("Tool")
    if equipped then return equipped end

    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not backpack then return nil end

    local fallback = nil
    for _, tool in ipairs(backpack:GetChildren()) do
        if tool:IsA("Tool") then
            fallback = fallback or tool
            local name = string.lower(tool.Name)
            if string.find(name, "axe", 1, true)
                or string.find(name, "kapak", 1, true)
                or string.find(name, "chop", 1, true) then
                humanoid:EquipTool(tool)
                return tool
            end
        end
    end
    if fallback then
        humanoid:EquipTool(fallback)
    end
    return fallback
end

local function FindPlainTree()
    local rootPart = GetRootPart()
    local playerPosition = rootPart and rootPart.Position or Vector3.zero
    local best = nil
    for _, item in ipairs(GetTreeModels()) do
        local hitbox = item.Instance:FindFirstChild("Hitbox")
        if hitbox then
            local distance = (hitbox.Position - playerPosition).Magnitude
            if not best or distance < best.Distance then
                best = {
                    Instance = item.Instance,
                    Mutation = "Plain",
                    Position = hitbox.Position,
                    Distance = distance,
                    Zone = item.Zone,
                }
            end
        end
    end
    return best
end

local function ChopTarget(target)
    if Chopping or not target or not target.Instance then return end
    Chopping = true
    local startedAt = os.clock()
    TeleportBesideTree(target.Position)
    task.wait(0.3)
    local tool = EquipAxe()

    while Settings.AutoChop
        and Generation == State.Generation
        and target.Instance:IsDescendantOf(Workspace)
        and os.clock() - startedAt < Settings.MaxChopTime do
        -- Berhenti kalau mutasinya berubah/hilang saat Mutation Only aktif.
        if Settings.MutationOnly and target.Mutation ~= "Plain" then
            local current = BestMutationOf(target.Instance)
            if not current then break end
        end

        local hitbox = target.Instance:FindFirstChild("Hitbox")
        if not hitbox then break end

        tool = tool and tool.Parent == LocalPlayer.Character and tool or EquipAxe()
        if tool then
            pcall(function() tool:Activate() end)
        end
        for _, descendant in ipairs(target.Instance:GetDescendants()) do
            if descendant:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then
                pcall(fireproximityprompt, descendant, descendant.HoldDuration)
            elseif descendant:IsA("ClickDetector") and type(fireclickdetector) == "function" then
                pcall(fireclickdetector, descendant)
            end
        end
        task.wait(Settings.SwingCooldown)
    end
    Chopping = false
    LastTarget = nil
end

local function IsCarryingFruit()
    local character = LocalPlayer.Character
    if not character then return false end
    local ok, attributes = pcall(function() return character:GetAttributes() end)
    if ok and type(attributes) == "table" then
        for key, value in pairs(attributes) do
            local k = string.lower(tostring(key))
            if (string.find(k, "carry", 1, true) or string.find(k, "holding", 1, true)
                or string.find(k, "fruit", 1, true)) and value then
                return true
            end
        end
    end
    for _, child in ipairs(character:GetChildren()) do
        local name = string.lower(child.Name)
        if string.find(name, "fruit", 1, true) or string.find(name, "buah", 1, true) then
            return true
        end
    end
    return false
end

local GatePosition = nil
local function FindGatePosition()
    if GatePosition then return GatePosition end
    for _, descendant in ipairs(Workspace:GetDescendants()) do
        local name = string.lower(descendant.Name)
        if name == "gate" or name == "base" or name == "pangkalan"
            or string.find(name, "gate", 1, true) then
            local position = GetPosition(descendant)
            if position then
                GatePosition = position
                return position
            end
        end
    end
    return nil
end

local function StartHoverLoop()
    if HoverLoopRunning then return end
    HoverLoopRunning = true
    task.spawn(function()
        while Settings.HoverCarry and Generation == State.Generation do
            local rootPart = GetRootPart()
            if rootPart and IsCarryingFruit() then
                local gate = FindGatePosition()
                local target = gate and (gate + Vector3.new(0, 25, 0))
                    or (rootPart.Position + Vector3.new(0, 25, 0))
                local direction = target - rootPart.Position
                if direction.Magnitude > 6 then
                    local step = math.min(direction.Magnitude, Settings.HoverSpeed * 0.05)
                    rootPart.CFrame = CFrame.lookAt(
                        rootPart.Position + direction.Unit * step,
                        rootPart.Position + direction.Unit * (step + 1)
                    )
                    rootPart.AssemblyLinearVelocity = Vector3.zero
                end
                task.wait(0.05)
            else
                task.wait(0.3)
            end
        end
        HoverLoopRunning = false
    end)
end

local StatusLabel = nil
local ZoneLabels = {}
local function SetStatus(text)
    if StatusLabel then
        pcall(function() StatusLabel:Set(text) end)
    end
end

local function HandleScan()

    local bestMatch, bestOverall = ScanTrees()
    UpdateCurrentServerLog(bestOverall, bestMatch ~= nil)
    local candidateCount = #GetTreeModels()
    SetStatus(string.format(
        "Status: %d kandidat | terbaik: %s | target: %s",
        candidateCount,
        bestOverall and bestOverall.Mutation or "tidak ada mutasi",
        bestMatch and bestMatch.Mutation or "tidak ketemu"
    ))

    do
        local byZone = {}
        for _, item in ipairs(GetTreeModels()) do
            local zone = item.Zone or "Zone?"
            byZone[zone] = byZone[zone] or { Trees = 0, Mutated = 0, Best = nil, BestRank = -1 }
            byZone[zone].Trees += 1
            local mName, mInfo = BestMutationOf(item.Instance)
            if mName and mInfo then
                byZone[zone].Mutated += 1
                if mInfo.Rank > byZone[zone].BestRank then
                    byZone[zone].BestRank = mInfo.Rank
                    byZone[zone].Best = mName
                end
            end
        end
        for zone, label in pairs(ZoneLabels) do
            local data = byZone[zone]
            if data then
                pcall(function()
                    label:Set(string.format(
                        "%s | %d trees | %d mutated | best: %s",
                        zone, data.Trees, data.Mutated, data.Best or "-"
                    ))
                end)
            end
        end
    end

    if not bestMatch then
        EmptyScans += 1
        LastTarget = nil
        LastNotifiedKey = nil

        if Settings.AutoChop and Settings.MutationOnly and bestOverall and not Chopping then
            EmptyScans = 0
            task.spawn(ChopTarget, bestOverall)
            return
        end

        if Settings.AutoChop and not Settings.MutationOnly and not Chopping then
            local plain = FindPlainTree()
            if plain then
                EmptyScans = 0
                task.spawn(ChopTarget, plain)
                return
            end
        end

        if Settings.AutoHop and EmptyScans >= 3 then
            EmptyScans = 0
            local bestText = bestOverall
                and (" Terbaik di sini: " .. bestOverall.Mutation .. ".")
                or " Belum ada mutasi terdeteksi."
            Notify(
                "Neoel Hub",
                "Target " .. Settings.TargetMutation
                    .. " tidak ada di server "
                    .. ShortJobId(game.JobId) .. "." .. bestText
                    .. " Server hop...",
                3
            )
            ServerHop()
        end
        return
    end

    EmptyScans = 0

    local notifyKey = tostring(bestMatch.Instance)
        .. ":" .. bestMatch.Mutation
        .. ":" .. game.JobId
    if Settings.NotifyTree and notifyKey ~= LastNotifiedKey then
        LastNotifiedKey = notifyKey
        Notify(
            "🌳 " .. bestMatch.Mutation .. " FOUND!",
            string.format(
                "Server %s | x%s | %s | Jarak %d studs",
                ShortJobId(game.JobId),
                tostring(bestMatch.Info.Multiplier),
                bestMatch.Info.Odds,
                math.floor(bestMatch.Distance + 0.5)
            ),
            4
        )
    end

    if Settings.AutoTeleport and bestMatch.Instance ~= LastTarget then
        if TeleportBesideTree(bestMatch.Position) then
            LastTarget = bestMatch.Instance
        end
    end

    if Settings.AutoChop and not Chopping then
        task.spawn(ChopTarget, bestMatch)
    end
end

local function StartSearch()
    if Settings.Searching then
        return
    end

    Settings.Searching = true
    EmptyScans = 0
    task.spawn(function()
        while Settings.Searching and Generation == State.Generation do
            task.wait(10)
            if Settings.Searching then
                local ok, err = pcall(HandleScan)
                if not ok then
                    warn("[Neoel Hub] Watchdog scan error:", err)
                end
            end
        end
    end)
    if Settings.AutoHop then
        PrefetchNextServers()
    end
    Notify(
        "Neoel Hub",
        "Scanning server " .. ShortJobId(game.JobId) .. "...",
        2
    )

    task.spawn(function()
        while Settings.Searching and Generation == State.Generation do
            local ok, err = pcall(HandleScan)
            if not ok then
                warn("[NEOEL HUB] Scan error:", err)
            end
            task.wait(Settings.ScanInterval)
        end
    end)
end

local function StopSearch()
    Settings.Searching = false
    LastTarget = nil
    LastNotifiedKey = nil
    SaveServerLog()
    Notify("Neoel Hub", "Search stopped.", 2)
end


local AntiAFKRunning = false
local function StartAntiAFK()
    if AntiAFKRunning then return end
    AntiAFKRunning = true
    task.spawn(function()
        local virtualUser = game:GetService("VirtualUser")
        while Settings.AntiAFK and Generation == State.Generation do
            pcall(function()
                virtualUser:CaptureController()
                virtualUser:ClickButton2(Vector2.new(0, 0))
            end)
            task.wait(60)
        end
        AntiAFKRunning = false
    end)
end

local HiddenDecorations = {}
local function SetHideDecoration(enabled)
    if enabled then
        for _, descendant in ipairs(Workspace:GetDescendants()) do
            local name = string.lower(descendant.Name)
            if descendant:IsA("BasePart")
                and (string.find(name, "decoration", 1, true)
                    or string.find(name, "decor", 1, true)) then
                if HiddenDecorations[descendant] == nil then
                    HiddenDecorations[descendant] = descendant.Transparency
                end
                descendant.Transparency = 1
                descendant.CanCollide = false
            end
        end
    else
        for part, transparency in pairs(HiddenDecorations) do
            if part:IsDescendantOf(Workspace) then
                part.Transparency = transparency
            end
        end
        HiddenDecorations = {}
    end
end

LoadServerLog()

local MainTab = Window:CreateTab("Home", 4483362458)

-- Tombol minimize: UI jadi icon kecil, klik icon untuk buka lagi.
local function FindRayfieldGui()
    local containers = {}
    if type(gethui) == "function" then
        local ok, gui = pcall(gethui)
        if ok and gui then table.insert(containers, gui) end
    end
    table.insert(containers, game:GetService("CoreGui"))
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then table.insert(containers, playerGui) end

    for _, container in ipairs(containers) do
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("ScreenGui")
                and (string.find(string.lower(child.Name), "windui", 1, true) or string.find(string.lower(child.Name), "rayfield", 1, true)) then
                return child
            end
        end
    end
    return nil
end

local Minimized = false
local DashButton = nil
local IconGui = Instance.new("ScreenGui")
IconGui.Name = "NeoelHubIcon"
IconGui.ResetOnSpawn = false
IconGui.DisplayOrder = 999
local iconParent = nil
if type(gethui) == "function" then
    local ok, gui = pcall(gethui)
    if ok then iconParent = gui end
end
IconGui.Parent = iconParent or LocalPlayer:WaitForChild("PlayerGui")

local IconButton = Instance.new("TextButton")
IconButton.Name = "OpenUI"
IconButton.Size = UDim2.new(0, 52, 0, 52)
IconButton.Position = UDim2.new(0, 16, 0.5, -26)
IconButton.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
IconButton.TextColor3 = Color3.fromRGB(255, 255, 255)
IconButton.Text = "🌲"
IconButton.TextSize = 26
IconButton.Font = Enum.Font.GothamBold
IconButton.Visible = false
IconButton.Parent = IconGui
local iconCorner = Instance.new("UICorner")
iconCorner.CornerRadius = UDim.new(1, 0)
iconCorner.Parent = IconButton
local iconStroke = Instance.new("UIStroke")
iconStroke.Color = Color3.fromRGB(80, 200, 120)
iconStroke.Thickness = 2
iconStroke.Parent = IconButton

local function SetMinimized(value)
    Minimized = value
    local rayfieldGui = FindRayfieldGui()
    if rayfieldGui then
        rayfieldGui.Enabled = not value
    end
    IconButton.Visible = value
end

IconButton.MouseButton1Click:Connect(function()
    SetMinimized(false)
    DashButton.Visible = true
end)

-- Tombol garis (—) di pojok kanan atas, menyatu dengan title bar.
DashButton = Instance.new("TextButton")
DashButton.Name = "MinimizeDash"
DashButton.Size = UDim2.new(0, 44, 0, 32)
DashButton.Position = UDim2.new(1, -56, 0, 12)
DashButton.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
DashButton.TextColor3 = Color3.fromRGB(255, 255, 255)
DashButton.Text = "—"
DashButton.TextSize = 20
DashButton.Font = Enum.Font.GothamBold
DashButton.Visible = true
DashButton.Parent = IconGui
local dashCorner = Instance.new("UICorner")
dashCorner.CornerRadius = UDim.new(0, 8)
dashCorner.Parent = DashButton
DashButton.MouseButton1Click:Connect(function()
    DashButton.Visible = false
    SetMinimized(true)
end)

-- Icon bisa digeser.
local dragging = false
local dragStart = nil
local startPos = nil
IconButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = IconButton.Position
    end
end)
IconButton.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local delta = input.Position - dragStart
        IconButton.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)
IconButton.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

MainTab:CreateSection("Status")
StatusLabel = MainTab:CreateLabel("Status: waiting for first scan...")
MainTab:CreateSection("Target Settings")

local MutationOptions = { "Any" }
for _, data in ipairs(MutationData) do
    table.insert(
        MutationOptions,
        string.format("%s x%s", data.Name, tostring(data.Multiplier))
    )
end

MainTab:CreateDropdown({
    Name = "Target Mutation",
    Options = MutationOptions,
    CurrentOption = { "Any" },
    Flag = "TargetMutationV2",
    Callback = function(option)
        local selected = type(option) == "table" and option[1] or option
        if selected == "Any" then
            Settings.TargetMutation = "Any"
        else
            Settings.TargetMutation = NormalizeMutation(selected) or "Any"
        end
        LastTarget = nil
        LastNotifiedKey = nil
        EmptyScans = 0
    end,
})


local PriorityOptions = { "Any mutation", "None" }
local WantedOptions = {}
for _, data in ipairs(MutationData) do
    table.insert(PriorityOptions, data.Name)
    table.insert(WantedOptions, data.Name)
end

for index = 1, 3 do
    local key = "Priority" .. index
    MainTab:CreateDropdown({
        Name = "Priority " .. index,
        Options = PriorityOptions,
        CurrentOption = { index == 1 and "Any mutation" or "None" },
        Flag = key,
        Callback = function(option)
            local selected = type(option) == "table" and option[1] or option
            Settings[key] = selected
            LastTarget = nil
            EmptyScans = 0
        end,
    })
end

MainTab:CreateDropdown({
    Name = "Wanted Mutations (multi)",
    Options = WantedOptions,
    CurrentOption = {},
    MultipleOptions = true,
    Flag = "WantedMutations",
    Callback = function(options)
        Settings.WantedMutations = {}
        if type(options) == "table" then
            for _, name in ipairs(options) do
                Settings.WantedMutations[name] = true
            end
        end
        LastTarget = nil
        EmptyScans = 0
    end,
})

local ZoneOptions = { "Auto" }
for zone = 1, 29 do
    table.insert(ZoneOptions, tostring(zone))
end
MainTab:CreateDropdown({
    Name = "Zone",
    Options = ZoneOptions,
    CurrentOption = { "Auto" },
    Flag = "Zone",
    Callback = function(option)
        Settings.Zone = type(option) == "table" and option[1] or option
        LastTarget = nil
        EmptyScans = 0
    end,
})

MainTab:CreateSlider({
    Name = "Min Giant %",
    Range = { 0, 1000 },
    Increment = 50,
    Suffix = "%",
    CurrentValue = Settings.MinGiantPercent,
    Flag = "MinGiantPercent",
    Callback = function(value)
        Settings.MinGiantPercent = value
        LastTarget = nil
    end,
})

MainTab:CreateToggle({
    Name = "Auto Teleport",
    CurrentValue = Settings.AutoTeleport,
    -- Tanpa Flag: tidak tersimpan, tiap run manual harus dinyalakan dulu.
    Callback = function(value)
        Settings.AutoTeleport = value
        if value then
            LastTarget = nil
        end
    end,
})

MainTab:CreateToggle({
    Name = "Auto Server Hop",
    CurrentValue = Settings.AutoHop,
    -- Tanpa Flag: tidak tersimpan, tiap run manual harus dinyalakan dulu.
    Callback = function(value)
        Settings.AutoHop = value
        EmptyScans = 0
        if value then
            PrefetchNextServers()
        end
    end,
})



MainTab:CreateSlider({
    Name = "Scan Interval (s)",
    Range = { 0.5, 5 },
    Increment = 0.5,
    Suffix = "s",
    CurrentValue = Settings.ScanInterval,
    Flag = "ScanInterval",
    Callback = function(value)
        Settings.ScanInterval = value
    end,
})


MainTab:CreateSection("Farm")

MainTab:CreateToggle({
    Name = "🪓 Auto Chop",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoChop = value
        LastTarget = nil
        Notify("Neoel Hub", "Auto Chop: " .. tostring(value), 2)
        SetStatus("Status: Auto Chop " .. tostring(value))
        if value then
            task.spawn(function()
                local ok, err = pcall(HandleScan)
                if not ok then warn("[Neoel Hub] AutoChop scan:", err) end
            end)
        end
    end,
})

MainTab:CreateToggle({
    Name = "Mutation Only (Chop)",
    CurrentValue = true,
    Callback = function(value)
        Settings.MutationOnly = value
    end,
})

MainTab:CreateSlider({
    Name = "Max Chop Time (s)",
    Range = { 5, 180 },
    Increment = 5,
    Suffix = "s",
    CurrentValue = Settings.MaxChopTime,
    Flag = "MaxChopTime",
    Callback = function(value)
        Settings.MaxChopTime = value
    end,
})

MainTab:CreateToggle({
    Name = "Hover Carry",
    CurrentValue = false,
    Callback = function(value)
        Settings.HoverCarry = value
        if value then
            GatePosition = nil
            StartHoverLoop()
        end
    end,
})

MainTab:CreateSlider({
    Name = "Hover Speed",
    Range = { 16, 250 },
    Increment = 1,
    CurrentValue = Settings.HoverSpeed,
    Flag = "HoverSpeed",
    Callback = function(value)
        Settings.HoverSpeed = value
    end,
})


MainTab:CreateToggle({
    Name = "🍫 Auto Chop Chocolate",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoChopChocolate = value
        LastTarget = nil
    end,
})

MainTab:CreateSlider({
    Name = "Swing Cooldown (s)",
    Range = { 0.1, 1 },
    Increment = 0.05,
    Suffix = "s",
    CurrentValue = Settings.SwingCooldown,
    Flag = "SwingCooldown",
    Callback = function(value)
        Settings.SwingCooldown = value
    end,
})

MainTab:CreateSection("Utility")

MainTab:CreateToggle({
    Name = "Auto Bubble (Training)",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoBubble = value
        Notify("Neoel Hub", "Auto Bubble: " .. tostring(value), 2)
        if value then
            task.spawn(function()
                while Settings.AutoBubble and Generation == State.Generation do
                    for _, descendant in ipairs(Workspace:GetDescendants()) do
                        if not Settings.AutoBubble then break end
                        local name = string.lower(descendant.Name)
                        if descendant:IsA("ProximityPrompt")
                            and (string.find(name, "bubble", 1, true)
                                or string.find(name, "train", 1, true)) then
                            pcall(function()
                                fireproximityprompt(descendant, descendant.HoldDuration)
                            end)
                        elseif descendant:IsA("ClickDetector")
                            and string.find(name, "bubble", 1, true) then
                            pcall(function() fireclickdetector(descendant) end)
                        end
                    end
                    task.wait(1)
                end
            end)
        end
    end,
})
MainTab:CreateDropdown({
    Name = "Travel Method",
    Options = { "Instant", "Reset" },
    CurrentOption = { "Instant" },
    Callback = function(value)
        local v = type(value) == "table" and value[1] or value
        Settings.TravelMethod = v
        Notify("Neoel Hub", "Travel Method: " .. tostring(v), 2)
    end,
})
MainTab:CreateToggle({
    Name = "Auto Zone",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoZone = value
        if value then Settings.Zone = "Auto" end
        Notify("Neoel Hub", "Auto Zone: " .. tostring(value), 2)
    end,
})
MainTab:CreateToggle({
    Name = "Chop Lower Zones For Mutations",
    CurrentValue = false,
    Callback = function(value)
        Settings.ChopLowerZones = value
        Notify("Neoel Hub", "Chop Lower Zones: " .. tostring(value), 2)
    end,
})
MainTab:CreateToggle({
    Name = "No Collision While Walking",
    CurrentValue = false,
    Callback = function(value)
        Settings.NoCollision = value
        task.spawn(function()
            while Settings.NoCollision and Generation == State.Generation do
                local char = LocalPlayer.Character
                if char then
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") then part.CanCollide = false end
                    end
                end
                task.wait(0.5)
            end
        end)
    end,
})
MainTab:CreateToggle({
    Name = "Auto Train",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoTrain = value
        Notify("Neoel Hub", "Auto Train: " .. tostring(value), 2)
        if value then
            task.spawn(function()
                while Settings.AutoTrain and Generation == State.Generation do
                    for _, descendant in ipairs(Workspace:GetDescendants()) do
                        if not Settings.AutoTrain then break end
                        local name = string.lower(descendant.Name)
                        if descendant:IsA("ProximityPrompt")
                            and (string.find(name, "train", 1, true) or string.find(name, "bubble", 1, true)) then
                            pcall(function() fireproximityprompt(descendant, descendant.HoldDuration) end)
                        end
                    end
                    task.wait(1)
                end
            end)
        end
    end,
})
MainTab:CreateToggle({
    Name = "Equip Best Pets",
    CurrentValue = false,
    Callback = function(value)
        Settings.EquipBestPets = value
        task.spawn(function()
            while Settings.EquipBestPets and Generation == State.Generation do
                pcall(function()
                    local remotes = game:GetService("ReplicatedStorage"):WaitForChild("EggGame"):WaitForChild("Remotes")
                    local remote = remotes:FindFirstChild("EquipBestPets")
                    if remote then
                        if remote:IsA("RemoteEvent") then remote:FireServer()
                        elseif remote:IsA("RemoteFunction") then remote:InvokeServer() end
                    end
                end)
                task.wait(1.5)
            end
        end)
    end,
})
MainTab:CreateToggle({
    Name = "Auto Upgrade Pen",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoUpgradePen = value
        task.spawn(function()
            while Settings.AutoUpgradePen and Generation == State.Generation do
                pcall(function()
                    local remotes = game:GetService("ReplicatedStorage"):WaitForChild("EggGame"):WaitForChild("Remotes")
                    local remote = remotes:FindFirstChild("UpgradePen")
                    if remote then
                        if remote:IsA("RemoteEvent") then remote:FireServer()
                        elseif remote:IsA("RemoteFunction") then remote:InvokeServer() end
                    end
                end)
                task.wait(1.5)
            end
        end)
    end,
})
MainTab:CreateToggle({
    Name = "Auto Upgrade Training",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoUpgradeTraining = value
        task.spawn(function()
            while Settings.AutoUpgradeTraining and Generation == State.Generation do
                pcall(function()
                    local remotes = game:GetService("ReplicatedStorage"):WaitForChild("EggGame"):WaitForChild("Remotes")
                    local remote = remotes:FindFirstChild("TrainUpgrade")
                    if remote then
                        if remote:IsA("RemoteEvent") then remote:FireServer()
                        elseif remote:IsA("RemoteFunction") then remote:InvokeServer() end
                    end
                end)
                task.wait(1.5)
            end
        end)
    end,
})
MainTab:CreateToggle({
    Name = "Auto Collect Fallen Fruit",
    CurrentValue = false,
    Callback = function(value)
        Settings.AutoCollectFruit = value
        Notify("Neoel Hub", "Auto Collect Fruit: " .. tostring(value), 2)
        task.spawn(function()
            while Settings.AutoCollectFruit and Generation == State.Generation do
                local folder = Workspace:FindFirstChild("GroundFruits")
                if folder then
                    for _, fruit in ipairs(folder:GetChildren()) do
                        if not Settings.AutoCollectFruit then break end
                        if fruit:IsA("Model") then
                            local part = fruit:FindFirstChildWhichIsA("BasePart", true)
                            local char = LocalPlayer.Character
                            local root = char and char:FindFirstChild("HumanoidRootPart")
                            if part and root then
                                root.CFrame = part.CFrame * CFrame.new(0, 3, 4)
                                task.wait(0.3)
                                for _, d in ipairs(fruit:GetDescendants()) do
                                    if d:IsA("ProximityPrompt") then
                                        pcall(function() fireproximityprompt(d, d.HoldDuration) end)
                                    end
                                end
                            end
                        end
                        task.wait(0.5)
                    end
                end
                task.wait(1)
            end
        end)
    end,
})
MainTab:CreateButton({
    Name = "Stop Everything",
    Callback = function()
        Settings.AutoChop = false
        Settings.AutoTeleport = false
        Settings.AutoServerHop = false
        Settings.HoverCarry = false
        Settings.AutoBubble = false
        Settings.AutoTrain = false
        Settings.NoCollision = false
        StopSearch()
        Notify("Neoel Hub", "Stop Everything", 2)
    end,
})
MainTab:CreateToggle({
    Name = "Anti-AFK",
    CurrentValue = false,
    Callback = function(value)
        Settings.AntiAFK = value
        if value then StartAntiAFK() end
    end,
})

MainTab:CreateToggle({
    Name = "Hide Decoration",
    CurrentValue = false,
    Callback = function(value)
        Settings.HideDecoration = value
        SetHideDecoration(value)
    end,
})

MainTab:CreateToggle({
    Name = "Notify Tree",
    CurrentValue = true,
    Flag = "NotifyTree",
    Callback = function(value)
        Settings.NotifyTree = value
    end,
})

MainTab:CreateSection("Search")

MainTab:CreateToggle({
    Name = "Start Search",
    CurrentValue = false,
    Callback = function(value)
        Notify("Neoel Hub", "Start Search: " .. tostring(value), 2)
        if value then
            StartSearch()
        else
            StopSearch()
        end
    end,
})

MainTab:CreateButton({
    Name = "Scan Once",
    Callback = function()
        task.spawn(function()
            local ok, err = pcall(HandleScan)
            if not ok then
                warn("[NEOEL HUB] Scan error:", err)
            end
        end)
    end,
})

MainTab:CreateSection("Utility")
MainTab:CreateButton({
    Name = "Scan Mutasi",
    Callback = function()
        local ok, bestOverall, bestMatch = pcall(ScanTrees)
        if ok and bestOverall then
            Notify("Scan Mutasi", "Best: " .. bestOverall.Mutation .. " di " .. tostring(bestOverall.Zone), 5)
        else
            Notify("Scan Mutasi", "Tidak ada mutasi terdeteksi.", 3)
        end
        pcall(HandleScan)
    end,
})
MainTab:CreateButton({
    Name = "Speed 100",
    Callback = function()
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.WalkSpeed = 100 end
    end,
})
MainTab:CreateButton({
    Name = "Jump 120",
    Callback = function()
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.UseJumpPower = true
            humanoid.JumpPower = 120
        end
    end,
})
MainTab:CreateButton({
    Name = "Reset Speed",
    Callback = function()
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.WalkSpeed = 16
            humanoid.JumpPower = 50
        end
    end,
})

MainTab:CreateButton({
    Name = "Debug Nearest Tree",
    Callback = function()
        local rootPart = GetRootPart()
        local playerPosition = rootPart and rootPart.Position or Vector3.zero
        local nearest, nearestDist = nil, math.huge
        for _, item in ipairs(GetTreeModels()) do
            local hitbox = item.Instance:FindFirstChild("Hitbox")
            if hitbox then
                local dist = (hitbox.Position - playerPosition).Magnitude
                if dist < nearestDist then
                    nearest, nearestDist = item, dist
                end
            end
        end
        if not nearest then
            Notify("Neoel Hub", "No tree found.", 3)
            return
        end
        local tree = nearest.Instance
        local lines = {
            "Tree: " .. tree.Name .. " | " .. tostring(nearest.Zone),
            "Mutation: " .. tostring(BestMutationOf(tree)),
        }
        local ok, attributes = pcall(function() return tree:GetAttributes() end)
        if ok then
            for key, value in pairs(attributes) do
                table.insert(lines, "Attr " .. tostring(key) .. " = " .. tostring(value))
            end
        end
        for _, descendant in ipairs(tree:GetDescendants()) do
            if descendant:IsA("ValueBase") then
                table.insert(lines, descendant.ClassName .. " " .. descendant.Name .. " = " .. tostring(descendant.Value))
            elseif descendant:IsA("TextLabel") and descendant.Text ~= "" then
                table.insert(lines, "Text " .. descendant.Name .. " = " .. descendant.Text)
            end
        end
        local dump = table.concat(lines, "\n")
        if type(setclipboard) == "function" then
            setclipboard(dump)
        end
        Notify("Debug Nearest Tree", dump, 10)
        SetStatus("Status: " .. lines[1] .. " | " .. lines[2])
    end,
})

MainTab:CreateButton({
    Name = "Server Hop Now",
    Callback = function()
        ServerHop()
    end,
})

local MarketTab = Window:CreateTab("Market", 4483362458)
MarketTab:CreateSection("Auto Buy")
local MarketSettings = {
    Category = "Fruit",
    BuyFruit = false,
    BuyEgg = false,
    BuyPet = false,
    Mutation = "Any mutation",
    FruitName = "Any fruit",
    EggName = "Any egg",
    PetName = "Any pet",
    MaxPrice = 1000000,
    AutoBuy = false,
    MaxQuantity = 1,
    MaxTotalSpend = 1000000,
    ConfirmBeforeBuy = true,
    ExactMatchOnly = true,
}
MarketTab:CreateDropdown({
    Name = "Category to Buy",
    Options = { "Fruit", "Egg", "Pet" },
    CurrentOption = { "Fruit" },
    MultipleOptions = false,
    Callback = function(option)
        local selected = type(option) == "table" and option[1] or option
        MarketSettings.Category = selected
        MarketSettings.BuyFruit = selected == "Fruit"
        MarketSettings.BuyEgg = selected == "Egg"
        MarketSettings.BuyPet = selected == "Pet"
        Notify("Market", "Category: " .. tostring(selected), 2)
    end,
})
MarketTab:CreateToggle({
    Name = "Buy Fruit",
    CurrentValue = false,
    Callback = function(value) MarketSettings.BuyFruit = value end,
})
MarketTab:CreateToggle({
    Name = "Buy Egg",
    CurrentValue = false,
    Callback = function(value) MarketSettings.BuyEgg = value end,
})
MarketTab:CreateToggle({
    Name = "Buy Pet",
    CurrentValue = false,
    Callback = function(value) MarketSettings.BuyPet = value end,
})
local marketMutationOptions = { "Any mutation" }
for _, info in ipairs(MutationData) do
    table.insert(marketMutationOptions, info.Name)
end
MarketTab:CreateDropdown({
    Name = "Fruit Name",
    Options = { "Any fruit", "Apple", "Banana", "Strawberry", "Grapes", "Blackberry", "Pear", "Mango", "Pepper", "Pineapple", "Watermelon", "Dragonfruit", "Golden Apple", "Golden Pepper", "Starfruit", "Durian", "Crystal Pomegranate", "Spirit Plum", "Storm Cherry", "Coral Kiwi", "Ember Fig", "Frost Peach", "Star Coconut", "Brass Acorn", "Neon Avocado", "Iron Pinecone", "Plasma Lemon", "Zero-G Melon", "Quantum Berry", "Gravity Papaya" },
    CurrentOption = { "Any fruit" },
    MultipleOptions = false,
    Callback = function(option)
        MarketSettings.FruitName = type(option) == "table" and option[1] or option
    end,
})
MarketTab:CreateDropdown({
    Name = "Egg Name",
    Options = { "Any egg", "Moss Egg", "Sand Egg", "Stone Egg", "Wood Egg", "Water Egg", "Ice Egg", "Slime Egg", "Cloud Egg", "Amethyst Egg", "Storm Egg", "Lava Egg", "Obsidian Egg", "Aurora Egg", "Abyss Egg", "Cosmic Egg", "Crystal Egg", "Spirit Egg", "Thunder Egg", "Coral Egg", "Ember Egg", "Glacier Egg", "Nova Egg", "Steam Egg", "Neon Egg", "Mecha Egg", "Cyber Egg", "Orbit Egg", "Quantum Egg", "Black Hole Egg" },
    CurrentOption = { "Any egg" },
    MultipleOptions = false,
    Callback = function(option)
        MarketSettings.EggName = type(option) == "table" and option[1] or option
    end,
})
MarketTab:CreateDropdown({
    Name = "Pet Name",
    Options = { "Any pet", "Cosmic Aurora Whale", "Planetback Turtle", "Starlure Anglerfish", "Black Hole Cyclops", "Cosmic Black Hole Cyclops" },
    CurrentOption = { "Any pet" },
    MultipleOptions = false,
    Callback = function(option)
        MarketSettings.PetName = type(option) == "table" and option[1] or option
    end,
})
MarketTab:CreateDropdown({
    Name = "Mutation to Buy",
    Options = marketMutationOptions,
    CurrentOption = { "Any mutation" },
    MultipleOptions = false,
    Callback = function(option)
        MarketSettings.Mutation = type(option) == "table" and option[1] or option
    end,
})
MarketTab:CreateSlider({
    Name = "Max Price",
    Range = { 1000, 100000000 },
    Increment = 1000,
    CurrentValue = 1000000,
    Callback = function(value) MarketSettings.MaxPrice = value end,
})
MarketTab:CreateSlider({
    Name = "Max Quantity",
    Range = { 1, 10 },
    Increment = 1,
    CurrentValue = 1,
    Callback = function(value) MarketSettings.MaxQuantity = value end,
})
MarketTab:CreateSlider({
    Name = "Max Total Spend",
    Range = { 1000, 100000000 },
    Increment = 1000,
    CurrentValue = 1000000,
    Callback = function(value) MarketSettings.MaxTotalSpend = value end,
})
MarketTab:CreateToggle({
    Name = "Confirm Before Buy",
    CurrentValue = true,
    Callback = function(value) MarketSettings.ConfirmBeforeBuy = value end,
})
MarketTab:CreateToggle({
    Name = "Exact Match Only",
    CurrentValue = true,
    Callback = function(value) MarketSettings.ExactMatchOnly = value end,
})
MarketTab:CreateToggle({
    Name = "Auto Buy",
    CurrentValue = false,
    Callback = function(value)
        MarketSettings.AutoBuy = value
        if value and MarketSettings.ExactMatchOnly
            and not MarketSettings.BuyFruit and not MarketSettings.BuyEgg and not MarketSettings.BuyPet then
            Notify("Market", "Pilih Buy Fruit, Egg, atau Pet dulu. Auto Buy tidak jalan.", 4)
            MarketSettings.AutoBuy = false
            return
        end
        Notify("Market", "Auto Buy: " .. tostring(value)
            .. " | max " .. tostring(MarketSettings.MaxQuantity)
            .. " item | total max " .. tostring(MarketSettings.MaxTotalSpend), 3)
        if value then
            task.spawn(function()
                while MarketSettings.AutoBuy and Generation == State.Generation do
                    local wanted = {}
                    if MarketSettings.BuyFruit then table.insert(wanted, "Fruit") end
                    if MarketSettings.BuyEgg then table.insert(wanted, "Egg") end
                    if MarketSettings.BuyPet then table.insert(wanted, "Pet") end
                    SetStatus("Status: Market cari " .. table.concat(wanted, ", ")
                        .. " | " .. tostring(MarketSettings.Mutation)
                        .. " | max " .. tostring(MarketSettings.MaxPrice))
                    task.wait(5)
                end
            end)
        end
    end,
})
MarketTab:CreateButton({
    Name = "Debug Market Remotes",
    Callback = function()
        local lines = {}
        local replicated = game:GetService("ReplicatedStorage")
        for _, descendant in ipairs(replicated:GetDescendants()) do
            if descendant:IsA("RemoteEvent") or descendant:IsA("RemoteFunction") then
                local name = string.lower(descendant.Name)
                if string.find(name, "market", 1, true)
                    or string.find(name, "trade", 1, true)
                    or string.find(name, "buy", 1, true)
                    or string.find(name, "listing", 1, true) then
                    table.insert(lines, descendant:GetFullName())
                end
            end
        end
        local dump = #lines > 0 and table.concat(lines, "\n") or "Tidak ada remote market ditemukan."
        if type(setclipboard) == "function" then setclipboard(dump) end
        Notify("Debug Market Remotes", dump, 10)
    end,
})

local LogTab = Window:CreateTab("Server Log", 4483362458)
LogTab:CreateSection("Zone List (this server)")
for zone = 1, 29 do
    local zoneName = "Zone" .. zone
    ZoneLabels[zoneName] = LogTab:CreateLabel(zoneName .. " | waiting scan...")
end
LogTab:CreateSection("Scanned Servers")

CurrentServerLabel = LogTab:CreateLabel(
    "Server sekarang: " .. ShortJobId(game.JobId)
)

LogTab:CreateToggle({
    Name = "Click Log = Join Server",
    CurrentValue = false,
    Callback = function(value)
        Settings.LogClickJoins = value
    end,
})

LogTab:CreateButton({
    Name = "Copy Current Server ID",
    Callback = function()
        if type(setclipboard) == "function" then
            setclipboard(game.JobId)
            Notify("Neoel Hub", "ID server disalin.", 2)
        else
            Notify("Neoel Hub", "ID server: " .. game.JobId, 5)
        end
    end,
})

LogTab:CreateButton({
    Name = "Refresh Log",
    Callback = function()
        RefreshLogUI()
    end,
})

LogTab:CreateButton({
    Name = "Clear Log",
    Callback = function()
        ServerLog = {}
        SaveServerLog()
        RefreshLogUI()
        Notify("Neoel Hub", "Server Log dihapus.", 2)
    end,
})

for index = 1, VISIBLE_LOG_ENTRIES do
    local button
    button = LogTab:CreateButton({
        Name = "— kosong —",
        Callback = function()
            local entry = ServerLog[index]
            if not entry then
                return
            end

            if Settings.LogClickJoins then
                if entry.JobId == game.JobId then
                    Notify("Neoel Hub", "Anda sudah di server ini.", 2)
                else
                    Notify(
                        "Neoel Hub",
                        "Join server " .. ShortJobId(entry.JobId) .. "...",
                        2
                    )
                    TeleportService:TeleportToPlaceWithServer(
                        entry.PlaceId or game.PlaceId,
                        entry.JobId
                    )
                end
            elseif type(setclipboard) == "function" then
                setclipboard(entry.JobId)
                Notify(
                    "Neoel Hub",
                    "ID server " .. ShortJobId(entry.JobId) .. " disalin.",
                    2
                )
            else
                Notify("Neoel Hub", "ID server: " .. entry.JobId, 5)
            end
        end,
    })
    LogButtons[index] = button
end

task.spawn(function()
    BuildCandidateCache()
    UpdateCurrentServerLog(nil, false)
    RefreshLogUI()

    if ResumeSearch then
        StartSearch()
    end
end)

RefreshLogUI()
Notify("Neoel Hub", "Script loaded. Turn on Start Search to begin.", 4)
