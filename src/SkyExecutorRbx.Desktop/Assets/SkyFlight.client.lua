-- SkyExecutorRbx Flight Lab - local input layer
-- Install as a LocalScript in StarterPlayer > StarterPlayerScripts.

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
    LockKey = Enum.KeyCode.__LOCK_KEY__,
}

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SkyFlightRemote")
local flightActive = false
local positionLocked = false
local lastSend = 0
local SEND_INTERVAL = 0.05

local function toggleFlight()
    flightActive = not flightActive
    if not flightActive then
        positionLocked = false
        remote:FireServer("Lock", false)
    end
    remote:FireServer("Activate", flightActive)
end

local function toggleLock()
    if not flightActive then
        return
    end

    positionLocked = not positionLocked
    remote:FireServer("Lock", positionLocked)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    if input.KeyCode == CONFIG.ToggleKey then
        toggleFlight()
    elseif input.KeyCode == CONFIG.LockKey then
        toggleLock()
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

    if positionLocked then
        remote:FireServer("Move", {
            Direction = Vector3.zero,
            Look = Vector3.new(0, 0, -1),
        })
        return
    end

    local camera = workspace.CurrentCamera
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

player.CharacterAdded:Connect(function()
    flightActive = false
    positionLocked = false
end)