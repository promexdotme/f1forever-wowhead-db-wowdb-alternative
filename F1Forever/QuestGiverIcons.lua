local _, A = ...
local D = A.Data
local factionNames = {
    [21]="Booty Bay",
    [47]="Ironforge",
    [54]="Gnomeregan Exiles",
    [59]="Thorium Brotherhood",
    [67]="Horde",
    [68]="Undercity",
    [69]="Darnassus",
    [70]="Syndicate",
    [72]="Stormwind",
    [76]="Orgrimmar",
    [81]="Thunder Bluff",
    [83]="Leatherworking - Elemental",
    [86]="Leatherworking - Dragonscale",
    [87]="Bloodsail Buccaneers",
    [92]="Gelkis Clan Centaur",
    [93]="Magram Clan Centaur",
    [169]="Steamwheedle Cartel",
    [270]="Zandalar Tribe",
    [349]="Ravenholdt",
    [369]="Gadgetzan",
    [469]="Alliance",
    [470]="Ratchet",
    [471]="Wildhammer Clan",
    [509]="The League of Arathor",
    [510]="The Defilers",
    [529]="Argent Dawn",
    [530]="Darkspear Trolls",
    [549]="Leatherworking - Tribal",
    [550]="Engineering - Goblin",
    [551]="Engineering - Gnome",
    [576]="Timbermaw Hold",
    [577]="Everlook",
    [589]="Wintersaber Trainers",
    [609]="Cenarion Circle",
    [630]="Ravasaur Trainers",
    [729]="Frostwolf Clan",
    [730]="Stormpike Guard",
    [749]="Hydraxian Waterlords",
    [809]="Shen'dralar",
    [889]="Warsong Outriders",
    [890]="Silverwing Sentinels",
    [893]="Revantusk Trolls",
    [909]="Darkmoon Faire",
    [910]="Brood of Nozdormu",
    [2586]="Azeroth Commerce Authority",
    [2587]="Durotar Supply and Logistics",
    [2641]="Emerald Wardens",
    [2740]="Kirin Tor",
    [2747]="Barkskin Burrow",
    [2758]="Nightclaw Druids",
    [2765]="Guardians of Hyjal",
    [2778]="Windshapers",
    [2779]="High Order",
    [2782]="Bolder'ok Clan",
    [2787]="Earthen Ring",
    [2798]="Darkspear Raiders",
    [2799]="Theramore Expeditionary Force",
    [2826]="Brotherhood of the Horse",
    [2827]="Powderfuse",
}

function A.ReputationRewardLabel(rep)
    local data = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(rep[1])
    local name = data and data.name or (GetFactionInfoByID and GetFactionInfoByID(rep[1])) or factionNames[rep[1]] or (A.L("Faction #")..rep[1])
    return string.format("%+d %s  •  %s",rep[2],A.L("reputation"),name)
end

local givers
local function buildIndex()
    givers = {}
    local leads, candidates = {}, {}
    local function addPath(id, target)
        local q = D.Quests[id]
        if not q then return end
        leads[id] = leads[id] or {}
        if leads[id][target] then return end
        leads[id][target] = true
        candidates[id] = true
        for _, parent in ipairs(q.allPrerequisites or {}) do addPath(parent, target) end
        for _, parent in ipairs(q.anyPrerequisites or {}) do addPath(parent, target) end
    end
    for _, targets in pairs(D.DungeonQuestTargets or {}) do
        for _, id in ipairs(targets) do addPath(id, id) end
    end
    -- The Skeleton Key is earned outdoors, outside the journal's instance targets.
    for _, target in ipairs({5505, 5511}) do addPath(target, target) end
    local rep = {}
    for id, page in pairs(D.QuestPageRewards or {}) do
        for _, pair in ipairs(page.reprewards or {}) do
            if pair[2] > 0 then rep[id], candidates[id] = true, true; break end
        end
    end
    for id in pairs(candidates) do
        local function add(npc)
            givers[npc] = givers[npc] or {}
            givers[npc][id] = {targets=leads[id], rep=rep[id]}
        end
        for _, npc in ipairs((D.QuestFacts[id] or {}).starts or {}) do add(npc) end
        for _, n in ipairs(A.EdgesFor("quest", id) or {}) do
            local ft, npc, tt, qid, role = A.Edge(n)
            if ft=="npc" and tt=="quest" and qid==id and role=="Starts" then add(npc) end
        end
    end
end

local function eligible(id, offers)
    if offers and offers[id] then return not A.QuestActive(id) and not A.QuestDone(id) end
    local q = D.Quests[id]
    if not q or A.QuestProgress(id) ~= "Next recorded step" then return false end
    if UnitLevel and (q.required or 0) > UnitLevel("player") then return false end
    local side = q.faction
    if not side or side=="Unknown" then side=(D.QuestGuide[id] or {}).faction end
    if (side=="Alliance" or side=="Horde") and UnitFactionGroup and side~=UnitFactionGroup("player") then return false end
    if q.raceMask and q.raceMask>0 and UnitRace then
        local _,_,raceID=UnitRace("player")
        if raceID and math.floor(q.raceMask/2^(raceID-1))%2==0 then return false end
    end
    return true
end

local function lookup(npc, wantDungeon, wantRep, offers)
    if not ForeverDB_Config or not (wantDungeon or wantRep) then return false, false end
    if not givers then buildIndex() end
    local dungeon, rep = false, false
    for id, entry in pairs(givers[npc] or {}) do
        if eligible(id,offers) then
            if wantRep and entry.rep then rep=true end
            if wantDungeon and entry.targets then
                for target in pairs(entry.targets) do
                    if not A.QuestDone(target) then dungeon=true; break end
                end
            end
        end
        if dungeon and rep then break end
    end
    return dungeon, rep
end

F1ForeverQuestGivers = {version=1, Lookup=lookup}
