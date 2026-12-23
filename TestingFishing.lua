-- Bootstrapper (outside Actor)
local function findActor(name: string)
    if type(get_actors) ~= "function" then
        return nil, "get_actors missing"
    end
    for _, v in ipairs(get_actors()) do
        if v.Name == name then
            return v
        end
    end
    return nil, name .. " actor not found"
end

local actor, actorErr = findActor("ClientHandlers")
if not actor then
    warn("[auto fish] startup aborted:", actorErr)
    return
end

run_on_actor(actor, [==[
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local ReplicatedFirst = game:GetService("ReplicatedFirst")
    local HttpService = game:GetService("HttpService")
    local VirtualUser = game:GetService("VirtualUser")
    local CoreGui = game:GetService("CoreGui")

    local player = Players.LocalPlayer
    if not player then return end

    local config = {
        arriveDistance = 5,
        repathInterval = 0.18,
        moveTimeout = 60,
        stuckTime = 1.0,

        startTimeout = 10,
        startWaitTimeout = 6,
        minigameTimeout = 25,
        resultTimeout = 5,
        resultHoldTime = 1.25,
        betweenCasts = 0.5,
        spotBlacklistTtl = 30,
        maxConsecutiveFailures = 5,

        -- Read-only stop-and-go minigame pacing (no spoofing)
        targetMargin = 0.04,
        minTapDelay = 0.08,
        maxTapDelay = 0.13,
        stopHoldMin = 0.14,
        stopHoldMax = 0.30,
        reactionDelayMin = 0.08,
        reactionDelayMax = 0.20,
        enableReelInput = false,
    }

    local sessionKey = "__OvernightAutoFish"
    local session = HttpService:GenerateGUID(false)
    player:SetAttribute(sessionKey, session)
    task.wait(0.1)

    local enabled = true
    local connections = {}
    local cleanups = {}

    local function running()
        return enabled and player:GetAttribute(sessionKey) == session
    end

    local function track(conn)
        table.insert(connections, conn)
        return conn
    end

    local function onCleanup(fn)
        table.insert(cleanups, fn)
    end

    local function cleanupAll()
        for _, conn in ipairs(connections) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(connections)

        for _, fn in ipairs(cleanups) do
            pcall(fn)
        end
        table.clear(cleanups)
    end

    local function safeWait(parent: Instance?, childName: string, timeout: number?)
        if not parent then return nil end
        local inst = parent:WaitForChild(childName, timeout or 10)
        if not inst then
            warn("[auto fish] missing:", parent:GetFullName() .. "." .. childName)
        end
        return inst
    end

    local function safeRequire(moduleScript: Instance?)
        if not moduleScript then return nil end
        local ok, res = pcall(require, moduleScript)
        if not ok then
            warn("[auto fish] require failed:", moduleScript:GetFullName(), res)
            return nil
        end
        return res
    end

    -- Load SimplePath safely
    local SimplePath
    do
        local okSrc, src = pcall(function()
            return game:HttpGet("https://raw.githubusercontent.com/ahmicy/simplepath/main/src/SimplePath.lua")
        end)
        if okSrc and type(src) == "string" then
            local loader = loadstring(src)
            if type(loader) == "function" then
                local okMod, mod = pcall(loader)
                if okMod and type(mod) == "table" and type(mod.new) == "function" then
                    SimplePath = mod
                end
            end
        end
    end

    if not SimplePath then
        warn("[auto fish] failed to load SimplePath")
        return
    end

    local Fishing = safeRequire(safeWait(safeWait(ReplicatedStorage, "Packets", 10), "Fishing", 10))
    local fishingClient = safeWait(safeWait(ReplicatedFirst, "ClientHandlers", 10), "FishingClient", 10)
    local FishUI = safeRequire(safeWait(fishingClient, "FishUI", 10))
    local fishingPoints = safeWait(safeWait(safeWait(workspace, "Map", 10), "Miscs", 10), "FishingPoints", 10)

    if not (Fishing and FishUI and fishingPoints) then
        warn("[auto fish] missing required game modules/folders")
        return
    end

    -- Anti-idle
    track(player.Idled:Connect(function()
        if not running() then return end
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end))

    local function getCharacter()
        local character = player.Character or player.CharacterAdded:Wait()
        local humanoid = character:WaitForChild("Humanoid")
        local root = character:WaitForChild("HumanoidRootPart")
        character.PrimaryPart = root
        return character, humanoid, root
    end

    -- 1. Path Controller
    local function createPathController()
        local path
        local pathCharacter
        local pathConns = {}

        local function clearPathConns()
            for _, conn in ipairs(pathConns) do
                pcall(function() conn:Disconnect() end)
            end
            table.clear(pathConns)
        end

        local function destroyPath()
            clearPathConns()
            if path then
                pcall(function() path:Destroy() end)
                path = nil
            end
            pathCharacter = nil
        end

        local function stopPath(currentPath)
            local target = currentPath or path
            if target and target.Status == SimplePath.StatusType.Active then
                pcall(function() target:Stop() end)
            end
        end

        local function getPath()
            local character, humanoid, root = getCharacter()
            if pathCharacter ~= character then
                destroyPath()
                pathCharacter = character
                path = SimplePath.new(
                    character,
                    {
                        AgentRadius = 2,
                        AgentHeight = 5,
                        AgentCanJump = true,
                        AgentCanClimb = true,
                        WaypointSpacing = 4,
                    },
                    {
                        TIME_VARIANCE = 0.07,
                        COMPARISON_CHECKS = 2,
                        JUMP_WHEN_STUCK = true,
                    }
                )

                table.insert(pathConns, path.Error:Connect(function(errorType)
                    if errorType == SimplePath.ErrorType.AgentStuck then
                        humanoid.Jump = true
                        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                    end
                end))

                table.insert(pathConns, path.Blocked:Connect(function()
                    humanoid.Jump = true
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                end))
            end
            return path, character, humanoid, root
        end

        local function walkTo(goal: Vector3, distance: number, invalid: (() -> boolean)?)
            local currentPath, character, humanoid, root = getPath()
            local started = os.clock()
            local lastTick = started
            local lastPosition = root.Position
            local stuckFor = 0

            while running() do
                if player.Character ~= character or not root.Parent then
                    stopPath(currentPath)
                    return false, "respawn"
                end
                if invalid and invalid() then
                    stopPath(currentPath)
                    return false, "invalid"
                end
                if (root.Position - goal).Magnitude <= distance then
                    stopPath(currentPath)
                    return true, "arrived"
                end
                if os.clock() - started >= config.moveTimeout then
                    stopPath(currentPath)
                    return false, "timeout"
                end

                local ok = pcall(function()
                    currentPath:Run(goal)
                end)

                task.wait(ok and config.repathInterval or 0.35)

                local now = os.clock()
                local dt = now - lastTick
                lastTick = now

                if not ok then
                    humanoid.Jump = true
                end

                local moved = (root.Position - lastPosition).Magnitude
                if moved < 0.12 then
                    stuckFor += dt
                else
                    stuckFor = 0
                end

                if stuckFor >= config.stuckTime then
                    humanoid.Jump = true
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                    task.wait(0.15)
                    pcall(function() currentPath:Run(goal) end)
                    stuckFor = 0
                end

                lastPosition = root.Position
            end

            stopPath(currentPath)
            return false, "stopped"
        end

        return {
            walkTo = walkTo,
            stop = stopPath,
            destroy = destroyPath,
        }
    end

    -- 2. Read-Only FishUI Adapter + Minigame Controller
    local FishAdapter = {}

    function FishAdapter.read(ui)
        if not ui then return {} end
        local ok, snap = pcall(function()
            return {
                visible = ui.visible == true,
                isFishing = ui.isFishing == true,
                isMinigameMode = ui.isMinigameMode == true,
                isMinigameStarted = ui.isMinigameStarted == true,
                isResultMode = ui.isResultMode == true,
                rewardType = ui.rewardType,
                rewardName = ui.rewardName,
                endingTime = tonumber(ui.endingTime) or 0,
                successPosition = tonumber(ui.successPosition) or 0.5,
                successWidth = tonumber(ui.successWidth) or 0.1,
                fishProgress = tonumber(ui.fishProgress) or 0,
            }
        end)
        return ok and snap or {}
    end

    function FishAdapter.clearResult(ui)
        if not ui then return end
        pcall(function() ui.isResultMode = false end)
    end

    local function createMinigameController()
        local rng = Random.new()
        local phaseState = { fishing = false, started = false, result = false }

        local function logPhaseEvents(snap)
            if snap.isFishing and not phaseState.fishing then
                print("[minigame] cast active")
            end
            if snap.isMinigameStarted and not phaseState.started then
                print("[minigame] started")
            end
            if snap.isResultMode and not phaseState.result then
                print("[minigame] result:", snap.rewardType, snap.rewardName)
            end
            phaseState.fishing = snap.isFishing
            phaseState.started = snap.isMinigameStarted
            phaseState.result = snap.isResultMode
        end

        local function run(ui, onReelInput)
            local startDeadline = os.clock() + config.startWaitTimeout
            local started = false

            while running() and os.clock() < startDeadline do
                local snap = FishAdapter.read(ui)
                logPhaseEvents(snap)
                if not snap.isFishing and not snap.isMinigameMode then
                    return "ended_early"
                end
                if snap.isMinigameMode and snap.isMinigameStarted then
                    started = true
                    break
                end
                task.wait(0.03)
            end

            if not started then
                return "no_minigame"
            end

            task.wait(rng:NextNumber(config.reactionDelayMin, config.reactionDelayMax))

            local deadline = os.clock() + config.minigameTimeout
            while running() and os.clock() < deadline do
                local snap = FishAdapter.read(ui)
                logPhaseEvents(snap)
                if not snap.isFishing or snap.isResultMode then
                    break
                end

                local target = snap.successPosition
                local current = snap.fishProgress

                if target < (current - config.targetMargin) then
                    task.wait(rng:NextNumber(config.stopHoldMin, config.stopHoldMax))
                    continue
                end

                if current < (target + config.targetMargin)
                    and config.enableReelInput
                    and type(onReelInput) == "function" then
                    pcall(onReelInput, snap)
                    task.wait(rng:NextNumber(config.minTapDelay, config.maxTapDelay))
                else
                    task.wait(0.03)
                end
            end

            return "completed"
        end

        return {
            read = FishAdapter.read,
            run = run,
        }
    end

    local pathCtrl = createPathController()
    local miniCtrl = createMinigameController()
    onCleanup(pathCtrl.destroy)

    local function waitUntil(callback, timeout, rate)
        local deadline = os.clock() + timeout
        repeat
            if callback() then return true end
            task.wait(rate or 0.05)
        until not running() or os.clock() >= deadline
        return callback()
    end

    -- Spot TTL blacklist
    local spotBlacklist = {}
    local function isSpotBlacklisted(spotId)
        local exp = spotBlacklist[spotId]
        if not exp then return false end
        if os.clock() >= exp then
            spotBlacklist[spotId] = nil
            return false
        end
        return true
    end

    local function blacklistSpot(spotId, ttl)
        if spotId ~= nil then
            spotBlacklist[spotId] = os.clock() + (ttl or config.spotBlacklistTtl)
        end
    end

    local function getNearestSpot(rootPos)
        local closest, closestDist = nil, math.huge
        for _, spot in ipairs(fishingPoints:GetChildren()) do
            if spot:IsA("Model") then
                local spotId = spot:GetAttribute("spotId")
                if spotId and not spot:GetAttribute("occupied") and not isSpotBlacklisted(spotId) then
                    local ok, pivot = pcall(function() return spot:GetPivot() end)
                    if ok and pivot then
                        local dist = (rootPos - pivot.Position).Magnitude
                        if dist < closestDist then
                            closest = spot
                            closestDist = dist
                        end
                    end
                end
            end
        end
        return closest, closestDist
    end

    -- Toggle button UI
    local guiParent = (pcall(function() return CoreGui.Name end) and CoreGui) or player:WaitForChild("PlayerGui")
    local oldGui = guiParent:FindFirstChild("AutoFishToggleGui")
    if oldGui then pcall(function() oldGui:Destroy() end) end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "AutoFishToggleGui"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = guiParent

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "ToggleButton"
    toggleBtn.Size = UDim2.fromOffset(145, 42)
    toggleBtn.Position = UDim2.new(0, 16, 0.5, -21)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(35, 130, 85)
    toggleBtn.TextColor3 = Color3.new(1, 1, 1)
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 14
    toggleBtn.Text = "AutoFish: ON"
    toggleBtn.Parent = screenGui

    local function refreshButton()
        toggleBtn.Text = enabled and "AutoFish: ON" or "AutoFish: OFF"
        toggleBtn.BackgroundColor3 = enabled and Color3.fromRGB(35, 130, 85) or Color3.fromRGB(120, 45, 45)
    end

    track(toggleBtn.MouseButton1Click:Connect(function()
        enabled = not enabled
        refreshButton()
        if not enabled then
            pathCtrl.stop()
        end
    end))

    onCleanup(function()
        pcall(function() screenGui:Destroy() end)
    end)

    -- Main loop: walk -> cast on arrival -> minigame -> result (no auto-sell yet)
    local catches = 0
    local failures = 0
    local consecutiveFailures = 0

    print("[auto fish] ready (auto-sell excluded)")

    while player:GetAttribute(sessionKey) == session do
        if not enabled then
            task.wait(0.25)
            continue
        end

        local snap = FishAdapter.read(FishUI)
        if snap.isResultMode then
            FishAdapter.clearResult(FishUI)
            task.wait(0.25)
        end

        local _, _, root = getCharacter()
        local spot, distance = getNearestSpot(root.Position)
        if not spot then
            table.clear(spotBlacklist)
            task.wait(2)
            continue
        end

        local spotId = spot:GetAttribute("spotId")
        local goal = spot:GetPivot().Position

        if distance > config.arriveDistance then
            local reached, reason = pathCtrl.walkTo(goal, config.arriveDistance, function()
                return not spot.Parent or spot:GetAttribute("occupied") == true
            end)
            if not running() then continue end
            if not reached then
                if reason == "invalid" or reason == "timeout" then
                    blacklistSpot(spotId)
                end
                task.wait(0.5)
                continue
            end
        end

        -- Arrived at fishing spot -> start fishing
        waitUntil(function() return FishAdapter.read(FishUI).visible end, 3)
        _, _, root = getCharacter()
        local fresh = FishAdapter.read(FishUI)
        if not fresh.visible or not spot.Parent or spot:GetAttribute("occupied") == true or (root.Position - goal).Magnitude > 10 then
            blacklistSpot(spotId, 10)
            task.wait(0.5)
            continue
        end

        local sent = pcall(function() Fishing.start.send(spotId) end)
        if not sent then
            blacklistSpot(spotId)
            consecutiveFailures += 1
            continue
        end

        local startedFishing = waitUntil(function() return FishAdapter.read(FishUI).isFishing end, config.startTimeout)
        if not running() then continue end
        if not startedFishing then
            blacklistSpot(spotId)
            consecutiveFailures += 1
            task.wait(1)
            continue
        end

        miniCtrl.run(FishUI, nil)
        if not running() then continue end

        waitUntil(function() return FishAdapter.read(FishUI).isResultMode end, config.resultTimeout)
        local result = FishAdapter.read(FishUI)
        if result.isResultMode then
            if result.rewardType == "Fish" then
                catches += 1
                consecutiveFailures = 0
                print("[auto fish] caught", result.rewardName, "| total", catches)
            else
                failures += 1
                consecutiveFailures += 1
                warn("[auto fish]", result.rewardType, "| failures", failures)
            end
            task.wait(config.resultHoldTime)
            FishAdapter.clearResult(FishUI)
        else
            blacklistSpot(spotId, 15)
            consecutiveFailures += 1
        end

        if consecutiveFailures >= config.maxConsecutiveFailures then
            warn("[auto fish] backing off after repeated failures")
            table.clear(spotBlacklist)
            consecutiveFailures = 0
            task.wait(10)
        end

        waitUntil(function() return not FishAdapter.read(FishUI).isMinigameMode end, 3)
        task.wait(config.betweenCasts)
    end

    cleanupAll()
    print("[auto fish] stopped | caught", catches, "| failures", failures)
]==])
