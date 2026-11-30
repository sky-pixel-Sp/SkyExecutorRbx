-- SkyExecutorRbx Flight Lab - local input and camera layer
-- Install as a LocalScript in StarterPlayer > StarterPlayerScripts.
-- Camera Lock changes only CameraSubject; it does not override Shift Lock mouse settings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CONFIG = {
    ToggleKey = Enum.KeyCode.__TOGGLE_KEY__,
    ForwardKey = Enum.KeyCode.__FORWARD_KEY__,
    BackwardKey = Enum.KeyCode.__BACKWARD_KEY__,
    LeftKey = Enum.KeyCode.__LEFT_KEY__,
    RightKey = Enum.KeyCode.__RIGHT_KEY__,
    AscendKey = Enum.KeyCode.__ASCEND_KEY__,
    DescendKey = Enum.KeyCode.__DESCEND_KEY__,
    CameraLockKey = Enum.KeyCode.__LOCK_KEY__,
    CameraTargetName = "__TARGET_USERNAME__",
}

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SkyFlightRemote")
local flightActive = false
local cameraLockActive = false
local lastSend = 0
local SEND_INTERVAL = 0.05

local function getOwnHumanoid()
    local character = player.Character
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

local function getCamera()
    return workspace.CurrentCamera
end

local function findCameraTarget()
    local targetName = string.lower(string.gsub(CONFIG.CameraTargetName, "^%s*(.-)%s*$", "%1"))
    if targetName == "" then
        return nil
    end

    for _, candidate in ipairs(Players:GetPlayers()) do
        if candidate ~= player and string.lower(candidate.Name) == targetName then
            return candidate
        end
    end

    return nil
end

local function restoreOwnCamera()
    local camera = getCamera()
    local ownHumanoid = getOwnHumanoid()
    if camera and ownHumanoid then
        -- Keep CameraType unchanged (normally Custom) so Roblox camera controls,
        -- including Shift Lock, retain control of mouse behaviour and rotation.
        camera.CameraSubject = ownHumanoid
    end
end

local function setCameraLock(enabled)
    if not enabled then
        cameraLockActive = false
        restoreOwnCamera()
        return
    end

    local target = findCameraTarget()
    local targetHumanoid = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    if not targetHumanoid or targetHumanoid.Health <= 0 then
        warn("[SkyExecutorRbx] Camera target not found or has no living Humanoid. Check the exact Roblox username in the desktop app.")
        cameraLockActive = false
        return
    end

    local camera = getCamera()
    if not camera then
        return
    end

    cameraLockActive = true
    -- Do not set CameraType.Scriptable and do not touch UserInputService.MouseBehavior.
    -- The default Roblox camera controller remains active, so Shift Lock stays available.
    camera.CameraSubject = targetHumanoid
end

local function toggleCameraLock()
    setCameraLock(not cameraLockActive)
end

local function toggleFlight()
    flightActive = not flightActive
    remote:FireServer("Activate", flightActive)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    if input.KeyCode == CONFIG.ToggleKey then
        toggleFlight()
    elseif input.KeyCode == CONFIG.CameraLockKey then
        toggleCameraLock()
    end
end)

local function isDown(keyCode)
    return UserInputService:IsKeyDown(keyCode)
end

RunService.Heartbeat:Connect(function()
    if not flightActive then
        return
    end

    local now = os.clock()
    if now - lastSend < SEND_INTERVAL then
        return
    end
    lastSend = now

    local camera = getCamera()
    if not camera then
        return
    end

    local look = camera.CFrame.LookVector
    local right = camera.CFrame.RightVector
    local forwardFlat = Vector3.new(look.X, 0, look.Z)
    local rightFlat = Vector3.new(right.X, 0, right.Z)

    if forwardFlat.Magnitude > 0.001 then
        forwardFlat = forwardFlat.Unit
    end
    if rightFlat.Magnitude > 0.001 then
        rightFlat = rightFlat.Unit
    end

    local direction = Vector3.zero
    if isDown(CONFIG.ForwardKey) then
        direction += forwardFlat
    end
    if isDown(CONFIG.BackwardKey) then
        direction -= forwardFlat
    end
    if isDown(CONFIG.RightKey) then
        direction += rightFlat
    end
    if isDown(CONFIG.LeftKey) then
        direction -= rightFlat
    end
    if isDown(CONFIG.AscendKey) then
        direction += Vector3.yAxis
    end
    if isDown(CONFIG.DescendKey) then
        direction -= Vector3.yAxis
    end

    if direction.Magnitude > 1 then
        direction = direction.Unit
    end

    remote:FireServer("Move", {
        Direction = direction,
        Look = look.Unit,
    })
end)

local function watchTarget(candidate)
    candidate.CharacterAdded:Connect(function(character)
        if not cameraLockActive then
            return
        end

        local humanoid = character:WaitForChild("Humanoid", 10)
        if humanoid and cameraLockActive then
            local camera = getCamera()
            if camera then
                camera.CameraSubject = humanoid
            end
        end
    end)
end

for _, candidate in ipairs(Players:GetPlayers()) do
    if candidate ~= player then
        watchTarget(candidate)
    end
end

Players.PlayerAdded:Connect(function(candidate)
    if candidate ~= player then
        watchTarget(candidate)
    end
end)

Players.PlayerRemoving:Connect(function(leavingPlayer)
    if cameraLockActive and string.lower(leavingPlayer.Name) == string.lower(CONFIG.CameraTargetName) then
        cameraLockActive = false
        restoreOwnCamera()
    end
end)

player.CharacterAdded:Connect(function()
    flightActive = false
    if cameraLockActive then
        cameraLockActive = false
    end
    task.defer(restoreOwnCamera)
end)