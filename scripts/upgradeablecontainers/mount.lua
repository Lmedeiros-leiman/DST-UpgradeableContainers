-- A mount under a heavy backpack: its steps slow down with the speed it lost,
-- and past a weight it won't budge. Hooks the player's own stategraphs, the
-- server's and the client's predicted twin, which draw rider and mount as one.
-- pace(inst): 1 on foot or with a light pack, less the heavier, 0 for stuck.
local M = {}

M.STUCK = "uc_mount_stuck"
local STUCK_RATE = 0.5 -- of the animation's own speed: a strain

-- Every state in which a ridden mount runs (the last two: Woby's sprint).
local RUNS = { "run_start", "run", "sprint_woby_start", "sprint_woby" }

-- Slow the animation, and with it the state's own clock, which times the steps'
-- sounds and the length of the loop.
local function HookRun(state, pace)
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
            if sg.timeout ~= nil then
                sg:SetTimeout(sg.timeout + (1 - rate) * FRAMES) -- its first tick runs at full speed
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
            HookRun(sg.states[name], pace)
        end
    end
end

-- A client that predicts its movement sends the server spots to walk to, and at
-- no speed the server would try to reach the last one forever: give it up.
-- True if there was one.
local function DropPredictedSpot(inst)
    local controller = inst.components.playercontroller
    if TheWorld.ismastersim and controller ~= nil and controller:GetRemotePredictPosition() ~= nil then
        controller:OnRemoteStopWalking()
        inst.components.locomotor:Stop()
        return true
    end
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
                    inst.sg:GoToState(DropPredictedSpot(inst) and "idle" or M.STUCK)
                end
            end),
        },

        onexit = function(inst)
            inst.AnimState:SetDeltaTimeMultiplier(1)
        end,
    }
end

return M
