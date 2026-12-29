-- A mount under a heavy backpack: its steps slow down with the speed it lost.
-- Hooks the player's own stategraphs, the server's and the client's predicted
-- twin, which draw rider and mount as one. pace(inst): 1 on foot or with a
-- light pack, less the heavier; never 0.
local M = {}

-- Every state in which a ridden mount runs (the last two: Woby's sprint).
local RUNS = { "run_start", "run", "sprint_woby_start", "sprint_woby" }
-- Those that enter themselves again at each turn of a looping animation.
local LOOPS = { run = true, sprint_woby = true }

-- Slow the animation, and with it the state's own clock, which times the steps'
-- sounds and the length of the loop.
local function HookRun(state, pace, loops)
    local onenter, onupdate, onexit = state.onenter, state.onupdate, state.onexit
    state.onenter = function(inst, ...)
        local rate = pace(inst)
        onenter(inst, ...)
        -- It may have left for another state, or come back to this one.
        local sg = inst.sg
        if rate < 1 and sg.currentstate == state and sg.statemem.uc_rate == nil then
            sg.statemem.uc_rate = rate
            inst.AnimState:SetDeltaTimeMultiplier(rate)
            if loops then
                -- Slowed, a turn is no whole number of ticks: start the clock
                -- where the animation is, or the steps' sounds drift from it.
                local length = inst.AnimState:GetCurrentAnimationLength()
                local time = inst.AnimState:GetCurrentAnimationTime() % length
                if time > length / 2 then
                    time = time - length -- about to turn
                end
                sg.timeinstate = time
                sg:SetTimeout(length - time)
            end
        end
    end
    state.onupdate = function(inst, ...)
        if onupdate ~= nil then
            onupdate(inst, ...)
        end
        local rate = inst.sg.statemem.uc_rate
        if rate ~= nil and inst.sg.currentstate == state then
            inst.sg:FastForward(-(1 - rate) * FRAMES)
            inst.AnimState:SetDeltaTimeMultiplier(rate) -- the server's own, late, may have replaced it
        end
    end
    state.onexit = function(inst, ...)
        if inst.sg.statemem.uc_rate ~= nil then
            inst.AnimState:SetDeltaTimeMultiplier(1)
        end
        if onexit ~= nil then
            onexit(inst, ...)
        end
    end
end

function M.HookStates(sg, pace)
    for _, name in ipairs(RUNS) do
        if sg.states[name] ~= nil then
            HookRun(sg.states[name], pace, LOOPS[name])
        end
    end
end

return M
