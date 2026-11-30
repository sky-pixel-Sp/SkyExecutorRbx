-- SkyExecutorRbx Developer Console - client UI only
-- Fixed server commands are executed and validated by SkyFlight.server.lua.
-- This intentionally does not compile or evaluate arbitrary Luau from the client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local commandRemote = ReplicatedStorage:WaitForChild("SkyServerCommand", 15)
if not commandRemote or not commandRemote:IsA("RemoteFunction") then
    warn("[SkyExecutorRbx] Server command endpoint is unavailable.")
    return
end

local playerGui = player:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("SkyServerConsole")
if oldGui then
    oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "SkyServerConsole"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 40
gui.Parent = playerGui

local openButton = Instance.new("TextButton")
openButton.Name = "OpenConsole"
openButton.Size = UDim2.fromOffset(72, 30)
openButton.Position = UDim2.fromOffset(18, 150)
openButton.BackgroundColor3 = Color3.fromRGB(111, 76, 205)
openButton.TextColor3 = Color3.fromRGB(255, 255, 255)
openButton.Font = Enum.Font.GothamBold
openButton.TextSize = 12
openButton.Text = "SERVER"
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 8)

local panel = Instance.new("Frame")
panel.Name = "ConsolePanel"
panel.Size = UDim2.fromOffset(420, 260)
panel.Position = UDim2.new(0, 18, 0, 188)
panel.BackgroundColor3 = Color3.fromRGB(13, 18, 30)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 53, 108)
stroke.Thickness = 1
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 12)
title.Size = UDim2.new(1, -64, 0, 24)
title.Font = Enum.Font.GothamBold
title.Text = "SKY SERVER CONSOLE"
title.TextColor3 = Color3.fromRGB(235, 230, 255)
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(28, 26)
closeButton.Position = UDim2.new(1, -40, 0, 10)
closeButton.BackgroundColor3 = Color3.fromRGB(34, 42, 59)
closeButton.TextColor3 = Color3.fromRGB(230, 235, 245)
closeButton.Text = "×"
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 17
closeButton.Parent = panel
Instance.new("UICorner", closeButton).CornerRadius = UDim.new(0, 7)

local subtitle = Instance.new("TextLabel")
subtitle.BackgroundTransparency = 1
subtitle.Position = UDim2.fromOffset(16, 42)
subtitle.Size = UDim2.new(1, -32, 0, 34)
subtitle.Font = Enum.Font.Gotham
subtitle.Text = "Allowlisted server commands · fixed operations only"
subtitle.TextColor3 = Color3.fromRGB(139, 151, 173)
subtitle.TextSize = 10
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.TextWrapped = true
subtitle.Parent = panel

local commandBox = Instance.new("TextBox")
commandBox.ClearTextOnFocus = false
commandBox.Position = UDim2.fromOffset(16, 84)
commandBox.Size = UDim2.new(1, -112, 0, 36)
commandBox.BackgroundColor3 = Color3.fromRGB(8, 12, 21)
commandBox.BorderSizePixel = 0
commandBox.Font = Enum.Font.Code
commandBox.PlaceholderText = "status | heal | respawn | walkspeed 16"
commandBox.Text = "status"
commandBox.TextColor3 = Color3.fromRGB(235, 239, 248)
commandBox.PlaceholderColor3 = Color3.fromRGB(105, 118, 140)
commandBox.TextSize = 12
commandBox.ClearTextOnFocus = false
commandBox.Parent = panel
Instance.new("UICorner", commandBox).CornerRadius = UDim.new(0, 7)

local runButton = Instance.new("TextButton")
runButton.Position = UDim2.new(1, -86, 0, 84)
runButton.Size = UDim2.fromOffset(70, 36)
runButton.BackgroundColor3 = Color3.fromRGB(111, 76, 205)
runButton.BorderSizePixel = 0
runButton.Font = Enum.Font.GothamBold
runButton.Text = "RUN"
runButton.TextColor3 = Color3.fromRGB(255, 255, 255)
runButton.TextSize = 11
runButton.Parent = panel
Instance.new("UICorner", runButton).CornerRadius = UDim.new(0, 7)

local output = Instance.new("TextLabel")
output.BackgroundColor3 = Color3.fromRGB(8, 12, 21)
output.BorderSizePixel = 0
output.Position = UDim2.fromOffset(16, 132)
output.Size = UDim2.new(1, -32, 0, 68)
output.Font = Enum.Font.Code
output.Text = "Checking server authorization..."
output.TextColor3 = Color3.fromRGB(153, 220, 191)
output.TextSize = 11
output.TextWrapped = true
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.Parent = panel
Instance.new("UICorner", output).CornerRadius = UDim.new(0, 7)

local help = Instance.new("TextLabel")
help.BackgroundTransparency = 1
help.Position = UDim2.fromOffset(16, 207)
help.Size = UDim2.new(1, -32, 0, 42)
help.Font = Enum.Font.Gotham
help.Text = "Commands: status · heal · respawn · walkspeed 8–32"
help.TextColor3 = Color3.fromRGB(125, 139, 161)
help.TextSize = 10
help.TextWrapped = true
help.TextXAlignment = Enum.TextXAlignment.Left
help.Parent = panel

local function invokeCommand()
    local commandLine = commandBox.Text
    if #commandLine == 0 or #commandLine > 120 then
        output.TextColor3 = Color3.fromRGB(255, 153, 153)
        output.Text = "Enter a command (maximum 120 characters)."
        return
    end

    runButton.Active = false
    runButton.AutoButtonColor = false
    runButton.Text = "..."
    output.TextColor3 = Color3.fromRGB(191, 178, 255)
    output.Text = "Sending request to the experience server..."

    local callOk, accepted, message = pcall(function()
        return commandRemote:InvokeServer(commandLine)
    end)

    if not callOk then
        output.TextColor3 = Color3.fromRGB(255, 153, 153)
        output.Text = "Server request failed. Check that SkyFlight.server.lua is installed."
    else
        output.TextColor3 = accepted and Color3.fromRGB(153, 220, 191) or Color3.fromRGB(255, 153, 153)
        output.Text = tostring(message or (accepted and "Command completed." or "Command rejected."))
    end

    runButton.Active = true
    runButton.AutoButtonColor = true
    runButton.Text = "RUN"
end

runButton.Activated:Connect(invokeCommand)
commandBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        invokeCommand()
    end
end)

openButton.Activated:Connect(function()
    panel.Visible = not panel.Visible
end)
closeButton.Activated:Connect(function()
    panel.Visible = false
end)

local allowed, result = pcall(function()
    return commandRemote:InvokeServer("status")
end)

if allowed and result == true then
    output.Text = "Server authorized. Enter a fixed command below."
    output.TextColor3 = Color3.fromRGB(153, 220, 191)
else
    output.Text = "Developer authorization required. Ask the experience owner to add your User ID."
    output.TextColor3 = Color3.fromRGB(255, 153, 153)
    openButton.Visible = false
end