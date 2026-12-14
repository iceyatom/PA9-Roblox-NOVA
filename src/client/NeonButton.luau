local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local NeonButton = {}
NeonButton.colors = table.freeze({
    purple = Color3.fromHex("8f19e9"),
    yellow = Color3.fromHex("c89b08"),
})

local white = Color3.new(1, 1, 1)
local black = Color3.new(0, 0, 0)
local player = Players.LocalPlayer
local playerGui = player and player:WaitForChild("PlayerGui")
local held = {}
local hoveredButton
local refreshButtons = {}
local beginPress = {}
local mouse = Enum.PreferredInput.KeyboardAndMouse
local gamepad = Enum.PreferredInput.Gamepad
local grow = TweenInfo.new(.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local press = TweenInfo.new(.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function finishInput(input)
    local release = held[input]
    held[input] = nil
    if release then release() end
end

UserInputService.InputEnded:Connect(finishInput)
UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode ~= Enum.KeyCode.ButtonA then return end
    local start = beginPress[GuiService.SelectedObject]
    if start then start(input) end
end)
local function setHovered(button)
    if hoveredButton == button then return end
    local previous = hoveredButton
    hoveredButton = button
    local refreshPrevious = refreshButtons[previous]
    local refreshCurrent = refreshButtons[button]
    if refreshPrevious then refreshPrevious() end
    if refreshCurrent then refreshCurrent() end
end

-- Changing the tutorial mask or scaling a button can interrupt native hover events.
-- Hit-test each mouse move so the same button can always be entered again.
local function hoverAt(position)
    if not playerGui or UserInputService.PreferredInput ~= mouse then return end
    for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
        if object.Active and object.Interactable then
            setHovered(refreshButtons[object] and object or nil)
            return
        end
    end
    setHovered(nil)
end

UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement then hoverAt(input.Position) end
end)
UserInputService.WindowFocusReleased:Connect(function()
    for input in held do finishInput(input) end
    setHovered(nil)
end)

local function refreshMotion()
    for _, refresh in refreshButtons do refresh() end
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
    if UserInputService.PreferredInput ~= mouse then setHovered(nil) end
    refreshMotion()
end)
if player then player:GetAttributeChangedSignal("ReducedEffects"):Connect(refreshMotion) end

local function outlineText(label)
    local stroke = Instance.new("UIStroke")
    stroke.Name = "NeonLettering"
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
    stroke.Color = black
    local function refresh()
        stroke.Thickness = math.clamp(label.TextSize * .11, 1.5, 4)
        stroke.Transparency = label.TextTransparency
    end
    label:GetPropertyChangedSignal("TextSize"):Connect(refresh)
    label:GetPropertyChangedSignal("TextTransparency"):Connect(refresh)
    refresh()
    stroke.Parent = label
end

function NeonButton.apply(button)
    button.AutoButtonColor = false
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = button

    local face = Instance.new("UIGradient")
    face.Name = "NeonFace"
    face.Rotation = 90
    face.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, white),
        ColorSequenceKeypoint.new(.72, white),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(163, 153, 175)),
    })
    face.Parent = button

    local rim = Instance.new("Frame")
    rim.Name = "NeonRim"
    rim.BackgroundTransparency = 1
    rim.Position = UDim2.fromOffset(3, 3)
    rim.Size = UDim2.new(1, -6, 1, -6)
    rim.ZIndex = button.ZIndex
    rim.Active = false
    rim.Interactable = false
    rim.Parent = button
    local rimCorner = Instance.new("UICorner")
    rimCorner.Parent = rim
    local rimStroke = Instance.new("UIStroke")
    rimStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    rimStroke.Thickness = 2.5
    rimStroke.Parent = rim
    local rimGradient = Instance.new("UIGradient")
    rimGradient.Rotation = 90
    rimGradient.Parent = rimStroke

    local outline = Instance.new("UIStroke")
    outline.Name = "NeonEdge"
    outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    outline.Thickness = 2
    outline.Parent = button
    outlineText(button)

    local scale = Instance.new("UIScale")
    scale.Name = "NeonMotion"
    scale.Parent = button
    local input, tween, target = nil, nil, 1

    local function refresh(instant)
        local enabled = button.Active and button.Interactable and button.Visible
        local mode = UserInputService.PreferredInput
        local hovered = hoveredButton == button
        local focused = enabled and ((hovered and mode == mouse)
            or (mode == gamepad and GuiService.SelectedObject == button))
        local pressed = enabled and input ~= nil
            and (input.UserInputType ~= Enum.UserInputType.MouseButton1 or hovered)
        local reduced = player and player:GetAttribute("ReducedEffects") == true
        local nextScale = 1
        if not reduced then
            -- Wide actions sit close to the edges of some panels.
            local size = button.AbsoluteSize
            local basePixels = math.max(size.X, size.Y) / scale.Scale
            local growth = math.min(.06, 18 / math.max(1, basePixels))
            nextScale = pressed and (focused and 1 + growth / 6 or .97) or (focused and 1 + growth or 1)
        end
        if instant or reduced or nextScale ~= target then
            target = nextScale
            if tween then tween:Cancel() end
            if instant or reduced then
                scale.Scale = target
            else
                tween = TweenService:Create(scale, pressed and press or grow, {Scale = target})
                tween:Play()
            end
        end

        local hue, saturation, value = button.BackgroundColor3:ToHSV()
        if saturation < .46 or value < .21 then hue = NeonButton.colors.purple:ToHSV() end
        local accent = Color3.fromHSV(hue, .79, 1)
        local fade = button.BackgroundTransparency
        local dim = enabled and (focused and .02 or .16) or .64
        outline.Color = accent:Lerp(black, .66)
        outline.Transparency = fade
        rimStroke.Transparency = fade + (1 - fade) * dim
        rimGradient.Color = ColorSequence.new(accent:Lerp(white, focused and .68 or .38), accent:Lerp(black, .23))
    end

    local function syncGeometry()
        local radius = corner.CornerRadius
        rimCorner.CornerRadius = UDim.new(radius.Scale, math.max(0, radius.Offset - 3))
        rim.ZIndex = button.ZIndex
    end

    local function clearPress()
        if not input then return end
        held[input] = nil
        input = nil
    end

    local function startPress(started)
        if input or held[started] or not button.Active or not button.Interactable or not button.Visible then return end
        if started.UserInputType == Enum.UserInputType.MouseButton1 then setHovered(button) end
        input = started
        held[input] = function()
            clearPress()
            refresh()
        end
        refresh()
    end
    beginPress[button] = startPress
    button.InputBegan:Connect(function(started)
        local kind = started.UserInputType
        if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then startPress(started) end
    end)
    button.MouseEnter:Connect(function()
        hoverAt(UserInputService:GetMouseLocation() - GuiService:GetGuiInset())
    end)
    button.SelectionGained:Connect(function() refresh() end)
    button.SelectionLost:Connect(function() refresh() end)
    for _, property in {"Active", "Interactable", "Visible"} do
        button:GetPropertyChangedSignal(property):Connect(function()
            if not button.Active or not button.Interactable or not button.Visible then
                clearPress()
                if hoveredButton == button then hoveredButton = nil end
            end
            refresh()
        end)
    end
    for _, property in {"BackgroundColor3", "BackgroundTransparency"} do
        button:GetPropertyChangedSignal(property):Connect(function() refresh() end)
    end
    button:GetPropertyChangedSignal("ZIndex"):Connect(syncGeometry)
    corner:GetPropertyChangedSignal("CornerRadius"):Connect(syncGeometry)
    refreshButtons[button] = refresh
    button.Destroying:Once(function()
        refreshButtons[button] = nil
        beginPress[button] = nil
        if hoveredButton == button then hoveredButton = nil end
        clearPress()
        if tween then tween:Cancel() end
    end)
    syncGeometry()
    refresh(true)
end

return NeonButton
