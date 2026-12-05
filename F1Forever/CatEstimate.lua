local _, A = ...
local profiles=A.Data.StatProfiles
local slots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_CHEST={5},INVTYPE_ROBE={5},
    INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},
    INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},INVTYPE_2HWEAPON={16},
    INVTYPE_WEAPON={16},INVTYPE_WEAPONMAINHAND={16},INVTYPE_WEAPONOFFHAND={17},INVTYPE_SHIELD={17},
    INVTYPE_HOLDABLE={17},INVTYPE_RELIC={18},INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18}}
local trees={DRUID={"Balance","Feral","Restoration"},HUNTER={"Beast Mastery","Marksmanship","Survival"},PALADIN={"Holy","Protection","Retribution"},
    PRIEST={"Discipline","Holy","Shadow"},ROGUE={"Assassination","Combat","Subtlety"},
    SHAMAN={"Elemental","Enhancement","Restoration"},WARRIOR={"Arms","Fury","Protection"}}
local preferred={Balance="Pre-BiS",Survival="Weave",Retribution="Unsealed Wrath",Combat="Combat Sinister",
    Discipline="Disc Raid Healing",Holy="Holy Raid Healing",Protection="Pre-BiS - Balanced"}
local options={}
local talentCache={}
local specEvents=CreateFrame("Frame")
specEvents:RegisterEvent("PLAYER_TALENT_UPDATE")
specEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
specEvents:SetScript("OnEvent",function() talentCache={} end)
for name in pairs(profiles) do options[#options+1]=name end
table.sort(options)
function A.EPOptions()
    local list={"My spec","Off"}
    for _,name in ipairs(options) do list[#list+1]=name end
    return list
end
function A.CharacterGear()
    if not F1Forever_Character then
        local old=ForeverDB_Config and ForeverDB_Config.epProfile
        F1Forever_Character={epProfile=old=="Off" and "Off" or "My spec"}
    end
    return F1Forever_Character
end
local previousProfiles={["Druid / Balance / P1"]="Druid / Balance / Pre-BiS",["Warrior / Protection / Pre-BiS (Defense Cap)"]="Warrior / Protection / Pre-BiS - Balanced",
        ["Warrior / Protection / Pre-BiS (Threat)"]="Warrior / Protection / Pre-BiS - Offensive"}
function A.EPProfile(selection)
    selection=selection or A.CharacterGear().epProfile or "My spec"
    selection=previousProfiles[selection] or selection
    if selection~="My spec" then return profiles[selection],selection end
    local _,class=UnitClass("player")
    if not trees[class] then return nil,"No Forever preset" end
    local highest,best=0,nil
    if talentCache[class] then best=talentCache[class] else
    for tree=1,3 do
        local points=0
        if GetNumTalents and GetTalentInfo then
            for i=1,(GetNumTalents(tree) or 0) do
                local rank=select(5,GetTalentInfo(tree,i))
                points=points+(tonumber(rank) or 0)
            end
        end
        if points>highest then highest,best=points,tree elseif points==highest then best=nil end
    end
    talentCache[class]=best
    end
    if not best then return nil,"Choose a spec in Settings" end
    local spec=trees[class][best]
    if spec=="Feral" then
        local role=UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")
        local form=GetShapeshiftFormID and GetShapeshiftFormID()
        if role=="TANK" or form==5 or form==8 then spec="Feral Bear"
        elseif role=="DAMAGER" or form==1 then spec="Feral Cat"
        else return nil,"Choose Feral Cat or Bear in Settings" end
    end
    for _,name in ipairs(options) do
        local p=profiles[name]
        if p.class==class and p.spec==spec and (not preferred[spec] or name:sub(-#preferred[spec])==preferred[spec]) then return p,name end
    end
    return nil,"No Forever preset for "..spec
end
local keys={Strength="STRENGTH",Agility="AGILITY",Stamina="STAMINA",Intellect="INTELLECT",Spirit="SPIRIT",
    AttackPower="ATTACK_POWER",RangedAttackPower="RANGED_ATTACK_POWER",FeralAttackPower="FERAL_ATTACK_POWER",
    FeralCombatSkill="FERAL_COMBAT_SKILL",HitRating="HIT_RATING",CritRating="CRIT_RATING",
    HasteRating="HASTE_RATING",ArmorPenetration="ARMOR_PENETRATION_RATING",ExpertiseRating="EXPERTISE_RATING",
    DefenseRating="DEFENSE_SKILL_RATING",DodgeRating="DODGE_RATING",ParryRating="PARRY_RATING",BlockRating="BLOCK_RATING",
    BlockValue="BLOCK_VALUE",Health="HEALTH",Armor="BASE_ARMOR",BonusArmor="EXTRA_ARMOR",PhysicalDamage="PHYSICAL_DAMAGE",
    MP5="MANA_REGENERATION",SpellDamage="SPELL_DAMAGE_DONE",HealingPower="SPELL_HEALING_DONE",SpellPiercing="SPELL_PENETRATION",
    FireDamage="FIRE_SPELL_DAMAGE",ShadowDamage="SHADOW_SPELL_DAMAGE",ArcaneDamage="ARCANE_SPELL_DAMAGE",
    HolyDamage="HOLY_SPELL_DAMAGE",NatureDamage="NATURE_SPELL_DAMAGE"}
A.ProbeStatKeys=keys
local function info(link)
    return (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant)(link)
end
-- WoWSims Forever e2b55ab, sim/core/target.go and ui/sim/constants/mechanics.ts.
-- Sheet percentages and simulator rating points use different units.
local simRatingPerPercent=10
local hitCache={}
local function hitItem(link)
    if hitCache[link] then return unpack(hitCache[link]) end
    local read=C_Item and C_Item.GetItemStats or GetItemStats
    local stats=read and read(link)
    local tip=C_TooltipInfo and C_TooltipInfo.GetHyperlink and C_TooltipInfo.GetHyperlink(link)
    if not A.Safe(stats) or type(stats)~="table" or not tip or not A.Safe(tip.lines) or not tip.lines or #tip.lines==0 then return end
    local cached=C_Item and C_Item.IsItemDataCachedByID
    if cached and not cached((info(link))) then return end
    local pct,skill=nil,stats.ITEM_MOD_FERAL_COMBAT_SKILL_SHORT
    local raw=stats.ITEM_MOD_HIT_RATING_SHORT
    local melee=stats.ITEM_MOD_HIT_MELEE_RATING_SHORT
    if not A.Safe(raw) or not A.Safe(melee) or not A.Safe(skill) then return end
    for _,line in ipairs(tip.lines) do
        if not A.Safe(line) or not A.Safe(line.leftText) then return end
        local s=type(line.leftText)=="string" and line.leftText:lower():gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") or ""
        if s:match("^equip:") and not s:find(" for %d") then
            if s:find("chance to hit") and not s:find("critical") and (not s:find("spell") or s:find("attack")) then
                local value=tonumber((s:match("by (%d+%.?%d*)%%")))
                if not value then return end
                pct=(pct or 0)+value
            end
            if not skill and s:find("feral combat") then skill=tonumber((s:match("by (%d+)"))) end
        end
    end
    local itemRating=(raw and raw~=0) and raw or melee or 0
    if not pct and itemRating~=0 then
        local cr=CR_HIT_MELEE
        local rating=cr and GetCombatRating and GetCombatRating(cr)
        local bonus=cr and GetCombatRatingBonus and GetCombatRatingBonus(cr)
        if not A.Safe(rating) or not A.Safe(bonus) or not rating or rating<=0 or not bonus or bonus<=0 then return end
        pct=itemRating*bonus/rating
        -- A character-derived conversion can change with level.
        return pct,skill or 0,raw or 0
    end
    hitCache[link]={pct or 0,skill or 0,raw or 0}
    return unpack(hitCache[link])
end
local snapshot
local hitEvents=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_EQUIPMENT_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_LEVEL_UP","GET_ITEM_INFO_RECEIVED"}) do hitEvents:RegisterEvent(event) end
hitEvents:SetScript("OnEvent",function() snapshot=nil;hitCache={}; if A.ResetOwnedScores then A.ResetOwnedScores() end end)
local function equippedHit()
    if not snapshot then
        local gear,skill=0,0
        for slot=1,18 do
            if slot~=4 then
                local link=GetInventoryItemLink("player",slot)
                if not A.Safe(link) then return end
                if link then
                    local pct,bonus=hitItem(link)
                    if not pct then return end
                    gear,skill=gear+pct,skill+bonus
                elseif GetInventoryItemID and GetInventoryItemID("player",slot) then return end
            end
        end
        snapshot={gear,skill}
    end
    local cr=CR_HIT_MELEE
    local rating=cr and GetCombatRatingBonus and GetCombatRatingBonus(cr)
    local modifier=GetHitModifier and GetHitModifier()
    if A.Safe(rating) and A.Safe(modifier) and type(rating)=="number" and type(modifier)=="number"
        and rating+modifier>=snapshot[1]-.01 then return rating+modifier,snapshot[2],"sheet" end
    return snapshot[1],snapshot[2],"gear only"
end
local function feralCap(diff,skill)
    local gap=5*diff-skill
    return math.max(0,5+gap*(gap>10 and .2 or .1))
end
local function cappedSwap(candidate,old,delta,profile)
    local gain,newSkill,newRaw=hitItem(candidate)
    local loss,oldSkill,oldRaw=hitItem(old)
    if not gain or not loss then return delta end
    if gain==loss and newSkill==oldSkill then return delta+profile.weights.HitRating*(oldRaw-newRaw) end
    local before,skill,source=equippedHit()
    if not before then return delta,"Hit changed • preset score" end
    local diff=UnitLevel("player")>=60 and 3 or 0
    local oldCap=feralCap(diff,skill)
    local cap=feralCap(diff,skill-oldSkill+newSkill)
    local after=before+gain-loss
    -- Skill already has its own preset weight. Value the hit change at the new cap.
    local useful=math.min(cap,after)-math.min(cap,before)
    delta=delta+profile.weights.HitRating*(useful*simRatingPerPercent-newRaw+oldRaw)
    local gap=cap-after
    if after==before and cap==oldCap then return delta end
    local status=math.abs(gap)<.005 and A.L("at cap") or string.format("%.1f%% %s",math.abs(gap),A.L(gap>0 and "short" or "to spare"))
    local label=source=="gear only" and "Gear hit" or "Hit"
    return delta,string.format("%s %.1f%% → %.1f%% • %s",label,before,after,status)
end
local function score(link,p,slot)
    local cached=C_Item and C_Item.IsItemDataCachedByID
    local id=info(link)
    if not id then return end
    if cached and not cached(id) then C_Item.RequestLoadItemDataByID(id);return end
    local getStats=C_Item and C_Item.GetItemStats or GetItemStats
    if not getStats then return end
    local stats=getStats(link)
    if not A.Safe(stats) or type(stats)~="table" then return end
    local w=p.weights
    local total,recognized=0,false
    local function add(n,weight)
        if not A.Safe(n) or type(n)~="number" then return end
        total=total+n*(weight or 0);recognized=true
    end
    for name,key in pairs(keys) do add(stats["ITEM_MOD_"..key.."_SHORT"],w[name]) end
    local generic=stats.ITEM_MOD_SPELL_POWER_SHORT
    if not stats.ITEM_MOD_SPELL_DAMAGE_DONE_SHORT then add(generic,w.SpellDamage) end
    if not stats.ITEM_MOD_SPELL_HEALING_DONE_SHORT then add(generic,w.HealingPower) end
    local dps=stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT
    local weight=slot==16 and w.MainHandDps or slot==17 and w.OffHandDps or slot==18 and w.RangedDps
    local data=C_TooltipInfo and C_TooltipInfo.GetHyperlink and C_TooltipInfo.GetHyperlink(link)
    local ap,armor
    local proc=(A.Data.ItemProcs or {})[id]
    for _,line in ipairs(data and data.lines or {}) do
        local s=line.leftText
        if A.Safe(s) and type(s)=="string" then
            s=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            if not proc and (s:find("^Chance on hit:") or (ITEM_SPELL_TRIGGER_ONPROC and ITEM_SPELL_TRIGGER_ONPROC~="" and s:find(ITEM_SPELL_TRIGGER_ONPROC,1,true)==1)) then proc=true end
            ap=ap or tonumber(s:match("^Equip:%s*%+(%d+) Attack Power%.?$") or s:match("^Equip: Increases attack power by (%d+)%.?$"))
            armor=armor or tonumber((s:match("^(%d+) Armor$")))
            dps=dps or tonumber((s:match("%(([%d%.]+) damage per second%)")))
        end
    end
    if not stats.ITEM_MOD_ATTACK_POWER_SHORT then add(ap,w.AttackPower) end
    if not stats.ITEM_MOD_BASE_ARMOR_SHORT and not stats.ITEM_MOD_EXTRA_ARMOR_SHORT then add(armor,w.Armor) end
    if weight and weight~=0 and select(6,info(link))==2 then
        if not dps then return end
        add(dps,weight)
    end
    local procStatus
    if proc then
        procStatus="proc unscored"
        if id==279480 and type(proc)=="table" and p.spec=="Feral Cat" then
            -- Cat profile weights are DPS/stat. Sustained single-target reference:
            -- one eligible landed paw swing/s, no special rolls; allow bleed refreshes.
            local chance=proc.ppm/60
            local ticks=0
            for t=proc.period,proc.duration,proc.period do ticks=ticks+(1-chance)^t end
            total=total+chance*proc.damage*ticks
            procStatus="proc estimated"
        end
    end
    if recognized then return total,procStatus end
end
-- A single-stat comparison for healers without a published EP preset.
local healingSpecs={DRUID="Restoration",SHAMAN="Restoration",PALADIN="Holy",PRIEST="Holy"}
function A.SetHealingProfile()
    local _,class=UnitClass("player")
    if healingSpecs[class] then return {class=class,spec=healingSpecs[class],weights={HealingPower=1}} end
end
function A.EPCompare(candidate,baseline,selection,slot,emptyOffhand)
    local p,name=A.EPProfile(selection)
    if selection=="Healing power only" then p=A.SetHealingProfile() end
    if not p then return nil,name end
    local id,_,_,where=info(candidate)
    local tier=A.Data.TierOwner and A.Data.TierOwner[id]
    if tier and tier~=p.class then return nil,"Other class tier" end
    local old,_,_,before=info(baseline)
    if not slots[where] or not slots[before] or slots[where][1]~=slots[before][1] then return nil,"Choose two items for the same slot" end
    if slots[where][1]==16 and not emptyOffhand and (where=="INVTYPE_2HWEAPON")~=(before=="INVTYPE_2HWEAPON") then return nil,"Compare complete weapon sets" end
    if not A.ItemClassMatches(id,p.class) or not A.ItemClassMatches(old,p.class) then return nil,"Class restriction" end
    slot=slot or slots[where][1]
    local a,procA=score(candidate,p,slot)
    local b,procB=score(baseline,p,slot)
    if not a or not b then return nil,"Insufficient readable stats" end
    local status=procA or procB
    if procA and procB and procA~=procB then status="one proc estimated, one unscored" end
    return a-b,name,b,status
end
local function equipped(link,selection,visitor)
    local _,_,_,where=info(link)
    for _,slot in ipairs(slots[where] or {}) do
        local old=GetInventoryItemLink("player",slot)
        if A.Safe(old) and old then
            local emptyOffhand=false
            if slot==16 then
                local offhand=GetInventoryItemLink("player",17)
                emptyOffhand=A.Safe(offhand) and offhand==nil and (not GetInventoryItemID or not GetInventoryItemID("player",17))
            end
            local delta,name,base,status=A.EPCompare(link,old,selection,slot,emptyOffhand)
            visitor(delta,name,base,slot,old,status)
        end
    end
end
local choicesByClass={}
function A.OwnedProfiles(class)
    class=class or select(2,UnitClass("player"))
    if choicesByClass[class] then return choicesByClass[class] end
    local profileChoices={}
    local choices={}
    for _,name in ipairs(options) do
        local p=profiles[name]
        if p.class==class then
            local wanted=preferred[p.spec]
            if not choices[p.spec] or (wanted and name:sub(-#wanted)==wanted) then choices[p.spec]=name end
        end
    end
    for spec,name in pairs(choices) do profileChoices[#profileChoices+1]={spec=spec,name=name} end
    table.sort(profileChoices,function(a,b) return a.spec<b.spec end)
    choicesByClass[class]=profileChoices
    return profileChoices
end

local ownedBySlot,ownedScores={},{}
function A.ResetOwnedScores()
    ownedBySlot,ownedScores={},{}
end


local function ownedEntries(owner,where,slot)
    ownedBySlot[owner]=ownedBySlot[owner] or {}
    if ownedBySlot[owner][where] then return ownedBySlot[owner][where] end
    local entries={}
    for _,place in ipairs({"equipped","bags","bank"}) do
        local variants=owner[place.."Links"] or owner[place] or {}
        for key,count in pairs(variants) do
            local link=type(key)=="number" and "item:"..key or key
            local id,_,_,loc=info(link)
            if slots[loc] and slots[loc][1]==slot and
                (slot~=16 or (loc=="INVTYPE_2HWEAPON")==(where=="INVTYPE_2HWEAPON")) then
                entries[#entries+1]={link=link,count=count,place=place,id=id}
            end
        end
    end
    ownedBySlot[owner][where]=entries
    return entries
end

local function ownedValue(link,p,slot,active)
    local key=p.spec.."|"..slot.."|"..tostring(active).."|"..link
    if ownedScores[key] then return ownedScores[key] end
    local value=score(link,p,slot)
    if value and active and (p.spec=="Feral Bear" or p.spec=="Feral Cat") then
        local equippedLink=GetInventoryItemLink("player",slot)
        if equippedLink then value=cappedSwap(link,equippedLink,value,p) end
    end
    ownedScores[key]=value
    return value
end

local function uniqueGroup(link)
    local tip=C_TooltipInfo and C_TooltipInfo.GetHyperlink(link)
    if not tip or not tip.lines or #tip.lines==0 then return nil,false end
    for _,line in ipairs(tip.lines) do
        local s=line.leftText
        if not A.Safe(s) then return nil,false end
        if type(s)=="string" then
            s=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            if s:match("^Unique") then return s:match("^Unique%-Equipped:%s*(.+)") or info(link),true end
        end
    end
    return nil,true
end

local function ownedUpgrade(owner,link,where,p,active,skipBagCopy)
    local slot=slots[where][1]
    local value=ownedValue(link,p,slot,active)
    if not value then return end
    local paired=#slots[where]==2
    local group,ready
    if paired then group,ready=uniqueGroup(link); if not ready then return end end
    local first,second,partner
    for _,e in ipairs(ownedEntries(owner,where,slot)) do
        local tier=A.Data.TierOwner and A.Data.TierOwner[e.id]
        local count=e.count
        if skipBagCopy and e.place=="bags" and e.link==skipBagCopy then count=count-1 end
        if count>0 and (not tier or tier==p.class) and A.ItemClassMatches(e.id,p.class) then
            local v=ownedValue(e.link,p,slot,active)
            if v==nil then return end
            local g
            if paired then g,ready=uniqueGroup(e.link); if not ready then return end end
            local candidate={value=v,entry=e,group=g}
            if not first or v>first.value then
                if first and (not g or first.group~=g) then second=first end
                first=candidate
            elseif (not g or first.group~=g) and (not second or v>second.value) then
                second=candidate
            end
            if paired and not g and count>=2 and first==candidate then second=candidate end
            if (not group or group~=g) and (not partner or partner.value<v) then partner=candidate end
        end
    end
    -- A different weapon configuration needs a complete weapon-set comparison.
    if not first and (slot==16 or slot==17) then return end
    if not first then return value end
    if not paired then return value-first.value,first.entry end
    local displaced=partner==first and second or first
    return value+(partner and partner.value or 0)-first.value-(second and second.value or 0),displaced and displaced.entry
end

local function ownedTooltip(tip,link)
    local owner=A.OwnedInventory and A.OwnedInventory()
    if not owner or not owner.bagsSeen or ForeverDB_Config.trackInventory==false then return false end
    local id,_,_,where=info(link)
    if not slots[where] then return false end
    if C_Item and C_Item.IsEquippableItem and not C_Item.IsEquippableItem(link) then return false end
    local class=select(2,UnitClass("player"))
    if not A.ItemClassMatches(id,class) or (A.Data.TierOwner and A.Data.TierOwner[id] and A.Data.TierOwner[id]~=class) then return false end
    local active=A.EPProfile("My spec")
    -- A bag tooltip identifies an actual owned copy. Exclude just that copy.
    local skipBagCopy
    local context=tip.GetPrimaryTooltipInfo and tip:GetPrimaryTooltipInfo()
    if context and context.getterName=="GetBagItem" and context.getterArgs then
        local bag,slot=unpack(context.getterArgs)
        if type(bag)=="number" and bag>=0 and bag<=(NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) and slot then
            local item=C_Container.GetContainerItemInfo(bag,slot)
            if item and A.Safe(item.hyperlink) and item.itemID==id then skipBagCopy=item.hyperlink end
        end
    end
    local parts={}
    for _,entry in ipairs(A.OwnedProfiles()) do
        local selected=(owner.trackedSpecs or {})[entry.spec]
        local isActive=active and active.spec==entry.spec
        if selected or (selected==nil and isActive) then
            local p=profiles[entry.name]
            local delta,base=ownedUpgrade(owner,link,where,p,isActive,skipBagCopy)
            if delta and delta>=.05 then
                local label=string.format("%s +%.1f",p.spec,delta)
                if IsShiftKeyDown() and base then label=label.." vs "..base.link.." ("..base.place..")" end
                parts[#parts+1]=label
            end
        end
    end
    if #parts==0 then return false end
    tip:AddLine(A.L(A.L("Owned gear upgrades • ")..table.concat(parts,"  /  ")),.30,.72,1,true)
    return true
end

local function altUpgrades(tip,link)
    if not ForeverDB_Config.altBoE or ForeverDB_Config.trackInventory==false then return false end
    local get=C_Item and C_Item.GetItemInfo or GetItemInfo
    if not get or select(14,get(link))~=2 then return false end
    local context=tip.GetPrimaryTooltipInfo and tip:GetPrimaryTooltipInfo()
    if context and context.getterName=="GetInventoryItem" then return false end
    if context and context.getterName=="GetBagItem" and context.getterArgs and C_Container then
        local bag,slot=unpack(context.getterArgs)
        local item=bag and slot and C_Container.GetContainerItemInfo(bag,slot)
        if not item or not A.Safe(item.isBound) or item.isBound then return false end
    end
    if ITEM_SOULBOUND and tip.GetName then
        local name=tip:GetName()
        if name and tip.NumLines then
            for i=1,tip:NumLines() do
                local line=_G[name.."TextLeft"..i]
                local value=line and line:GetText()
                if not A.Safe(value) or value==ITEM_SOULBOUND then return false end
            end
        end
    end
    local id,_,_,where=info(link)
    if not slots[where] then return false end
    local _,_,_,_,required=get(link)
    local shown=false
    for _,owner in pairs((F1Forever_Inventory and F1Forever_Inventory.characters) or {}) do
        if owner~=A.OwnedInventory() and owner.class and owner.bagsSeen and (not required or required<=0 or (owner.level and owner.level>=required)) and A.ItemClassMatches(id,owner.class)
            and (not A.Data.TierOwner or not A.Data.TierOwner[id] or A.Data.TierOwner[id]==owner.class) then
            local parts={}
            for _,entry in ipairs(A.OwnedProfiles(owner.class)) do
                local tracked=(owner.trackedSpecs or {})[entry.spec]
                if tracked or (tracked==nil and owner.lastSpec==entry.spec) then
                    local delta=ownedUpgrade(owner,link,where,profiles[entry.name],false)
                    if delta and delta>=.05 then parts[#parts+1]=string.format("%s +%.1f",entry.spec,delta) end
                end
            end
            if #parts>0 then tip:AddLine(A.L((owner.name or owner.class).." • "..table.concat(parts," / ")),.45,.85,.78,true);shown=true end
        end
    end
    return shown
end

local verdictColor={Upgrade={.30,.72,1},Downgrade={1,.38,.38},Even={.78,.78,.78}}
function A.EquippedComparisonLabel(id)
    if ForeverDB_Config.showComparisonTooltips==false then return end
    local p,name=A.EPProfile()
    if not p then return end
    local _,link=A.Item(id)
    local active=A.EPProfile("My spec")
    local _,class=UnitClass("player")
    local feral=class=="DRUID" and active and active.spec==p.spec and (p.spec=="Feral Cat" or p.spec=="Feral Bear")
    local parts={}
    equipped(link,name,function(delta,_,base,slot,old)
        if not delta then return end
        if feral then delta=cappedSwap(link,old,delta,p) end
        local slotName=({[11]="Ring 1 ",[12]="Ring 2 ",[13]="Trinket 1 ",[14]="Trinket 2 "})[slot] or ""
        parts[#parts+1]=slotName..string.format("%+.1f",delta)
    end)
    if #parts>0 then return p.spec.." • "..table.concat(parts," / ").." vs equipped" end
end
local function savedComparisons(tip,link)
    if not ForeverDB_Config.compareGearSets then return end
    local sets=A.CharacterGear().equipmentSets or {}
    local _,_,_,where=info(link)
    local lines={}
    for _,set in pairs(sets) do
        local healing=set.profile=="Healing power only"
        local p=healing and A.SetHealingProfile() or profiles[set.profile]
        if p then
            for _,slot in ipairs(slots[where] or {}) do
                local id=set.items[slot]
                if id then
                    local baseline=(set.links or {})[slot] or ("item:"..id)
                    local delta=A.EPCompare(link,baseline,set.profile,slot,false)
                    if delta then
                        local label=set.name.." ("..p.spec..")"
                        if where=="INVTYPE_FINGER" or where=="INVTYPE_TRINKET" then
                            label=label.." #"..((slot==11 or slot==13) and 1 or 2)
                        end
                        lines[#lines+1]={label,delta,healing}
                    end
                end
            end
        end
    end
    table.sort(lines,function(a,b) return a[1]<b[1] end)
    for _,line in ipairs(lines) do
        local delta=line[2]
        tip:AddDoubleLine(line[1],string.format(A.L(line[3] and "%+.1f healing power" or "Est. %+.1f points"),delta),1,.82,0,unpack(verdictColor[math.abs(delta)<.05 and "Even" or delta>0 and "Upgrade" or "Downgrade"]))
    end
    return #lines>0
end
local function tooltip(tip)
    if not ForeverDB_Config then return end
    local _,link=tip:GetItem()
    if not A.Safe(link) or type(link)~="string" or tip.f1CatLink==link then return end
    local setsShown=savedComparisons(tip,link)
    if setsShown then tip.f1CatLink=link end
    if ForeverDB_Config.showComparisonTooltips==false or A.CharacterGear().epProfile=="Off" then return end
    local p,name=A.EPProfile()
    local ownedShown=ownedTooltip(tip,link)
    ownedShown=altUpgrades(tip,link) or ownedShown
    if not p then if ownedShown then tip.f1CatLink=link end;return end
    local shown=false
    local _,class=UnitClass("player")
    local active=A.EPProfile("My spec")
    local feral=active and active.spec==p.spec and class=="DRUID" and (p.spec=="Feral Cat" or p.spec=="Feral Bear")
    equipped(link,name,function(delta,reason,base,slot,old,procStatus)
        if not delta and reason=="Compare complete weapon sets" then
            tip:AddLine(A.L(name),1,.82,0)
            tip:AddLine(A.L("Compare both weapon slots"),.78,.78,.78)
            shown=true
        end
        if delta and link~=old then
            local hitLine
            if feral then delta,hitLine=cappedSwap(link,old,delta,p) end
            if not shown then tip:AddLine(A.L(name),1,.82,0);shown=true end
            local verdict=math.abs(delta)<.05 and "Even" or (delta>0 and "Upgrade" or "Downgrade")
            local paired=({[11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2"})[slot]
            local result=string.format("%s%s %+.1f vs equipped",paired and paired.." • " or "",verdict,delta)
            if procStatus then result=result.." • "..procStatus end
            tip:AddLine(A.L(result),unpack(verdictColor[verdict]))
            if hitLine then tip:AddLine(A.L(hitLine),.75,.84,.92) end
        end
    end)
    if shown or ownedShown then tip.f1CatLink=link end
end
function A.CatComparison(tip)
    pcall(tooltip,tip)
end
function A.EPBenchmark(id,selection)
    local p,name=A.EPProfile(selection)
    if not p then return end
    local class=name:match("^([^ ]+)")
    local list=A.Data.SpecGear[class.."/"..p.spec]
    local item=A.Entity("item",id)
    if not item then return end
    for _,r in ipairs(list or {}) do
        if r[2]=="BiS" and (not r[6] or r[6]=="") then
            local ref=A.Entity("item",r[3])
            if ref and ref.slot==item.slot then
                local delta,_,base=A.EPCompare("item:"..id,"item:"..r[3],name)
                if delta and base>0 then return string.format("%.1f%% of %s • guide BiS slot score",100*(base+delta)/base,r[4]) end
            end
        end
    end
end
A.EPEquipped=equipped
