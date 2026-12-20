-- Fisch celular | Delta
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VIM = game:GetService("VirtualInputManager")
local VU = game:GetService("VirtualUser")
local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()

if shared._FischMStop then pcall(shared._FischMStop) end

local On, running = false, true
local holding, lastCast = false, 0

local function parent()
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then return h end
    end
    local cg = game:GetService("CoreGui")
    if pcall(function()
        local f = Instance.new("Folder")
        f.Parent = cg
        f:Destroy()
    end) then return cg end
    return LP:WaitForChild("PlayerGui")
end

local root = parent()
local old = root:FindFirstChild("FischMobileUI")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "FischMobileUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100000
gui.Parent = root

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(148, 70)
panel.Position = UDim2.new(0.5, -74, 0, 36)
panel.BackgroundColor3 = Color3.fromRGB(10, 30, 42)
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(1, -12, 0, 36)
btn.Position = UDim2.fromOffset(6, 6)
btn.BackgroundColor3 = Color3.fromRGB(20, 110, 160)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 16
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Text = "FISH: OFF"
btn.Parent = panel
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -8, 0, 18)
status.Position = UDim2.fromOffset(4, 46)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(170, 220, 230)
status.Text = "apagado"
status.Parent = panel

btn.MouseButton1Click:Connect(function()
    On = not On
    btn.Text = On and "FISH: ON" or "FISH: OFF"
    btn.BackgroundColor3 = On and Color3.fromRGB(16, 150, 100) or Color3.fromRGB(20, 110, 160)
    status.Text = On and "listo" or "apagado"
end)

local drag, ds, sp
panel.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        drag, ds, sp = true, i.Position, panel.Position
    end
end)
panel.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        drag = false
    end
end)
game:GetService("UserInputService").InputChanged:Connect(function(i)
    if not drag then return end
    if i.UserInputType \~= Enum.UserInputType.Touch and i.UserInputType \~= Enum.UserInputType.MouseMovement then return end
    local d = i.Position - ds
    panel.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
end)

LP.Idled:Connect(function()
    pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end)
end)

local function equip()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    local function rod(t)
        return t:IsA("Tool") and string.find(string.lower(t.Name), "rod", 1, true)
    end
    for _, t in ipairs(char:GetChildren()) do
        if rod(t) then return t end
    end
    local bp = LP:FindFirstChild("Backpack")
    if not bp then return nil end
    for _, t in ipairs(bp:GetChildren()) do
        if rod(t) then
            hum:EquipTool(t)
            return t
        end
    end
end

local function center()
    local s = workspace.CurrentCamera.ViewportSize
    return s.X * 0.5, s.Y * 0.62
end

local function touch(down)
    local x, y = center()
    pcall(function() VIM:SendTouchEvent(1, down and 0 or 2, x, y) end)
    pcall(function() VIM:SendMouseButtonEvent(x, y, 0, down, game, 0) end)
end

local function setHold(down)
    if down == holding then return end
    holding = down
    touch(down)
end

local function tapButton(b)
    if typeof(firesignal) == "function" then
        pcall(firesignal, b.Activated)
        pcall(firesignal, b.MouseButton1Click)
        pcall(firesignal, b.MouseButton1Down)
    end
end

local function shake()
    local hit = false
    for _, g in ipairs(LP.PlayerGui:GetChildren()) do
        if string.find(string.lower(g.Name), "shake", 1, true) then
            for _, d in ipairs(g:GetDescendants()) do
                if d:IsA("GuiButton") and d.Visible then
                    tapButton(d)
                    hit = true
                end
            end
        end
    end
    return hit
end

local function reel()
    local guiReel = LP.PlayerGui:FindFirstChild("reel")
    local bar = guiReel and guiReel:FindFirstChild("bar", true)
    local fish = bar and bar:FindFirstChild("fish")
    local pbar = bar and bar:FindFirstChild("playerbar")
    if not (fish and pbar) then return false end
    local need = fish.AbsolutePosition.X > pbar.AbsolutePosition.X + 6
    setHold(need)
    return true
end

local function busy(rod)
    if not rod then return false end
    if rod:FindFirstChild("bobber", true) then return true end
    local v = rod:FindFirstChild("values")
    local c = v and v:FindFirstChild("casted")
    return c and c:IsA("BoolValue") and c.Value
end

task.spawn(function()
    while running and gui.Parent do
        if On then
            if shake() then
                setHold(false)
                status.Text = "shake"
            elseif reel() then
                status.Text = "reel"
            else
                setHold(false)
                local rod = equip()
                if not rod then
                    status.Text = "sin cana"
                elseif not busy(rod) and os.clock() - lastCast > 3 then
                    status.Text = "lanzando"
                    pcall(function() rod:Activate() end)
                    touch(true)
                    task.wait(1)
                    touch(false)
                    holding = false
                    lastCast = os.clock()
                else
                    status.Text = "esperando"
                end
            end
        else
            setHold(false)
        end
        task.wait(0.15)
    end
    setHold(false)
end)

shared._FischMStop = function()
    running = false
    setHold(false)
    if gui then gui:Destroy() end
end
print("[Fisch movil] listo")
