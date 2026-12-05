require "PZAPI/ModOptions"
require "ReloadFiveTiers/ReloadSpeedHook"

local mod = ReloadFiveTiersB42
local names = { "1×", "2×", "4×", "8×", "16×" }
local options = PZAPI.ModOptions:create("ReloadFiveTiersB42", "UI_ReloadFiveTiers_Name")
local tier = options:addComboBox("SinglePlayerTier", "UI_ReloadFiveTiers_Speed", "UI_ReloadFiveTiers_Speed_tooltip")
tier:addItem("UI_ReloadFiveTiers_UseSandbox")
for i = 1, #names do
    tier:addItem("Sandbox_ReloadFiveTiersB42_SpeedValues_option" .. i)
end
local cycleKey = options:addKeyBind("CycleTier", "UI_ReloadFiveTiers_Cycle", Keyboard.KEY_F9, "UI_ReloadFiveTiers_Cycle_tooltip")

function mod.getLocalTier()
    return tier:getValue() - 1
end

local function onKeyPressed(key)
    if isClient() or isServer() or key == 0 or key ~= cycleKey:getValue() then return end
    local player = getSpecificPlayer(0)
    if not player or player:isDead() then return end
    if MainOptions and MainOptions.instance and MainOptions.instance:isVisible() then return end
    if MainScreen and MainScreen.instance and MainScreen.instance:isVisible() then return end

    local choice = tier:getValue() % (#names + 1) + 1
    tier:setValue(choice)
    local label = getText("UI_ReloadFiveTiers_ActiveTier", names[choice - 1] or getText("UI_ReloadFiveTiers_UseSandbox"))
    if mod.isViewpointProtected() then
        label = label .. " (" .. getText("UI_ReloadFiveTiers_SafeMode") .. ")"
    end
    -- Replace the current overhead note instead of queuing every intermediate tier.
    player:setHaloNote(label, 255, 255, 255, 120)
    print("[ReloadFiveTiersB42] " .. label)
end

Events.OnKeyPressed.Add(onKeyPressed)
