-- SkyExecutorRbx Flight Lab - server authority layer
-- Install as a Script in ServerScriptService of an experience you own or may modify.
-- The server command endpoint exposes only fixed, validated operations. It does not run arbitrary Luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CONFIG = {
    AllowedUserIds = { __ALLOWED_USER_IDS__ },
    MaxSpeed = __MAX_SPEED__,
}

local function getOrCreateRemote(name, className)
    local existing = ReplicatedStorage:FindFirstChild(name)
    if existing and not existing:IsA(className) then
        existing:Destroy()
        existing = nil
    end

    if not existing then
        existing = Instance.new(className)
        existing.Name = name
        existing.Parent = ReplicatedStorage
    end

    return existing
end

local flightRemote = getOrCreateRemote("SkyFlightRemote", "RemoteEvent")
local commandRemote = getOrCreateRemote("SkyServerCommand", "RemoteFunction")
local flightStates = {}
local commandTimestamps = {}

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
    }
end

flightRemote.OnServerEvent:Connect(function(player, action, payload)
    if not isAuthorized(player) then
        return
    end

    if action == "Activate" then
        if payload == true then
            startFlight(player)
        elseif payload == false then
            stopFlight(player)
        end
        return
    end

    local state = flightStates[player]
    if not state then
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

local function getOwnHumanoid(player)
    local character = player.Character
    if not character then
        return nil
    end

    return character:FindFirstChildOfClass("Humanoid")
end

commandRemote.OnServerInvoke = function(player, commandLine)
    if not isAuthorized(player) then
        return false, "Permission denied. This User ID is not on the developer allowlist."
    end

    if typeof(commandLine) ~= "string" or #commandLine == 0 or #commandLine > 120 then
        return false, "Invalid command text."
    end

    local now = os.clock()
    local previous = commandTimestamps[player] or 0
    if now - previous < 0.35 then
        return false, "Please wait briefly before sending another command."
    end
    commandTimestamps[player] = now

    local command, argument = commandLine:match("^%s*(%S+)%s*(.-)%s*$")
    command = string.lower(command or "")
    argument = argument or ""

    if command == "status" then
        return true, string.format(
            "Server online · %d player(s) · max flight speed %d",
            #Players:GetPlayers(),
            math.clamp(CONFIG.MaxSpeed, 10, 160)
        )
    elseif command == "heal" then
        local humanoid = getOwnHumanoid(player)
        if not humanoid or humanoid.Health <= 0 then
            return false, "Your character is unavailable or has been eliminated."
        end
        humanoid.Health = humanoid.MaxHealth
        return true, "Server healed your character."
    elseif command == "walkspeed" then
        local requestedSpeed = tonumber(argument)
        if not requestedSpeed or requestedSpeed % 1 ~= 0 or requestedSpeed < 8 or requestedSpeed > 32 then
            return false, "Usage: walkspeed 8-32"
        end

        local humanoid = getOwnHumanoid(player)
        if not humanoid or humanoid.Health <= 0 then
            return false, "Your character is unavailable or has been eliminated."
        end

        humanoid.WalkSpeed = requestedSpeed
        return true, string.format("Server set your WalkSpeed to %d.", requestedSpeed)
    elseif command == "respawn" then
        task.defer(function()
            if player.Parent == Players then
                player:LoadCharacterAsync()
            end
        end)
        return true, "Server respawn requested."
    end

    return false, "Unknown command. Allowed: status, heal, respawn, walkspeed 8-32."
end

local function bindPlayer(player)
    player.CharacterAdded:Connect(function()
        stopFlight(player)
    end)
end

Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(function(player)
    stopFlight(player)
    commandTimestamps[player] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
    bindPlayer(player)
end