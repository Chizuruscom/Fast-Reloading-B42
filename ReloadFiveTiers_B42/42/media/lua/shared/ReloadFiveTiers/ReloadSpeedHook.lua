-- Reload Five Tiers (Build 42.22) - no firearm scripts, timed actions or ammo are replaced.
-- B42 reload actions (including the two magazine loops) use the ReloadSpeed animation variable.
-- Patch after VFE so that other mods can compute their base modifiers first.
require "TimedActions/ISReloadWeaponAction"

ReloadFiveTiersB42 = ReloadFiveTiersB42 or {}

local MULTIPLIERS = { 1, 2, 4, 8, 16 }

local function multiplier()
    local config = SandboxVars and SandboxVars.ReloadFiveTiersB42
    local tier = config and tonumber(config.Speed) or 1
    tier = math.floor(tier)
    return MULTIPLIERS[tier] or 1
end

local function installHook()
    if not ISReloadWeaponAction or type(ISReloadWeaponAction.setReloadSpeed) ~= "function" then
        return
    end

    if ISReloadWeaponAction.setReloadSpeed == ReloadFiveTiersB42.installedHook then
        return
    end

    -- A second hook around another mod's wrapper can accidentally multiply speed twice.
    -- Install exactly once; load this mod after VFE/Post '93.
    if ReloadFiveTiersB42.installedHook then
        if not ReloadFiveTiersB42.reportedOverride then
            print("[ReloadFiveTiersB42] Another mod replaced setReloadSpeed after this mod loaded. Load Reload Five Tiers last among weapon/reload mods.")
            ReloadFiveTiersB42.reportedOverride = true
        end
        return
    end

    local original = ISReloadWeaponAction.setReloadSpeed
    local wrapped = function(character, rack)
        -- Do not swallow base-game exceptions or bypass VFE's weapon-specific logic.
        -- In particular, the bolt/rack cycle remains unchanged for MSR700-class rifles.
        local result = original(character, rack)
        local factor = multiplier()
        if not rack and factor ~= 1 and character then
            local baseSpeed = character:getVariableFloat("ReloadSpeed", 1.0)
            if type(baseSpeed) == "number" and baseSpeed > 0 then
                character:setVariable("ReloadSpeed", baseSpeed * factor)
            end
        end
        return result
    end

    ReloadFiveTiersB42.installedHook = wrapped
    ISReloadWeaponAction.setReloadSpeed = wrapped
    print("[ReloadFiveTiersB42] ReloadSpeed multiplier installed.")
end

installHook()
if Events and Events.OnGameBoot then
    Events.OnGameBoot.Add(installHook)
end
if Events and Events.OnGameStart then
    Events.OnGameStart.Add(installHook)
end
