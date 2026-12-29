-- A mount under a heavy backpack: its steps slow down with the speed it lost,
-- and past a weight it won't budge. Hooks the player's own stategraphs, the
-- server's and the client's predicted twin, which draw rider and mount as one.
-- pace(inst): 1 on foot or with a light pack, less the heavier, 0 for stuck.
local M = {}

M.STUCK = "uc_mount_stuck"
local STUCK_RATE = 0.5 -- of the animation's own speed: a strain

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
        if rate <= 0 then
            inst.sg:GoToState(M.STUCK)
            return
        end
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

-- After a try: whether to go on. Only while the player holds on to walking. A
-- spot to reach (a click, or where a client that predicts its movement says it
-- is) would be tried forever at no speed, so that's dropped.
local function KeepTrying(inst)
    local locomotor, controller = inst.components.locomotor, inst.components.playercontroller
    local predicted = TheWorld.ismastersim and controller ~= nil and controller:GetRemotePredictPosition() ~= nil
    if locomotor:WantsToMoveForward() and locomotor.dest == nil and not predicted then
        return true
    end
    if predicted then
        controller:OnRemoteStopWalking()
    end
    locomotor:Clear()
    locomotor:Stop()
    return false
end

-- Trying to walk while stuck: it leans in, gives up, and tries again.
-- onstuck(inst): each try.
function M.StuckState(pace, onstuck)
    return State{
        name = M.STUCK,
        tags = { "moving", "running", "canrotate", "autopredict" },

        onenter = function(inst)
            inst.components.locomotor:RunForward() -- at no speed: keeps the order to walk
            local mount = inst.replica.rider ~= nil and inst.replica.rider:GetMount() or nil
            local run = mount ~= nil and mount:HasTag("woby") and "run_woby" or "run"
            inst.AnimState:SetDeltaTimeMultiplier(STUCK_RATE)
            inst.AnimState:PlayAnimation(run .. "_pre")
            inst.AnimState:PushAnimation(run .. "_pst", false)
            onstuck(inst)
        end,

        onupdate = function(inst)
            inst.components.locomotor:RunForward()
            inst.AnimState:SetDeltaTimeMultiplier(STUCK_RATE)
        end,

        events = {
            EventHandler("animqueueover", function(inst)
                if not inst.AnimState:AnimDone() then
                    return
                elseif pace(inst) > 0 then
                    inst.sg:GoToState("run_start")
                else
                    inst.sg:GoToState(KeepTrying(inst) and M.STUCK or "idle")
                end
            end),
        },

        onexit = function(inst)
            inst.AnimState:SetDeltaTimeMultiplier(1)
        end,
    }
end

return M
