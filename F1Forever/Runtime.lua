local name,A=...
local action="CLICK ForeverDBHelpButton:LeftButton"
local ready=false
A.favoriteAction="CLICK ForeverDBFavoriteButton:LeftButton"
function A.Bind(key,favorite)
    local target=favorite and "ForeverDBFavoriteButton" or "ForeverDBHelpButton"
    local binding=favorite and A.favoriteAction or action
    if InCombatLockdown() then A.Message(A.L("Change the contextual key after combat.")); return false end
    if key then key=string.upper(key) end
    -- Validate/set the requested key before removing old bindings.
    local old={GetBindingKey(binding)}
    if key and not SetBindingClick(key,target,"LeftButton") then A.Message(A.L("That key could not be bound.")); return false end
    for _,k in ipairs(old) do if k~=key then SetBinding(k) end end
    SaveBindings(GetCurrentBindingSet())
    if not favorite then ForeverDB_Config.bindingInitialized=true end
    return true
end
function A.Pin(area,x,y)
    return A.PinMap(A.Data.Maps[area],x,y)
end
function A.PinMap(map,x,y)
    if InCombatLockdown() then A.Message(A.L("Open a map pin after combat.")); return false end
    if not map or map<=0 or not A.ValidPoint(x,y) then
        A.Message(A.L("No verified map destination for this location.")); return false
    end
    if not (C_Map and C_Map.SetUserWaypoint and C_Map.CanSetUserWaypointOnMap and UiMapPoint and UiMapPoint.CreateFromCoordinates) then
        A.Message(A.L("Native waypoints are unavailable on this client.")); return false
    end
    if not C_Map.CanSetUserWaypointOnMap(map) then A.Message(A.L("This map does not support a user waypoint.")); return false end
    local ok=pcall(function()
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map,x/100,y/100))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
    end)
    if not ok then A.Message(A.L("The client could not place this waypoint.")); return false end
    -- Forever's native entry point initializes the full map and its controls.
    -- Never change WorldMapFrame strata/levels: map addons manage child layers.
    local openMap=(C_Map and C_Map.OpenWorldMap) or OpenWorldMap
    if openMap then
        local opened=pcall(openMap,map)
        if opened then
            if A.window then A.window:Hide() end
        else
            A.Message(A.L("Waypoint placed, but the map could not open. Open your map manually.")); return true
        end
    else
        A.Message(A.L("Waypoint placed. Open your map to view it.")); return true
    end
    A.Message(A.L(A.L("Waypoint placed. Map ")..map..string.format(" at %.1f, %.1f",x,y))); return true
end
-- Use the actual binding, including when F1 belongs to another addon.
function A.AddLookupHint(tip)
    if not tip or tip.f1LookupHint or (ForeverDB_Config and ForeverDB_Config.showLookupHint==false) then return end
    tip.f1LookupHint=true
    local key=GetBindingKey(action)
    tip:AddLine(A.L(key and (A.L("Press ")..key..A.L(" • F1-Forever")) or A.L("F1-Forever: type /f1 to set your lookup key")),.35,.78,1,true)
end
-- Invert the published spec lists once, on the first item tooltip.
local gearByItem
local function tooltipGearIndex()
    local index, specs = {}, {}
    for key in pairs(A.Data.SpecGear or {}) do specs[#specs+1]=key end
    table.sort(specs)
    for _,key in ipairs(specs) do
        local class,spec=key:match("^([^/]+)/(.+)$")
        local items={}
        for _,option in ipairs(A.Data.SpecGear[key]) do
            local group,label,id=option[1],option[2],option[3]
            local pick=items[id]
            if not pick then
                pick={class=class,spec=spec,ranks={},lists={},seen={}}
                items[id]=pick
                index[id]=index[id] or {}
                table.insert(index[id],pick)
            end
            local isList=group:match("^Guide loadout") or group=="Guide table" or group=="Reals vendor"
            local labels=isList and pick.lists or pick.ranks
            local value=isList and group or label
            if value and value~="" and not pick.seen[value] then
                labels[#labels+1]=value
                pick.seen[value]=true
            end
        end
    end
    return index
end
local function showClass(class,wearer)
    local extras=A.CharacterGear().extraBiSClasses
    return class==wearer or (extras and extras[class])
end
local calculatedRanks
local function addCalculatedRanks(tip,id)
    if not ForeverDB_Config or not ForeverDB_Config.showCalculatedBiS then return end
    if not A.Safe(id) or type(id)~="number" or tip.f1CalculatedItem==id then return end
    if not calculatedRanks then
        calculatedRanks={}
        for profile in pairs(A.Data.ProbeLists or {}) do
            for slot,items in pairs(A.ProbeRankings(profile,"all hit usable")) do
                for i=1,#items,2 do
                    local key=items[i]
                    calculatedRanks[key]=calculatedRanks[key] or {}
                    table.insert(calculatedRanks[key],{class=A.Data.StatProfiles[profile].class,label=string.format("%s • %s #%d",profile,slot,(i+1)/2)})
                end
            end
        end
    end
    local lines=calculatedRanks[id]
    if lines then
        tip.f1CalculatedItem=id
        local _,wearer=UnitClass("player")
        local visible={}
        for _,entry in ipairs(lines) do
            if showClass(entry.class,wearer) then visible[#visible+1]=entry.label end
        end
        if #visible==0 then return end
        table.sort(visible)
        tip:AddLine(A.L("Automated BiS • full hit value"),1,.82,0)
        for _,label in ipairs(visible) do tip:AddLine(label,.8,.85,1,true) end
    end
end
function A.AddGuideGearLines(tip,id)
    addCalculatedRanks(tip,id)
    if ForeverDB_Config and ForeverDB_Config.showRankTooltips==false then return end
    if not A.Safe(id) or type(id)~="number" or tip.f1GearItem==id then return end
    gearByItem=gearByItem or tooltipGearIndex()
    local rows=gearByItem[id]
    if not rows then return end
    tip.f1GearItem=id
    local _,wearer=UnitClass("player")
    local header=false
    for _,r in ipairs(rows) do
        local token=r.class:upper()
        if showClass(token,wearer) then
            if not header then tip:AddLine("WH BiS",1,.82,0);header=true end
            local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
            local labels=#r.ranks>0 and r.ranks or r.lists
            tip:AddDoubleLine(A.L(r.class.." • "..r.spec),A.L(table.concat(labels," / ")),color and color.r or 1,
                color and color.g or 1,color and color.b or 1,1,1,1)
        end
    end
end
local function addUnitLookupHint(tip)
    local _, unit = tip:GetUnit()
    if not A.Safe(unit) or type(unit) ~= "string" then return end
    local guid = UnitGUID(unit)
    if not A.Safe(guid) or type(guid) ~= "string" then return end
    if guid:match("^Creature%-") or guid:match("^Vehicle%-") then
        A.AddLookupHint(tip)
    end
end
local function installLookupHints()
    for _,tip in pairs({GameTooltip,ItemRefTooltip,ShoppingTooltip1,ShoppingTooltip2}) do
        if tip and tip.HookScript then
            tip:HookScript("OnTooltipCleared",function(t) t.f1LookupHint=nil;t.f1GearItem=nil;t.f1CatLink=nil;t.f1CalculatedItem=nil end)
            local function item(t)
                local _,link=t:GetItem()
                if A.Safe(link) and type(link)=="string" then
                    local id=tonumber(link:match("item:(%d+)"))
                    if id then
                        A.AddGuideGearLines(t,id)
                        if t==GameTooltip or t==ItemRefTooltip then A.CatComparison(t);A.AddLookupHint(t) end
                    end
                end
            end
            -- Legacy clients expose these scripts; modern clients use TooltipDataProcessor.
            if tip.HasScript and tip:HasScript("OnTooltipSetItem") then tip:HookScript("OnTooltipSetItem",item) end
            if tip.HasScript and tip:HasScript("OnTooltipSetUnit") then
                tip:HookScript("OnTooltipSetUnit",addUnitLookupHint)
            end
        end
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,function(t,data)
            if t==GameTooltip or t==ItemRefTooltip or t==ShoppingTooltip1 or t==ShoppingTooltip2 then
                if data then A.AddGuideGearLines(t,data.id) end
            end
            if t==GameTooltip or t==ItemRefTooltip then A.CatComparison(t);A.AddLookupHint(t) end
        end)
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit,function(t)
            if t~=GameTooltip then return end
            addUnitLookupHint(t)
        end)
    end
end
local function hoveredRecord()
    if not ready then return end
    if A.hovered then return A.hovered.kind,A.hovered.id end
    local ok,questID=pcall(A.HoveredQuest)
    if ok and questID then return "quest",questID,true end
    for _,tip in ipairs({GameTooltip}) do
        if tip and tip:IsShown() and tip.GetItem then
            local _,link=tip:GetItem()
            if A.Safe(link) and type(link)=="string" then
                local id=tonumber(link:match("item:(%d+)")); if id then return "item",id end
            end
        end
    end
    if UnitExists("mouseover") then
        local guid=UnitGUID("mouseover")
        if A.Safe(guid) and type(guid)=="string" then
            local kind,_,_,_,_,id=strsplit("-",guid)
            if (kind=="Creature" or kind=="Vehicle") and tonumber(id) then return "npc",tonumber(id) end
        end
    end
    if ItemRefTooltip and ItemRefTooltip:IsShown() and ItemRefTooltip:IsMouseOver() then
        local _,link=ItemRefTooltip:GetItem()
        if A.Safe(link) and type(link)=="string" then
            local id=tonumber(link:match("item:(%d+)")); if id then return "item",id end
        end
    end
end
local help=CreateFrame("Button","ForeverDBHelpButton",UIParent)
help:SetScript("OnClick",function()
    if not ready then return end
    local kind,id,questTracker=hoveredRecord()
    if questTracker then A.OpenQuestOutcomes(id)
    elseif kind then A.OpenLookup(kind,id)
    else A.Show() end
end)
local favorite=CreateFrame("Button","ForeverDBFavoriteButton",UIParent)
favorite:SetScript("OnClick",function()
    if not ready then return end
    local kind,id=hoveredRecord()
    if kind then A.PickFavorite(kind,id) end
end)
local function registerBindingSettings()
    if A.bindingSettingsPanel then return end
    local panel=CreateFrame("Frame",nil,UIParent)
    panel.name="F1 Forever";panel:Hide();A.bindingSettingsPanel=panel
    local function caption(text,y,font)
        local label=panel:CreateFontString(nil,"ARTWORK",font or "GameFontHighlight")
        label:SetPoint("TOPLEFT",16,y);label:SetWidth(520);label:SetJustifyH("LEFT");label:SetText(A.L(text))
        return label
    end
    caption("F1 Forever — Access & Keybinding",-18,"GameFontNormalLarge")
    caption("Type /f1 if F1 is already bound, then use Settings & Credits > Change keybinding.\nYou can also change the binding using the button below.",-54)
    local current=caption("",-108)
    panel:SetScript("OnShow",function() current:SetText(A.L(A.L("Current key: ")..(GetBindingKey(action) or A.L("Unbound"))..A.L("  •  Browser command: /f1"))) end)
    local function control(text,x,callback,y)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",x,y or -145);b:SetSize(195,28);b:SetText(A.L(text));b:SetScript("OnClick",callback)
    end
    local function dismissSettings()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
    end
    control("Open F1 Forever",16,function() dismissSettings();A.Show() end)
    control("Change keybinding",225,function() dismissSettings();A.OpenBindingSettings() end)
    control("Auction pricing",434,function() dismissSettings();A.OpenPriceSettings() end)
    control("Favorites",225,function() dismissSettings();A.OpenBindingSettings(true) end,-182)
    local lang=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
    lang:SetPoint("TOPLEFT",16,-225);lang:SetSize(310,28);A.ApplyLocaleFont(lang)
    lang:SetText(A.L("Interface language").."  •  "..A.UILanguageName);lang:SetScript("OnClick",A.ShowLanguageMenu)
    local translations=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
    translations:SetPoint("TOPLEFT",16,-261);translations:SetSize(310,28);A.ApplyLocaleFont(translations)
    translations:SetText(A.L("Help translate on GitHub"));translations:SetScript("OnClick",A.CopyTranslationGuide)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category=Settings.RegisterCanvasLayoutCategory(panel,panel.name)
        Settings.RegisterAddOnCategory(category);A.settingsCategory=category
    elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end
end
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("QUEST_TURNED_IN")
events:RegisterEvent("QUEST_LOG_UPDATE")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local refreshPending=false
events:SetScript("OnEvent",function(_,event,addon)
    if event=="ADDON_LOADED" and addon==name then
        local version=GetBuildInfo()
        if not version or not version:match("^1%.60%.") then A.Message(A.L("This build is for the Forever client.")); return end
        A.InitializeModel(); ready=true
        installLookupHints()
        SLASH_FOREVERDB1="/f1"
        SLASH_FOREVERDB3="/fdb"
        registerBindingSettings()
        local oldLoaded=C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("wowheadDB")
        if not oldLoaded then SLASH_FOREVERDB2="/wh" end
        SlashCmdList.FOREVERDB=function(msg)
            local command,key=msg:match("^(%S+)%s*(.-)%s*$")
            if command=="cat" then
                if key=="on" or key=="off" then A.CharacterGear().epProfile=key=="on" and "My spec" or "Off" end
                A.Message(A.L(A.L("Gear estimate • ")..(A.CharacterGear().epProfile or A.L("My spec"))))
                return
            end
            if command=="probe" then A.ItemProbe(key);return end
            if command=="bind" then A.Bind(key~="" and key or nil); return end
            if A.window and A.window:IsShown() then A.window:Hide() else A.Show() end
        end
    elseif event=="PLAYER_LOGIN" and ready then
        if not ForeverDB_Config.bindingInitialized then
            ForeverDB_Config.previousF1Action=GetBindingAction("F1")
            local existing=GetBindingAction("F1")
            if not existing or existing=="" or existing==action then A.Bind("F1")
            else ForeverDB_Config.bindingInitialized=true end
        end
        local key=GetBindingKey(action)
        A.Message(A.L(key and (A.L("Hover an item, NPC or quest + press ")..key..A.L(" • /f1 for guides")) or A.L("/f1 for guides or to bind a hover key for items, NPCs and quests")))
        A.Message(A.L("Quest tips and chains").." • "..A.L("BiS & Talents").." • Discord @sarcasm")
    elseif ready and A.window and A.window:IsShown() and not refreshPending then
        refreshPending=true
        C_Timer.After(.2,function() refreshPending=false; A.Refresh() end)
    end
end)
