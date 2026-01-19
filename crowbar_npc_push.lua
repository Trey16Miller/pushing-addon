local PUSH_RANGE   = 120
local PUSH_FORCE   = 800
local UP_BOOST     = 80
local COOLDOWN     = 0.7

local RAGDOLL_TIME = 2.0

local nextPush = {}

local function CanPush(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if not ply:Alive() then return false end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return false end
    if wep:GetClass() ~= "weapon_crowbar" then return false end

    local t = nextPush[ply] or 0
    if CurTime() < t then return false end

    return true
end

local function CaptureNPCState(npc)
    local state = {}
    state.class = npc:GetClass()
    state.pos   = npc:GetPos()
    state.ang   = npc:GetAngles()
    state.model = npc:GetModel()
    state.skin  = npc:GetSkin() or 0
    state.health = npc:Health()

    state.bodygroups = {}
    for i = 0, (npc:GetNumBodyGroups() - 1) do
        state.bodygroups[i] = npc:GetBodygroup(i)
    end

    return state
end

local function RestoreNPCState(npc, state)
    if not IsValid(npc) then return end

    if state.model and state.model ~= "" then
        npc:SetModel(state.model)
    end

    npc:SetSkin(state.skin or 0)

    if state.bodygroups then
        for i, v in pairs(state.bodygroups) do
            npc:SetBodygroup(i, v)
        end
    end

    if state.health and state.health > 0 then
        npc:SetHealth(state.health)
    end
end

local function RagdollThenGetUp(originalNPC)
    if not IsValid(originalNPC) then return end
    if not originalNPC:IsNPC() then return end

    local saved = CaptureNPCState(originalNPC)

    local rag = originalNPC:BecomeRagdoll()
    if not IsValid(rag) then return end

    timer.Simple(RAGDOLL_TIME, function()
        if not IsValid(rag) then return end

        local pos = rag:GetPos()
        local ang = rag:GetAngles()

        local newNPC = ents.Create(saved.class)
        if not IsValid(newNPC) then
            rag:Remove()
            return
        end

        newNPC:SetPos(pos)
        newNPC:SetAngles(ang)
        newNPC:Spawn()
        newNPC:Activate()

        RestoreNPCState(newNPC, saved)

        rag:Remove()
    end)
end

hook.Add("KeyPress", "CrowbarRightClickPushNPCRagdoll", function(ply, key)
    if key ~= IN_ATTACK2 then return end
    if not CanPush(ply) then return end

    local tr = util.TraceLine({
        start  = ply:GetShootPos(),
        endpos = ply:GetShootPos() + ply:GetAimVector() * PUSH_RANGE,
        filter = ply,
        mask   = MASK_SHOT
    })

    local npc = tr.Entity
    if not IsValid(npc) or not npc:IsNPC() then return end

    nextPush[ply] = CurTime() + COOLDOWN

    local pushDir = (npc:GetPos() - ply:GetPos()):GetNormalized()
    local velocity = pushDir * PUSH_FORCE + Vector(0, 0, UP_BOOST)
    npc:SetVelocity(velocity)

    timer.Simple(0.05, function()
        if IsValid(npc) then
            RagdollThenGetUp(npc)
        end
    end)

    ply:EmitSound("npc/zombie/claw_miss1.wav", 70, 110)
end)
