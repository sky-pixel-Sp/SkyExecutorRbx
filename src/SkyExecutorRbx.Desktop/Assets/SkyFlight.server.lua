-- SkyExecutorRbx Flight Lab - server authority layer
-- Install as a Script in ServerScriptService of an experience you own or may modify.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CONFIG = {
    AllowedUserIds = { __ALLOWED_USER_IDS__ },
    MaxSpeed = __MAX_SPEED__,
}

local remote = ReplicatedStorage:FindFirstChild("SkyFlightRemote")
if remote and not remote:IsA("RemoteEvent") then
    remote:Destroy()
    remote = nil
end

if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "SkyFlightRemote"
    remote.Parent = ReplicatedStorage
end

local flightStates = {}

local function isAuthorized(player)
    if RunService:IsStudio() then
        return true
    end

    return table.find(CONFIG.AllowedUserIds, player.UserId) ~= nil
end

local function stopFlight(player)
    local state = flightStates[player]
    if not state then
        return
    end

    flightStates[player] = nil

    if state.LinearVelocity then
        state.LinearVelocity:Destroy()
    end
    if state.AlignOrientation then
        state.AlignOrientation:Destroy()
    end
    if state.Attachment then
        state.Attachment:Destroy()
    end
    if state.Humanoid and state.Humanoid.Parent then
        state.Humanoid.AutoRotate = state.PreviousAutoRotate
        state.Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end

local function startFlight(player)
    stopFlight(player)

    local character = player.Character
    if not character then
        return
    end

    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then
        return
    end

    local attachment = Instance.new("Attachment")
    attachment.Name = "SkyFlightAttachment"
    attachment.Parent = root

    local linearVelocity = Instance.new("LinearVelocity")
    linearVelocity.Name = "SkyFlightVelocity"
    linearVelocity.Attachment0 = attachment
    linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
    linearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    linearVelocity.ForceLimitsEnabled = true
    linearVelocity.ForceLimitMode = Enum.ForceLimitMode.Magnitude
    linearVelocity.MaxForce = 1000000
    linearVelocity.VectorVelocity = Vector3.zero
    linearVelocity.Parent = root

    local alignOrientation = Instance.new("AlignOrientation")
    alignOrientation.Name = "SkyFlightOrientation"
    alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    alignOrientation.Attachment0 = attachment
    alignOrientation.Responsiveness = 18
    alignOrientation.MaxTorque = 1000000
    alignOrientation.CFrame = root.CFrame
    alignOrientation.Parent = root

    local previousAutoRotate = humanoid.AutoRotate
    humanoid.AutoRotate = false
    humanoid:ChangeState(Enum.HumanoidStateType.Physics)

    flightStates[player] = {
        Attachment = attachment,
        LinearVelocity = linearVelocity,
        AlignOrientation = alignOrientation,
        Humanoid = humanoid,
        PreviousAutoRotate = previousAutoRotate,
        Locked = false,
    }
end

remote.OnServerEvent:Connect(function(player, action, payload)
    if not isAuthorized(player) then
        return
    end

    if action == "Activate" then
        if payload == true then
            startFlight(player)
        else
            stopFlight(player)
        end
        return
    end

    local state = flightStates[player]
    if not state then
        return
    end

    if action == "Lock" then
        state.Locked = payload == true
        if state.Locked and state.LinearVelocity then
            state.LinearVelocity.VectorVelocity = Vector3.zero
        end
        return
    end

    if action ~= "Move" or typeof(payload) ~= "table" then
        return
    end

    local direction = payload.Direction
    local look = payload.Look

    if typeof(direction) ~= "Vector3" or typeof(look) ~= "Vector3" then
        return
    end

    if direction.Magnitude > 1.05 or look.Magnitude > 1.05 then
        return
    end

    if not state.LinearVelocity or not state.LinearVelocity.Parent then
        stopFlight(player)
        return
    end

    if state.Locked then
        state.LinearVelocity.VectorVelocity = Vector3.zero
        return
    end

    local speed = math.clamp(CONFIG.MaxSpeed, 10, 160)
    state.LinearVelocity.VectorVelocity = direction * speed

    local flatLook = Vector3.new(look.X, 0, look.Z)
    if flatLook.Magnitude > 0.01 and state.AlignOrientation and state.Humanoid then
        local root = state.Humanoid.Parent and state.Humanoid.Parent:FindFirstChild("HumanoidRootPart")
        if root then
            state.AlignOrientation.CFrame = CFrame.lookAt(
                root.Position,
                root.Position + flatLook.Unit
            )
        end
    end
end)

local function bindPlayer(player)
    player.CharacterAdded:Connect(function()
        stopFlight(player)
    end)
end

Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(stopFlight)

for _, player in ipairs(Players:GetPlayers()) do
    bindPlayer(player)
end