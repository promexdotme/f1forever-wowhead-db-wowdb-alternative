local addon, A = ...
local events = CreateFrame("Frame")
local click, card, check, status
local function label(parent, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    A.ApplyLocaleFont(text);text:SetJustifyH("LEFT")
    return text
end
local function button(parent, title, width, handler)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    A.ApplyLocaleFont(b);b:SetSize(width, 24)
    b:SetText(A.L(title))
    b:SetScript("OnClick", handler)
    return b
end
local function setPin(p)
    local map = A.Data.Maps[p[1]]
    if InCombatLockdown() then print(A.L("F1 Comments: place a pin after combat.")); return end
    if not (map and C_Map and C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(map)
        and UiMapPoint and C_Map.SetUserWaypoint) then
        print(A.L("F1 Comments: this location does not support a waypoint.")); return
    end
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, p[2]/100, p[3]/100))
    if C_SuperTrack then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
    if C_Map.OpenWorldMap then C_Map.OpenWorldMap(map) end
    card:Hide()
end
local function whisperTarget()
    if UnitIsPlayer and UnitIsPlayer("target") then
        local name, realm = UnitName("target")
        if A.Safe(name) and A.Safe(realm) and name then
            return realm and realm~="" and (name.."-"..realm) or name
        end
    end
end
local function share(channel)
    local text = A.Data.QuestTips[card.questID]
    if not text then return end
    card.menu:Hide()
    if channel=="ECHO" then print(A.L(A.L("F1 Comments • Quest ")..card.questID.." :: "..text)); return end
    local recipient
    if channel=="WHISPER" then
        recipient=whisperTarget()
        if not recipient then print(A.L("F1 Comments: select a player to whisper.")); return end
    elseif channel=="PARTY" or channel=="RAID" then
        if channel=="PARTY" and not IsInGroup() then return end
        if channel=="RAID" and not IsInRaid() then return end
        if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
            and not IsInGroup(LE_PARTY_CATEGORY_HOME) then channel="INSTANCE_CHAT" end
    else return end
    local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    local prefix = "F1 Comments • Quest "..card.questID.." :: "
    A.SendTipText(prefix, text, channel, recipient, send)
end
local showQuest, refreshSearch
local function makeCard()
    card=CreateFrame("Frame","F1CommentsCard",UIParent,"BackdropTemplate")
    card:SetSize(490,300)
    card:SetPoint("CENTER")
    card:SetFrameStrata("DIALOG")
    card:EnableMouse(true)
    card:SetMovable(true)
    card:SetClampedToScreen(true)
    card:RegisterForDrag("LeftButton")
    card:SetScript("OnDragStart",card.StartMoving)
    card:SetScript("OnDragStop",card.StopMovingOrSizing)
    card:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    card:SetBackdropColor(.055,.052,.054,.98)
    card:SetBackdropBorderColor(.72,.54,.23,1)
    card.title=label(card,"GameFontNormalLarge")
    card.title:SetPoint("TOPLEFT",16,-15)
    card.title:SetWidth(426)
    local close=CreateFrame("Button",nil,card,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-3,-3)
    card.scroll=CreateFrame("ScrollFrame",nil,card,"UIPanelScrollFrameTemplate")
    card.scroll:SetPoint("TOPLEFT",16,-60)
    card.scroll:SetPoint("BOTTOMRIGHT",-36,A.UILocale=="enUS" and 44 or 70)
    card.child=CreateFrame("Frame",nil,card.scroll)
    card.child:SetWidth(430)
    card.scroll:SetScrollChild(card.child)
    card.body=label(card.child,"GameFontHighlight")
    card.body:SetPoint("TOPLEFT")
    card.body:SetWidth(430)
    card.body:SetSpacing(3)
    card.child:EnableMouse(true)
    card.child:SetHyperlinksEnabled(true)
    card.child:SetScript("OnHyperlinkClick",function(_,target,_,mouse)
        if mouse~="LeftButton" or card.searching then return end
        local n=tonumber(target:match("^f1tip:(%d+)$"))
        local p=n and (A.Data.QuestTipLinks[card.questID] or {})[n]
        if p then setPin({p[3],p[4],p[5]}) end
    end)
    card.pins={}
    card.search=CreateFrame("EditBox",nil,card,"InputBoxTemplate")
    card.search:SetAutoFocus(false)
    card.search:SetMaxLetters(120)
    card.search:SetSize(448,24)
    card.search:SetPoint("TOPLEFT",22,-46)
    card.hint=label(card,"GameFontDisable")
    card.hint:SetPoint("LEFT",card.search,"LEFT",4,0)
    card.hint:SetText(A.L("Search quest tips by name, ID or words in a tip"))
    card.search:SetScript("OnTextChanged",function(self)
        local text=self:GetText() or ""
        card.hint:SetShown(text=="")
        if not card.updating then
            if text=="" and card.questID then showQuest(card.questID,true)
            else refreshSearch(text) end
        end
    end)
    card.search:SetScript("OnEscapePressed",function(self)
        self:ClearFocus()
        if (self:GetText() or "")~="" then self:SetText("") else card:Hide() end
    end)
    card.search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    card.results={}
    card:SetScript("OnHide",function() card.search:ClearFocus() end)
    local url="https://www.curseforge.com/wow/addons/f1-forever"
    local dialog="F1COMMENTS_DATABASE_LINK"
    StaticPopupDialogs[dialog]={
        text=A.L("F1 Forever is a separate addon with the full in-game database.").."\n"..A.L("Copy its CurseForge link with Ctrl+C (Mac: Cmd+C)."),
        button1=CLOSE,
        hasEditBox=true,
        editBoxWidth=320,
        timeout=0,
        whileDead=true,
        hideOnEscape=true,
        OnShow=function(self)
            local box=self.EditBox or self.editBox
            box:SetText(url)
            box:SetFocus()
            box:HighlightText()
        end,
        EditBoxOnEscapePressed=function(self) self:GetParent():Hide() end,
    }
    card.databaseLink=button(card,A.L("Get full in-game database (F1 Forever)"),265,function()
        card.menu:Hide()
        StaticPopup_Show(dialog)
    end)
    card.databaseLink:SetPoint("BOTTOMLEFT",15,10)
    card.menu=CreateFrame("Frame",nil,card,"BackdropTemplate")
    card.menu:SetSize(152,116)
    card.menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    card.menu:SetBackdropColor(.08,.07,.07,1)
    card.menu:SetBackdropBorderColor(.55,.43,.22,1)
    card.menu:SetFrameLevel(card:GetFrameLevel()+8)
    card.menu:EnableMouse(true)
    card.menu:Hide()
    card.choices={}
    for i,choice in ipairs({{"ECHO","Echo locally"},{"PARTY","Party"},{"RAID","Raid"},{"WHISPER","Whisper target"}}) do
        local channel=choice[1]
        local b=button(card.menu,choice[2],140,function() share(channel) end)
        b:SetPoint("TOPLEFT",6,-6-(i-1)*26)
        card.choices[channel]=b
    end
    card.share=button(card,A.L("Share tip  v"),120,function()
        if card.menu:IsShown() then card.menu:Hide(); return end
        card.choices.PARTY:SetEnabled(IsInGroup())
        card.choices.RAID:SetEnabled(IsInRaid())
        card.choices.WHISPER:SetEnabled(whisperTarget()~=nil)
        card.menu:Show()
    end)
    card.share:SetPoint("BOTTOMRIGHT",-15,10)
    card.menu:SetPoint("BOTTOMRIGHT",card.share,"TOPRIGHT",0,2)
    if A.UILocale~="enUS" then
        card.report=button(card,A.L("AI translation • Report a bug"),450,A.CopyTranslationReport)
        card.report:SetPoint("BOTTOM",0,8)
        card.share:ClearAllPoints();card.share:SetPoint("BOTTOMRIGHT",-15,36)
        card.databaseLink:ClearAllPoints();card.databaseLink:SetPoint("BOTTOMLEFT",15,36)
    end
    table.insert(UISpecialFrames,"F1CommentsCard")
    card:Hide()
end
local roles={pickup="Start",turnin="Turn-in",objective="Objective",entrance="Entrance"}
local function clearResults()
    for _,row in ipairs(card.results) do row:Hide() end
    if card.more then card.more:Hide() end
end
showQuest=function(id,fromSearch)
    if not card then makeCard() end
    if not fromSearch and card:IsShown() and card.questID==id and not card.searching then card:Hide(); return end
    card.menu:Hide()
    card.searching=false
    clearResults()
    card.updating=true
    card.search:SetText("")
    card.updating=false
    card.search:ClearFocus()
    card.hint:Show()
    card.questID=id
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
    card.title:SetText(A.L((title or A.Data.TipTitles[id] or A.L("Quest")).."  #"..id))
    local searchTop=math.max(44,card.title:GetStringHeight()+21)
    card.search:ClearAllPoints()
    card.search:SetPoint("TOPLEFT",22,-searchTop)
    local top=searchTop+34
    card.scroll:ClearAllPoints()
    card.scroll:SetPoint("TOPLEFT",16,-top)
    card.scroll:SetPoint("BOTTOMRIGHT",-36,A.UILocale=="enUS" and 44 or 70)
    local tip=A.Data.QuestTips[id]
    card.body:SetText(tip and A.LinkedTip(id,tip) or A.L("No reviewed tip for this quest yet."))
    local y=card.body:GetStringHeight()+12
    for _,b in ipairs(card.pins) do b:Hide() end
    for i,p in ipairs(A.Data.QuestTipPins[id] or {}) do
        local b=card.pins[i]
        if not b then
            b=button(card.child,"",420,function(self) setPin(self.pin) end)
            card.pins[i]=b
        end
        b.pin=p
        b:SetText(A.L(string.format("%s  •  %s  %.2f, %.2f",A.L(roles[p[5]]),p[4],p[2],p[3])))
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",0,-y)
        b:Show()
        y=y+26
    end
    card.child:SetHeight(y)
    local visible=math.min(y,260)
    card:SetHeight(top+visible+(A.UILocale=="enUS" and 44 or 70))
    card.scroll.ScrollBar:SetShown(y>visible)
    card.scroll:SetVerticalScroll(0)
    if tip then
        card.share:Show()
    else card.share:Hide() end
    card:Show()
end
local function showMatches()
    clearResults()
    local matches=card.matches
    local first=card.first
    for i=1,math.min(8,#matches-first+1) do
        local result=matches[first+i-1]
        local row=card.results[i]
        if not row then
            row=button(card.child,"",420,function(self) showQuest(self.questID,true) end)
            row:SetPoint("TOPLEFT",0,-24-(i-1)*26)
            card.results[i]=row
        end
        row.questID=result.id
        row:SetText(A.L(result.name.."  #"..result.id))
        row:Show()
    end
    local count=math.min(8,#matches-first+1)
    if #matches>8 then
        if not card.more then card.more=button(card.child,"",420,function()
            card.first=card.first+8
            if card.first>#card.matches then card.first=1 end
            showMatches()
        end) end
        card.more:ClearAllPoints()
        card.more:SetPoint("TOPLEFT",0,-24-count*26)
        card.more:SetText(A.L(first+count<#matches and A.L("Next results") or A.L("First results")))
        card.more:Show()
    end
    local h=30+count*26+(#matches>8 and 26 or 0)
    card.child:SetHeight(h)
    card:SetHeight(80+h+(A.UILocale=="enUS" and 46 or 72))
    card.body:SetText(#matches>0 and string.format(A.L("%d–%d of %d"),first,first+count-1,#matches)
        or (card.query=="" and A.L("Enter a quest name, ID or clue.") or A.L("No matching reviewed tips.")))
end
refreshSearch=function(text)
    card.searching=true
    card.menu:Hide()
    card.share:Hide()
    for _,pin in ipairs(card.pins) do pin:Hide() end
    card.title:SetText(A.L("Search quest tips"))
    card.search:ClearAllPoints()
    card.search:SetPoint("TOPLEFT",22,-44)
    card.scroll:ClearAllPoints()
    card.scroll:SetPoint("TOPLEFT",16,-80)
    card.scroll:SetPoint("BOTTOMRIGHT",-36,A.UILocale=="enUS" and 44 or 70)
    card.scroll.ScrollBar:Hide()
    card.scroll:SetVerticalScroll(0)
    local q=text:lower():match("^%s*(.-)%s*$")
    card.query=q
    card.first=1
    card.matches={}
    local number=q:match("^#?(%d+)$")
    if q~="" then
        for id,tip in pairs(A.Data.QuestTips) do
            local name=A.Data.TipTitles[id] or "Quest"
            local lower=name:lower()
            local rank
            if number then
                if id==tonumber(number) then rank=0 end
            elseif lower==q then rank=0
            elseif lower:find(q,1,true) then rank=1
            elseif tip:lower():find(q,1,true) then rank=2 end
            if rank then table.insert(card.matches,{id=id,name=name,rank=rank}) end
        end
        table.sort(card.matches,function(a,b)
            if a.rank~=b.rank then return a.rank<b.rank end
            if a.name~=b.name then return a.name<b.name end
            return a.id<b.id
        end)
    end
    showMatches()
    card:Show()
end
local function applyBinding()
    if A.skipComments then return end
    if InCombatLockdown() then events:RegisterEvent("PLAYER_REGEN_ENABLED"); return end
    events:UnregisterEvent("PLAYER_REGEN_ENABLED")
    ClearOverrideBindings(events)
    if F1CommentsDB.enabled then SetOverrideBindingClick(events,false,F1CommentsDB.key or "F1","F1CommentsKey","LeftButton") end
end
local function refreshSettings()
    check:SetEnabled(not A.skipComments)
    check:SetChecked(F1CommentsDB.enabled and not A.skipComments)
    status:SetText(A.L(A.skipComments and A.L("F1 Forever is handling quest lookups. You can disable F1 Comments.")
        or (F1CommentsDB.enabled and A.L("Hover a quest in your quest log or Questie tracker, then press F1.")
        or A.L("F1 Comments shortcut is off."))))
end
local function settings()
    local panel=CreateFrame("Frame",nil,UIParent)
    panel:Hide()
    panel.name="F1 Comments"
    local title=label(panel,"GameFontNormalLarge")
    title:SetPoint("TOPLEFT",16,-18)
    title:SetText(A.L(panel.name))
    check=CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate")
    check:SetPoint("TOPLEFT",16,-54)
    local caption=label(panel,"GameFontHighlight")
    caption:SetPoint("LEFT",check,"RIGHT",4,0)
    caption:SetText(A.L("Enable quest shortcut"))
    check:SetScript("OnClick",function(self)
        if A.skipComments then return end
        F1CommentsDB.enabled=not not self:GetChecked()
        if not F1CommentsDB.enabled and card then card:Hide() end
        applyBinding()
        refreshSettings()
    end)
    status=label(panel,"GameFontHighlightSmall")
    status:SetPoint("TOPLEFT",18,-100)
    local change, reset, macro
    local listening, pending
    local function stopCapture()
        listening=false
        pending=nil
        change:SetScript("OnKeyDown",nil)
        change:EnableKeyboard(false)
        change:SetText(A.L("Change binding"))
        refreshSettings()
    end
    local function captureKey(_,key)
        if not listening then return end
        if key=="ESCAPE" then stopCapture();return end
        if key:match("^[LR]SHIFT$") or key:match("^[LR]CTRL$") or key:match("^[LR]ALT$") then return end
        pending=(IsControlKeyDown() and "CTRL-" or "")..(IsAltKeyDown() and "ALT-" or "")..
            (IsShiftKeyDown() and "SHIFT-" or "")..key
        local action=GetBindingAction(pending)
        status:SetText(A.L(pending..(action and action~="" and (A.L("  •  Currently bound to ")..action) or "")))
        change:SetText(A.L("Save binding"))
    end
    change=button(panel,A.L("Change binding"),132,function()
        if InCombatLockdown() then status:SetText(A.L("Change your shortcut after combat."));return end
        if listening then
            if pending then F1CommentsDB.key=pending;applyBinding() end
            stopCapture()
            return
        end
        if A.skipComments then return end
        listening=true
        change:SetScript("OnKeyDown",captureKey)
        change:SetText(A.L("Cancel"))
        change:EnableKeyboard(true)
        change:SetPropagateKeyboardInput(false)
        status:SetText(A.L("Press a key combination. Escape cancels."))
    end)
    change:SetPoint("TOPLEFT",18,-128)
    reset=button(panel,A.L("Reset to F1"),116,function()
        stopCapture()
        F1CommentsDB.key="F1"
        applyBinding()
        refreshSettings()
    end)
    reset:SetPoint("LEFT",change,"RIGHT",8,0)
    local macroHint=label(panel,"GameFontHighlightSmall")
    macroHint:SetPoint("TOPLEFT",18,-217)
    macroHint:SetText(A.L("Bind the macro to an action-bar key and press it while hovering a quest."))
    macro=button(panel,A.L("Create macro"),132,function()
        stopCapture()
        if InCombatLockdown() then status:SetText(A.L("Create the macro after combat."));return end
        local name,body="F1 Comments","/f1comments"
        local id=GetMacroIndexByName(name)
        if id and id>0 then
            status:SetText(A.L(GetMacroBody(id)==body and A.L("F1 Comments is already in your macro list.")
                or A.L("That macro name is in use. Use /f1comments in your own macro.")))
            return
        end
        local ok,index=pcall(CreateMacro,name,"Interface\\AddOns\\F1Comments\\Media\\Icon",body,false)
        status:SetText(A.L(ok and index and index>0 and A.L("Created F1 Comments in General Macros.")
            or A.L("Could not create a general macro. You can use /f1comments in your own macro.")))
    end)
    macro:SetPoint("TOPLEFT",18,-178)
    for _,control in ipairs({change,reset,macro}) do control:SetEnabled(not A.skipComments) end
    local language=button(panel,A.L("Interface language").."  •  "..A.UILanguageName,310,A.ShowLanguageMenu)
    language:SetPoint("TOPLEFT",18,-244)
    local contribute=button(panel,A.L("Help translate on GitHub"),275,A.CopyTranslationGuide)
    contribute:SetPoint("TOPLEFT",18,-280)
    panel:SetScript("OnHide",stopCapture)
    panel:SetScript("OnShow",refreshSettings)
    refreshSettings()
    if Settings and Settings.RegisterCanvasLayoutCategory then
        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel,panel.name))
    elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end
end
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,event,name)
    if event=="ADDON_LOADED" then
        if name~=addon then return end
        events:UnregisterEvent(event)
        F1CommentsDB=F1CommentsDB or {}
        if F1CommentsDB.enabled==nil then F1CommentsDB.enabled=true end
        settings()
        if A.skipComments then return end
        click=CreateFrame("Button","F1CommentsKey",UIParent)
        local function lookup()
            local ok,id=pcall(A.HoveredQuest)
            if ok and id then showQuest(id)
            elseif card and card:IsShown() and card.searching then card:Hide()
            else
                if not card then makeCard() end
                card.questID=nil
                card.updating=true
                card.search:SetText("")
                card.updating=false
                card.hint:Show()
                refreshSearch("")
            end
        end
        SLASH_F1COMMENTS1="/f1comments"
        SlashCmdList.F1COMMENTS=lookup
        click:SetScript("OnClick",function() if F1CommentsDB.enabled then lookup() end end)
        events:RegisterEvent("PLAYER_LOGIN")
    elseif event=="PLAYER_LOGIN" or event=="PLAYER_REGEN_ENABLED" then applyBinding() end
end)
