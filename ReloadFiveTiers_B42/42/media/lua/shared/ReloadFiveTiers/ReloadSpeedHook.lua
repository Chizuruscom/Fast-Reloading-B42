-- Isolated timing experiment. Direct firearm actions need the animation guard.
require "TimedActions/ISReloadWeaponAction"
require "TimedActions/ISLoadBulletsInMagazine"
require "TimedActions/ISUnloadBulletsFromMagazine"
require "TimedActions/ISInsertMagazine"
require "TimedActions/ISEjectMagazine"
require "TimedActions/ISUnloadBulletsFromFirearm"
require "TimedActions/ISRackFirearm"

ReloadFiveTiersB42 = ReloadFiveTiersB42 or {}
local mod = ReloadFiveTiersB42
local patches = {}
local timingOwners = {}
local multipliers = { 1, 2, 4, 8, 16 }
local actions = {
    "ISLoadBulletsInMagazine", "ISUnloadBulletsFromMagazine",
    "ISInsertMagazine", "ISEjectMagazine",
    "ISReloadWeaponAction", "ISUnloadBulletsFromFirearm", "ISRackFirearm"
}
local needsGuard = {
    ISReloadWeaponAction = true, ISUnloadBulletsFromFirearm = true, ISRackFirearm = true
}
local phaseFlags = {
    ISLoadBulletsInMagazine = "loadedThisLoop", ISUnloadBulletsFromMagazine = "unloadedThisLoop"
}
local endings = { "stop", "perform", "complete", "serverStop" }

local function sandboxOptions()
    return SandboxVars and SandboxVars.ReloadFiveTiersB42
end

function mod.isViewpointProtected()
    local sandbox = sandboxOptions()
    if sandbox and sandbox.ViewpointSafeMode == false then return false end
    local active = getActivatedMods()
    return active ~= nil and active:contains("Viewpoint")
end

function mod.getFactor()
    if mod.isViewpointProtected() then return 1 end
    if not isClient() and not isServer() and mod.getLocalTier then
        local localFactor = multipliers[mod.getLocalTier()]
        if localFactor then return localFactor end
    end
    local sandbox = sandboxOptions()
    return sandbox and multipliers[tonumber(sandbox.Speed)] or 1
end

local function readSpeed(character)
    if not character then return nil end
    local speed = character:getVariableFloat("ReloadSpeed", 1.0)
    if speed > 0 and speed < math.huge then return speed end
    return nil
end

local function hasTimingGuard()
    if isClient() or isServer() then return false end
    local ready = RFT050TimingReady
    return ready ~= nil and ready() == true
end

local function restore(action)
    local character = action.character
    if character and timingOwners[character] == action then
        timingOwners[character] = nil
        character:clearVariable("RFTGunTimingActive")
        character:clearVariable("RFTGunTimingBaseSpeed")
    end
    local baseline, applied = action.rftBaseline, action.rftApplied
    if not applied then return end
    action.rftBaseline, action.rftApplied = nil, nil
    local current = readSpeed(character)
    -- Leave a replacement value from another action or mod alone.
    if current and math.abs(current - applied) <= applied * 0.00001 then
        character:setVariable("ReloadSpeed", baseline)
    end
end

local function patchAction(name)
    local class = _G[name]
    if not class or type(class.initVars) ~= "function" then return end
    local installed = patches[name] or {}
    patches[name] = installed

    if class.initVars ~= installed.initVars then
        local previous = class.initVars
        local wrapped
        wrapped = function(action, ...)
            -- A later VFE wrapper may contain an older copy of this hook.
            if installed.initVars ~= wrapped then return previous(action, ...) end
            restore(action)
            local result = previous(action, ...)
            local factor = mod.getFactor()
            if factor == 1 then return result end
            local guarded = hasTimingGuard()
            if needsGuard[name] and not guarded then return result end
            local character = action.character
            local baseline = readSpeed(character)
            if not baseline then return result end
            local applied = baseline * factor
            character:setVariable("ReloadSpeed", applied)
            action.rftBaseline, action.rftApplied = baseline, applied
            if guarded then
                timingOwners[character] = action
                character:setVariable("RFTGunTimingBaseSpeed", baseline)
                character:setVariable("RFTGunTimingActive", true)
            end
            return result
        end
        installed.initVars, class.initVars = wrapped, wrapped
    end

    local flag = phaseFlags[name]
    if flag and type(class.updateLoadingTime) == "function" and class.updateLoadingTime ~= installed.phase then
        local previous = class.updateLoadingTime
        local wrapped
        wrapped = function(action, ...)
            local character = action.character
            if installed.phase == wrapped and character and timingOwners[character] == action then
                local speed = readSpeed(character)
                local phase = action.updateLoadBulletsTime
                if speed and phase and character:getAnimationTimeDelta() * speed > 0.40 then
                    -- Keep a large frame from jumping an entire modulo-1 animation cycle.
                    phase = (phase + 0.40) % 1.0
                    if action.updateLoadBulletsTime > phase then action[flag] = false end
                    action.updateLoadBulletsTime = phase
                    character:setVariable("UpdateLoadBulletsTime", phase)
                    return
                end
            end
            return previous(action, ...)
        end
        installed.phase, class.updateLoadingTime = wrapped, wrapped
    end

    for _, method in ipairs(endings) do
        local previous = class[method]
        if (previous ~= installed[method] or previous == nil)
            and (type(previous) == "function" or method == "serverStop") then
            local function wrapped(action, ...)
                restore(action)
                if previous then return previous(action, ...) end
            end
            installed[method], class[method] = wrapped, wrapped
        end
    end
end

local function install()
    for _, name in ipairs(actions) do patchAction(name) end
end

install()
Events.OnGameBoot.Add(install)
Events.OnGameStart.Add(install)
