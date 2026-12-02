local _, A = ...
local function positiveID(id)
    if A.Safe(id) and type(id)=="number" and id>0 then return id end
end
local function logQuest(index)
    if not positiveID(index) then return end
    if C_QuestLog and C_QuestLog.GetInfo then
        local info=C_QuestLog.GetInfo(index)
        if info then
            if not info.isHeader then return positiveID(info.questID) end
            return
        end
    end
    if GetQuestLogTitle then
        local _,_,_,header,_,_,_,id=GetQuestLogTitle(index)
        if not header then return positiveID(id) end
    end
end
local function questModule(module)
    return module and (module==QuestObjectiveTracker or module==CampaignQuestObjectiveTracker
        or module==WorldQuestObjectiveTracker)
end
local function questUnderFrame(frame)
    if not frame then return end
    local start=frame
    local mapRowID
    for depth=1,24 do
        if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
        if frame==WorldFrame or frame==UIParent then break end
        -- Forever Questie anchors a separate secure click target over the row.
        -- Its parent is UIParent; the first anchor holds the current tracker line.
        if frame==Questie_QuestLogButton and frame.GetPoint then
            local _,line=frame:GetPoint(1)
            if not line or line==UIParent or line==frame then return end
            frame=line
        end
        if frame==QuestieTrackerQuestTooltip and frame.GetOwner then
            -- Questie parents its tooltip to UIParent and anchors it to the title row.
            local owner=frame:GetOwner()
            if owner and owner~=frame then frame=owner else return end
        end
        local name=frame.GetName and frame:GetName()
        if name and name:match("^linePool%d+$") and (frame.mode=="quest" or frame.mode=="objective") then
            local q=frame.Quest
            local id=q and positiveID(q.Id)
            if not id or frame.Recipe then return end
            -- Current Questie sets the click mode when binding both titles and objectives.
            if frame.onClickMode then
                if frame.onClickMode=="quest" then return id end
                return
            end
            local data=QuestieLoader and QuestieLoader._modules and QuestieLoader._modules.TrackerData
            local tracked=data and data.GetQuest and data.GetQuest(id)
            if tracked and positiveID(tracked.Id)==id then return id end
            return
        end
        if name and name:match("^QuestLogTitle%d+$") and frame.GetID and FauxScrollFrame_GetOffset then
            return logQuest(frame:GetID()+FauxScrollFrame_GetOffset(QuestLogListScrollFrame))
        end
        if frame==QuestLogDetailScrollFrame then
            return logQuest(GetQuestLogSelection and GetQuestLogSelection())
        end
        local block=frame.parentBlock or frame
        if questModule(block.parentModule) then return positiveID(block.id) end
        mapRowID=mapRowID or positiveID(frame.questID)
        if frame==QuestMapFrame then return mapRowID end
        if questModule(frame) or frame==ObjectiveTrackerFrame then break end
        frame=frame.GetParent and frame:GetParent()
    end
    -- Non-interactive objective text may leave the tracker or world as mouse focus.
    if questModule(frame) or frame==ObjectiveTrackerFrame or start==WorldFrame or start==UIParent then
        for _,module in pairs({QuestObjectiveTracker,CampaignQuestObjectiveTracker,WorldQuestObjectiveTracker}) do
            if module:IsVisible() and module:IsMouseOver() then
                for _,pool in pairs(module.usedBlocks or {}) do
                    for _,block in pairs(pool) do
                        if block:IsVisible() and block:IsMouseOver() then return positiveID(block.id) end
                    end
                end
            end
        end
    end
    if (start==QuestLogFrame or start==UIParent) and QuestLogDetailScrollFrame and
        QuestLogDetailScrollFrame:IsVisible() and QuestLogDetailScrollFrame:IsMouseOver() then
        return logQuest(GetQuestLogSelection and GetQuestLogSelection())
    end
end

function A.HoveredQuest()
    local foci=GetMouseFoci and GetMouseFoci() or {GetMouseFocus and GetMouseFocus()}
    local trackerBackground=false
    for _,frame in ipairs(foci) do
        local ok,id=pcall(questUnderFrame,frame)
        if ok and id then return id end
        if frame==Questie_BaseFrame then trackerBackground=true end
    end
    -- With click-through enabled the tracker background or world can receive the mouse.
    if not trackerBackground and foci[1]~=WorldFrame and foci[1]~=UIParent then return end
    if not Questie_BaseFrame or not Questie_BaseFrame:IsVisible() or not Questie_BaseFrame:IsMouseOver() then return end
    local pool=QuestieLoader and QuestieLoader._modules and QuestieLoader._modules.TrackerLinePool
    if pool and pool.GetLine and pool.GetHighestIndex then
        for i=1,pool.GetHighestIndex() do
            local line=pool.GetLine(i)
            if line and line:IsVisible() and line:IsMouseOver() then return questUnderFrame(line) end
        end
    end
end
