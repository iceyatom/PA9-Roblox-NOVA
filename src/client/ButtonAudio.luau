local Content = game:GetService("ContentProvider")
local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local playerGui = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local Mix = require(script.Parent.AudioMix)

-- Shared voices stay alive when activation closes or rebuilds the menu.
local function cue(name, id, volume)
    local sound = Instance.new("Sound")
    sound.Name = name
    sound.SoundId = "rbxassetid://"..id
    sound.Volume = volume
    sound.SoundGroup = Mix.effects
    sound.Parent = SoundService
    return sound
end

local hover = cue("NOVAButtonHover", "128436151898495", .19)
local click = cue("NOVAButtonClick", "85959515937624", .42)
task.spawn(function()
    pcall(function() Content:PreloadAsync({hover, click}) end)
end)

local function play(sound)
    if not sound.IsLoaded or Mix.effects.Volume == 0 then return end
    sound:Stop()
    sound:Play()
end

local nextTick = 0
local function tickButton(button)
    local now = os.clock()
    if now < nextTick or not button.Active or not button.Interactable then return end
    nextTick = now + .045
    play(hover)
end

return function(button)
    local screen = button:FindFirstAncestorOfClass("ScreenGui")
    if screen and screen.Name == "NOVAMobileControls" then return end
    button.MouseEnter:Connect(function()
        if Input.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then return end
        -- MouseEnter can fire through a modal. Only the top control should tick.
        local point = Input:GetMouseLocation() - Gui:GetGuiInset()
        for _,object in playerGui:GetGuiObjectsAtPosition(point.X, point.Y) do
            if object == button then tickButton(button); return end
            if object.Active and not object:IsDescendantOf(button) then return end
        end
    end)
    button.SelectionGained:Connect(function()
        if Input.PreferredInput == Enum.PreferredInput.Gamepad then tickButton(button) end
    end)
    button.Activated:Connect(function()
        if not button.Active or not button.Interactable then return end
        nextTick = os.clock() + .075
        play(click)
    end)
end
