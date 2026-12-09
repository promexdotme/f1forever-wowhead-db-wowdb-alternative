local _, A = ...
local D=A.Data
local ui, render, selectTab, menu
local state={tab="Loot Journal",journalLanding=true,query="",page=1,history={},future={},expanded={},filter="All",list=1,pageFilter="All",quality="All qualities",slot="All slots",relation="All"}
-- One bounded browser history shared by every page; controls stay in the footer.
local navCurrent,navRestoring,navRendering
local navKeys={"discoveryKind","reputationFaction","reputationGroup","fishArea","openFish","writJob","openWrit","bagGroup","openBag","specialSection","settingsSection","dbType","attune","tab","journalLanding","journalCollection","collectionPage","collectionSet","journal","boss","journalQuest",
    "questTree","questTreeDungeon","questFocus","questFocusStep","questFocusRoot","questTrace","questMode",
    "query","page","edgePage","pageFilter","quality","slot","relation","searchScope","dungeonLevel",
    "referencePage","professionSections","recipeTypes","recipeSource","recipeFaction","onlyKnown","openRecipe","availableQuests","rankedSlot","rankHit","professionZone","professionView","professionRange","profession","guideSection","consumeTopic","guideTopic","bisClass","bisSpec","talentClass",
    "talentSpec","talentBuild","list","filter"}
local function copyNav(v)
    if type(v)~="table" then return v end
    local t={};for k,x in pairs(v) do t[k]=copyNav(x) end;return t
end
local function navSnapshot()
    local t={};for _,k in ipairs(navKeys) do t[k]=copyNav(state[k]) end
    t.hideKnown=ForeverDB_Config and ForeverDB_Config.hideKnownRecipes;t.entity=copyNav(state.entity);t.expanded=copyNav(state.expanded)
    return t
end
local function sameNav(a,b)
    if not a or not b then return false end
    if a.tab=="Recipes" and b.tab=="Recipes" and a.pageFilter~=b.pageFilter then return false end
    local routeKeys={"discoveryKind","reputationFaction","reputationGroup","fishArea","openFish","writJob","openWrit","bagGroup","openBag","specialSection","settingsSection","dbType","attune","tab","journalLanding","journalCollection","collectionPage","collectionSet","journal","boss","questTree","questFocusStep","questTrace","questMode","page","edgePage","relation","professionView","guideSection","consumeTopic","guideTopic","bisClass","bisSpec","list"}
    for _,k in ipairs(routeKeys) do if a[k]~=b[k] then return false end end
    return (a.entity and a.entity.kind)==(b.entity and b.entity.kind) and (a.entity and a.entity.id)==(b.entity and b.entity.id)
end
function A.CaptureNavigationScroll()
    if not navCurrent or not ui or navRendering or navRestoring then return end
    local y=ui.detailScroll and ui.detailScroll:GetVerticalScroll()
    local r=ui.journalRailScroll and ui.journalRailScroll:GetVerticalScroll()
    navCurrent.scroll=type(y)=="number" and y or 0;navCurrent.railScroll=type(r)=="number" and r or 0
end
local function pushNav(stack,v)
    stack[#stack+1]=v;if #stack>80 then table.remove(stack,1) end
end
function A.Navigate(direction)
    if menu then menu:Hide() end
    A.CaptureNavigationScroll()
    local source=direction=="back" and state.history or state.future
    local dest=direction=="back" and state.future or state.history
    local target=table.remove(source);if not target then return end
    if navCurrent then pushNav(dest,navCurrent) end
    navRestoring=true
    for _,k in ipairs(navKeys) do state[k]=copyNav(target[k]) end
    if target.tab=="Recipes" and ForeverDB_Config then ForeverDB_Config.hideKnownRecipes=target.hideKnown end
    state.entity=copyNav(target.entity);state.expanded=copyNav(target.expanded or {})
    ui.search:SetText(state.query or "");navCurrent=target
    render()
    ui.detailScroll:SetVerticalScroll(target.scroll or 0)
    ui.journalRailScroll:SetVerticalScroll(target.railScroll or 0)
    navRestoring=false
end
local PAGE_ROWS=13
local tabs={"Gear Journal","BiS & Talents","Profession Guides","Specials","Database","Settings & Credits"}
local destinations={Specials="Specials",["Profession Guides"]="Profession Guides",["Settings & Credits"]="Overview",["Gear Journal"]="Loot Journal",Database="Database",["Quests & Attunements"]="Attunements",["BiS & Talents"]="Class Guides"}
local function navGroup(tab)
    if tab=="Class Guides" then return "BiS & Talents" end
    if tab=="Overview" or tab=="Settings" then return "Settings & Credits" end
    if tab=="Loot Journal" then return "Gear Journal" end
    if tab=="Items" or tab=="Gear" or tab=="NPCs" or tab=="Objects" or tab=="Recipes" then return "Database" end
    if tab=="Books" or tab=="Quests" or tab=="Attunements" then return "Database" end
    return tab
end
local dbTypes={"All","Items","Equipment","NPCs","Objects","Recipes","Quests","Attunements","Books"}
local dbKinds={Items="item",Equipment="item",NPCs="npc",Objects="object",Recipes="recipe",Quests="quest"}

local function rgb(hex)
    return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,1}
end
local Style={
    Canvas=rgb("0a0a0c"),
    CanvasBorder=rgb("2e2e35"),
    HeaderBg=rgb("050506"),
    PanelBg=rgb("0e0e11"),
    PanelBorder=rgb("202025"),
    PanelHeader=rgb("131316"),
    RowEven=rgb("131316"),
    RowOdd=rgb("101013"),
    RowPassive=rgb("0e0e11"),
    RowSelected=rgb("164c70"),
    RowSelectedBorder=rgb("4ea8de"),
    RowBorder=rgb("28282e"),
    HeadingRule=rgb("28282e"),
    TableHeaderBg=rgb("101013"),
    TableHeaderBorder=rgb("202025"),
    ButtonBg=rgb("131316"),
    ButtonBorder=rgb("28282e"),
    ButtonHoverBg=rgb("181d24"),
    ButtonHoverBorder=rgb("4ea8de"),
    NavActive=rgb("16161a"),
    BadgeBg=rgb("14120c"),
    BadgeBorder=rgb("8a6d1c"),
    TabActiveBg=rgb("164c70"),
    TabActiveBorder=rgb("2d86c4"),
    Accent=rgb("4ea8de"),
    Bullet=rgb("4ea8de"),
    Title=rgb("f0f1f4"),
    Note=rgb("b8bdc6"),
    NavLabel=rgb("f0f1f4"),
    Gold=rgb("ffd100"),
    Cyan=rgb("5cb8ff"),
    Jade=rgb("3ddc84"),
    Muted=rgb("9da2ad"),
    HeadingBg={0,0,0,0},
    HeadingBorder={0,0,0,0},
}
A.Style=Style
-- Small blue square bullet drawn from a native white texture (no font glyph needed).
local BULLET="|TInterface\\Buttons\\WHITE8X8:6:6:0:0:8:8:0:8:0:8:78:166:255|t "
A.Bullet=BULLET
-- Scale the client's own typeface so locale-specific glyphs stay available.
local function readingFont(name,base,size)
    local original=_G[base]
    if CreateFont and original and original.GetFont then
        local path,_,flags=original:GetFont()
        if path then
            local font=CreateFont(name)
            if font and font:SetFont(path,size,flags or "") then A.ApplyLocaleFont(font);return name end
        end
    end
    return base
end
local BodyFont=readingFont("F1ForeverBodyFont","GameFontHighlight",14)
local HeadingFont=readingFont("F1ForeverHeadingFont","GameFontNormal",16)
local TipFont=readingFont("F1ForeverTipFont","GameFontHighlight",15)
local function applyGradient(tex,orientation,r1,g1,b1,a1,r2,g2,b2,a2)
    tex:SetColorTexture(1,1,1,1)
    if CreateColor and tex.SetGradient then
        local c1,c2=CreateColor(r1,g1,b1,a1),CreateColor(r2,g2,b2,a2)
        local ok=pcall(tex.SetGradient,tex,orientation,orientation=="VERTICAL" and c2 or c1,orientation=="VERTICAL" and c1 or c2)
        if ok then return end
    end
    if tex.SetGradientAlpha then
        local ok=pcall(tex.SetGradientAlpha,tex,orientation,orientation=="VERTICAL" and r2 or r1,orientation=="VERTICAL" and g2 or g1,orientation=="VERTICAL" and b2 or b1,orientation=="VERTICAL" and a2 or a1,orientation=="VERTICAL" and r1 or r2,orientation=="VERTICAL" and g1 or g2,orientation=="VERTICAL" and b1 or b2,orientation=="VERTICAL" and a1 or a2)
        if ok then return end
    end
    tex:SetColorTexture((r1+r2)*.5,(g1+g2)*.5,(b1+b2)*.5,(a1+a2)*.5)
end
local function styleScrollBar(scrollFrame)
    if not scrollFrame or not scrollFrame.ScrollBar or scrollFrame.styledScrollBar then return end
    scrollFrame.styledScrollBar=true
    local sb=scrollFrame.ScrollBar
    local name=sb.GetName and sb:GetName()
    local up=(sb.ScrollUpButton) or (name and _G[name.."ScrollUpButton"])
    local down=(sb.ScrollDownButton) or (name and _G[name.."ScrollDownButton"])
    if up then up:Hide();up:SetAlpha(0);up:EnableMouse(false);up:SetSize(1,1) end
    if down then down:Hide();down:SetAlpha(0);down:EnableMouse(false);down:SetSize(1,1) end
    for _,region in ipairs({sb:GetRegions()}) do
        if region.GetObjectType and region:GetObjectType()=="Texture" and region~=sb:GetThumbTexture() then
            region:Hide()
        end
    end
    sb:SetWidth(8)
    sb:ClearAllPoints()
    sb:SetPoint("TOPRIGHT",scrollFrame,"TOPRIGHT",16,-2)
    sb:SetPoint("BOTTOMRIGHT",scrollFrame,"BOTTOMRIGHT",16,2)
    local track=sb:CreateTexture(nil,"BACKGROUND")
    track:SetAllPoints(sb)
    track:SetColorTexture(.03,.03,.035,.85)
    local thumb=sb:GetThumbTexture()
    if thumb then
        thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
        thumb:SetWidth(6)
        thumb:SetVertexColor(.30,.30,.30,.92)
        sb:HookScript("OnEnter",function() thumb:SetVertexColor(1.0,.82,.00,.95) end)
        sb:HookScript("OnLeave",function() thumb:SetVertexColor(.30,.30,.30,.92) end)
    end
end
local qualityRGB={
    [0]={.62,.62,.62},
    [1]={.88,.90,.94},
    [2]={.12,1.0,.00},
    [3]={.00,.44,.87},
    [4]={.64,.21,.93},
    [5]={1.0,.50,.00},
    [6]={.90,.80,.50},
}
local professionIcons={
    Alchemy="Interface\\Icons\\Trade_Alchemy",
    Blacksmithing="Interface\\Icons\\Trade_BlackSmithing",
    Cooking="Interface\\Icons\\INV_Misc_Food_15",
    Enchanting="Interface\\Icons\\Trade_Engraving",
    Engineering="Interface\\Icons\\Trade_Engineering",
    ["First Aid"]="Interface\\Icons\\Spell_Holy_SealOfSacrifice",
    Fishing="Interface\\Icons\\Trade_Fishing",
    Herbalism="Interface\\Icons\\Trade_Herbalism",
    Leatherworking="Interface\\Icons\\Trade_LeatherWorking",
    Mining="Interface\\Icons\\Trade_Mining",
    Skinning="Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
    Tailoring="Interface\\Icons\\Trade_Tailoring",
}
local function skillColor(skill)
    skill=tonumber(skill) or 0
    if skill<=75 then return "|cff72e6a0"
    elseif skill<=150 then return "|cffffd166"
    elseif skill<=225 then return "|cffff9f43"
    else return "|cffa335ee" end
end
local ICONS="Interface\\AddOns\\F1Forever\\Media\\Icons\\"
local function entityVisuals(kind,id,text)
    if kind=="item" then
        local _,_,q,icon=A.Item(id)
        local c=qualityRGB[q or 1] or qualityRGB[1]
        return icon,c[1],c[2],c[3],.08,.92,.08,.92
    elseif kind=="recipe" then
        local e=D.Recipes and D.Recipes[id]
        local icon=C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id) or (GetSpellTexture and GetSpellTexture(id))
        if not icon and A.index then
            for _,n in ipairs(A.EdgesFor("recipe",id) or {}) do
                local ft,fi,tt,ti,rel=A.Edge(n)
                if ft=="recipe" and fi==id and rel=="Crafts" and tt=="item" then
                    local _,_,_,itIcon=A.Item(ti); icon=itIcon; break
                end
            end
        end
        if not icon then icon=(e and professionIcons[e.profession]) or "Interface\\Icons\\INV_Scroll_03" end
        return icon,.90,.66,.23,.08,.92,.08,.92
    elseif kind=="npc" then
        local e=A.Entity("npc",id)
        local f=e and e.faction
        local r,g,b=.27,.80,.92
        if f=="A" or f=="Alliance" then r,g,b=.28,.60,.98
        elseif f=="H" or f=="Horde" then r,g,b=.92,.30,.30 end
        if e and e.trainerProfession and professionIcons[e.trainerProfession] then
            return professionIcons[e.trainerProfession],r,g,b,.08,.92,.08,.92
        elseif f=="A" or f=="Alliance" then
            return "Interface\\TargetingFrame\\UI-PVP-Alliance",r,g,b,.05,.60,.05,.60
        elseif f=="H" or f=="Horde" then
            return "Interface\\TargetingFrame\\UI-PVP-Horde",r,g,b,.05,.60,.05,.60
        end
        return "Interface\\GossipFrame\\ChatBubbleGossipIcon",r,g,b,0,1,0,1
    elseif kind=="quest" then
        -- Line icons are tinted (10th value); each state has its own shape as well as a colour.
        if A.QuestDone(id) then
            return ICONS.."QuestDone",.37,.83,.60,0,1,0,1,false,{.37,.83,.60}
        elseif A.QuestActive and A.QuestActive(id) then
            return ICONS.."QuestActive",.33,.86,.96,0,1,0,1,false,{.33,.86,.96}
        end
        -- Not started is neutral: no "!" that would imply the quest is available.
        return ICONS.."QuestNone",.44,.44,.46,0,1,0,1,false,{.50,.50,.53}
    elseif kind=="object" then
        return "Interface\\Icons\\INV_Box_01",.68,.55,.95,.08,.92,.08,.92
    elseif type(text)=="string" then
        local prof=text:match("^([%a%s]+)%s+•")
        if prof and professionIcons[prof] then
            return professionIcons[prof],.90,.66,.23,.08,.92,.08,.92
        end
    end
end
local function isFavorited(kind,id)
    if not kind or not id or not ForeverDB_Favorites or not ForeverDB_Favorites.lists then return false end
    local k=A.Key(kind,id)
    for _,l in ipairs(ForeverDB_Favorites.lists) do
        if l.entries and l.entries[k] then return true end
    end
    return false
end

local function sorted(t)
    local keys={}; for k in pairs(t or {}) do keys[#keys+1]=k end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end); return keys
end
local function label(parent,text,x,y,width,font)
    local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    A.ApplyLocaleFont(f);f:SetPoint("TOPLEFT",x,y); f:SetWidth(width); f:SetJustifyH("LEFT"); f:SetText(A.L(text))
    return f
end
local function button(parent,text,x,y,width,callback)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(width,27); b:SetPoint("TOPLEFT",x,y)
    b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    b:SetBackdropColor(unpack(Style.ButtonBg)); b:SetBackdropBorderColor(unpack(Style.ButtonBorder))
    b.caption=label(b,text,8,-7,width-16,"GameFontHighlightSmall")
    b.caption:ClearAllPoints(); b.caption:SetPoint("CENTER",b,"CENTER",0,0);b.caption:SetJustifyH("CENTER")
    b.caption:SetJustifyH("CENTER"); b.caption:SetJustifyV("MIDDLE")
    function b:SetText(s) self.caption:SetText(A.L(s)) end
    b:SetScript("OnEnter",function(self)
        self:SetBackdropColor(unpack(Style.ButtonHoverBg))
        self:SetBackdropBorderColor(unpack(Style.ButtonHoverBorder))
    end)
    b:SetScript("OnLeave",function(self)
        if self.isActiveTab then
            self:SetBackdropColor(unpack(Style.TabActiveBg))
            self:SetBackdropBorderColor(unpack(Style.TabActiveBorder))
        else
            self:SetBackdropColor(unpack(Style.ButtonBg))
            self:SetBackdropBorderColor(unpack(Style.ButtonBorder))
        end
    end)
    b:SetText(A.L(text)); b:SetScript("OnClick",function(self,...) A.CaptureNavigationScroll();callback(self,...) end)
    b:SetScript("OnMouseDown",function() A.CaptureNavigationScroll() end)
    return b
end
local function styleEditBox(eb)
    local regions=eb.GetRegions and {eb:GetRegions()} or {}
    for _,region in ipairs(regions) do
        if region.GetObjectType and region:GetObjectType()=="Texture" then region:Hide() end
    end
    if not eb.bgFrame then
        local bg=CreateFrame("Frame",nil,eb,"BackdropTemplate")
        bg:SetPoint("TOPLEFT",eb,"TOPLEFT",-2,0)
        bg:SetPoint("BOTTOMRIGHT",eb,"BOTTOMRIGHT",2,0)
        local lvl=eb.GetFrameLevel and eb:GetFrameLevel()
        if type(lvl)=="number" then bg:SetFrameLevel(math.max(1,lvl-1)) end
        bg:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        bg:SetBackdropColor(unpack(Style.ButtonBg))
        bg:SetBackdropBorderColor(unpack(Style.ButtonBorder))
        eb.bgFrame=bg
    end
    eb:SetTextInsets(8,8,0,0)
    eb:HookScript("OnEditFocusGained",function(self)
        if self.bgFrame then self.bgFrame:SetBackdropBorderColor(unpack(Style.Accent)) end
    end)
    eb:HookScript("OnEditFocusLost",function(self)
        if self.bgFrame then self.bgFrame:SetBackdropBorderColor(unpack(Style.ButtonBorder)) end
    end)
end
local function choose(anchor,options,callback,selectedIndex,parent)
    if menu and menu:IsShown() and menu.anchor==anchor then menu:Hide();return end
    if menu then menu:Hide() end
    menu=CreateFrame("Frame",nil,parent or ui or UIParent,"BackdropTemplate")
    local popup=menu
    popup.anchor=anchor
    local function mouseDown()
        return IsMouseButtonDown and (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")) or false
    end
    local wasDown=mouseDown()
    popup:SetScript("OnUpdate",function(self,elapsed)
        if not anchor:IsShown() then self:Hide();return end
        local overMenu=self:IsMouseOver()
        local overAnchor=anchor:IsMouseOver()
        local down=mouseDown()
        if down and not wasDown and not overMenu and not overAnchor then self:Hide();return end
        wasDown=down
    end)
    menu:SetFrameStrata("TOOLTIP"); menu:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-2)
    local menuWidth=math.max(220,anchor:GetWidth())
    menu:SetSize(menuWidth,math.min(#options,16)*29+8); menu:SetClampedToScreen(true)
    menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    menu:SetBackdropColor(unpack(Style.RowEven)); menu:SetBackdropBorderColor(unpack(Style.CanvasBorder))
    local rows={}; local offset=math.max(0,math.min(math.max(0,#options-16),(selectedIndex or 1)-16))
    local function update()
        for i,b in ipairs(rows) do
            local o=options[offset+i]; b.value=type(o)=="table" and o[1] or o
            b:SetText(A.L(type(o)=="table" and o[2] or o))
        end
    end
    for i=1,math.min(#options,16) do
        local b=button(menu,"",4,-4-(i-1)*29,menuWidth-8,function(self) popup:Hide(); callback(self.value) end)
        rows[i]=b
    end
    menu:EnableMouseWheel(true); menu:SetScript("OnMouseWheel",function(_,delta) offset=math.max(0,math.min(#options-#rows,offset-delta)); update() end)
    update(); menu:Show()
end
local function backdrop(f,r,g,b,br,bg,bb)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    f:SetBackdropColor(r,g,b,.98); f:SetBackdropBorderColor(br or Style.PanelBorder[1],bg or Style.PanelBorder[2],bb or Style.PanelBorder[3],1)
end
local function clear(panel)
    panel.used=0; panel.y=0
    for _,r in ipairs(panel.rows) do
        r:Hide()
        if r.nativePortrait then r.nativePortrait:Hide() end
        if r.portraitFrame then r.portraitFrame:Hide() end
        if r.levelBadge then r.levelBadge:Hide() end
        if r.meta then r.meta:Hide() end
        for _,b in pairs(r.controls or {}) do
            b:Hide()
            if b.picture then b.picture:Hide() end
            if b.fadeOverlay then b.fadeOverlay:Hide() end
            if b.levelBadge then b.levelBadge:Hide() end
    if b.dungeonFav then b.dungeonFav:Hide() end
        end
    end
end
local function row(panel,text,callback,kind,id,indent,height)
    panel.used=panel.used+1
    local r=panel.rows[panel.used]
    if not r then
        r=CreateFrame("Button",nil,panel,"BackdropTemplate")
        r:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        r:SetHighlightTexture("Interface\\Buttons\\WHITE8X8","ADD")
        r.accent=r:CreateTexture(nil,"OVERLAY")
        r.accent:SetPoint("TOPLEFT",r,"TOPLEFT",0,-1)
        r.accent:SetPoint("BOTTOMLEFT",r,"BOTTOMLEFT",0,1)
        r.accent:SetWidth(3)
        r.iconBorder=r:CreateTexture(nil,"BACKGROUND",nil,2)
        r.iconBorder:SetSize(24,24); r.iconBorder:SetPoint("LEFT",8,0)
        r.icon=r:CreateTexture(nil,"ARTWORK")
        r.icon:SetSize(22,22); r.icon:SetPoint("CENTER",r.iconBorder,"CENTER",0,0)
        r.text=r:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        r.text:SetJustifyH("LEFT"); r.text:SetJustifyV("MIDDLE")
        panel.rows[panel.used]=r
    end
    local highlight=r:GetHighlightTexture()
    if highlight then highlight:SetVertexColor(.20,.20,.20,(callback or kind) and .35 or 0) end
    if r.SetHyperlinksEnabled then r:SetHyperlinksEnabled(false) end
    r:SetScript("OnHyperlinkEnter",nil);r:SetScript("OnHyperlinkLeave",nil);r:SetScript("OnHyperlinkClick",nil)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT",indent or 0,-panel.y)
    local rowH=height or 30
    r:SetSize(panel:GetWidth()-(indent or 0),rowH)
    if r.recipeChevron then r.recipeChevron:Hide() end
    if r.tierBadge then r.tierBadge:Hide() end
    if r.tipTitle then r.tipTitle:Hide() end
    for _,cell in ipairs(r.recipeCells or {}) do cell:Hide() end
    r.kind=kind; r.id=id; r.text:Show(); r.text:ClearAllPoints()
    if r.nativePortrait then r.nativePortrait:Hide() end
    if r.portraitFrame then r.portraitFrame:Hide() end
    if r.levelBadge then r.levelBadge:Hide() end
    if r.rule then r.rule:Hide() end
    r.iconBorder:ClearAllPoints();r.iconBorder:SetPoint("LEFT",8,0);r.iconBorder:SetSize(24,24)
    r.icon:ClearAllPoints();r.icon:SetPoint("CENTER",r.iconBorder,"CENTER",0,0);r.icon:SetSize(22,22)
    r.text:SetFontObject(BodyFont); r.text:SetSpacing(0); r.text:SetTextColor(unpack(Style.Title))
    if r.meta then
        r.meta:Hide()
        r.meta:SetFontObject("GameFontDisableSmall")
        r.meta:SetTextColor(unpack(Style.Muted))
    end
    local isBar=(text=="" and not kind and not callback)
    local selected=kind and id and state.entity and state.entity.kind==kind and state.entity.id==id
    if isBar and rowH<=40 then
        r:SetBackdropColor(0,0,0,0); r:SetBackdropBorderColor(0,0,0,0)
        r.accent:Hide(); r.icon:Hide(); r.iconBorder:Hide()
    else
        if selected then
            r:SetBackdropColor(unpack(Style.RowSelected))
            r:SetBackdropBorderColor(unpack(Style.RowSelectedBorder))
        elseif isBar then
            r:SetBackdropColor(unpack(Style.PanelBg))
            r:SetBackdropBorderColor(unpack(Style.PanelBorder))
        elseif not callback and not kind then
            r:SetBackdropColor(unpack(Style.RowPassive))
            r:SetBackdropBorderColor(unpack(Style.RowBorder))
        elseif panel.used%2==0 then
            r:SetBackdropColor(unpack(Style.RowEven))
            r:SetBackdropBorderColor(unpack(Style.RowBorder))
        else
            r:SetBackdropColor(unpack(Style.RowOdd))
            r:SetBackdropBorderColor(unpack(Style.RowBorder))
        end
        local iconTex,ar,ag,ab,tl,tr,tt,tb,dim,tint=entityVisuals(kind,id,text)
        -- Pooled icons can carry a dimmed state from an earlier row.
        r.icon:SetVertexColor(1,1,1,dim and .55 or 1)
        if r.icon.SetDesaturated then r.icon:SetDesaturated(dim and true or false) end
        if selected then ar,ag,ab=Style.Accent[1],Style.Accent[2],Style.Accent[3] end
        if not ar then
            if callback then ar,ag,ab=.30,.33,.40
            else ar,ag,ab=.26,.26,.28 end
        end
        if isBar then r.accent:Hide() else
            r.accent:SetWidth(3); r.accent:SetColorTexture(ar,ag,ab,1); r.accent:Show()
        end
        if iconTex then
            r.iconBorder:SetColorTexture(ar,ag,ab,.95); r.iconBorder:Show()
            r.icon:SetTexture(iconTex); r.icon:SetTexCoord(tl or .08,tr or .92,tt or .08,tb or .92); r.icon:Show()
            if tint then r.iconBorder:Hide();r.icon:SetVertexColor(tint[1],tint[2],tint[3],1) end
            r.text:SetPoint("LEFT",38,0)
            r.text:SetWidth(r:GetWidth()-48)
        else
            r.icon:Hide(); r.iconBorder:Hide()
            r.text:SetPoint("LEFT",12,0)
            r.text:SetWidth(r:GetWidth()-22)
        end
    end
    if kind=="npc" and callback then text="|cffffd100"..text.."|r  |cffffd100›|r"
    elseif kind=="recipe" and callback and not text:find("|c",1,true) then text="|cffffd100"..text.."|r" end
    r.text:SetText(kind and text or A.L(text))
    r:SetScript("OnClick",function(_,mouse)
        A.CaptureNavigationScroll()
        if mouse=="RightButton" and kind then
            local options={}
            for _,l in ipairs(ForeverDB_Favorites.lists) do options[#options+1]={l,(l.entries[A.Key(kind,id)] and "[x] " or "[ ] ")..l.name} end
            choose(r,options,function(l) A.ToggleFavorite(l,kind,id); render() end)
        elseif kind=="item" and IsModifiedClick and IsModifiedClick("CHATLINK") then
            local _,link=A.Item(id); if HandleModifiedItemClick then HandleModifiedItemClick(link) end
        elseif callback then callback(mouse) end
    end)
    r:RegisterForClicks("LeftButtonUp","RightButtonUp")
    r:SetScript("OnEnter",function(self)
        A.hovered=kind and {kind=kind,id=id} or nil
        if kind=="item" then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:"..id)
            A.AddGuideGearLines(GameTooltip,id)
            if A.AddLookupHint then A.AddLookupHint(GameTooltip) end; GameTooltip:Show()
            if IsShiftKeyDown() and GameTooltip_ShowCompareItem then GameTooltip_ShowCompareItem(GameTooltip) end
        elseif kind=="npc" or kind=="quest" or kind=="object" then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(A.Name(kind,id))
            if A.AddLookupHint then GameTooltip.f1LookupHint=nil;A.AddLookupHint(GameTooltip) end
            GameTooltip:Show()
        elseif kind=="recipe" then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetHyperlink("spell:"..id); if A.AddLookupHint then A.AddLookupHint(GameTooltip) end; GameTooltip:Show()
        end
    end)
    r:SetScript("OnLeave",function() A.hovered=nil; GameTooltip:Hide() end)
    r:Show(); panel.y=panel.y+rowH+3; panel:SetHeight(math.max(1,panel.y))
    return r
end
-- Render only visible portraits; keep the skull below as a missing-asset fallback.
local function nativeBossPortrait(r,npcID,size)
    local displayID=((D.JournalVisuals or {}).bossDisplays or {})[npcID]
    if not displayID or type(SetPortraitTextureFromCreatureDisplayID)~="function" then return false end
    local portrait=r.nativePortrait
    if not portrait then portrait=r:CreateTexture(nil,"OVERLAY");r.nativePortrait=portrait end
    portrait:ClearAllPoints();portrait:SetPoint("LEFT",r,"LEFT",8,0);portrait:SetSize(size,size);portrait:SetTexCoord(0,1,0,1)
    if portrait.displayID~=displayID then
        portrait:SetTexture(nil)
        local ok=pcall(SetPortraitTextureFromCreatureDisplayID,portrait,displayID)
        portrait.displayID=ok and displayID or nil
    end
    local texture=portrait:GetTexture()
    if not texture or texture==0 or texture=="" then portrait:Hide();return false end
    portrait:Show();return true
end
local function frameBossSlot(r,size,level)
    if not r.portraitFrame then
        local f=CreateFrame("Frame",nil,r,"BackdropTemplate")
        f:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        f:SetBackdropBorderColor(.42,.35,.18,.95)
        r.portraitFrame=f
    end
    r.portraitFrame:ClearAllPoints()
    r.portraitFrame:SetPoint("LEFT",r,"LEFT",8,0)
    r.portraitFrame:SetSize(size,size)
    r.portraitFrame:SetFrameLevel(r:GetFrameLevel()+2)
    r.portraitFrame:Show()
    r.iconBorder:Hide()
    r.icon:ClearAllPoints();r.icon:SetPoint("CENTER",r.portraitFrame,"CENTER",0,0)
    if r.nativePortrait and r.nativePortrait:IsShown() then
        r.icon:Hide()
        r.nativePortrait:ClearAllPoints();r.nativePortrait:SetPoint("TOPLEFT",r.portraitFrame,"TOPLEFT",1,-1);r.nativePortrait:SetPoint("BOTTOMRIGHT",r.portraitFrame,"BOTTOMRIGHT",-1,1)
    end
    if level and level>0 then
        if not r.levelBadge then
            local b=CreateFrame("Frame",nil,r,"BackdropTemplate")
            b:SetSize(24,15)
            b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
            b:SetBackdropColor(unpack(Style.BadgeBg))
            b:SetBackdropBorderColor(unpack(Style.BadgeBorder))
            b.text=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            b.text:SetPoint("CENTER",0,0)
            r.levelBadge=b
        end
        r.levelBadge:ClearAllPoints();r.levelBadge:SetPoint("BOTTOMLEFT",r.portraitFrame,"BOTTOMLEFT",-2,-2)
        r.levelBadge:SetFrameLevel(r:GetFrameLevel()+3)
        r.levelBadge.text:SetText(A.L("|cffffd100"..level.."|r"))
        r.levelBadge:Show()
    end
end
local function text(s,height)
    local r=row(ui.detail,s,nil,nil,nil,0,height or 50)
    r.text:SetTextColor(unpack(Style.Title))
    return r
end
-- Section header: gold text over a thin grey rule, no filled box.
local function headingRule(r)
    if not r.rule then r.rule=r:CreateTexture(nil,"ARTWORK") end
    r.rule:ClearAllPoints();r.rule:SetPoint("BOTTOMLEFT",r,"BOTTOMLEFT",0,2);r.rule:SetPoint("BOTTOMRIGHT",r,"BOTTOMRIGHT",0,2);r.rule:SetHeight(1)
    r.rule:SetColorTexture(unpack(Style.HeadingRule));r.rule:Show()
    r:SetBackdropColor(unpack(Style.HeadingBg));r:SetBackdropBorderColor(unpack(Style.HeadingBorder))
    r.accent:Hide()
end
local function heading(s,panel)
    panel=panel or ui.detail
    if panel.y>0 then panel.y=panel.y+8 end
    local r=row(panel,"|cffffd100"..s.."|r",nil,nil,nil,0,30)
    headingRule(r)
    r.text:SetFontObject(HeadingFont);r.text:ClearAllPoints();r.text:SetPoint("BOTTOMLEFT",r,"BOTTOMLEFT",2,8);r.text:SetWidth(r:GetWidth()-8)
    return r
end
-- Page title: large white text over the same thin rule.
local function titleStyle(r)
    headingRule(r)
    r.text:SetTextColor(unpack(Style.Title))
end
local function link(kind,id,prefix,indent,stayHere)
    local callback
    if not stayHere then callback=function() A.Open(kind,id) end end
    local r=row(ui.detail,(prefix and ("|cffa3a3a8"..prefix.."|r") or "")..A.Label(kind,id),callback,kind,id,indent)
    r.text:SetWidth(r:GetWidth()-155)
    if not r.meta then
        r.meta=label(r,"",0,0,120,"GameFontDisableSmall")
        r.meta:SetJustifyH("RIGHT"); r.meta:SetJustifyV("MIDDLE")
    end
    r.meta:ClearAllPoints(); r.meta:SetPoint("RIGHT",r,"RIGHT",-12,0); r.meta:SetWidth(120)
    r.meta:SetText(""); r.meta:Show()
    return r
end
-- Shared horizontal tabs, wrapping for long encounter lists.
local function tabStyle(b,active)
    b.isActiveTab=active
    if active then
        b:SetBackdropColor(unpack(Style.TabActiveBg))
        b:SetBackdropBorderColor(unpack(Style.TabActiveBorder))
    else
        b:SetBackdropColor(unpack(Style.ButtonBg))
        b:SetBackdropBorderColor(unpack(Style.ButtonBorder))
    end
    if not b.activeLine then
        b.activeLine=b:CreateTexture(nil,"OVERLAY")
        b.activeLine:SetPoint("BOTTOMLEFT",1,1); b.activeLine:SetPoint("BOTTOMRIGHT",-1,1); b.activeLine:SetHeight(3)
    end
    if b.navigationImage then
        local c=active and Style.Gold or Style.Muted
        b.navigationImage:SetVertexColor(c[1],c[2],c[3],1)
        if b.navigationGlow then b.navigationGlow:SetAlpha(active and .32 or .10) end
        b:SetBackdropColor(unpack(active and Style.NavActive or Style.PanelBg));b:SetBackdropBorderColor(unpack(Style.ButtonBorder))
        b.activeLine:SetColorTexture(unpack(Style.Gold))
        local t=active and Style.Title or Style.NavLabel
        b.caption:SetTextColor(t[1],t[2],t[3],1)
    else
        b.activeLine:SetColorTexture(unpack(Style.Accent))
        b.caption:SetTextColor(active and 1 or .88,active and .82 or .88,active and .00 or .90,1)
    end
    if active then b.activeLine:Show() else b.activeLine:Hide() end
end
local function resetControl(b)
    -- Pool entries can change from selected tabs into ordinary action buttons.
    tabStyle(b,false)
    if b.picture then b.picture:Hide() end
    if b.levelBadge then b.levelBadge:Hide() end
    if b.dungeonFav then b.dungeonFav:Hide() end
    -- Quest table cells change caption fonts; restore the default role on reuse.
    b.caption:SetFontObject("GameFontHighlightSmall")
    b.caption:ClearAllPoints(); b.caption:SetPoint("CENTER",b,"CENTER",0,0);b.caption:SetJustifyH("CENTER")
    b.caption:SetJustifyH("CENTER"); b.caption:SetJustifyV("MIDDLE")
    b:SetScript("OnEnter",function(self)
        self:SetBackdropColor(unpack(Style.ButtonHoverBg))
        self:SetBackdropBorderColor(unpack(Style.ButtonHoverBorder))
    end)
    b:SetScript("OnLeave",function(self)
        if self.isActiveTab then
            self:SetBackdropColor(unpack(Style.TabActiveBg))
            self:SetBackdropBorderColor(unpack(Style.TabActiveBorder))
        else
            self:SetBackdropColor(unpack(Style.ButtonBg))
            self:SetBackdropBorderColor(unpack(Style.ButtonBorder))
        end
    end)
end
local function tabStrip(entries,selected,callback,columns,panel)
    panel=panel or ui.detail
    columns=columns or 4
    local width=panel:GetWidth()/columns
    for i=1,#entries,columns do
        local base=row(panel,"",nil,nil,nil,0,34)
        base.controls=base.controls or {}
        for j=0,columns-1 do
            local entry=entries[i+j]
            if entry then
                local b=base.controls[j+1]
                if not b then b=button(base,"",0,0,width-3,function(self) callback(self.value) end); base.controls[j+1]=b end
                resetControl(b)
                b:ClearAllPoints(); b:SetPoint("TOPLEFT",j*width,0); b:SetSize(width-3,32)
                if width>=145 then b.caption:SetFontObject(BodyFont) end
                b.caption:SetWidth(width-18)
                b.value=entry.value; b:SetText(A.L(entry.label)); b:SetScript("OnClick",function(self) callback(self.value,self) end)
                tabStyle(b,selected==entry.value); b:Show()
            end
        end
    end
end
local function tableHeader(left,right)
    local r=row(ui.detail,"|cffa3a3a8"..left.."|r",nil,nil,nil,0,28)
    r:SetBackdropColor(unpack(Style.TableHeaderBg))
    r:SetBackdropBorderColor(unpack(Style.TableHeaderBorder))
    r.accent:Hide()
    r.text:SetFontObject("GameFontHighlightSmall")
    if not r.meta then
        r.meta=label(r,"",0,0,170,"GameFontHighlightSmall")
        r.meta:SetJustifyH("RIGHT"); r.meta:SetJustifyV("MIDDLE")
    end
    r.meta:ClearAllPoints(); r.meta:SetPoint("RIGHT",r,"RIGHT",-76,0); r.meta:SetWidth(170)
    r.meta:SetText(A.L("|cffa3a3a8"..(right or "").."|r")); r.meta:Show()
end
local function copyText(value)
    ui.copy:SetText(value); ui.copy:Show(); ui.copy:SetFocus(); ui.copy:HighlightText()
end
local function favoriteButton(r,kind,id)
    r.controls=r.controls or {}
    local fav=r.controls[8]
    if not fav then fav=button(r,A.L("+ Fav"),0,0,58,function() end);r.controls[8]=fav end
    resetControl(fav)
    local saved=isFavorited(kind,id)
    fav:ClearAllPoints();fav:SetPoint("RIGHT",r,"RIGHT",-6,0);fav:SetSize(58,22)
    fav:SetText(A.L("+ Fav"));fav.caption:SetWidth(48);tabStyle(fav,saved)
    fav:SetScript("OnClick",function(self)
        local options={}
        for _,list in ipairs(ForeverDB_Favorites.lists) do options[#options+1]={list,(list.entries[A.Key(kind,id)] and "[x] " or "[ ] ")..list.name} end
        choose(self,options,function(list) A.ToggleFavorite(list,kind,id);render() end)
    end);fav:Show();r.text:SetWidth(r:GetWidth()-106)
end
local function questRoleCards(questID,indent,only)
    indent=indent or 0
    local seen={}
    for _,role in ipairs({{"Starts","Quest giver"},{"Ends","Turn in"}}) do if not only or only==role[1] then
        local targets={}
        for _,n in ipairs(A.EdgesFor("quest",questID) or {}) do
            local ft,fi,tt,ti,relation=A.Edge(n)
            local key=role[1]..":"..ft..":"..fi
            if tt=="quest" and ti==questID and relation==role[1] and not seen[key] then
                seen[key]=true;targets[#targets+1]={kind=ft,id=fi}
            end
        end
        for _,target in ipairs(targets) do
            local kind,id=target.kind,target.id
            local e=A.Entity(kind,id) or {}
            local pins={}
            for _,area in ipairs(sorted(e.spawns)) do
                for _,point in ipairs(e.spawns[area]) do
                    if A.ValidPoint(point[1],point[2]) and D.Maps[area] then
                        pins[#pins+1]={{area=area,x=point[1],y=point[2]},((C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)) or tostring(area)).." • "..point[1]..", "..point[2]}
                    end
                end
            end
            local other,ids={},{}
            for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
                local ft,fi,tt,ti,relation=A.Edge(n)
                if ft==kind and fi==id and tt=="quest" and ti~=questID and (relation=="Starts" or relation=="Ends") and not ids[ti] and A.QuestVisible(ti) then ids[ti]=true;other[#other+1]=ti end
            end
            table.sort(other,function(a,b) return A.Name("quest",a)<A.Name("quest",b) end)
            local location=pins[1] and ("  •  "..pins[1][2]) or ""
            local r=row(ui.detail,"|cffbbbbbb"..role[2]..A.L(":|r ")..A.Name(kind,id)..location,nil,kind,id,indent,ui.detail:GetWidth()<=720 and 56 or 38)
            r.text:SetWidth(r:GetWidth()-230);r.controls=r.controls or {}
            local function action(index,caption,width,right,callback)
                local control=r.controls[index]
                if not control then control=button(r,caption,0,0,width,callback);r.controls[index]=control end
                resetControl(control)
                control:ClearAllPoints();control:SetPoint("RIGHT",r,"RIGHT",right,0);control:SetSize(width,25);control.caption:SetWidth(width-12)
                control:SetText(A.L(caption));control:SetScript("OnClick",callback);tabStyle(control,false);control:Show()
            end
            if #pins>0 then action(1,"Pin",55,-155,function(self)
                local function pin(p) A.Pin(p.area,p.x,p.y) end
                if #pins==1 then pin(pins[1][1]) else choose(self,pins,pin) end
            end) end
            local key="giver-quests:"..questID..":"..kind..":"..id
            if kind=="npc" and #other>0 then action(2,(state.expanded[key] and "Hide quests" or "More quests").." ("..#other..")",145,-4,function() state.expanded[key]=not state.expanded[key];render() end) end
            if state.expanded[key] then
                for _,qid in ipairs(other) do
                    local qkey=key..":"..qid
                    row(ui.detail,(state.expanded[qkey] and "[-] " or "[+] ")..A.Name("quest",qid),function() state.expanded[qkey]=not state.expanded[qkey];render() end,"quest",qid,indent+18,28)
                    if state.expanded[qkey] then
                        row(ui.detail,A.QuestDone(qid) and A.L("Completed") or A.L("Not completed"),nil,nil,nil,indent+36,26)
                        for _,objective in ipairs((D.Quests[qid] or {}).objectives or {}) do row(ui.detail,objective,nil,nil,nil,indent+36,54) end
                    end
                end
            end
        end
    end end
end
function A.PickFavorite(kind,id)
    if not A.favoriteAnchor then A.favoriteAnchor=CreateFrame("Frame",nil,UIParent);A.favoriteAnchor:SetSize(1,1) end
    local anchor=A.favoriteAnchor
    local x,y=GetCursorPosition()
    local scale=UIParent:GetEffectiveScale()
    anchor:ClearAllPoints();anchor:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x/scale,y/scale)
    local options={}
    for _,list in ipairs(ForeverDB_Favorites.lists) do
        options[#options+1]={list,(list.entries[A.Key(kind,id)] and "[x] " or "[ ] ")..list.name}
    end
    if menu then menu:Hide() end
    choose(anchor,options,function(list)
        A.ToggleFavorite(list,kind,id)
        if ui and ui:IsShown() then render() end
    end,nil,UIParent)
end
local function changeKeybinding(favorite)
    if InCombatLockdown() then A.Message(A.L("Change the contextual key after combat."));return end
    local dialog=ui.keyDialog
    if not dialog then
        dialog=CreateFrame("Frame",nil,ui,"BackdropTemplate");ui.keyDialog=dialog
        dialog:SetSize(440,160);dialog:SetPoint("CENTER");dialog:SetFrameStrata("DIALOG")
        backdrop(dialog,.06,.08,.10);dialog:EnableMouse(true)
        dialog.title=label(dialog,A.L("Press a key combination • Escape cancels"),16,-18,410)
        dialog.value=label(dialog,"",16,-54,410)
        button(dialog,A.L("Save binding"),16,-118,190,function()
            if dialog.key and A.Bind(dialog.key,dialog.favorite) then dialog:Hide();render() end
        end)
        button(dialog,A.L("Cancel"),225,-118,190,function() dialog:Hide() end)
        local function capture(self,key)
            if key=="ESCAPE" then self:Hide();return end
            if key=="LSHIFT" or key=="RSHIFT" or key=="LCTRL" or key=="RCTRL" or key=="LALT" or key=="RALT" then return end
            local combo=(IsControlKeyDown and IsControlKeyDown() and "CTRL-" or "")..(IsAltKeyDown and IsAltKeyDown() and "ALT-" or "")..(IsShiftKeyDown() and "SHIFT-" or "")..key
            self.key=combo
            local existing=GetBindingAction(combo)
            self.value:SetText(A.L(combo..((existing and existing~="" and existing~=(self.favorite and A.favoriteAction or "CLICK ForeverDBHelpButton:LeftButton")) and (A.L(" • replaces ")..existing) or "")))
        end
        dialog:SetScript("OnKeyDown",capture)
        dialog:SetScript("OnMouseDown",function(self,button)
            if not self.favorite then return end
            local modifiers=IsAltKeyDown() or IsControlKeyDown() or IsShiftKeyDown()
            local key=({LeftButton="BUTTON1",RightButton="BUTTON2",MiddleButton="BUTTON3",Button4="BUTTON4",Button5="BUTTON5"})[button]
            if key and (modifiers or (button~="LeftButton" and button~="RightButton")) then capture(self,key) end
        end)
        dialog:SetScript("OnHide",function(self) self:EnableKeyboard(false);self.key=nil end)
    end
    dialog.favorite=favorite==true
    dialog.title:SetText(A.L(favorite==true and "Favorites" or "Lookup key").." • "..A.L("Press a key combination • Escape cancels"))
    dialog.key=nil;dialog.value:SetText(A.L("Press your preferred key, then click Save."))
    dialog:EnableKeyboard(true);dialog:SetPropagateKeyboardInput(false);dialog:Show()
end
function A.OpenPriceSettings()
    A.Show();state.settingsSection="Prices";selectTab("Overview")
end
function A.OpenBindingSettings(favorite)
    A.Show();state.settingsSection="General";selectTab("Overview");changeKeybinding(favorite)
end
local comparisonBase,browserProfile
local pendingFactItems={}
local comparisonLoads=CreateFrame("Frame")
comparisonLoads:RegisterEvent("GET_ITEM_INFO_RECEIVED")
comparisonLoads:SetScript("OnEvent",function(_,_,id,success)
    local waiting=pendingFactItems[id]
    pendingFactItems[id]=nil
    local entity=state.entity
    if success and ui and ui:IsShown() and entity and
        ((waiting and waiting.kind==entity.kind and waiting.id==entity.id) or
        (comparisonBase and entity.kind=="item" and (id==comparisonBase or id==entity.id))) then render() end
end)
local function epPicker(label,selection,callback)
    local control=row(ui.detail,label.." • "..(selection or A.L("My spec")).."  v",function() end)
    control:SetScript("OnClick",function(self) choose(self,A.EPOptions(),function(value) callback(value);render() end) end)
end
local function compareItem(id)
    if comparisonBase then
        epPicker("Comparison profile",browserProfile or A.CharacterGear().epProfile,function(v) browserProfile=v end)
        local benchmark=A.EPBenchmark(id,browserProfile)
        if benchmark then text(benchmark,30) end
        if comparisonBase~=id then
            local delta,name,_,proc=A.EPCompare("item:"..id,"item:"..comparisonBase,browserProfile)
            text(A.Label("item",id)..A.L(" vs ")..A.Label("item",comparisonBase).." • "..(delta and string.format("%+.1f weighted points • %s",delta,name) or name)..(proc and " • "..proc or ""),34)
        end
    end
    row(ui.detail,comparisonBase==id and A.L("Clear comparison item") or A.L("Use as comparison item"),function()
        comparisonBase=comparisonBase~=id and id or nil;render()
    end)
    if comparisonBase==id then text(A.L("Open another item in Database to compare this slot."),28) end
    local group=row(ui.detail,A.L("Check group or guild upgrades  v"),function() end)
    group:SetScript("OnClick",function(self)
        choose(self,{{"GROUP","Party or raid"},{"GUILD","Guild"}},function(channel) A.StartUpgradeCheck(id,channel) end)
    end)
end
local function entityDetail(kind,id)
    local e=A.Entity(kind,id)
    A.DrawCardRail(kind,id)
    if kind=="item" and D.ItemTips and D.ItemTips[id] then
        A.DrawTipRow(D.ItemTips[id],A.L("Item tip"))
    end
    if kind=="item" and A.IsFishRecord(id) then A.DrawFishPage(id);return end
    local suffix=""
    if kind~="item" and kind~="recipe" and e and e.level and e.level>0 then
        suffix="  |cff999999"..(kind=="item" and "iLvl " or "Lv ")..e.level
        if kind=="npc" and e.maxLevel and e.maxLevel>e.level then suffix=suffix.."–"..e.maxLevel end
        if kind=="item" and e.required and e.required>0 then suffix=suffix.." / requires "..e.required end
        suffix=suffix.."|r"
    end
    if kind~="item" and kind~="recipe" then
        heading(A.Label(kind,id)..suffix)
        favoriteButton(ui.detail.rows[ui.detail.used],kind,id)
    end

    if not e then text(A.L("This entity is not in the current Forever snapshot. The live tooltip may still be available.")); return end
    A.DrawDiscoveries(kind,id)
    if kind=="item" and not A.CardTeachingSpells(kind,id)[1] then A.CardItemUse(id) end
    if kind=="item" and (e.slot or 0)>0 then compareItem(id) end
    if kind=="npc" and e.trainerProfession then
        text(e.trainerProfession..A.L(" trainer")..(e.faction and e.faction~="" and (" • "..(({A="Alliance",H="Horde",AH="Both factions"})[e.faction] or e.faction)) or ""),30)
        if not e.trainerRecipesRecorded then text(A.L("This trainer's recipe list is being expanded in upcoming updates. Check back soon!"),38) end
        for _,rank in ipairs(e.professionRanks or {}) do
            local r=row(ui.detail,"|cffbbbbbbProfession training:|r "..rank.name.." — "..rank.rank..(rank.requiredSkill and (A.L(" • Skill ")..rank.requiredSkill) or ""),nil,nil,nil,0,30)
            r:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetHyperlink("spell:"..rank.spellID);GameTooltip:Show()
            end)
        end
    end


    if kind=="item" then
        A.DrawCrate(id)
        A.DrawItemStory(id)
        A.DrawLibraryBook(id)
    elseif kind=="quest" then
        local requirements,options={},{}
        for _,group in ipairs({{"allPrerequisites","Requires all: "},{"anyPrerequisites","Requires one: "}}) do
            local names={}
            for _,qid in ipairs(e[group[1]] or {}) do names[#names+1]=A.Name("quest",qid);options[#options+1]={qid,A.Name("quest",qid)} end
            if #names>0 then requirements[#requirements+1]=group[2]..table.concat(names,", ") end
        end
        local summary=(A.QuestDone(id) and "|cff72e6a0Completed|r" or "Not completed")
        if A.QuestClassLabel(e) then summary=summary.." • "..A.QuestClassLabel(e) end
        if e.required and e.required>0 then summary=summary.." • Requires level "..e.required end
        if #requirements>0 then summary=summary.."  •  |cffbbbbbb"..table.concat(requirements," • ").."|r" end
        local status=row(ui.detail,summary,nil,nil,nil,0,30)
        if #options>0 then status:SetScript("OnClick",function(self) choose(self,options,function(qid) A.Open("quest",qid) end) end) end
        local h=status.text:GetStringHeight();if type(h)=="number" and h>22 then status:SetHeight(h+8);ui.detail.y=ui.detail.y+h-22 end
        questRoleCards(id)
        if #(e.objectives or {})>0 then heading(A.L("Objectives")) end
        for _,objective in ipairs(e.objectives or {}) do text(objective,54) end
        A.DrawQuestTip(id)
        local rewards={}
        for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
            local ft,fi,tt,ti,relation=A.Edge(n)
            if relation~="Starts" and relation~="Ends" then rewards[#rewards+1]=n end
        end
        if #rewards>0 then
            heading(A.L("Quest links"))
            for _,n in ipairs(rewards) do
                local ft,fi,tt,ti,relation=A.Edge(n);local incoming=tt==kind and ti==id
                link(incoming and ft or tt,incoming and fi or ti,A.RelationLabel(relation,incoming))
            end
        end
        return
    elseif kind=="npc" then
        heading(A.L("Locations"))
        local count=0
        for _,area in ipairs(sorted(e.spawns)) do
            local points=e.spawns[area]
            for _,p in ipairs(points) do
                local areaID,x,y=area,p[1],p[2]
                local name=(C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(areaID)) or ("Area "..areaID)
                if A.ValidPoint(x,y) and D.Maps[areaID] then
                    row(ui.detail,string.format("%s • %.1f, %.1f • Show pin",name,x,y),function() A.Pin(areaID,x,y) end)
                    count=count+1
                end
                if count>=2 then break end
            end
            if count>=2 then break end
        end
        local observed=e.observedLocation
        if observed and A.ValidPoint(observed.x,observed.y) then
            row(ui.detail,string.format("%s • %.1f, %.1f • Observed nearby • Show pin",observed.zone or "Location",observed.x,observed.y),function() A.PinMap(observed.map,observed.x,observed.y) end)
            count=count+1
        end
        if count==0 then text(A.L("No verified coordinates in this snapshot."),30) end

    end

    local groups=A.RelationshipTabs(kind,id)
    local tabs={}
    local all
    for _,g in ipairs(groups) do
        if g.value=="All" then all=g
        elseif g.value~="Drops" then tabs[#tabs+1]=g end
    end
    for _,g in ipairs(groups) do if g.value=="Drops" then tabs[#tabs+1]=g end end
    if kind=="npc" and next(e.spawns or {}) then table.insert(tabs,1,{value="locations",label="Locations"}) end
    if A.HasCardRecipeQuest(kind,id) then table.insert(tabs,1,{value="recipequest",label="Recipe quest"}) end
    if kind=="recipe" and #A.RecipeSources(id)>0 then table.insert(tabs,1,{value="sources",label="Recipe sources"}) end
    if not all and #tabs==0 then
        if kind=="recipe" then A.DrawCardRecipeOverview(kind,id) end
        return
    end
    if all and (#tabs~=1 or tabs[1].count~=all.count) then tabs[#tabs+1]=all end
    if #tabs==0 then return end
    local selected=state.relation
    local valid=false
    for _,g in ipairs(tabs) do if g.value==selected then valid=true end end
    if not valid then
        selected=tabs[1].value
        if kind~="object" and (selected=="Drops" or selected=="All" or selected=="locations") then selected="Summary" end
        state.edgePage=1
    end
    if kind=="item" or kind=="npc" or kind=="recipe" then
        table.insert(tabs,1,{value="Summary",label="Summary"})
        if state.relation=="Summary" then selected="Summary" end
    end
    state.relation=selected
    heading(A.L("Related"))
    tabStrip(tabs,selected,function(group) state.relation=group;state.edgePage=1;render() end,math.min(4,#tabs))
    if selected=="locations" then
        local count=0
        local first=state.edgePage or 1
        for _,area in ipairs(sorted(e.spawns)) do
            local zone=(C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)) or ("Area "..area)
            for _,point in ipairs(e.spawns[area]) do
                local x,y=point[1],point[2]
                if A.ValidPoint(x,y) and D.Maps[area] then
                    count=count+1
                    if count>=first and count<first+40 then row(ui.detail,("%s  •  %.1f, %.1f"):format(zone,x,y),function() A.Pin(area,x,y) end) end
                end
            end
        end
        A.CardPager(count,40)
    elseif selected=="recipequest" then A.DrawRecipeQuests(kind,id)
    elseif selected=="sources" then A.DrawCardRecipeSources(id)
    elseif selected=="Summary" then
        local covered=A.DrawCardRecipeOverview(kind,id)
        A.DrawCardSummary(kind,id,covered)
    else A.DrawRelationRows(kind,id) end
end
function A.DrawRelationRows(kind,id)
    local edges={}
    for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
        if A.RelationMatches(n,kind,id,state.relation) then edges[#edges+1]=n end
    end
    local start=state.edgePage or 1
    for i=start,math.min(#edges,start+59) do
        local ft,fi,tt,ti,relation=A.Edge(edges[i])
        local incoming=tt==kind and ti==id
        local targetKind,targetID=tt,ti
        if incoming then targetKind,targetID=ft,fi end
        local prefix=A.RelationLabel(relation,incoming)
        if relation=="Reagent" then
            local recipe=D.Recipes[ti]; local amount=recipe and recipe.reagents and recipe.reagents[fi]
            if amount then prefix=prefix.."x"..amount.." • " end
        end
        if kind=="item" and incoming and relation=="Crafts" and targetKind=="recipe" then
            A.DrawCraftAcquisition(targetID)
        else
            local rr=link(targetKind,targetID,nil)
            rr.text:SetWidth(rr:GetWidth()-170)
            rr.meta:SetWidth(145); rr.meta:ClearAllPoints(); rr.meta:SetPoint("RIGHT",rr,"RIGHT",-8,0)
            if kind=="item" and relation=="Rewards" then
                local rewards=(D.QuestPageRewards or {})[targetID] or {}
                for _,choice in ipairs(rewards.itemchoices or {}) do
                    if choice[1]==id then prefix="Choice of rewards";break end
                end
            end
            rr.meta:SetText(A.L((prefix:gsub(": $", ""):gsub(" • $",""))))
            if kind=="item" and targetKind=="npc" then A.ItemSourceLocation(rr,targetID) end
            if kind=="item" and targetKind=="quest" then
                local quest=D.Quests[targetID] or {}
                local color=quest.faction=="Horde" and "|cffff8888" or quest.faction=="Alliance" and "|cff80bcff" or "|cffffffff"
                rr.text:SetText(A.L(color..A.Name("quest",targetID).."|r  |cffaaaaaa#"..targetID.."|r"))
            end
            local enter=rr:GetScript("OnEnter")
            rr:SetScript("OnEnter",function(self)
                if enter then enter(self) end
                if targetKind~="item" then GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText(A.Name(targetKind,targetID)) end
                GameTooltip:Show()
            end)
        end


    end
    if #edges==0 then
        if state.relation=="Crafted by" or state.relation=="Used for" or state.relation=="Learned from" then
            text(A.L("No relationship recorded here. Client-defined crafting is available where supported; trainer and acquisition coverage remains partial."),80)
        else text(A.L("No relationship recorded in this section yet. This does not mean the item is unobtainable or that this source type cannot apply."),60) end
    end
    if #edges>60 then
        text(A.L("Relationships ")..start.."–"..math.min(#edges,start+59)..A.L(" of ")..#edges,24)
        if start>1 then
            row(ui.detail,A.L("Previous relationships page"),function()
                state.edgePage=start-60;ui.detailScroll:SetVerticalScroll(0);render()
            end)
        end
        if start+60<=#edges then
            row(ui.detail,A.L("Next relationships page"),function()
                state.edgePage=start+60;ui.detailScroll:SetVerticalScroll(0);render()
            end)
        end
    end

end
local function drawTalentTrees(c,b)
    -- Three read-only trees; source row/column positions are retained.
    local maxRow=1
    for _,t in ipairs(b.talents) do maxRow=math.max(maxRow,t.row) end
    local canvas=row(ui.detail,"",nil,nil,nil,0,55+maxRow*54)
    canvas.controls=canvas.controls or {}
    local width=ui.detail:GetWidth()/3
    for ti,name in ipairs(c.specs) do
        local head=canvas.controls[ti]
        if not head then head=button(canvas,"",0,0,width-6,function() end);canvas.controls[ti]=head end
        resetControl(head)
        local total=0;for _,t in ipairs(b.talents) do if t.treeIndex==ti then total=total+t.rank end end
        head:ClearAllPoints();head:SetPoint("TOPLEFT",(ti-1)*width+3,0);head:SetSize(width-6,28);head.caption:SetWidth(width-22)
        head:SetText(A.L(name.." ("..total..")"));head:SetScript("OnClick",nil);tabStyle(head,false);head:Show()
    end
    for i,t in ipairs(b.talents) do
        local node=canvas.controls[i+3]
        if not node then
            node=button(canvas,"",0,0,42,function() end);canvas.controls[i+3]=node
        end
        if node.activeLine then node.activeLine:Hide() end
        if not node.picture then
            node.picture=node:CreateTexture(nil,"ARTWORK");node.picture:SetPoint("TOPLEFT",3,-3);node.picture:SetSize(36,36)
        end
        node.caption:SetDrawLayer("OVERLAY");node.caption:ClearAllPoints();node.caption:SetPoint("BOTTOM",node,"BOTTOM",0,2)
        node:ClearAllPoints();node:SetPoint("TOPLEFT",(t.treeIndex-1)*width+35+(t.col-1)*(width-70)/4,-36-(t.row-1)*54)
        node:SetSize(42,46);node.caption:SetWidth(42)
        node.picture:SetTexture("Interface\\Icons\\"..(t.icon or "INV_Misc_QuestionMark"));node.picture:SetDesaturated(t.rank==0);node.picture:Show()
        node:SetBackdropBorderColor(t.rank>0 and .1 or .25,t.rank>0 and .65 or .25,t.rank>0 and 1 or .25,1)
        node:SetText(A.L((t.rank>0 and "|cff33ccff" or "|cff999999")..t.rank.."/"..t.max.."|r"))
        node:SetScript("OnClick",nil)
        node:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            local spell=t.rankSpells and t.rankSpells[math.max(1,t.rank)] or t.spell
            if spell then GameTooltip:SetHyperlink("spell:"..spell) else GameTooltip:SetText(t.name) end
            GameTooltip:AddLine(A.L(A.L("Build allocation: ")..t.rank.."/"..t.max),1,1,1);GameTooltip:Show()
        end)
        node:SetScript("OnLeave",function() GameTooltip:Hide() end);node:Show()
    end
end
local function drawArticleTalentBuild(classData,nodes,build)
    if not build.ranks then
        text(build.unavailable or A.L("Talent tree unavailable for this build."),40)
        return
    end
    if not build.allocation then
        local talents={}
        for i,node in ipairs(nodes) do
            local talent={}
            for k,v in pairs(node) do talent[k]=v end
            talent.rank=tonumber(build.ranks:sub(i,i))
            talents[i]=talent
        end
        build.allocation={talents=talents}
    end
    drawTalentTrees(classData,build.allocation)
    if build.calculator then
        row(ui.detail,A.L("Copy Forever talent calculator link"),function() copyText(build.calculator) end,nil,nil,0,28)
    end
end
local function talentGuide(embedded)
    local classes=D.TalentGuides or {}
    local options={}; for _,key in ipairs(sorted(classes)) do options[#options+1]={key,classes[key].name} end
    local playerClass=UnitClass and select(2,UnitClass("player"))
    state.talentClass=state.talentClass or playerClass or "WARRIOR"
    local c=classes[state.talentClass]; if not c then text(A.L("Talent guides unavailable."));return end
    local specs={};for _,name in ipairs(c.specs) do specs[#specs+1]={value=name,label=name} end
    specs[#specs+1]={value="__quests",label="Trainer / quests"}
    state.talentSpec=state.talentSpec or c.specs[1]
    if not embedded then
    local bar=row(ui.detail,"",nil,nil,nil,0,36);bar.controls=bar.controls or {}
    local width=ui.detail:GetWidth()/5
    for i=1,5 do
        local control=bar.controls[i]
        if not control then control=button(bar,"",0,0,width-3,function() end);bar.controls[i]=control end
        resetControl(control)
        control:ClearAllPoints();control:SetPoint("TOPLEFT",(i-1)*width,0);control:SetSize(width-3,36);control.caption:SetWidth(width-20)
        if i==1 then
            control:SetText(A.L(c.name.."  v"))
            control:SetScript("OnClick",function(self) choose(self,options,function(value) state.talentClass=value;state.talentSpec=nil;state.talentBuild=nil;render() end) end)
            tabStyle(control,false)
        else
            local entry=specs[i-1];control:SetText(A.L(entry.label));control.value=entry.value
            control:SetScript("OnClick",function(self) state.talentSpec=self.value;state.talentBuild=nil;render() end)
            tabStyle(control,state.talentSpec==entry.value)
        end
        control:Show()
    end
    end
    if state.talentSpec=="__quests" then
        heading(A.L("Class quest unlocks"))
        tableHeader("ABILITY","LEVEL")
        for _,q in ipairs(c.quests) do local r=row(ui.detail,q.name);r.text:SetText(A.L(q.name..A.L("  —  Level ")..tostring(q.level or "?"))) end
        text(A.L("Quest IDs, pickup NPCs and full chains are not linked here yet. See Attunements for recorded quest chains."),50)
        if #c.quests==0 then text(A.L("No class quest unlocks recorded here yet."),32) end
        return
    end
    local builds,options={},{}
    local specs={state.talentSpec}
    if state.talentSpec=="Feral Combat" then specs={"Feral Cat","Feral Bear"} end
    for _,spec in ipairs(specs) do
        for _,build in ipairs(D.ArticleBuilds[c.name.."/"..spec] or {}) do
            builds[#builds+1]=build
            local label=#specs>1 and spec.." • "..build.name or build.name
            options[#options+1]={value=#builds,label=label}
        end
    end
    if #builds==0 then text(A.L("No imported talent build available for this specialization yet."),40);return end
    if not builds[state.talentBuild] then state.talentBuild=1 end
    if not embedded then tabStrip(options,state.talentBuild,function(value) state.talentBuild=value;render() end,3) end
    drawArticleTalentBuild(c,D.ArticleNodes[c.name],builds[state.talentBuild])
end
local function guideReference(ref)
    if type(ref)~="table" or type(ref.id)~="number" or ref.id<=0 then return end
    if ref.kind=="item" or ref.kind=="npc" or ref.kind=="quest" then link(ref.kind,ref.id);return end
    if ref.kind=="spell" then
        local target="spell:"..ref.id
        local r=row(ui.detail,"|cff71d5ff"..(ref.label or A.L("View spell")).."|r",function() if SetItemRef then SetItemRef(target,ref.label or "Spell","LeftButton") end end)
        r:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetHyperlink(target);GameTooltip:Show() end)
    end
end
local function inlineGuideLink(ref)
    local caption=ref.label or A.Name(ref.kind,ref.id)
    local color="ff71d5ff"
    local texture=""
    if ref.kind=="npc" then
        local side=(D.NPCs[ref.id] or {}).faction
        color=side=="A" and "ff80bcff" or side=="H" and "ffff8888" or color
    end
    if ref.kind=="item" then
        local name,_,quality,icon=A.Item(ref.id)
        caption=name;color=A.colors[quality+1] or "ffffffff"
        texture="|T"..tostring(icon)..":16:16:0:0|t "
    end
    return "|c"..color.."|H"..ref.kind..":"..ref.id.."|h"..texture.."["..caption.."]|h|r"
end
local function guideLine(content,height,panel)
    panel=panel or ui.detail
    local r=row(panel,content,nil,nil,nil,0,height or 28)
    if r.SetHyperlinksEnabled then r:SetHyperlinksEnabled(true) end
    r:SetScript("OnHyperlinkEnter",function(self,target)
        local kind,id=target:match("^(%a+):(%d+)");id=tonumber(id)
        A.hovered=kind and kind~="spell" and {kind=kind,id=id} or nil
        if kind=="recipe" or kind=="spell" or kind=="item" or kind=="quest" then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(kind=="recipe" and ("spell:"..id) or target)
            GameTooltip:Show()
        end
    end)
    r:SetScript("OnHyperlinkLeave",function() A.hovered=nil;GameTooltip:Hide() end)
    r:SetScript("OnHyperlinkClick",function(_,target,caption,mouse)
        local kind,id=target:match("^(%a+):(%d+)");id=tonumber(id)
        if kind=="npcpin" then
            local area,x,y=A.NPCLocation(id);if area then A.Pin(area,x,y) end
        elseif kind=="spell" then if SetItemRef then SetItemRef(target,caption,mouse) end
        elseif id and (state.tab=="Loot Journal" and state.journalCollection=="Specials") then A.OpenContext(kind,id)
        elseif id then A.Open(kind,id) end
    end)
    local h=r.text:GetStringHeight()
    if type(h)=="number" and h>20 then local extra=h-20;r:SetHeight(28+extra);panel.y=panel.y+extra;panel:SetHeight(panel.y) end
    return r
end
function A.SourcePin(r,kind,target,area,x,y)
    if not area or not A.ValidPoint(x,y) or not D.Maps[area] then return end
    r.controls=r.controls or {}
    local pin=r.controls.contactPin
    if not pin then
        pin=CreateFrame("Button",nil,r)
        pin:SetSize(24,22);pin:SetPoint("RIGHT",r,"RIGHT",-3,0)
        local icon=pin:CreateTexture(nil,"ARTWORK")
        icon:SetPoint("CENTER");icon:SetSize(16,16)
        if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Waypoint-MapPin") then
            icon:SetAtlas("Waypoint-MapPin")
        else
            icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
        end
        pin:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
        pin:SetScript("OnLeave",function() GameTooltip:Hide() end)
        r.controls.contactPin=pin
    end
    pin:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(A.L("Pin").." "..A.Name(kind,target))
        local zone=C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
        GameTooltip:AddLine(A.L(string.format("%s  %.1f, %.1f",zone or "",x,y)))
        GameTooltip:Show()
    end)
    pin:SetScript("OnClick",function() A.Pin(area,x,y) end);pin:Show()
end
function A.ItemSourceLocation(r,id)
    local npc=D.NPCs[id] or {}
    local color=npc.faction=="A" and "|cff80bcff" or npc.faction=="H" and "|cffff8888" or "|cffffffff"
    r.text:SetText(A.L(color..A.Name("npc",id).."|r"))
    local area,x,y=A.NPCLocation(id)
    if not area then return end
    A.SourcePin(r,"npc",id,area,x,y)
    r.meta:ClearAllPoints();r.meta:SetPoint("RIGHT",r,"RIGHT",-32,0)
    local name=C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
    if not name then return end
    r.controls=r.controls or {}
    local pin=r.controls[9] or button(r,"",0,0,190,function() end)
    r.controls[9]=pin;resetControl(pin);pin:ClearAllPoints();pin:SetPoint("RIGHT",r,"RIGHT",-158,0)
    pin:SetSize(190,22);pin:SetText(A.L(name));pin:SetScript("OnClick",function() A.Pin(area,x,y) end);pin:Show()
    r.text:SetWidth(r:GetWidth()-394)
end
function A.DrawItemStory(id)
    if D.GrowMorrowgrain[id] then
        local function item(i) return inlineGuideLink({kind="item",id=i}) end
        local function quest(i) return inlineGuideLink({kind="quest",id=i}) end
        local function contact(i,zone)
            return inlineGuideLink({kind="npc",id=i}).."  |cff71d5ff|Hnpcpin:"..i.."|h["..zone.."]|h|r"
        end
        heading(A.L("Grow and turn in Morrowgrain"))
        guideLine(A.L("Grow  •  Use ")..item(11020)..A.L(" with 1 ")..item(11022)..A.L(" and 2 ")..item(11018)..A.L(". Open the ")..item(11024)..A.L("; it can hold Morrowgrain or another herb."))
        local side=UnitFactionGroup and UnitFactionGroup("player")
        if side~="Horde" then guideLine(A.L("Turn in 10 Morrowgrain to ")..contact(4217,"Darnassus")..A.L(" for a ")..item(11887)..".  "..quest(3785)..A.L(" / repeat: ")..quest(3803)) end
        if side~="Alliance" then guideLine(A.L("Turn in 10 Morrowgrain to ")..contact(9087,"Thunder Bluff")..A.L(" for a ")..item(11887)..".  "..quest(3786)..A.L(" / repeat: ")..quest(3804)) end
        if side~="Horde" then guideLine(A.L("Trade 5 Morrowgrain to ")..contact(7879,"Feathermoon")..A.L(" for 10 seed packets.  ")..quest(3792)) end
    end
    if D.FishingLocations[id] or D.FishNotes[id] or D.FishCooking[id] then A.DrawFishBody(ui.detail,id) end
end

function A.DrawFishBody(panel,id,mode,preferredArea)
    local spots=D.FishingLocations[id] or {}
    if preferredArea then
        local ordered={}
        for _,spot in ipairs(spots) do if spot[1]==preferredArea then ordered[#ordered+1]=spot end end
        for _,spot in ipairs(spots) do if spot[1]~=preferredArea then ordered[#ordered+1]=spot end end
        spots=ordered
    end
    heading(A.L("Fished in"),panel)
    if #spots==0 then
        guideLine(A.L("Catch location unverified."),nil,panel)
    end
    if D.FishNotes[id] and #spots>0 then guideLine(D.FishNotes[id],nil,panel) end
    local key="fish-zones:"..id
    local expanded=mode=="waters" or (not mode and state.expanded[key])
    for i=1,(expanded and #spots or math.min(2,#spots)) do
        local area,place,zone=unpack(spots[i],1,3)
        zone=(C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)) or zone
        local map=D.Maps[area]
        local open=(C_Map and C_Map.OpenWorldMap) or OpenWorldMap
        if mode=="waters" then
            A.FishWaterRow(panel,area,zone,place,map,open)
        else row(panel,zone..(place and ("  •  "..place) or ""),map and open and function() open(map) end,nil,nil,0,28) end
    end
    if #spots>2 and not mode then
        row(panel,expanded and A.L("Show fewer zones") or (A.L("Show ")..(#spots-2)..A.L(" more zones")),function()
            state.expanded[key]=not expanded;render()
        end,nil,nil,0,28)
    end
    if mode=="waters" then return end
    A.DrawFishCooking(id,panel)
end
function A.DrawFishCooking(id,panel)
    if D.FishCooking[id] then
        heading(A.L("Used in Cooking"),panel)
        for _,spell in ipairs(D.FishCooking[id]) do
            local recipe=D.Recipes[spell]
            if recipe then guideLine(inlineGuideLink({kind="recipe",id=spell})..(recipe.skill and (A.L("  •  Skill ")..recipe.skill) or ""),nil,panel) end
        end
    end
end

function A.OpenFishPage(id)
    A.CaptureNavigationScroll()
    A.Show(true)
    state.tab="Specials";state.specialSection="Fish";state.questTrace=nil
    state.entity={kind="item",id=id};state.relation="Overview";state.edgePage=1
    ui.detailScroll:SetVerticalScroll(0);render()
end
function A.DrawDiscoveries(kind,id)
    for _,entry in ipairs(D.Discoveries) do
        local matches=not kind
        for _,ref in ipairs(entry.links) do
            if ref[1]==kind and ref[2]==id then matches=true;break end
        end
        if matches then
            heading(entry.title.."  •  "..entry.category..(entry.outcome and ("  •  "..entry.outcome) or ""))
            guideLine("|cffffd184"..entry.area..A.L("|r  •  ")..entry.clue)
            local links={}
            for _,ref in ipairs(entry.links) do
                links[#links+1]=inlineGuideLink({kind=ref[1],id=ref[2]})
            end
            guideLine(table.concat(links,"  •  "))
        end
    end
end
local function bookInBags(id)
    local countItems=(C_Item and C_Item.GetItemCount) or GetItemCount
    local count=countItems and countItems(id,false)
    return A.Safe(count) and type(count)=="number" and count>0
end
function A.DrawLibraryBook(id)
    local book=D.LibraryBooks[id]
    if not book then return end
    heading(A.L("Library book"))
    guideLine(book.zone.."  •  "..book.pickup)
    local faction=UnitFactionGroup and UnitFactionGroup("player")
    local desks={Alliance=211033,Horde=211022}
    for _,side in ipairs({"Alliance","Horde"}) do
        local npc=book[side] or (not book.quest and desks[side])
        if npc and (not desks[faction] or faction==side or (book.quest and not book[faction])) then
            local location=side=="Alliance" and "Mage Tower, Stormwind" or "Magic Quarter, Undercity"
            local ready=book.quest and side==faction and bookInBags(id) and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and not A.QuestDone(book.quest)
            local label=ready and "Ready to turn in" or book.quest and "Turn in" or "Library contact"
            guideLine(label.." ("..side..")  •  "..inlineGuideLink({kind="npc",id=npc}).."  •  "..location)
            local area,x,y=A.NPCLocation(npc)
            if area then row(ui.detail,A.L("Pin ")..A.Name("npc",npc),function() A.Pin(area,x,y) end,nil,nil,0,24) end
        end
    end
    if book.quest then
        guideLine(A.L("Objective of  ")..inlineGuideLink({kind="quest",id=book.quest})..A.L("  •  Reward  ")..inlineGuideLink({kind="item",id=211779}))
    else
        guideLine(A.L("Collection guide lists this book. Its Forever turn-in and individual reward are unverified."))
    end
    for _,step in ipairs(D.LibraryMilestones) do
        local choices={}
        for _,item in ipairs(step.choices) do choices[#choices+1]=inlineGuideLink({kind="item",id=item}) end
        guideLine(step.count..A.L(" books  •  ")..inlineGuideLink({kind="quest",id=step.quest})..A.L("  •  Choose one  ")..table.concat(choices," or "))
    end
end
function A.DrawBookCollection()
    local faction=UnitFactionGroup and UnitFactionGroup("player")
    local ordered,done={},0
    local hasFlags=C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
    for id,book in pairs(D.LibraryBooks) do
        local status
        if book.quest and hasFlags and A.QuestDone(book.quest) then
            done=done+1
            status="|cff74df9cTurned in|r"
        elseif not book.quest then status="Turn-in unverified"
        elseif (faction=="Alliance" or faction=="Horde") and not book[faction] then status="Other faction"
        elseif hasFlags and book[faction] and bookInBags(id) then status="Ready to turn in"
        elseif not hasFlags then status="Completion unavailable"
        else status="To collect or turn in" end
        ordered[#ordered+1]={id=id,book=book,status=status}
    end
    table.sort(ordered,function(a,b)
        if (a.status=="Ready to turn in")~=(b.status=="Ready to turn in") then return a.status=="Ready to turn in" end
        if a.book.zone==b.book.zone then return a.id<b.id end
        return a.book.zone<b.book.zone
    end)
    local toolbar=heading(A.L("Library books  •  ")..(hasFlags and done..A.L(" confirmed turn-ins") or A.L("Completion unavailable")))
    local earned={}
    local minimum=done
    for _,step in ipairs(D.LibraryMilestones) do
        earned[step.count]=hasFlags and A.QuestDone(step.quest)
        if earned[step.count] then minimum=math.max(minimum,step.count) end
    end
    for _,step in ipairs(D.LibraryMilestones) do
        local choices={}
        for _,item in ipairs(step.choices) do choices[#choices+1]=inlineGuideLink({kind="item",id=item}) end
        local progress=earned[step.count] and "|cff74df9cReward claimed|r" or
            (hasFlags and math.min(minimum,step.count).."/"..step.count.." books" or "Progress unavailable")
        guideLine(inlineGuideLink({kind="quest",id=step.quest}).."  •  "..progress..A.L("  •  Choose one  ")..table.concat(choices," or "))
    end
    local layout=A.BrowseHeader("booksTable",{"Book","Zone","Coordinates","Character"},{.42,.21,.13,.24},toolbar)
    A.BrowseSort(layout,ordered,function(entry,i)
        if i==1 then return A.Name("item",entry.id)
        elseif i==2 then return entry.book.zone
        elseif i==3 then
            local x,y=entry.book.pickup:match("^([%d.]+),%s*([%d.]+)")
            if x and y then return tonumber(x)*10000+tonumber(y) end
        else return entry.status:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") end
    end)
    for _,entry in ipairs(ordered) do
        local id,book=entry.id,entry.book
        local r=row(ui.detail,book.pickup,function() A.Open("item",id) end,"item",id,0,30)
        local coords=book.pickup:match("^[%d., ]+") or "—"
        if book.pickup:find("unverified",1,true) then coords=coords.." ?" end
        A.BrowseCells(layout,r,{A.Label("item",id),book.zone,coords,entry.status})
    end
end
do
    local collections={}
    local function collectionIds(section)
        if collections[section] then return collections[section] end
        local ids={}
        if section=="Fish" then
            for id in pairs(D.FishingLocations) do ids[#ids+1]=id end
            for id in pairs(D.FishNotes) do
                if not D.FishingLocations[id] then ids[#ids+1]=id end
            end
        else
            for id,item in pairs(D.Items) do
                if item.name=="Waylaid Crate" or item.name:match("^Waylaid Crate:") then ids[#ids+1]=id end
            end
        end
        table.sort(ids,function(a,b)
            local x,y=D.Items[a],D.Items[b]
            if section~="Fish" and x.required~=y.required then return (x.required or 0)<(y.required or 0) end
            if x.name~=y.name then return x.name<y.name end
            return a<b
        end)
        collections[section]=ids
        return ids
    end
    local function priceText(value)
        if value==nil then return "No price" end
        local amount=math.ceil(math.abs(value))
        local gold=math.floor(amount/10000)
        local silver=math.floor(amount/100)%100
        local copper=amount%100
        local parts={}
        if gold>0 then parts[#parts+1]=gold.."g" end
        if silver>0 then parts[#parts+1]=silver.."s" end
        if copper>0 or amount==0 then parts[#parts+1]=copper.."c" end
        return (value<0 and "-" or "")..table.concat(parts," ")
    end
    function A.CardCoinText(price) return GetCoinTextureString and GetCoinTextureString(price) or priceText(price) end
    local readyCheck="|TInterface\\RaidFrame\\ReadyCheck-Ready:15:15|t"
    function A.DrawCrate(id)
        if id==248549 then
            heading(A.L("Waylaid crate"))
            guideLine(A.L("Use the crate to read its label and reveal the supplies it needs."))
            return
        end
        if not D.CrateBundles[id] then return end
        local options=A.CrateOptions(id)
        local estimate=A.CrateEstimate(id,options)
        heading(A.L("Waylaid crate  •  ")..(estimate.owned>0 and (A.L("Owned ×")..estimate.owned) or A.L("Buy one crate")))
        guideLine(A.L("AH crate  ")..priceText(estimate.crate)..A.L("  +  cheapest full bundle  ")..priceText(estimate.materials)..A.L("  •  Total spend  ")..priceText(estimate.spend))
        if estimate.favor then
            local payout=estimate.cash and (" + "..priceText(estimate.cash)) or " (player-reported, silver unverified)"
            guideLine(A.L("Turn-in  •  ")..estimate.favor..A.L(" Merchant's Favor")..payout)
            if estimate.cash then guideLine(A.L("After turn-in silver  •  ")..priceText(estimate.net)..A.L(" per Favor")) end
        else guideLine(A.L("Turn-in amount unverified.")) end
        if options[1] and options[1].missing==0 then
            local ready=options[1]
            guideLine(readyCheck.."  "..ready.need.." × "..A.Name("item",ready.item).."  •  "..ready.bags..A.L(" in bags, ")..ready.bank..A.L(" in last recorded bank"))
        end
        heading(A.L("Choose one bundle  •  ")..A.PriceProvider())
        guideLine(A.L("To fill prices the materials you still need. Bank counts are from your last visit."))
        local widths={.32,.09,.09,.10,.10,.15,.15}
        A.TableColumns(row(ui.detail," ",nil,nil,nil,0,26),{"Material","Need","Bags","Bank","Buy","Unit price","To fill"},widths)
        for _,o in ipairs(options) do
            local item=o.item
            local r=row(ui.detail," ",function() A.Open("item",item) end,"item",item,0,29)
            A.TableColumns(r,{A.Label("item",item),o.need,o.bags,o.bank,o.missing,priceText(o.unit),o.missing==0 and readyCheck or priceText(o.cost)},widths)
        end
    end
    local function drawGuide(section)
        local function guideText(content) guideLine(content,42) end
        if section=="Camping" then
            heading(A.L("Set up a camp"))
            guideText("Around level 5, take The Great Outdoors and sit at the fire. Learn Cooking, then get Simple Wood and Flint and Tinder for a basic campfire.")
            guideText("Your profession trainer handles Camping 101. Basic, Journeyman and Expert campfires support 3, 5 and 10 features respectively.")
            local widths={.20,.10,.29,.41}
            A.TableColumns(row(ui.detail," ",nil,nil,nil,0,26),{"Profession","Tier","Feature","Blueprint source"},widths)
            for _,e in ipairs(D.CampBlueprints) do
                local id=e[1]
                local r=row(ui.detail," ",function()
                    if D.Recipes[id] then A.Open("recipe",id) elseif SetItemRef then SetItemRef("spell:"..id,e[4],"LeftButton") end
                end,nil,nil,0,28)
                A.TableColumns(r,{e[2],e[3],e[4],e[5]},widths)
            end
        elseif section=="Legacy" then
            heading(A.L("Legacy points"))
            guideText("Earn points across your account. Each character spends up to 16 points on its own perks and can reset them at a class trainer.")
            heading(A.L("Earn a point"))
            for _,line in ipairs({"Classes  •  Reach levels 25, 45 and 60 for the first time on each class.",
                "Crafting  •  Reach skill 150, 225 and 300 in Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking or Tailoring.",
                "PvP  •  Reach ranks 3, 7, 10, 13 and 14. Battleground reputation milestones also award points.",
                "Adventure  •  Dungeon sets, raid encounters and Explore Azeroth have their own challenges."}) do guideText(line) end
            heading(A.L("Perks for collectors"))
            guideText("Performance Bonus can double Merchant's Favor from a crate turn-in. Luremaster can add a fish when you use a lure.")
            heading(A.L("Account rewards"))
            for _,line in ipairs({"15 points  •  Replica Ironforge Air Rifle","25 points  •  Spectral Bear Cub","40 points  •  Spectral Bear Tabard","55 points  •  Spectral Bear Mount"}) do guideText(line) end
        elseif section=="Skyborne" then
            heading(A.L("Skyborne"))
            guideText("Skyborne unlock with the Skyborne Heroic Pack or higher. Choose either faction at character creation.")
            guideText("Both factions can play Warrior, Hunter, Rogue and Druid. Alliance adds Mage and Horde adds Shaman.")
            heading(A.L("Racial abilities"))
            for _,v in ipairs({{"Both",1259416,"Walk on Air"},{"Both",1259710,"Wind Blessed"},{"Both",1259707,"Elemental Insight"},{"Horde",1259686,"Skysight"},{"Alliance",1259705,"Read Leyline"}}) do
                guideText(v[1].."  •  "..inlineGuideLink({kind="spell",id=v[2],label=v[3]}))
            end
            heading(A.L("Galestriders"))
            for _,v in ipairs({{40,269681,269683,274930},{60,269671,269678,274933}}) do
                local links={}
                for i=2,4 do links[#links+1]=inlineGuideLink({kind="item",id=v[i]}) end
                guideText("Level "..v[1].."  •  "..table.concat(links,"  •  "))
            end
        else
            heading(A.L("Cozy Sleeping Bag  •  Level 14"))
            guideText("Stepping Stones rewards "..inlineGuideLink({kind="item",id=221498})..", a 12-slot storage bag. Finish the chain for "..inlineGuideLink({kind="item",id=211527}).." and its rest bonus.")
            guideText("Rest in the bag for three minutes to build a 3% experience bonus lasting two hours.")
            local horde=UnitFactionGroup and UnitFactionGroup("player")=="Horde"
            guideText(horde and "Start at the burnt tower south of Camp Taurajo (46, 74), then visit the wrecked cart at Alexston Farmstead in Westfall (37, 50)." or "Start at the wrecked cart at Alexston Farmstead in Westfall (37, 50), then visit the burnt tower south of Camp Taurajo in the Barrens (46, 74).")
            for _,v in ipairs({{79192,"Stonetalon • Take the trail at 50.9, 52.3 to the camp. Open Pocket Litter at 40.6, 52.4."},
                {80001,"Optional • Use wood and tinder at the abandoned campfire."},
                {79980,"Stonetalon • Jump across to the mound of dirt at 39.6, 49.8."},
                {79974,"Loch Modan • At the dam (49.4, 12.9), drop onto the carved heads facing the Wetlands for the eagle figurine."},
                {79975,"Hillsbrad • Climb the cart at Thoradin’s Wall (87.3, 49.6). Find the hanging messenger bag beyond the room."},
                {79976,"Open the rolled-up satchel beneath the messenger bag to collect your sleeping bag."}}) do
                guideText(inlineGuideLink({kind="quest",id=v[1]}).."  •  "..v[2])
            end
        end
    end
    local pickingColumns={}
    function A.ToggleColumnPicker(key)
        pickingColumns[key]=not pickingColumns[key]
        render()
    end
    local function tableButton(host,index,label,x,width,callback,active)
        host.controls=host.controls or {}
        local b=host.controls[index] or button(host,"",0,0,width,callback)
        host.controls[index]=b
        resetControl(b)
        b:ClearAllPoints()
        b:SetPoint("LEFT",host,"LEFT",x,0)
        b:SetSize(width-3,25)
        b.caption:SetWidth(width-9)
        b:SetText(A.L(label))
        b:SetScript("OnClick",callback)
        tabStyle(b,active)
        b:Show()
    end

    local function browseFish(area)
        A.CaptureNavigationScroll()
        state.tab="Specials";state.specialSection="Fish";state.entity=nil;state.questTrace=nil;state.openFish=nil;state.fishArea=area
        state.relation="All";state.edgePage=1
        ui.detailScroll:SetVerticalScroll(0);render()
    end
    function A.FishWaterRow(panel,area,zone,place,map,open)
        local r=row(panel,"|cff71d5ff"..zone.."|r"..(place and ("  •  "..place) or ""),function() browseFish(area) end,nil,nil,0,30)
        if map and open then
            tableButton(r,1,"Map",r:GetWidth()-62,58,function() open(map) end)
            r.text:SetWidth(r:GetWidth()-90)
        end
    end
    local function fishOverview(id,waters)
        local uses,quests={},{}
        local seen={}
        local function addRecipe(spell)
            if seen[spell] then return end
            local recipe=D.Recipes[spell]
            if not recipe then return end
            seen[spell]=true
            uses[#uses+1]=(recipe.profession or "Crafting").."  •  "..inlineGuideLink({kind="recipe",id=spell})..
                (recipe.skill and ("  •  Skill "..recipe.skill) or "")
        end
        for _,spell in ipairs(D.FishCooking[id] or {}) do addRecipe(spell) end
        for _,n in ipairs(A.EdgesFor("item",id) or {}) do
            local ft,fi,tt,ti,kind=A.Edge(n)
            if ft=="item" and fi==id then
                if kind=="Reagent" and tt=="recipe" then addRecipe(ti)
                elseif kind=="QuestItem" and tt=="quest" then
                    local quantity
                    for _,objective in ipairs((D.Quests[ti] or {}).objectives or {}) do
                        local count,target=objective:match("^Deliver (%d+) (.+)")
                        local name=A.Name("item",id)
                        if target and target:sub(1,#name)==name and target:sub(#name+1,#name+1):match("[%s%p]") then quantity=count;break end
                    end
                    quests[#quests+1]=(quantity and ("Turn in "..quantity.." for ") or "Quest item for ")..inlineGuideLink({kind="quest",id=ti})
                end
            end
        end
        heading(A.L("Where to fish"))
        if #waters==0 then guideLine(A.L("Catch location unverified.")) else
        if D.FishNotes[id] then guideLine(D.FishNotes[id]) end
        local names={}
        for i=1,math.min(#waters,7) do
            local area,place,zone=unpack(waters[i],1,3)
            names[#names+1]="|cff71d5ff|Hfisharea:"..area.."|h["..zone.."]|h|r"..(place and (" ("..place..")") or "")
        end
        local line=guideLine(table.concat(names,"   •   ")..(#waters>7 and ("   |cff71d5ff|Hfishwaters:0|h[+"..(#waters-7)..A.L(" more]|h|r")) or ""))
        line:SetScript("OnHyperlinkEnter",nil)
        line:SetScript("OnHyperlinkClick",function(_,target)
            local area=target:match("^fisharea:(%d+)$")
            if area then browseFish(tonumber(area))
            elseif target=="fishwaters:0" then
                A.CaptureNavigationScroll();state.relation="waters";state.edgePage=1
                ui.detailScroll:SetVerticalScroll(0);render()
            end
        end)
        end
        if #uses>0 or #quests>0 then
            heading(A.L("Used for"))
            table.sort(uses);table.sort(quests)
            for i=1,math.min(2,#uses) do guideLine(uses[i]) end
            for i=1,math.min(1,#quests) do guideLine(quests[i]) end
        end
    end
    function A.DrawFishPage(id)
        A.CardItemUse(id)
        local tabs={{value="Overview",label="Overview"}}
        local waters=D.FishingLocations[id] or {}
        local cooking=D.FishCooking[id] or {}
        if #waters>0 then tabs[#tabs+1]={value="waters",label="Fished in ("..#waters..")"} end
        if #cooking>0 then tabs[#tabs+1]={value="cooking",label="Cooking ("..#cooking..")"} end
        local groups=A.RelationshipTabs("item",id)
        local all
        for _,group in ipairs(groups) do
            if group.value=="All" then all={value="All",label="All relationships ("..(group.count+#waters)..")"}
            elseif group.value~="Used for" or group.count~=#cooking then tabs[#tabs+1]=group end
        end
        if all then tabs[#tabs+1]=all end
        local current=state.relation
        if current=="Summary" then current="Overview";state.relation=current end
        tabStrip(tabs,current,function(value)
            A.CaptureNavigationScroll();state.relation=value;state.edgePage=1
            ui.detailScroll:SetVerticalScroll(0);render()
        end,math.min(5,#tabs))
        if current=="Overview" then fishOverview(id,waters)
        elseif current=="waters" then A.DrawFishBody(ui.detail,id,current,state.fishArea)
        elseif current=="cooking" then A.DrawFishCooking(id,ui.detail)
        else
            if current=="All" and #waters>0 then A.DrawFishBody(ui.detail,id,"waters",state.fishArea) end
            A.DrawRelationRows("item",id)
        end
    end
    function A.BrowseHeader(key,headers,fractions,toolbar)
        ForeverDB_Config[key]=ForeverDB_Config[key] or {hidden={}}
        local prefs=ForeverDB_Config[key]
        local function redraw()
            if key=="recipesTable" then state.referencePage=1 end
            if key=="discoveriesTable" then state.edgePage=1 end
            ui.detailScroll:SetVerticalScroll(0)
            render()
        end
        if key=="recipesTable" and not prefs.sort then prefs.sort=3;prefs.desc=true end
        local visible,widths,total={},{},0
        for i in ipairs(headers) do
            if i==1 or not prefs.hidden[i] then
                visible[#visible+1]=i
                total=total+fractions[i]
            end
        end
        if toolbar then
            tableButton(toolbar,2,"Columns",toolbar:GetWidth()-106,101,function() A.ToggleColumnPicker(key) end,pickingColumns[key])
        end
        if pickingColumns[key] then
            local entries={}
            for i=2,#headers do
                entries[#entries+1]={value=i,label=(prefs.hidden[i] and "[ ] " or "[x] ")..headers[i]}
            end
            entries[#entries+1]={value="reset",label="Reset table"}
            tabStrip(entries,nil,function(i)
                if i=="reset" then prefs.hidden={};prefs.sort=nil;prefs.desc=nil
                else
                    prefs.hidden[i]=not prefs.hidden[i] or nil
                    if prefs.hidden[i] and prefs.sort==i then prefs.sort=key=="recipesTable" and 1 or nil;prefs.desc=false end
                end
                redraw()
            end,#entries)
        end
        local header=row(ui.detail,"",nil,nil,nil,0,30)
        local x=54
        for j,i in ipairs(visible) do
            local index=i
            widths[j]=fractions[i]/total
            local width=(header:GetWidth()-60)*widths[j]
            local active=prefs.sort==index
            tableButton(header,j,headers[index]..(active and (prefs.desc and " v" or " ^") or ""),x,width,function()
                prefs.desc=prefs.sort==index and not prefs.desc or false
                prefs.sort=index
                redraw()
            end,active)
            x=x+width
        end
        return {columns=visible,widths=widths,sort=prefs.sort,desc=prefs.desc}
    end
    function A.BrowseCells(layout,r,fields)
        local values={}
        for j,i in ipairs(layout.columns) do values[j]=fields[i] end
        A.TableColumns(r,values,layout.widths)
    end
    function A.BrowseSort(layout,entries,keyFor,tieName)
        if not layout.sort then return end
        local keys={}
        for _,entry in ipairs(entries) do keys[entry]=keyFor(entry,layout.sort) end
        table.sort(entries,function(a,b)
            local x,y=keys[a],keys[b]
            if x==y then
                local left=type(a)=="table" and a.id or a
                local right=type(b)=="table" and b.id or b
                if tieName then
                    local l,r=tieName(a),tieName(b)
                    if l~=r then return l<r end
                end
                return left<right
            end
            if x==nil then return false end
            if y==nil then return true end
            if layout.desc then return x>y end
            return x<y
        end)
    end
    local function auctionPriceToolbar()
        local toolbar=row(ui.detail,A.L("Prices  •  ")..A.PriceProvider()..A.L("  •  Bags + last recorded bank"),nil,nil,nil,0,32)
        local edge=toolbar:GetWidth()
        toolbar.text:SetWidth(math.max(80,edge-300))
        tableButton(toolbar,1,"Price settings",edge-218,111,A.OpenPriceSettings,false)
        return toolbar
    end
    local function drawCrateTable(ids)
        local toolbar=auctionPriceToolbar()
        local prefs=ForeverDB_Config.crateTable
        if prefs and not prefs.countInName then
            local hidden={}
            for i=3,6 do hidden[i-1]=prefs.hidden[i] end
            prefs.hidden=hidden
            if prefs.sort==2 then prefs.sort=nil;prefs.desc=nil
            elseif prefs.sort and prefs.sort>2 then prefs.sort=prefs.sort-1 end
        end
        local layout=A.BrowseHeader("crateTable",{"Crate","Materials","Total spend","Favor","Spend / Favor"},{.41,.16,.16,.11,.16},toolbar)
        ForeverDB_Config.crateTable.countInName=true
        local rows={}
        for _,id in ipairs(ids) do
            local options=A.CrateOptions(id)
            local best=options[1]
            local e=A.CrateEstimate(id,options)
            rows[#rows+1]={id=id,values={D.Items[id].name,best and best.cost,e.spend,e.favor,e.perFavor},
                labels={A.Label("item",id).." ("..e.owned..")",best and (best.missing==0 and readyCheck or priceText(best.cost)) or "Read label",
                    best and priceText(e.spend) or "—",e.reported and (e.favor.."*") or e.favor or "—",
                    e.favor and priceText(e.perFavor) or "—"}}
        end
        A.BrowseSort(layout,rows,function(entry,i) return entry.values[i] end,function(entry) return entry.values[1] end)
        for _,entry in ipairs(rows) do
            local id=entry.id
            local r=row(ui.detail," ",function() A.Open("item",id) end,"item",id,0,29)
            A.BrowseCells(layout,r,entry.labels)
        end
    end
    local function drawStorage()
        local group=state.bagGroup or "All bags"
        local tabs={}
        for _,name in ipairs({"All bags","Starter","Standard","Reagents","Class bags","Bank & storage","Sleeping bag"}) do
            tabs[#tabs+1]={label=name,value=name}
        end
        tabStrip(tabs,group,function(value)
            state.bagGroup=value
            state.openBag=nil
            ui.detailScroll:SetVerticalScroll(0)
            render()
        end,#tabs)
        if group=="Sleeping bag" then
            drawGuide("Sleeping bag")
            return
        end
        if group=="Bank & storage" then
            heading(A.L("Carried storage"))
            guideLine(A.L("Equip larger general bags for everyday loot. Use the reagent slot for materials."))
            if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumFreeSlots then
                for bag=0,(NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do
                    local capacity=C_Container.GetContainerNumSlots(bag)
                    if A.Safe(capacity) and type(capacity)=="number" and capacity>0 then
                        local free=C_Container.GetContainerNumFreeSlots(bag)
                        if A.Safe(free) and type(free)=="number" then
                            local label=bag==0 and "Backpack" or ("Bag "..bag)
                            guideLine(label.."  •  "..free..A.L(" free of ")..capacity)
                        end
                    end
                end
            end
            heading(A.L("Character bank"))
            guideLine(A.L("Visit a banker to check space and the price of your next storage upgrade. Retrieve quest turn-ins before visiting the quest giver."))
            local inventory=A.OwnedInventory and A.OwnedInventory()
            if inventory and inventory.bankSeen and date then
                guideLine(A.L("F1 inventory last recorded this bank on ")..date("%b %d at %H:%M",inventory.bankSeen)..".")
            end
            heading(A.L("Shared storage"))
            guideLine(A.L("Use the guild bank for shared supplies. Your guild rank determines which tabs you can use."))
            guideLine(A.L("Mail spare materials to a bank alt. Collect attachments before the expiry shown in the mailbox."))
            return
        end
        local bags={}
        for id,bag in pairs(D.StorageBags) do
            local kind=bag[1]
            local classBag=kind=="Soul shards" or kind=="Ammo pouch" or kind=="Quiver"
            local reagent=not classBag and kind~="Starter" and kind~="Standard"
            if group=="All bags" or group==kind or (group=="Reagents" and reagent) or
                (group=="Class bags" and classBag) then
                bags[#bags+1]={id=id,name=A.Name("item",id),kind=kind,slots=bag[2],source=bag[3],links=bag[4]}
            end
        end
        table.sort(bags,function(a,b)
            if a.slots~=b.slots then return a.slots>b.slots end
            if a.name~=b.name then return a.name<b.name end
            return a.id<b.id
        end)
        local toolbar=heading(group.."  •  "..#bags)
        local layout=A.BrowseHeader("bagsTable",{"Bag","Slots","Type","Where to get it"},{.32,.09,.16,.43},toolbar)
        local keys={"name","slots","kind","source"}
        A.BrowseSort(layout,bags,function(b,i) return b[keys[i]] end,function(b) return b.name end)
        for _,b in ipairs(bags) do
            local id=b.id
            local expanded=state.openBag==id
            local r=row(ui.detail," ",function() state.openBag=not expanded and id or nil;render() end,"item",id,0,29)
            A.BrowseCells(layout,r,{(expanded and "- " or "+ ")..A.Label("item",id),b.slots,b.kind,b.source})
            if expanded then
                local links={inlineGuideLink({kind="item",id=id})}
                for _,link in ipairs(b.links) do
                    if A.Entity(link[1],link[2]) then links[#links+1]=inlineGuideLink({kind=link[1],id=link[2]}) end
                end
                guideLine(table.concat(links,"  •  "))
                if id==221498 then
                    row(ui.detail,A.L("Open the Sleeping Bag route"),function()
                        state.bagGroup="Sleeping bag";ui.detailScroll:SetVerticalScroll(0);render()
                    end,nil,nil,0,28)
                end
            end
        end
    end
    local function drawWrits()
        local job=state.writJob or "All"
        local jobs={}
        for _,name in ipairs({"All","Alchemy","Blacksmithing","Engineering","Leatherworking","Tailoring"}) do
            jobs[#jobs+1]={label=name,value=name}
        end
        tabStrip(jobs,job,function(value)
            state.writJob=value;state.openWrit=nil
            ui.detailScroll:SetVerticalScroll(0);render()
        end,#jobs)
        local rep={Journeyman=75,Expert=125,Artisan=200}
        local rows={}
        for id,w in pairs(D.CraftsmanWrits) do
            if job=="All" or w[2]:find(job,1,true) then
                rows[#rows+1]={id=id,w=w,name=w[5],rep=rep[w[3]],recipient=w[7]~="-" and w[7] or nil,
                    zone=w[8]~="-" and w[8] or nil,estimate=A.WritEstimate(id,w[4],w[6])}
            end
        end
        table.sort(rows,function(a,b)
            if a.rep~=b.rep then return a.rep<b.rep end
            if a.name~=b.name then return a.name<b.name end
            return a.id<b.id
        end)
        heading(A.L("Craftsman's Writs  •  ")..#rows)
        local horde=UnitFactionGroup and UnitFactionGroup("player")=="Horde"
        guideLine(A.L("Use the writ to start its daily quest. Deliver the goods with the writ for a Coin Pouch and ")..(horde and A.L("Durotar Supply & Logistics") or A.L("Azeroth Commerce Authority"))..A.L(" reputation."),40)
        local toolbar=auctionPriceToolbar()
        local layout=A.BrowseHeader("writsTable",{"Requested item","Qty","Profession","Rep","Deliver to","Zone","Empty writ","Full writ"},
            {.24,.075,.12,.06,.15,.145,.105,.105},toolbar)
        A.BrowseSort(layout,rows,function(entry,i)
            local w=entry.w
            if i==1 then return entry.name elseif i==2 then return w[6] elseif i==3 then return w[2]
            elseif i==4 then return entry.rep elseif i==5 then return entry.recipient elseif i==6 then return entry.zone
            elseif i==7 then return entry.estimate.empty else return entry.estimate.full end
        end,function(entry) return entry.name end)
        for _,entry in ipairs(rows) do
            local id,w,cost=entry.id,entry.w,entry.estimate
            local expanded=state.openWrit==id
            local r=row(ui.detail," ",function() state.openWrit=not expanded and id or nil;render() end,"item",id,0,29)
            A.BrowseCells(layout,r,{(expanded and "- " or "+ ")..A.Name("item",w[4]).." ("..cost.owned..")",
                w[6]..(cost.ready and (" "..readyCheck) or ""),w[2],entry.rep,
                entry.recipient or "Unverified",entry.zone or "Unverified",priceText(cost.empty),priceText(cost.full)})
            if expanded then
                guideLine(inlineGuideLink({kind="item",id=id}).."  •  "..inlineGuideLink({kind="quest",id=w[1],label="Open daily quest"}))
                guideLine(A.L("Bring ")..w[6].." × "..inlineGuideLink({kind="item",id=w[4]}).."  •  "..cost.goodsBags..A.L(" in bags, ")..cost.goodsBank..A.L(" in last recorded bank"))
                guideLine(A.L("Empty writ").."  "..A.L(priceText(cost.empty)).."  +  "..A.L("Materials").."  "..A.L(priceText(cost.materials))
                    .."  =  "..A.L("Full writ").."  "..A.L(priceText(cost.full)))
                local recipes,seen={},{}
                for _,n in ipairs(A.EdgesFor("item",w[4]) or {}) do
                    local ft,fi,tt,ti,relation=A.Edge(n)
                    if ft=="recipe" and tt=="item" and ti==w[4] and relation=="Crafts" and not seen[fi] then
                        recipes[#recipes+1]=inlineGuideLink({kind="recipe",id=fi});seen[fi]=true
                    end
                end
                if #recipes>0 then guideLine(A.L("Craft  •  ")..table.concat(recipes," / ")) end
                if w[10]>0 then guideLine(A.L("Deliver to  •  ")..inlineGuideLink({kind=w[9],id=w[10]})..(entry.zone and "  •  "..entry.zone or "")) end
                if w[11] then guideLine(w[11]) end
                guideLine(w[3].."  •  "..entry.rep..A.L(" reputation  •  Coin Pouch"))
            end
        end
    end
    local function drawReputation()
        local guides=D.ReputationGuides
        local faction=guides[state.reputationFaction]
        if not faction then
            heading(A.L("Reputation"))
            for i,entry in ipairs(guides) do
                local r=row(ui.detail,entry[1],function()
                    state.reputationFaction=i;state.reputationGroup=nil
                    ui.detailScroll:SetVerticalScroll(0);render()
                end,nil,nil,0,34)
                A.TableColumns(r,{entry[1],entry[2]},{.46,.54})
            end
            return
        end
        heading(faction[1].."  •  "..faction[2])
        row(ui.detail,A.L("All factions"),function()
            state.reputationFaction=nil;state.reputationGroup=nil
            ui.detailScroll:SetVerticalScroll(0);render()
        end,nil,nil,0,28)
        local function linked(value)
            return (value:gsub("{(%a+):(%d+):([^}]+)}",function(kind,id,label)
                id=tonumber(id)
                if kind=="spell" or A.Entity(kind,id) then
                    return "|cff71d5ff|H"..kind..":"..id.."|h["..label.."]|h|r"
                end
                return label
            end))
        end
        heading(A.L("Getting started"))
        guideLine(linked(faction[3]))
        heading(A.L("Earning reputation"))
        guideLine(linked(faction[4]))
        heading(A.L("Rewards"))
        guideLine(linked(faction[5]))
        for i,group in ipairs(faction[7]) do
            local opened=state.reputationGroup==i
            row(ui.detail,(opened and "− " or "+ ")..A.L(group[1]).." ("..(#group[2]-1)..")",function()
                state.reputationGroup=not opened and i or nil;render()
            end,nil,nil,0,30)
            if opened then
                local headers=group[2][1]
                for n=2,#group[2] do
                    local values={}
                    for col,v in ipairs(group[2][n]) do
                        if v~="" then
                            local prefix=col>1 and headers[col]..": " or ""
                            values[#values+1]=prefix..linked(v)
                        end
                    end
                    guideLine(table.concat(values,"  •  "))
                end
            end
        end
        guideLine("Wowhead Forever  •  "..faction[6])
    end
    function A.DrawUnknownSources()
        row(ui.detail,A.L("F1 has no recorded acquisition source for these items. Availability is unknown."),nil,nil,nil,0,44)
        local filter=state.discoveryKind or "All"
        local entries={}
        for _,entry in ipairs(A.UnknownSourceItems()) do
            if filter=="All" or entry.kind==filter then
                entries[#entries+1]={id=entry.id,kind=A.L(entry.kind),level=entry.level,name=A.Name("item",entry.id)}
            end
        end
        local toolbar=heading(A.L("Unknown Sources").."  •  "..#entries)
        tableButton(toolbar,3,filter,toolbar:GetWidth()-275,160,function(anchor)
            choose(anchor,{{"All","All"},{"Equipment","Equipment"},{"Recipes","Recipes"}},function(kind)
                A.CaptureNavigationScroll()
                state.discoveryKind=kind
                state.edgePage=1
                ui.detailScroll:SetVerticalScroll(0)
                render()
            end)
        end,filter~="All")
        local layout=A.BrowseHeader("discoveriesTable",{"Item","Item level","Type"},{.64,.16,.20},toolbar)
        layout.sort=layout.sort or 1
        local keys={"name","level","kind"}
        A.BrowseSort(layout,entries,function(entry,column) return entry[keys[column]] end,function(entry) return entry.name end)
        local size=30
        local first=math.min(state.edgePage or 1,math.max(1,math.floor((#entries-1)/size)*size+1))
        state.edgePage=first
        if #entries==0 then row(ui.detail,A.L("No matches. Try another name, ID, or type.")) end
        for i=first,math.min(first+size-1,#entries) do
            local entry=entries[i]
            local id=entry.id
            local r=row(ui.detail," ",function() A.Open("item",id) end,"item",id,0,29)
            A.BrowseCells(layout,r,{A.Label("item",id),entry.level>0 and entry.level or "—",entry.kind})
        end
        A.CardPager(#entries,size)
    end
    function A.DrawSpecials()
        local section=state.specialSection or "Fish"
        if section=="Sleeping bag" then section="Bags & Storage";state.specialSection=section;state.bagGroup="Sleeping bag" end
        local sections={{value="Fish",label="Fish"},{value="Books",label="Books"},{value="Crates",label="Waylaid crates"},{value="Writs",label="Craftsman's Writs"}}
        for _,name in ipairs({"Camping","Legacy","Skyborne","Bags & Storage","Reputation","Discoveries"}) do sections[#sections+1]={value=name,label=name} end
        tabStrip(sections,section,function(value)
            A.CaptureNavigationScroll()
            state.specialSection=value
            if value=="Discoveries" then state.edgePage=1 end
            ui.detailScroll:SetVerticalScroll(0)
            render()
        end,#sections)
        if section=="Discoveries" then A.DrawUnknownSources();return end
        if section=="Reputation" then drawReputation();return end
        if section=="Writs" then drawWrits();return end
        if section=="Bags & Storage" then drawStorage();return end
        if section~="Fish" and section~="Books" and section~="Crates" then drawGuide(section);return end
        if section=="Books" then A.DrawBookCollection();return end
        local fish=section=="Fish"
        local ids=collectionIds(section)
        if not fish then
            heading(A.L("Waylaid crates  •  ")..#ids);drawCrateTable(ids)
            return
        end
        local zones,ordered={},{}
        for _,id in ipairs(ids) do
            local matches=not state.fishArea
            for _,spot in ipairs(D.FishingLocations[id] or {}) do
                zones[spot[1]]=spot[3]
                if spot[1]==state.fishArea then matches=true end
            end
            if matches then ordered[#ordered+1]=id end
        end
        local toolbar=heading(A.L("Fish  •  ")..#ordered)
        tableButton(toolbar,3,zones[state.fishArea] or "All zones",toolbar:GetWidth()-300,190,function(anchor)
            local options={}
            for area,name in pairs(zones) do options[#options+1]={area,name} end
            table.sort(options,function(a,b) return a[2]<b[2] end)
            table.insert(options,1,{0,"All zones"})
            choose(anchor,options,function(area)
                A.CaptureNavigationScroll();state.fishArea=area~=0 and area or nil;state.openFish=nil
                ui.detailScroll:SetVerticalScroll(0);render()
            end)
        end,state.fishArea~=nil)
        local layout=A.BrowseHeader("fishTable",{"Fish","Fished in","Used in Cooking"},{.31,.43,.26},toolbar)
        A.BrowseSort(layout,ordered,function(id,column)
            if column==1 then return A.Name("item",id) end
            if column==2 then
                local zones=D.FishingLocations[id]
                return zones and zones[1][3]
            end
            local recipes=D.FishCooking[id]
            return recipes and A.Name("recipe",recipes[1])
        end)
        for _,id in ipairs(ordered) do
            local r=row(ui.detail," ",function() A.OpenFishPage(id) end,"item",id,0,29)
            tableButton(r,1,state.openFish==id and "-" or "+",0,24,function() state.openFish=state.openFish~=id and id or nil;render() end)
            r.iconBorder:ClearAllPoints();r.iconBorder:SetPoint("LEFT",26,0)
            local fields={A.Label("item",id)}
            local zones=D.FishingLocations[id]
            fields[2]=zones and (zones[1][3]..(#zones>1 and ("  +"..(#zones-1)) or "")) or "Catch location unverified"
            if state.fishArea then
                for _,spot in ipairs(zones or {}) do if spot[1]==state.fishArea then fields[2]=spot[3];break end end
            end
            local recipes=D.FishCooking[id]
            fields[3]=recipes and (A.Name("recipe",recipes[1])..(#recipes>1 and ("  +"..(#recipes-1)) or "")) or "—"
            A.BrowseCells(layout,r,fields)
            if state.openFish==id then A.DrawFishBody(ui.detail,id,nil,state.fishArea) end
        end
    end
end
local function bisGuide()
    local byClass={}
    for _,g in ipairs(A.Guides) do byClass[g.class]=byClass[g.class] or {};table.insert(byClass[g.class],g) end
    local classToken=UnitClass and select(2,UnitClass("player"))
    local classData=classToken and D.TalentGuides and D.TalentGuides[classToken]
    state.bisClass=state.bisClass or (classData and classData.name) or "Warrior"
    local specs=byClass[state.bisClass] or {};local selected
    for _,g in ipairs(specs) do if g.spec==state.bisSpec then selected=g end end
    if not selected then selected=specs[1];state.bisSpec=selected and selected.spec end
    if not selected then return end
    state.guideSection=state.guideSection or "BiS"
    local guide
    for _,g in ipairs((D.ClassBible or {})[selected.class] or {}) do
        local spec=g.spec
        if spec=="Feral" then spec=g.role=="Tank" and "Feral Bear" or "Feral Cat" end
        if spec==selected.spec then guide=g end
    end
    local token
    for k,c in pairs(D.TalentGuides or {}) do if c.name==selected.class then token=k end end
    local talentSpec=selected.spec
    if talentSpec=="Feral Cat" or talentSpec=="Feral Bear" then talentSpec="Feral Combat" end
    local buildOptions={};local labels={}
    local choices=(D.ArticleBuilds or {})[selected.class.."/"..selected.spec] or {}
    local nodes=(D.ArticleNodes or {})[selected.class] or {}
    for i,t in ipairs(choices) do
        local key="g:"..i;local caption=t.name
        buildOptions[#buildOptions+1]={key,caption};labels[key]=caption
    end
    if not labels[state.guideChoice] then state.guideChoice=buildOptions[1] and buildOptions[1][1] end
    local specOptions={};for _,g in ipairs(specs) do specOptions[#specOptions+1]=g.spec end
    local sections={{value="BiS",label="BiS Gear"},{value="Talents",label="Talents & Builds"},{value="Enchants",label="Enchants & Consumes"},{value="Guide",label="General Guide"}}
    local selectors={
        {state.bisClass,sorted(byClass),function(v) state.bisClass=v;state.bisSpec=nil;state.guideChoice=nil end},
        {state.bisSpec,specOptions,function(v) state.bisSpec=v;state.guideChoice=nil end},
    }
    local panel=ui.bisHeader:IsShown() and ui.bisHeader or ui.detail
    local function drawSelectors(panel,selectors)
        local bar=row(panel,"",nil,nil,nil,0,30);bar.controls=bar.controls or {}
        local width=panel:GetWidth()/#selectors
        for i,entry in ipairs(selectors) do
            local control=bar.controls[i]
            if not control then control=button(bar,"",0,0,width-3,function() end);bar.controls[i]=control end
            resetControl(control)
            control:ClearAllPoints();control:SetPoint("TOPLEFT",(i-1)*width,0);control:SetSize(width-3,30);control.caption:SetWidth(width-20)
            control:SetText(A.L(entry[1].."  v"));tabStyle(control,false)
            control:SetScript("OnClick",function(self) choose(self,entry[2],function(value) entry[3](value);ui.detailScroll:SetVerticalScroll(0);render() end) end)
            control:Show()
        end
    end
    drawSelectors(panel,selectors)
    tabStrip(sections,state.guideSection,function(v) state.guideSection=v;ui.journalRailScroll:SetVerticalScroll(0);ui.detailScroll:SetVerticalScroll(0);render() end,4,panel)
    local function selectTopic(key,names)
        local found=false
        for _,name in ipairs(names) do if name==state[key] then found=true;break end end
        if not found then state[key]=names[1] end
        for _,name in ipairs(names) do
            local active=name==state[key]
            local r=row(ui.journalRail,active and ("|cffffd100"..name.."|r") or name,function()
                state[key]=name;ui.detailScroll:SetVerticalScroll(0);render()
            end,nil,nil,0,28)
            if active then r.accent:SetColorTexture(unpack(Style.Bullet)) end
        end
        return state[key]
    end
    if state.guideSection=="BiS" then
        heading(selected.class.." • "..selected.spec)
        tabStrip({{value="guide",label="WH BiS"},{value="calc",label="Automated in-game discovery calculation"}},state.gearListMode or "guide",function(v)
            state.gearListMode=v;ui.detailScroll:SetVerticalScroll(0);render()
        end,2)
        text(A.L("BiS is relative. Chance-based effects (procs) and tier set bonuses can change which item is best for you."),36)
        if state.gearListMode=="calc" then
            local choices={}
            for name,profile in pairs(D.StatProfiles or {}) do
                if profile.class==selected.class:upper() and profile.spec==selected.spec and D.ProbeLists[name] then choices[#choices+1]=name end
            end
            table.sort(choices)
            if #choices==0 then text("No calculated profile for this specialization.",32);return end
            local profile=state.gearCalcProfile
            if not D.StatProfiles[profile] or D.StatProfiles[profile].class~=selected.class:upper() or D.StatProfiles[profile].spec~=selected.spec then profile=choices[1] end
            local model=state.gearCalcHit or "all hit usable"
            drawSelectors(ui.detail,{{profile,choices,function(v) state.gearCalcProfile=v end},{model,{"all hit usable","already capped"},function(v) state.gearCalcHit=v end}})
            local ranks=A.ProbeRankings(profile,model)
            local names={}
            for _,slot in ipairs(A.ProbeSlotOrder) do if ranks[slot] then names[#names+1]=slot end end
            local slot=selectTopic("calculatedSlot",names)
            for i=1,#(ranks[slot] or {}),2 do
                local id=ranks[slot][i]
                row(ui.detail,string.format("#%d  %s  •  %.1f points",(i+1)/2,A.Label("item",id),ranks[slot][i+1]),function() A.OpenLookup("item",id) end,"item",id)
            end
            return
        end
        local options=D.SpecGear[selected.class.."/"..selected.spec] or {}
        local tiers={}
        for _,group in ipairs(D.JournalTiers or {}) do
            for _,id in ipairs(group[2]) do
                local item=D.Items[id]
                local slot=item and A.ProbeSlots[item.slot]
                if slot and D.TierOwner[id]==selected.class:upper() then
                    tiers[slot]=tiers[slot] or {}
                    table.insert(tiers[slot],{id=id,set=group[1]})
                end
            end
        end
        local widths= {.32,.18,.17,.33}
        local function columns(values)
            A.TableColumns(row(ui.detail," ",nil,nil,nil,0,26),values,widths)
        end
        local labels={Drops="Drop",Sells="Vendor",Rewards="Quest",Crafts="Craft",Contains="Container"}
        local function itemRow(id,key,tier,option)
            local open=state.openBisRow==key
            local written=option and option[5]
            if written=="" or written=="-" then written=nil end
            local sources={}
            for _,edge in ipairs(A.EdgesFor("item",id) or {}) do
                local kind,source,target,item,rel=A.Edge(edge)
                if target=="item" and item==id and labels[rel] then
                    sources[#sources+1]={kind=kind,id=source,label=labels[rel]}
                    if not open and (written or #sources==1) then break end
                end
            end
            local function location(v)
                local npc=v.kind=="npc" and D.NPCs[v.id]
                return npc and npc.zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(npc.zone)
            end
            local first=sources[1]
            local short=written
            if not short and first then
                local zone=location(first)
                short=first.label.." • "..A.Name(first.kind,first.id)..(zone and " • "..zone or "")
            end
            local r=row(ui.detail,A.Label("item",id),function()
                state.openBisRow=not open and key or nil;render()
            end,"item",id,0,30)
            local item=(open and "− " or "+ ")..A.Label("item",id)
            local guidePick=option and option[2] or "—"
            A.TableColumns(r,{item,guidePick,tier or "—",short or "Unrecorded"},widths)
            if not open then return end
            guideLine(inlineGuideLink({kind="item",id=id})..(tier and ("  •  "..tier) or ""))
            if option then
                local condition=option[6]
                guideLine(guidePick..(condition and condition~="" and ("  •  "..condition) or "")..(written and ("  •  "..written) or ""))
            end
            for n=1,math.min(6,#sources) do
                local v=sources[n]
                local zone=location(v)
                guideLine(v.label.."  •  "..inlineGuideLink({kind=v.kind,id=v.id})..(zone and ("  •  "..zone) or ""))
            end
            if #sources>6 then guideLine((#sources-6)..A.L(" more sources on the item page.")) end
        end
        local function tierNames(slot)
            local names={}
            for _,piece in ipairs(tiers[slot] or {}) do names[piece.id]=piece.set end
            return names
        end
        local slots={}
        for _,option in ipairs(options) do slots[option[1]]=true end
        local ordered,byGuide={},{}
        local guideArmor={Head="Head Armor",Shoulder="Shoulder Armor",Chest="Chest Armor",Hands="Hand Armor",
            Wrist="Wrist Armor",Waist="Waist Armor",Legs="Leg Armor",Feet="Feet Armor",Back="Back Armor"}
        for _,option in ipairs(options) do
            if slots[option[1]] then
                ordered[#ordered+1]=option[1]
                slots[option[1]]=false
            end
        end
        for _,slot in ipairs(A.ProbeSlotOrder) do
            if tiers[slot] then
                local label=guideArmor[slot] or slot
                byGuide[label]=slot

            end
        end
        if slots[state.bisSlot]==nil then state.bisSlot=ordered[1] end
        for _,slot in ipairs(ordered) do
            local r=row(ui.journalRail,slot,function()
                state.bisSlot=slot;ui.detailScroll:SetVerticalScroll(0);render()
            end,nil,nil,0,28)
            local accent
            if slot=="Reals vendor" then
                accent=Style.Gold
                r:SetBackdropColor(unpack(Style.BadgeBg))
                r:SetBackdropBorderColor(unpack(Style.BadgeBorder))
            elseif slot:match("^Guide loadout") or slot=="Guide table" then
                accent=Style.Cyan
                r:SetBackdropColor(unpack(Style.ButtonHoverBg))
                r:SetBackdropBorderColor(unpack(Style.TabActiveBorder))
            end
            if accent then
                r.accent:SetColorTexture(unpack(accent))
                r.text:SetTextColor(unpack(accent))
            end
            if state.bisSlot==slot then
                r:SetBackdropColor(unpack(Style.RowSelected))
                r:SetBackdropBorderColor(unpack(Style.RowSelectedBorder))
                r.text:SetTextColor(unpack(Style.Title))
            end
        end
        if state.bisSlot then heading(state.bisSlot) end
        columns({"Item","Guide pick","Tier / set","Source"})
        local slot=byGuide[state.bisSlot]
        local sets=tierNames(slot)
        local prefix=selected.class.."/"..selected.spec.."/"..tostring(state.bisSlot).."/"
        for i,option in ipairs(options) do
            if option[1]==state.bisSlot then
                itemRow(option[3],prefix..i,sets[option[3]],option)
            end
        end
        if #options==0 then text(A.L("The saved Forever guide has no published item choices for this specialization yet."),42) end
    elseif state.guideSection=="Enchants" then
        local picks=(D.CapConsumables or {})[selected.class.."/"..selected.spec]
        if not picks then text(A.L("Guide capture pending."),32)
        elseif #picks==0 then text(A.L("No level 60 recommendations confirmed for this spec yet."),32) end
        local topics,groups={},{}
        for _,pick in ipairs(picks or {}) do
            if not groups[pick[2]] then groups[pick[2]]={};topics[#topics+1]=pick[2] end
            table.insert(groups[pick[2]],pick)
        end
        local topic=selectTopic("consumeTopic",topics)
        if not topic then return end
        heading(selected.class.." • "..selected.spec.." • "..topic)
        local lastBand
        for _,pick in ipairs(groups[topic]) do
            if lastBand~=pick[1] then
                heading(pick[1]:match("^%d") and (A.L("Level ")..pick[1]) or pick[1])
                lastBand=pick[1]
            end
            local content=pick[3]
            local cursor=1
            for i=4,#pick do
                local ref=pick[i]
                local first,last=content:find(ref[3],cursor,true)
                if first then
                    local link=inlineGuideLink({kind=ref[1],id=ref[2],label=ref[3]})
                    content=content:sub(1,first-1)..link..content:sub(last+1)
                    cursor=first+#link
                end
            end
            guideLine(content)
        end
    elseif state.guideSection=="Guide" then
        local unlocks=(D.ClassQuestUnlocks and D.ClassQuestUnlocks[token]) or (guide and guide.unlocks) or (D.TalentGuides[token] and D.TalentGuides[token].quests) or {}
        local groups=(D.OverviewSpells or {})[selected.class.."/"..selected.spec] or {}
        local topics={}
        if guide and guide.stats and guide.stats~="" then topics[#topics+1]="Stats" end
        if guide and #(guide.rotation or {})>0 then topics[#topics+1]="Rotation" end
        for _,group in ipairs(groups) do if #group[2]>0 then topics[#topics+1]=group[1] end end
        if #unlocks>0 then topics[#topics+1]="Class quests & unlocks" end
        local topic=selectTopic("guideTopic",topics)
        if not topic then text(A.L("Detailed guide coming soon."),28);return end
        heading(selected.class.." • "..selected.spec.." • "..topic)
        if topic=="Stats" then guideLine(guide.stats);return end
        if topic=="Rotation" then
            for _,step in ipairs(guide.rotation) do
                local content=type(step)=="table" and (step.text or "") or step
                if type(step)=="table" then
                    for _,ref in ipairs(step.refs or {}) do
                        local name=ref.label or ""
                        local first,last=content:find(name,1,true)
                        if name~="" and first then content=content:sub(1,first-1)..inlineGuideLink(ref)..content:sub(last+1) end
                    end
                end
                guideLine(content)
            end
        end
        if topic~="Class quests & unlocks" then
            for _,group in ipairs(groups) do
                if group[1]==topic then
                    for _,ref in ipairs(group[2]) do guideLine(inlineGuideLink(ref)) end
                end
            end
            return
        end
        for _,q in ipairs(unlocks) do
            local caption=q.spellID and inlineGuideLink({kind="spell",id=q.spellID,label=q.name}) or (q.name or "Unlock")
            caption=caption.." • Level "..tostring(q.level or "?")
            if q.raceIDs then caption=caption.." • Race-specific chain" end
            if q.questID then caption=caption.." • "..inlineGuideLink({kind="quest",id=q.questID}) end
            if q.npcID then caption=caption.." • "..inlineGuideLink({kind="npc",id=q.npcID}) end
            guideLine(caption)
        end

    else
        local token
        for k,c in pairs(D.TalentGuides or {}) do if c.name==selected.class then token=k end end
        local spec=selected.spec
        if spec=="Feral Cat" or spec=="Feral Bear" then spec="Feral Combat" end
        local desired=state.guideSection=="Trainer / quests" and "__quests" or spec
        if state.talentClass~=token or state.talentSpec~=desired then state.talentBuild=nil end
        state.talentClass=token;state.talentSpec=desired
        if state.guideSection=="Talents" and state.guideChoice then
            local typ,index=state.guideChoice:match("^(%a):(%d+)$");index=tonumber(index)
            if typ=="g" then
                local t=choices[index]
                if t then
                    local choices={}
                    for _,option in ipairs(buildOptions) do
                        choices[#choices+1]={value=option[1],label=option[2]}
                    end
                    tabStrip(choices,state.guideChoice,function(value)
                        state.guideChoice=value;ui.detailScroll:SetVerticalScroll(0);render()
                    end,math.min(4,#choices))
                    drawArticleTalentBuild(D.TalentGuides[token],nodes,t)
                end
                return
            end
            state.talentBuild=index
        end
        text(A.L("No imported talent build available for this specialization yet."),36)
    end
end
local function guideDetail(g)
    heading(g.class.." • "..g.spec)
    text(g.role.."  |  "..g.status,32)
    heading(A.L("Short guide")); text(g.overview,80)
    heading(A.L("Stat priorities")); text(g.stats,95)
    heading(A.L("Potential talents")); text(g.talents,110)
    heading(A.L("BiS — coming later"))
    text(A.L("Gear lists will be published when level 60 dungeon loot is confirmed and the builds have been simulated. This draft does not rank items as best in slot."),80)
    heading(A.L("Read the current Forever sources"))
    row(ui.detail,A.L("Copy Icy Veins Forever guide link"),function() copyText(g.url) end)
    row(ui.detail,A.L("Copy Wowhead Forever class guides link"),function() copyText("https://www.wowhead.com/forever/guides/classes/"..string.lower(g.class)) end)
    row(ui.detail,A.L("Copy Forever talent calculator link"),function() copyText("https://www.wowhead.com/forever/talent-calc/"..string.lower(g.class)) end)
    text(A.L("Provisional notes are starting points, not simulated stat weights or a final talent allocation. Review date: 9 November 2026."),65)
end
local function journalQuest(id,indent,trail)
    indent=indent or 0;trail=trail or {}
    if trail[id] or indent>108 then return end
    local path={};for k,v in pairs(trail) do path[k]=v end;path[id]=true
    local key="journal:"..tostring(state.journal or "profession")..":"..id
    local q=D.Quests[id]
    local faction=q and q.faction or "Unknown"
    local restriction=A.QuestClassLabel(q)
    if faction=="Both" then faction="Both factions" end
    local color=faction=="Alliance" and "|cff80baff" or faction=="Horde" and "|cffff8585" or "|cffbbbbbb"
    local r=row(ui.detail,(state.expanded[key] and "[-] " or "[+] ")..A.Name("quest",id).."  "..color..faction.."|r"..(restriction and (" • "..restriction) or "")..(A.QuestDone(id) and "  |cff72e6a0Done|r" or ""),function()
        state.expanded[key]=not state.expanded[key];render()
    end,"quest",id,indent,30)
    favoriteButton(r,"quest",id)
    if not state.expanded[key] then return end
    row(ui.detail,A.L("Trace chain • F1 Quest"),function() A.TraceQuest(id) end,nil,nil,indent+18,28)
    A.DrawQuestTip(id)
    row(ui.detail,(A.QuestDone(id) and "|cff72e6a0Completed|r" or A.L("Not completed"))..(q and q.level and (A.L(" • Quest level ")..q.level) or "")..(q and q.required and q.required>0 and (A.L(" • Requires level ")..q.required) or ""),nil,nil,nil,indent+18,26)
    for _,objective in ipairs(q and q.objectives or {}) do row(ui.detail,objective,nil,nil,nil,indent+18,48) end
    questRoleCards(id,indent+18)
    for _,group in ipairs({{"allPrerequisites","Requires all:"},{"anyPrerequisites","Requires one:"}}) do
        local prerequisites=q and q[group[1]] or {}
        if #prerequisites>0 then row(ui.detail,group[2],nil,nil,nil,indent+18,26) end
        for _,qid in ipairs(prerequisites) do journalQuest(qid,indent+18,path) end
    end
end
-- Gear Journal quests: compact table plus a focus view (chain rail + selected step).
-- Missing data stays unresolved; nothing here implies a quest is available.
local QuestColor={done="|cff72e6a0",active="|cff69cfff",restricted="|cffff7070",reason="|cffff8888",open="|cff9aa6b8",muted="|cffa3a3a8"}
local function fitRow(panel,r,minH,pad)
    -- Grow or shrink the last row to its wrapped text; keep the fixed height if the API is unavailable.
    local h=r.text.GetStringHeight and r.text:GetStringHeight()
    if type(h)~="number" or h<=0 then return r end
    local want=math.max(minH,math.ceil(h)+(pad or 14))
    local current=r:GetHeight() or want
    if want~=current then r:SetHeight(want);panel.y=panel.y+(want-current);panel:SetHeight(math.max(1,panel.y)) end
    return r
end
function A.DrawTipRow(body,title)
    local r=text(body,80)
    r.text:SetFontObject(TipFont);r.text:SetSpacing(3)
    r.text:ClearAllPoints();r.text:SetPoint("TOPLEFT",16,-40);r.text:SetWidth(r:GetWidth()-32)
    r.text:SetTextColor(1,.96,.85,1)
    if not r.tipTitle then
        r.tipTitle=label(r,"",15,-10,210,HeadingFont)
    end
    r.tipTitle:SetText("|TInterface\\Icons\\INV_Misc_Note_01:18:18|t  |cffffd376"..title.."|r")
    r.tipTitle:Show()
    r:SetBackdropColor(.15,.111,.061,1);r:SetBackdropBorderColor(.88,.64,.29,1)
    r.accent:SetColorTexture(.99,.73,.30,1);r.accent:Show()
    return fitRow(ui.detail,r,76,55)
end
function A.DrawQuestTip(id)
    local tip=D.QuestTips and D.QuestTips[id]
    if tip then
        -- Break at sentence boundaries, preserving decimal coordinates and the shared chat text.
        local body,links=A.LinkedTip(id,tip)
        body=tip:find("\n",1,true) and body or body:gsub("([.!?]) +(%u)","%1\n%2")
        local r=A.DrawTipRow(body,A.L("Quest tip"))
        if #links>0 then
            r:SetHyperlinksEnabled(true)
            local function point(target)
                return links[tonumber(target:match("^f1tip:(%d+)$"))]
            end
            r:SetScript("OnHyperlinkEnter",function(self,target)
                local p=point(target)
                if p then
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetText(A.L("Pin").." "..p[6].."  "..p[2]);GameTooltip:AddLine(A.L(p[7]));GameTooltip:Show()
                end
            end)
            r:SetScript("OnHyperlinkLeave",function() GameTooltip:Hide() end)
            r:SetScript("OnHyperlinkClick",function(_,target,_,mouse)
                local p=point(target)
                if p and mouse=="LeftButton" then A.Pin(p[3],p[4],p[5]) end
            end)
        end
        return r
    end
end
local function questSideText(side)
    local icon=side=="Alliance" and "|TInterface\\TargetingFrame\\UI-PVP-Alliance:14:14:0:0|t " or side=="Horde" and "|TInterface\\TargetingFrame\\UI-PVP-Horde:14:14:0:0|t " or ""
    return icon..(side=="Alliance" and "|cff80bcff" or side=="Horde" and "|cffff8888" or "|cffd9d9df")..side.."|r"
end
local function questState(id)
    local q=D.Quests[id] or {}
    local guide=(D.QuestGuide or {})[id] or {}
    local s={q=q,guide=guide,recorded=D.Quests[id]~=nil}
    s.side=q.faction
    if not s.side or s.side=="Unknown" then s.side=guide.faction or "—" end
    s.done=A.QuestDone(id);s.active=A.QuestActive(id)
    s.hasChain=(#(q.allPrerequisites or {})>0 or #(q.anyPrerequisites or {})>0 or (guide.marker and guide.marker:find("Pre",1,true))) and true or false
    s.unmet=A.UnmetQuestRequirements(id)
    local playerLevel=UnitLevel and UnitLevel("player")
    local playerSide=UnitFactionGroup and UnitFactionGroup("player")
    s.lowLevel=type(playerLevel)=="number" and q.required and q.required>playerLevel or false
    s.wrongSide=playerSide and (s.side=="Alliance" or s.side=="Horde") and s.side~=playerSide or false
    s.classBlocked=not A.QuestClassAllowed(q)
    s.chainBlocked=s.hasChain and s.unmet>0
    local progress=A.QuestProgress(id)
    local blocked=s.lowLevel or s.wrongSide or s.classBlocked or s.chainBlocked or progress=="Alternative branch" or progress=="Restricted by another quest"
    s.restricted=blocked and not s.done and not s.active or false
    if s.restricted then
        s.reason=s.lowLevel and ("Requires level "..q.required) or s.wrongSide and (s.side.." only") or s.classBlocked and "Different class" or s.chainBlocked and ("Requires "..s.unmet.." prereq"..(s.unmet==1 and "" or "s")) or progress
    end
    s.color=s.done and QuestColor.done or s.active and QuestColor.active or s.restricted and QuestColor.restricted or QuestColor.open
    return s
end
local function questStarts(id,role)
    local names,pins,startID,keys={}, {},nil,{}
    for _,n in ipairs(A.EdgesFor("quest",id) or {}) do
        local ft,fi,tt,ti,kind=A.Edge(n)
        if kind==(role or "Starts") and tt=="quest" and ti==id then
            keys[#keys+1]=A.Key(ft,fi);names[#names+1]=inlineGuideLink({kind=ft,id=fi});if ft=="npc" and not startID then startID=fi end
            local giver=A.Entity(ft,fi)
            for _,area in ipairs(sorted(giver and giver.spawns)) do
                for _,point in ipairs(giver.spawns[area]) do
                    if D.Maps[area] and A.ValidPoint(point[1],point[2]) then
                        pins[#pins+1]={{area=area,x=point[1],y=point[2]},A.Name(ft,fi).." • "..point[1]..", "..point[2]}
                    end
                end
            end
        end
    end
    local zone
    if startID then
        local npc=D.NPCs[startID];local areas=sorted(npc and npc.spawns)
        if areas[1] then zone=(C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(areas[1])) or tostring(areas[1]) end
    end
    table.sort(keys);return names,pins,startID,zone,table.concat(keys,",")
end
-- Action slots 9/10 stay clear of table cells (1-5), series pins (7) and favorites (8).
local function questActions(r,id,pins,showTrace,blocked,height)
    r.controls=r.controls or {}
    if #pins>0 then
        local pin=r.controls[9]
        if not pin then pin=button(r,A.L("Pin"),0,0,62,function() end);r.controls[9]=pin end
        resetControl(pin);pin:ClearAllPoints();pin:SetPoint("RIGHT",r,"RIGHT",-8,0);pin:SetSize(62,height);pin:SetText(A.L("Pin"))
        pin:SetScript("OnClick",function(self)
            local function put(p) A.Pin(p.area,p.x,p.y) end
            if #pins==1 then put(pins[1][1]) else choose(self,pins,put) end
        end);pin:Show()
    end
    if showTrace then
        local traceBtn=r.controls[10]
        if not traceBtn then traceBtn=button(r,A.L("Trace"),0,0,62,function() end);r.controls[10]=traceBtn end
        resetControl(traceBtn)
        traceBtn:ClearAllPoints();traceBtn:SetPoint("RIGHT",r,"RIGHT",#pins>0 and -76 or -8,0);traceBtn:SetSize(62,height)
        traceBtn:SetText(A.L(blocked and "|cffff8888Trace|r" or "|cffffd100Trace|r"))
        if blocked then traceBtn:SetBackdropColor(.24,.08,.10,1);traceBtn:SetBackdropBorderColor(.78,.24,.28,1) end
        traceBtn:SetScript("OnClick",function() A.TraceQuest(id) end);traceBtn:Show()
    end
end
local function questOutcomeView(id)
    local outcomes=A.QuestOutcomes(id)
    local function visible(qid)
        return not D.Quests[qid] or A.FactionVisible(D.Quests[qid].faction)
    end
    local function open(qid) A.OpenQuestOutcomes(qid) end
    local page=(D.QuestPageRewards or {})[id]
    if page then
        for _,section in ipairs({{"itemrewards","Guaranteed reward"},{"itemchoices","Choose one reward"}}) do
            if page[section[1]] then
                heading(section[2])
                for _,item in ipairs(page[section[1]]) do link("item",item[1],item[2]>1 and (item[2].." × ") or nil) end
            end
        end
        local gains={}
        if page.xp then gains[#gains+1]=page.xp.." XP" end
        if page.money then gains[#gains+1]=GetCoinTextureString and GetCoinTextureString(page.money) or (page.money.." copper") end
        for _,currency in ipairs(page.currencyrewards or {}) do
            local data=C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(currency[1])
            gains[#gains+1]=currency[2].." × "..((data and data.name) or (A.L("Currency #")..currency[1]))
        end
        if #gains>0 then guideLine(table.concat(gains," • ")) end
        for _,rep in ipairs(page.reprewards or {}) do
            guideLine(A.ReputationRewardLabel(rep))
        end
    end
    for _,qid in ipairs(outcomes.ends) do
        if visible(qid) and (qid~=id or not (page and (page.itemchoices or page.itemrewards))) then
            heading(A.L("Final recorded rewards • ")..A.Name("quest",qid))
            local rewards={}
            for _,iid in ipairs(A.QuestItemRewards(qid)) do
                rewards[#rewards+1]=inlineGuideLink({kind="item",id=iid})
            end
            if #rewards>0 then guideLine(A.L("Item rewards • ")..table.concat(rewards,"  "))
            else guideLine(A.L("No item reward recorded for this step.")) end
        end
    end
    for _,entry in ipairs(outcomes.grants) do
        if visible(entry.questID) then
            guideLine(A.L("Class unlock • ")..inlineGuideLink({kind="spell",id=entry.spellID,label=entry.name}).." • "..A.Name("quest",entry.questID))
        end
    end
    if #outcomes.next>0 then
        heading(A.L("Immediate follow-ups"))
        for _,edge in ipairs(outcomes.next) do
            local qid=edge.id
            if visible(qid) then row(ui.detail,A.Name("quest",qid).." • "..edge.kind,function() open(qid) end,"quest",qid,0,30) end
        end
    else guideLine(A.L("No follow-up recorded.")) end
    if #outcomes.ends==0 or outcomes.limited then guideLine(A.L("Only part of the chain is known or visible in this trace.")) end

end
-- The player explicitly chooses the destination. Echo is local chat only.
function A.ShareQuestTip(id,channel)
    local tip=D.QuestTips[id]
    if not tip then return end
    local prefix="F1-Forever • Quest "..id.." :: "
    if channel=="Echo" then print(A.L(prefix..tip));return end
    local target
    if channel=="Whisper" then
        if not (UnitIsPlayer and UnitIsPlayer("target")) then print(A.L("F1-Forever • Target a player to whisper this tip."));return end
        local name,realm=UnitName("target")
        if not name then return end
        target=realm and realm~="" and (name.."-"..realm) or name
    elseif channel=="Raid" then
        if not (IsInRaid and IsInRaid()) then print(A.L("F1-Forever • Join a raid to share in raid chat."));return end
    elseif channel=="Party" then
        if not (IsInGroup and IsInGroup()) then print(A.L("F1-Forever • Join a party to share in party chat."));return end
    else return end
    local send=(C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if not send then return end
    A.SendTipText(prefix, tip, channel:upper(), target, send)
end

local function questPinKey(area,x,y,role)
    return string.format("%s:%s:%.2f:%.2f",role,area,x,y)
end
function A.DrawTipActions(id,contactPins)
    local tip=D.QuestTips[id]
    if not tip then text(A.L("No reviewed tip for this quest yet."),32);return end
    local card=A.DrawQuestTip(id)
    card.controls=card.controls or {}
    local share=card.controls[1]
    if not share then share=button(card,A.L("Share tip"),0,0,98,function() end);card.controls[1]=share end
    resetControl(share);share:ClearAllPoints();share:SetPoint("TOPRIGHT",card,"TOPRIGHT",-8,-6)
    share:SetSize(94,24);share:SetText(A.L("Share tip  v"))
    share:SetScript("OnClick",function(self)
        choose(self,{{"Raid","Raid"},{"Party","Party"},{"Whisper","Whisper target"},{"Echo","Echo locally"}},function(channel) A.ShareQuestTip(id,channel) end)
    end)
    share:Show()

    local points,ordered={},{}
    local roles={pickup="Start",turnin="Turn-in",entrance="Entrance",objective="Objective"}
    for _,pin in ipairs((D.QuestTipPins or {})[id] or {}) do
        local area,x,y,zone,role=unpack(pin)
        if D.Maps[area] and not (contactPins and contactPins[questPinKey(area,x,y,role)]) then
            local key=table.concat({area,x,y},":")
            local point=points[key]
            if not point then
                point={area=area,x=x,y=y,zone=zone,labels={}}
                points[key]=point
                ordered[#ordered+1]=point
            end
            point.labels[#point.labels+1]=roles[role] or "Pin"
        end
    end
    for _,point in ipairs(ordered) do
        local area,x,y=point.area,point.x,point.y
        local zone=(C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)) or point.zone
        row(ui.detail,("%s • %s • %g, %g"):format(table.concat(point.labels," / "),zone,x,y),
            function() A.Pin(area,x,y) end,nil,nil,0,30)
    end

end

local function questTraceView(id,roots)
    if not roots then ui.title:SetText(A.L("F1 Quest"));ui.page:SetText("") end
    local rail=ui.journalRail
    heading(A.Name("quest",id).."  |cff9aa6b8#"..id.."|r",ui.detail)
    local contactPins={}
    A.DrawCardRail("quest",id,roots~=nil,rail,contactPins)
    local anchor=roots and state.questFocusRoot or id
    local function pick(qid,group)
        A.CaptureNavigationScroll()
        state.questMode=D.QuestTips[qid] and "comments" or "details"
        if roots then state.questFocusRoot=group;state.questFocusStep=qid
        elseif state.questTrace then state.questTrace=qid else state.entity={kind="quest",id=qid} end
        ui.detailScroll:SetVerticalScroll(0);render()
    end
    local legend=row(rail,"|cff9aa6b8[ ] Open|r  |cff70c1f5[*] In log|r  |cff3ddc84[x] Done|r  |cffe55b4bx Blocked|r",nil,nil,nil,0,25)
    fitRow(rail,legend,25,8);headingRule(legend)
    local menu=D.QuestSidebar[id]
    if not menu then
        -- Unarchived quests have direct links only; never infer a named series.
        local links=A.questLinks or A.BuildQuestLinks()
        menu={requires={},unlocks={}}
        for _,entry in ipairs(links.before[id] or {}) do
            if entry.kind=="Requires" or entry.kind=="ALL required" then
                table.insert(menu.requires,entry.id)
            end
        end
        for _,entry in ipairs(links.after[id] or {}) do
            if entry.kind=="Requires" or entry.kind=="ALL required" or entry.kind=="Recorded unlock" then
                table.insert(menu.unlocks,entry.id)
            end
        end
    end
    if menu==true then menu={} end
    local members,names={},{}
    local function remember(qid)
        if members[qid] then return end
        members[qid]=true
        local name=A.Name("quest",qid)
        names[name]=(names[name] or 0)+1
    end
    for _,qid in ipairs(menu.series or {id}) do remember(qid) end
    local function draw(qid,prefix,group)
        local view=questState(qid)
        local symbol=view.active and "[*]" or view.done and "[x]" or view.restricted and "x" or "[ ]"
        local name=A.Name("quest",qid)
        local label=view.color..symbol.."  "..(prefix or "")..name.."|r"
        if (names[name] or 0)>1 then label=label.."  |cff9aa6b8#"..qid.."|r" end
        local top=rail.y
        local r=row(rail,label,function() pick(qid,group) end,"quest",qid,0,30)
        fitRow(rail,r,30,10)
        if qid==id then
            r:SetBackdropColor(unpack(Style.RowSelected));r:SetBackdropBorderColor(unpack(Style.RowSelectedBorder))
            if state.revealQuest==id then
                state.railScrollTarget=math.max(0,top-ui.journalRailScroll:GetHeight()/2)
                state.revealQuest=nil
            end
        end
    end
    local function section(label)
        headingRule(row(rail,"|cffffd100"..label.."|r",nil,nil,nil,0,24))
    end
    if menu.series then
        section("Series")
        for i,qid in ipairs(menu.series) do
            local step=menu.stepNumbers and menu.stepNumbers[i] or i
            draw(qid,step..".  ",anchor)
        end
    else draw(id,nil,anchor) end
    local function related(label,ids)
        local shown=false
        for _,qid in ipairs(ids or {}) do
            if not members[qid] and D.Quests[qid] then
                if not shown then section(label);shown=true end
                remember(qid);draw(qid,nil,anchor)
            end
        end
    end
    related("Requires",menu.requires)
    related("Unlocks",menu.unlocks)
    if roots or (state.tab=="Loot Journal" and state.journalLanding==false and state.boss=="__quests") then
        tabStrip({{label="Dungeon Quests",value="list"}},nil,function()
            A.CaptureNavigationScroll()
            state.entity=nil;state.questTrace=nil;state.questFocusRoot=nil;state.questFocusStep=nil
            state.questTree=nil;state.questFocus=nil;state.query="";ui.search:SetText("")
            render()
            ui.detailScroll:SetVerticalScroll(state.dungeonQuestListScroll or 0)
        end,1,rail)
    end
    local available={}
    local tip=D.QuestTips[id]
    local outcome=A.QuestOutcomes(id)
    local rewards=(D.QuestPageRewards or {})[id] or #outcome.grants>0 or #A.QuestItemRewards(id)>0
    for _,leaf in ipairs(outcome.ends) do if #A.QuestItemRewards(leaf)>0 then rewards=true;break end end
    local items=(D.QuestStepItems or {})[id] or {}
    if tip then available[#available+1]={value="comments",label="Tips"} end
    available[#available+1]={value="details",label="Quest details"}
    if #items>0 then available[#available+1]={value="items",label="Quest items"} end
    if rewards then available[#available+1]={value="outcomes",label="Rewards & unlocks"} end
    local mode=available[1].value
    for _,entry in ipairs(available) do if entry.value==state.questMode then mode=entry.value end end
    state.questMode=mode
    tabStrip(available,mode,function(value) state.questMode=value;ui.detailScroll:SetVerticalScroll(0);render() end,#available)
    if mode=="comments" then A.DrawTipActions(id,contactPins) end
    if mode=="comments" or mode=="details" then A.DrawDiscoveries("quest",id) end
    if mode=="details" then
        local q=D.Quests[id] or {}
        for _,objective in ipairs(q.objectives or {}) do fitRow(ui.detail,text(objective,32),32,14) end
    elseif mode=="outcomes" then questOutcomeView(id)
    elseif mode=="items" then
        for _,entry in ipairs(items) do link("item",entry[1],entry[2].." • ") end
    end
end

local function factionLabel(faction)
    if faction=="Alliance" then return "|cff80baffAlliance|r" end
    if faction=="Horde" then return "|cffff8585Horde|r" end
    return "|cffccccccNeutral|r"
end
local function attuneDetail(g)
    heading(g.name)
    text(factionLabel(g.faction)..((g.level or 0)>0 and (A.L("  •  Level ")..g.level) or "")..A.L("  •  Click a quest to expand."),30)
    text(A.L("Includes class unlocks, keys and optional quests; not all are entry requirements."),36)
    for ci,original in ipairs(g.chains) do
        local c={title=original.title,steps={}}
        for _,step in ipairs(original.steps) do if A.QuestVisible(step.id) then c.steps[#c.steps+1]=step end end
        if #c.steps>0 then
        local key="attune:"..tostring(state.attune)..":"..ci
        local done,total=A.ChainProgress(c)
        local single=#c.steps==1
        if not single then
            row(ui.detail,(state.expanded[key] and "[-] " or "[+] ")..c.title.."  ("..done.."/"..total..")",function()
                state.expanded[key]=not state.expanded[key]; render()
            end,nil,nil,0,32)
        end
        if single or state.expanded[key] then
            for si,s in ipairs(c.steps) do
                local skey=key..":"..si
                local indent=single and 0 or 18
                row(ui.detail,(state.expanded[skey] and "[-] " or "[+] ")..(A.QuestDone(s.id) and "|cff72e6a0[Done]|r " or "[ ] ")..(single and "" or (si..". "))..s.name,function()
                    state.expanded[skey]=not state.expanded[skey]; render()
                end,nil,nil,indent,32)
                if state.expanded[skey] then
                    local q=D.Quests[s.id]
                    questRoleCards(s.id,indent+18)
                    for _,obj in ipairs((q and q.objectives) or s.objs or {}) do row(ui.detail,obj,nil,nil,nil,indent+18,65) end
                    A.DrawQuestTip(s.id)
                    row(ui.detail,A.L("View quest details"),function() A.Open("quest",s.id) end,nil,nil,indent+18)
                end
            end
        end
        end
    end
end
local function databaseBrowser()
    return navGroup(state.tab)=="Database"
end
local navigationArt={Specials="NavQuest",["Settings & Credits"]="NavSettings",["Gear Journal"]="NavGear",["BiS & Talents"]="NavClass",["Profession Guides"]="NavProfession",["Quests & Attunements"]="NavQuest",Database="NavDatabase",loot="NavGear",class="NavClass",profession="NavProfession",quest="NavQuest",database="NavDatabase"}
local navGlow={["Gear Journal"]={.16,.36,.60},["Class Guides"]={.29,.23,.60},["BiS & Talents"]={.29,.23,.60},["Profession Guides"]={.16,.43,.54},["Quests & Attunements"]={.18,.35,.63},Database={.14,.38,.48},["Settings & Credits"]={.23,.27,.38}}
local function illustratedButton(button,key)
    local glow=button:CreateTexture(nil,"BACKGROUND",nil,1)
    glow:SetTexture(ICONS.."Glow");glow:SetTexCoord(.05,.95,.5,1)
    glow:SetPoint("TOPLEFT",1,-1);glow:SetPoint("BOTTOMRIGHT",-1,1)
    local c=navGlow[key] or {.2,.3,.5};glow:SetVertexColor(c[1],c[2],c[3],1)
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetTexture(ICONS..navigationArt[key]);icon:SetTexCoord(0,1,0,1)
    icon:SetSize(24,24);icon:SetPoint("LEFT",13,0)
    button.navigationImage=icon;button.navigationGlow=glow
    button.caption:ClearAllPoints();button.caption:SetPoint("LEFT",icon,"RIGHT",6,0);button.caption:SetWidth(button:GetWidth()-64)
    button.caption:SetJustifyH("LEFT");button.caption:SetFontObject(BodyFont)
    button:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(Style.Accent)) end)
    button:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(unpack(Style.ButtonBorder)) end)
end
local function homeLanding()
    local banner=row(ui.detail,"|cffffd100F1 FOREVER|r  |cffa3a3a8by Sarcasm|r",nil,nil,nil,0,46)
    banner:SetBackdropColor(.10,.10,.105,1)
    banner:SetBackdropBorderColor(unpack(Style.HeadingBorder))
    banner.accent:SetWidth(4); banner.accent:SetColorTexture(unpack(Style.Gold)); banner.accent:Show()
    banner.text:SetFontObject("GameFontNormalLarge")
    text(A.L("Your in-game reference. Find loot, plan a profession, explore a class, or follow a quest."),30)

end
local function professionZoneName(id)
    local info=C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    return info and info.name or ("Map "..id)
end
local function playerProfessionZone()
    local id=C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    -- Floor maps may belong to a city or zone that owns the recorded NPC spawns.
    for depth=1,8 do
        if not id or id==0 then return end
        if ui.professionMaps[id] then return id end
        local info=C_Map.GetMapInfo and C_Map.GetMapInfo(id)
        if not info or info.mapType==3 then return id end
        id=info.parentMapID
    end
end
local function professionTabs()
    if state.tab=="Recipes" then
        tabStrip({{value="Guide",label="Profession Guides"},{value="Recipes",label="Recipes"},{value="Trainers",label="Trainers"},{value="Vendors",label="Vendors"}},state.professionView or "Recipes",function(value)
            state.professionView=value;state.searchScope="This page";state.entity=nil;state.page=1;ui.detailScroll:SetVerticalScroll(0);render()
        end,4)
    end
end
local function secondaryGuide(profession,data)
    state.secondarySection=state.secondarySection or {}
    local section=state.secondarySection[profession] or "Training"
    if section=="Leveling" then section="Training" end
    tabStrip({{value="Recipes",label=profession=="Fishing" and "Fishing extras" or "Recorded recipes"},{value="Training",label="Training & Unlocks"},{value="Shopping",label="What to buy"},{value="Quests",label="Profession quests"},{value="Trainers",label="Trainer locations"}},section,function(value)
        state.secondarySection[profession]=value;ui.detailScroll:SetVerticalScroll(0);render()
    end,5)
    local function npcEntry(id,location)
        local area,x,y=A.NPCLocation(id,section=="Trainers" and ui.activeProfessionMap or nil)
        local r=guideLine(inlineGuideLink({kind="npc",id=id})..(location and (" • "..location) or ""))
        if area then
            r.text:SetWidth(r:GetWidth()-48)
            fitRow(ui.detail,r,28,8)
            A.SourcePin(r,"npc",id,area,x,y)
        end
    end
    if section=="Shopping" then
        text(A.L("Recorded sellers for books, recipes and supplies. Check vendor stock and prices in-game. Skill stages are guide suggestions."),48)
        local shown=0
        for _,entry in ipairs(data.shopping or {}) do
            if A.FactionVisible(entry.faction) and A.ItemNameMatches(entry.item,state.query) then
                shown=shown+1;heading(entry.stage.." • "..entry.faction.." • "..entry.category)
                link("item",entry.item)
                npcEntry(entry.npc)
            end
        end
        if shown==0 then text(A.L("No reviewed purchases match. Recipe pages may have additional recorded sources."),40) end
        return true
    elseif section=="Quests" then
        text(A.L("Open a quest for recorded requirements, objectives, rewards and its F1 Quest chain. Shared and unknown factions follow your Settings choices."),48)
        for _,id in ipairs(data.quests or {}) do if A.QuestVisible(id) and A.NameMatches(A.Name("quest",id),state.query,id) then link("quest",id) end end
        return true
    elseif section=="Training" then
        for _,entry in ipairs(data.training) do
            heading(entry.title);guideLine(entry.text)
            local refs={}
            for _,ref in ipairs(entry.refs or {}) do
                if ref.kind=="npc" then npcEntry(ref.id) else refs[#refs+1]=inlineGuideLink(ref) end
            end
            if #refs>0 then guideLine(table.concat(refs,"  •  ")) end
        end
        return true
    elseif section=="Trainers" then
        for _,npc in ipairs(data.trainers) do
            local entity=D.NPCs[npc.id]
            if (not ui.activeProfessionMap or A.ProfessionNPCArea(entity,ui.activeProfessionMap)) and A.FactionVisible(entity and entity.faction) and (A.NameMatches(A.Name("npc",npc.id),state.query,npc.id) or A.NameMatches(npc.location,state.query)) then npcEntry(npc.id,npc.location) end
        end
        return true
    elseif section=="Recipes" then
        A.RecipeFilterRow()
        for _,recipe in ipairs(data.recipes) do
            if (not ForeverDB_Config.hideKnownRecipes or not A.RecipeLearned(recipe.id)) and A.NameMatches(recipe.name,state.query,recipe.id) then
                guideLine((recipe.skill and ("|cffbbbbbbSkill "..recipe.skill..A.L("|r  •  ")) or "")..inlineGuideLink({kind=recipe.compiled and "recipe" or "spell",id=recipe.id,label=recipe.name}))
                local refs={}
                for _,ref in ipairs(recipe.refs or {}) do refs[#refs+1]=inlineGuideLink(ref) end
                guideLine(recipe.acquisition..(#refs>0 and ("  •  "..table.concat(refs,"  •  ")) or ""))
                local compiled=D.Recipes[recipe.id];local materials={}
                if compiled then for _,id in ipairs(sorted(compiled.reagents)) do materials[#materials+1]=inlineGuideLink({kind="item",id=id}).." × "..compiled.reagents[id] end end
                if #materials>0 then guideLine(A.L("Reagents: ")..table.concat(materials,"  •  ")) end
            end
        end
        return true
    end
    return false
end
local function listPager(key, pages, count)
    local current=state[key]
    ui.page:SetText(A.L(pages>1 and (A.L("Page ")..current.." / "..pages.."  •  "..count..A.L(" results")) or (count..A.L(" results"))))
    ui.page:Show()
    if pages<=1 then return end
    ui.changeListPage=function(delta)
        local target=current+delta
        if target<1 or target>pages then return end
        state[key]=target
        ui.detailScroll:SetVerticalScroll(0)
        render()
    end
    for index,b in ipairs({ui.previous,ui.next}) do
        local enabled=(index==1 and current>1) or (index==2 and current<pages)
        b:SetEnabled(enabled)
        b:SetAlpha(enabled and 1 or .35)
        b:Show()
    end
end
function A.RecipeLearned(id)
    if C_SpellBook and C_SpellBook.IsSpellKnown and Enum and Enum.SpellBookSpellBank and C_SpellBook.IsSpellKnown(id,Enum.SpellBookSpellBank.Player) then return true end
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if IsSpellKnown and IsSpellKnown(id) then return true end
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo and not (C_TradeSkillUI.IsTradeSkillLinked and C_TradeSkillUI.IsTradeSkillLinked()) and not (C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild()) then
        local info=C_TradeSkillUI.GetRecipeInfo(id)
        return info and info.learned==true
    end
end
function A.RecipeFilterRow()
    row(ui.detail,(ForeverDB_Config.hideKnownRecipes and A.L("[x] ") or "[ ] ")..A.L("Hide known recipes"),function()
        ForeverDB_Config.hideKnownRecipes=not ForeverDB_Config.hideKnownRecipes
        state.referencePage=1;state.page=1;render()
    end,nil,nil,0,30)
end
-- Follow the recipe manual to its sellers and drops. A drop of the crafted item
-- is a different relationship and does not identify a recipe source.
local recipeSources={}
function A.RecipeSources(id)
    if recipeSources[id] then return recipeSources[id] end
    local list,seen={},{}
    local function add(label,kind,target)
        local key=label..kind..target
        if seen[key] then return end
        seen[key]=true
        list[#list+1]={label=label,kind=kind,id=target}
    end
    local labels={Sells="Vendor",Drops="Drop",Rewards="Quest",Contains="Container"}
    for _,n in ipairs(A.EdgesFor("recipe",id) or {}) do
        local ft,fi,tt,ti,k=A.Edge(n)
        if tt=="recipe" and ti==id and k=="Teaches" then
            if ft=="item" then
                for _,m in ipairs(A.EdgesFor(ft,fi) or {}) do
                    local st,si,dt,di,sk=A.Edge(m)
                    if dt=="item" and di==fi and labels[sk] then add(labels[sk],st,si) end
                end
            elseif ft=="npc" then add("Trainer",ft,fi)
            elseif ft=="quest" then add("Quest",ft,fi) end
        end
    end
    for _,route in ipairs(D.RecipeQuestRoutes[id] or {}) do add("Quest","quest",route[#route]) end
    table.sort(list,function(a,b)
        if a.label~=b.label then return a.label<b.label end
        if a.id~=b.id then return a.id<b.id end
        return a.kind<b.kind
    end)
    recipeSources[id]=list
    return list
end
local function recipeSourceText(id,entry)
    local result=entry.label.." · "..A.Name(entry.kind,entry.id)
    if entry.kind=="npc" then
        local npc=D.NPCs[entry.id]
        local offer=(D.Recipes[id].favorOffers or {})[entry.id]
        local area=(offer and offer.area) or (npc and npc.zone)
        local map=area and D.Maps[area]
        local zone=area and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
        if not zone and map then zone=professionZoneName(map) end
        if zone then result=result.." · "..zone end
        if offer and entry.label=="Vendor" then result=result.." · "..offer.cost.." Merchant's Favor" end
    end
    return result
end
function A.RecipeFactionAllows(faction)
    local chosen=state.recipeFaction or (UnitFactionGroup and UnitFactionGroup("player")) or "Both"
    local side=({A="Alliance",H="Horde"})[faction] or faction
    return chosen=="Both" or (side~="Alliance" and side~="Horde") or side==chosen
end
-- Quest rewards belong to the recipe/manual, never infer one from a turn-in
-- that consumes the finished product (for example a craftsman's writ).
function A.DrawRecipeQuests(kind,id,filterFaction)
    local shown={}
    local function show(recipe)
        local hasSource,hasVisible=false,false
        for _,source in ipairs(A.RecipeSources(recipe)) do
            local qid=source.id
            local q=D.Quests[qid]
            local routes=D.RecipeQuestRoutes[recipe]
            local side=q and q.faction
            if not side or side=="Unknown" then side=((D.QuestGuide or {})[qid] or {}).faction end
            local visible=not filterFaction or A.RecipeFactionAllows(side)
            if not filterFaction and routes and q and UnitFactionGroup then
                local faction=UnitFactionGroup("player")
                visible=not faction or (side~="Horde" and side~="Alliance") or side==faction
            end
            if source.label=="Quest" and q then
                hasSource=true
                if visible then hasVisible=true end
            end
            if source.label=="Quest" and q and not shown[qid] and visible then
                shown[qid]=true
                local steps={qid}
                for _,route in ipairs(routes or {}) do
                    if route[#route]==qid then steps=route;break end
                end
                local function endpoint(step,role)
                    local names,pins,npc=questStarts(step,role)
                    if #names==0 then
                        local actors=D.RecipeQuestActors[step] or {}
                        for _,ref in ipairs(actors[role=="Starts" and "Start" or "End"] or {}) do
                            names[#names+1]=inlineGuideLink({kind=ref[1],id=ref[2]})
                            if ref[1]=="npc" and not npc then npc=ref[2] end
                        end
                        if npc then
                            local area,x,y=A.NPCLocation(npc)
                            if area and A.ValidPoint(x,y) then pins[1]={{area=area,x=x,y=y},A.Name("npc",npc)} end
                        end
                    end
                    local point=pins[1] and pins[1][1]
                    local area=point and point.area or (npc and D.NPCs[npc] or {}).zone
                    local questArea=not area and (D.Quests[step] or {}).zone
                    area=area or questArea
                    local zone=area and area>0 and ((C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)) or (D.Maps[area] and professionZoneName(D.Maps[area])))
                    if #names==0 and role=="Ends" then return end
                    local who=#names>0 and table.concat(names,", ") or "Giver unrecorded"
                    local r=guideLine((role=="Starts" and A.L("Start at  ") or A.L("Turn in at  "))..who..
                        (zone and ((questArea and A.L("  •  Quest zone: ") or "  •  ")..zone) or "")..(point and (" %.2f, %.2f"):format(point.x,point.y) or ""))
                    r.text:SetWidth(r:GetWidth()-(point and 88 or 18))
                    questActions(r,step,pins,false,false,22)
                    fitRow(ui.detail,r,28,12)
                end
                heading(A.L("Recipe quest")..(#steps>1 and A.L(" chain") or "")..(routes and #routes>1 and (side=="Horde" or side=="Alliance") and ("  •  "..side) or ""))
                for i,step in ipairs(steps) do
                    local status=A.QuestDone(step) and "|cff72e6a0Completed|r" or A.QuestActive(step) and "|cff68dcffIn your quest log|r" or "Not completed"
                    guideLine((#steps>1 and (i..".  ") or "")..inlineGuideLink({kind="quest",id=step}).."  •  "..status..
                        (step==qid and (steps.teaches and A.L("  •  Teaches recipe") or steps.choice and A.L("  •  Choose recipe reward") or A.L("  •  Awards recipe")) or ""))
                    local options=steps.alternatives and steps.alternatives[step]
                    if options then
                        local labels={}
                        for _,option in ipairs(options) do
                            local progress=A.QuestDone(option) and "Completed" or A.QuestActive(option) and "In your quest log" or "Not completed"
                            labels[#labels+1]=inlineGuideLink({kind="quest",id=option}).." ("..progress..")"
                        end
                        guideLine(A.L("Requires one of  ")..table.concat(labels,"  /  "))
                    end
                    endpoint(step,"Starts")
                    if step==qid or A.QuestActive(step) then endpoint(step,"Ends") end
                end
            end
        end
        if hasSource and not hasVisible then
            guideLine(A.L("Quest source recorded for the other faction."))
        elseif not hasSource then
            for _,method in ipairs(D.Recipes[recipe].acquisition or {}) do
                if method=="quest" then guideLine(A.L("Quest source unverified for this recipe."));break end
            end
        end
    end
    if kind=="recipe" then show(id)
    elseif kind=="item" then
        for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
            local ft,fi,tt,ti,k=A.Edge(n)
            if ft=="item" and fi==id and tt=="recipe" and k=="Teaches" then show(ti)
            elseif tt=="item" and ti==id and ft=="recipe" and k=="Crafts" then show(fi) end
        end
    end
    return next(shown)~=nil
end
function A.TableColumns(r,values,fractions)
    r.text:Hide()
    r.recipeCells=r.recipeCells or {}
    local width=r:GetWidth()-60
    local x=54
    for i,fraction in ipairs(fractions or {.31,.30,.08,.31}) do
        local cell=r.recipeCells[i] or r:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        r.recipeCells[i]=cell
        cell:ClearAllPoints();cell:SetPoint("LEFT",r,"LEFT",x,0)
        cell:SetWidth(width*fraction-8);cell:SetJustifyH("LEFT");cell:SetWordWrap(false)
        cell:SetText(A.L(values[i]));cell:Show();x=x+width*fraction
    end
end
function A.RecipeTableItems(id)
    local output,manual
    for _,n in ipairs(A.EdgesFor("recipe",id) or {}) do
        local ft,fi,tt,ti,k=A.Edge(n)
        if k=="Crafts" and ft=="recipe" and fi==id and tt=="item" then output=output or ti
        elseif k=="Teaches" and ft=="item" and tt=="recipe" and ti==id then manual=manual or fi end
    end
    return output,manual
end
function A.IsFishRecord(id)
    return D.FishingLocations[id] or D.FishNotes[id] or D.FishCooking[id]
end
function A.CardItemUse(id,panel)
    local info=C_TooltipInfo and C_TooltipInfo.GetItemByID and C_TooltipInfo.GetItemByID(id)
    for _,line in ipairs(info and info.lines or {}) do
        local value=line.leftText
        if A.Safe(value) and type(value)=="string" and value:find(ITEM_SPELL_TRIGGER_ONUSE or "Use:",1,true) then
            local r=guideLine(value,nil,panel)
            if panel then fitRow(panel,r,26,10) end
            return
        end
    end
end
function A.CardPager(count,size)
    local first=state.edgePage or 1
    local function go(nextPage)
        state.edgePage=nextPage;ui.detailScroll:SetVerticalScroll(0);render()
    end
    if first>1 then row(ui.detail,A.L("Previous page"),function() go(first-size) end) end
    if first+size<=count then row(ui.detail,A.L("Next page"),function() go(first+size) end) end
end
function A.HasCardRecipeQuest(kind,id)
    local function check(spell)
        for _,source in ipairs(A.RecipeSources(spell)) do if source.label=="Quest" then return true end end
    end
    if kind=="recipe" then return check(id) end
    if kind=="item" then
        for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
            local ft,fi,tt,ti,k=A.Edge(n)
            if (ft=="recipe" and k=="Crafts" and check(fi)) or (tt=="recipe" and k=="Teaches" and check(ti)) then return true end
        end
    end
end
function A.DrawCardRecipeSources(id)
    local entries=A.RecipeSources(id)
    local first=state.edgePage or 1
    for i=first,math.min(first+39,#entries) do
        local entry=entries[i]
        local r=link(entry.kind,entry.id,entry.label.."  •  ")
        if entry.kind=="npc" then
            A.ItemSourceLocation(r,entry.id)
            r.meta:SetText(A.L(entry.label))
            local offer=entry.label=="Vendor" and (D.Recipes[id].favorOffers or {})[entry.id]
            if offer and offer.cost then
                row(ui.detail,offer.cost..A.L(" Merchant's Favor")..(offer.standing and "  •  "..offer.standing or ""),nil,nil,nil,12,25)
            end
        end
    end
    A.CardPager(#entries,40)
end
function A.DrawCraftAcquisition(spell)
    local _,manual=A.RecipeTableItems(spell)
    local sources=A.RecipeSources(spell)
    local first=sources[1]
    local kind,id="recipe",spell
    local counts,total={},0
    if manual then
        kind,id="item",manual
        first=nil
        local methods={Drops="Drop",Sells="Vendor",Rewards="Quest",Contains="Container"}
        for _,edge in ipairs(A.EdgesFor("item",manual) or {}) do
            local ft,fi,tt,ti,relation=A.Edge(edge)
            if tt=="item" and ti==manual and methods[relation] then
                first={kind=ft,id=fi,label=methods[relation]}
                counts[first.label]=(counts[first.label] or 0)+1
                total=total+1
            end
        end
    elseif #sources==1 then
        kind,id=first.kind,first.id
    end
    local r=link(kind,id)
    if kind=="recipe" and first then
        local click=r:GetScript("OnClick")
        r:SetScript("OnClick",function(self,button)
            if button=="LeftButton" then A.Open(kind,id,nil,"sources")
            else click(self,button) end
        end)
    end
    local hint=first and recipeSourceText(spell,first) or "Crafting recipe"
    if total>1 then
        local parts={}
        for _,label in ipairs({"Vendor","Quest","Container","Drop"}) do
            if counts[label] then parts[#parts+1]=label.." ("..counts[label]..")" end
        end
        hint=table.concat(parts,"  •  ")
        first=nil
    end
    r.meta:SetWidth(r:GetWidth()*.48)
    r.text:SetWidth(r:GetWidth()*.52-50)
    r.meta:SetText(A.L(hint))
    if first and first.kind=="npc" then
        local area,x,y=A.NPCLocation(first.id)
        if area then
            r.meta:SetWidth(r.meta:GetWidth()-28)
            r.meta:ClearAllPoints();r.meta:SetPoint("RIGHT",r,"RIGHT",-32,0)
            A.SourcePin(r,"npc",first.id,area,x,y)
        end
    end
end

function A.DrawCardSummary(kind,id,covered)
    local seen={}
    local entries={}
    for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
        local ft,fi,tt,ti,k=A.Edge(n)
        local incoming=tt==kind and ti==id
        local label=A.RelationLabel(k,incoming):gsub(": $","")
        seen[label]=(seen[label] or 0)+1
        if seen[label]==1 and not (covered and covered[k]) then
            entries[#entries+1]={label=label,kind=incoming and ft or tt,id=incoming and fi or ti,craft=incoming and k=="Crafts" and ft=="recipe"}
        end
    end
    local order={["Crafted by"]=1,["Sold by"]=2,["Used for"]=3,["Teaches"]=4,["Learned from"]=5,["Dropped by"]=99}
    table.sort(entries,function(a,b)
        local x,y=order[a.label] or 10,order[b.label] or 10
        if x~=y then return x<y end
        return a.label<b.label
    end)
    for _,v in ipairs(entries) do
        if kind=="item" and seen[v.label]>1 and (v.label=="Dropped by" or v.label=="Contained in") then
            -- The counted tabs already expose the full lists.
        elseif kind=="item" and v.craft then
            A.DrawCraftAcquisition(v.id)
        else
            local r=link(v.kind,v.id)
            r.meta:SetText(A.L(v.label));r.text:SetWidth(r:GetWidth()-165)
            if v.kind=="npc" then A.ItemSourceLocation(r,v.id) end
        end
    end
end
function A.DrawQuestFacts(id,rail,contactPins)
    local q=D.Quests[id] or {}
    local facts=(D.QuestFacts or {})[id] or {}
    local function fact(label,value,action)
        if not value or value=="" then return end
        local r=row(rail,label..value,action,nil,nil,0,22)
        return fitRow(rail,r,22,6)
    end
    if q.level and q.level>0 then fact("Level: ",tostring(q.level)) end
    if q.required and q.required>0 then fact("Requires level ",tostring(q.required)) end
    fact("Type: ",facts.type)
    for _,rep in ipairs(((D.QuestPageRewards or {})[id] or {}).reprewards or {}) do
        fact("",A.ReputationRewardLabel(rep))
    end
    local side=questState(id).side
    if side and side~="—" and side~="Unknown" then fact("Side: ",questSideText(side)) end
    if facts.race then
        local atlas="raceicon-"..facts.race:lower():gsub(" ","").."-male"
        local icon=C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) and ("|A:"..atlas..":14:14|a ") or ""
        fact("Race: ",icon..facts.race)
    end
    local class=facts.class or A.QuestClassLabel(q)
    if class then
        local token=class:gsub(" only$",""):upper()
        local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
        local icon=coords and string.format("|TInterface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES:14:14:0:0:256:256:%d:%d:%d:%d|t ",coords[1]*256,coords[2]*256,coords[3]*256,coords[4]*256) or ""
        fact("Class: ",icon..class)
    end
    local function contacts(role,caption,texture,recorded)
        local seen={}
        local function add(kind,target)
            local key=A.Key(kind,target)
            if seen[key] or not A.Entity(kind,target) then return end
            seen[key]=true
            local r=fact("|TInterface\\GossipFrame\\"..texture..":14:14|t "..caption..": ",
                "|cffffd100"..A.Name(kind,target).."|r",function() A.Open(kind,target) end)
            local map=C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
            local area,x,y=A.EntityLocation(kind,target,map)
            if not area and map then area,x,y=A.EntityLocation(kind,target) end
            if not area then return end
            if contactPins then contactPins[questPinKey(area,x,y,role=="Starts" and "pickup" or "turnin")]=true end
            r.text:SetWidth(r:GetWidth()-44);fitRow(rail,r,22,6)
            A.SourcePin(r,kind,target,area,x,y)
        end
        for _,target in ipairs(recorded or {}) do add("npc",target) end
        for _,n in ipairs(A.EdgesFor("quest",id) or {}) do
            local ft,fi,tt,ti,k=A.Edge(n)
            if tt=="quest" and ti==id and k==role then add(ft,fi) end
        end
    end
    contacts("Starts","Start","AvailableQuestIcon",facts.starts)
    contacts("Ends","End","ActiveQuestIcon",facts.ends)
    if q.repeatable then fact("","Repeatable") end
    if facts.sharable then fact("","Sharable") end
end

function A.CardTeachingSpells(kind,id)
    if kind=="recipe" then return {id} end
    local spells={}
    if kind=="item" then
        for _,edge in ipairs(A.EdgesFor(kind,id) or {}) do
            local ft,fi,tt,ti,k=A.Edge(edge)
            if k=="Teaches" and ft==kind and fi==id and tt=="recipe" then spells[#spells+1]=ti end
        end
    end
    return spells
end

function A.DrawCardRecipeOverview(kind,id)
    local covered={}
    local professionSpells={Alchemy=2259,Blacksmithing=2018,Cooking=2550,Enchanting=7411,Engineering=4036,
        ["First Aid"]=3273,Fishing=7620,Herbalism=2366,Leatherworking=2108,Mining=2575,Skinning=8613,Tailoring=3908}
    for _,spell in ipairs(A.CardTeachingSpells(kind,id)) do
        local recipe=D.Recipes[spell]
        if recipe then
            local bits={}
            if recipe.profession then
                local job=recipe.profession
                local label=professionSpells[job] and ("|Hspell:"..professionSpells[job].."|h|T"..professionIcons[job]..":16|t "..job.."|h") or job
                bits[#bits+1]=label..(recipe.skill and " "..recipe.skill or "")
            end
            if kind=="item" then
                local icon=entityVisuals("recipe",spell)
                bits[#bits+1]="Teaches "..("|Hrecipe:%d|h|T%s:16|t %s|h"):format(spell,icon,recipe.name)
                covered.Teaches=true
            end
            if #bits>0 then guideLine(table.concat(bits,"  •  ")) end
            local output,manual=A.RecipeTableItems(spell)
            if kind=="recipe" and manual then guideLine(A.L("Learned from: ")..inlineGuideLink({kind="item",id=manual}));covered.Teaches=true end
            if output then
                guideLine(A.L("Creates: ")..inlineGuideLink({kind="item",id=output}))
                A.CardItemUse(output,ui.detail)
                covered.Crafts=true
            end
            local ingredients=sorted(recipe.reagents)
            if #ingredients>0 then heading(A.L("Reagents")) end
            for _,item in ipairs(ingredients) do
                guideLine(inlineGuideLink({kind="item",id=item}).." × "..recipe.reagents[item])
            end
            if #ingredients>0 then covered.Reagent=true end
        end
    end
    return covered
end

function A.DrawItemIdentity(id,rail)
    local item=D.Items[id] or {}
    local get=C_Item and C_Item.GetItemInfo or GetItemInfo
    local name,level,required,family,subclass,stack,price
    if get then
        local _,link,quality
        name,link,quality,level,required,family,subclass,stack,_,_,price=get(id)
        if not A.Safe(name) or not name then pendingFactItems[id]={kind="item",id=id} end
    end
    level=A.Safe(level) and level or item.level
    required=A.Safe(required) and required or item.required
    local identity=(A.Safe(family) and family) or "Item"
    if A.Safe(subclass) and subclass and subclass~="" and subclass~=identity then identity=identity.." • "..subclass end
    guideLine(identity.."  •  #"..id,nil,rail)
    if type(level)=="number" and level>0 then guideLine(A.L("Item level: ")..level,nil,rail) end
    if type(required)=="number" and required>0 then guideLine(A.L("Requires level ")..required,nil,rail) end
    if A.Safe(stack) and type(stack)=="number" and stack>1 then guideLine(A.L("Max stack: ")..stack,nil,rail) end
    if A.Safe(price) and type(price)=="number" and price>0 then guideLine(A.L("Sell price: ")..A.CardCoinText(price),nil,rail) end
end

function A.DrawCardRail(kind,id,factsOnly,rail,contactPins)
    rail=rail or ui.journalRail
    local e=A.Entity(kind,id) or {}
    if kind=="item" or kind=="recipe" then
        local title=row(rail,A.Label(kind,id),nil,kind,id,0,34)
        title.text:SetFontObject(HeadingFont)
        favoriteButton(title,kind,id)
        fitRow(rail,title,34,10)
    end
    heading(A.L("Quick facts"),rail)
    if kind=="quest" then
        A.DrawQuestFacts(id,rail,contactPins)
    elseif kind=="item" then A.DrawItemIdentity(id,rail)
    else
        local facts={kind=="npc" and "NPC" or kind:sub(1,1):upper()..kind:sub(2),"#"..id}
        if e.level and e.level>0 then facts[#facts+1]=(kind=="item" and "iLvl " or "Level ")..e.level end
        row(rail,table.concat(facts,"  •  "),nil,nil,nil,0,28)
    end
    if kind=="npc" and e.zone then
        local zone=C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(e.zone)
        if zone then row(rail,zone,nil,nil,nil,0,26) end
    end
    if factsOnly then return end
    local added={}
    local function destination(label,tab,value)
        if added[label] then return end
        if not next(added) then heading(A.L("Browse"),rail) end
        added[label]=true
        row(rail,"|cff91d8ff"..label..A.L("  ›|r"),function()
            A.CaptureNavigationScroll()
            state.tab=tab;state.entity=nil;state.questTrace=nil;state.query="";state.page=1
            state.searchScope="This page";state.pageFilter="All";state.edgePage=1;state.relation="All"
            if tab=="Recipes" then
                state.pageFilter=value;state.professionView="Guide";state.referencePage=1
                state.professionSections=state.professionSections or {};state.professionSections[value]="recipes"
            elseif tab=="Specials" then
                state.specialSection=value;state.openFish=nil;state.fishArea=nil
            elseif tab=="Database" then state.dbType=value;state.attune=nil
            elseif tab=="Loot Journal" and D.JournalOffers[value] then
                state.journalLanding=true;state.journalCollection=value
                state.collectionSet=nil;state.collectionPage=1;state.openJournalOffer=nil
            elseif tab=="Loot Journal" then
                state.journal=value;state.journalLanding=false
                state.boss="__quests";state.questFocusRoot=nil;state.questFocusStep=nil;state.questTreeDungeon=nil
            end
            ui.search:SetText("");ui.detailScroll:SetVerticalScroll(0);render()
        end,nil,nil,0,30)
    end
    local jobs={}
    if e.profession then jobs[e.profession]=true end
    if e.trainerProfession then jobs[e.trainerProfession]=true end
    if kind=="item" and A.IsFishRecord(id) then
        destination("Open Fishing browser","Recipes","Fishing")
        destination("Browse all fish","Specials","Fish")
    end
    if kind=="item" or kind=="npc" then
        local key=kind=="item" and 1 or 2
        for _,topic in ipairs(sorted(D.JournalOffers or {})) do
            for _,offer in ipairs(D.JournalOffers[topic]) do
                if offer[key]==id then destination(topic,"Loot Journal",topic);break end
            end
        end
    end
    local linkedRecipes={}
    local fields=({item={"items","manuals"},quest={"quests"},npc={"vendors","trainers"}})[kind] or {}
    for job,index in pairs(D.ProfessionIndexes or {}) do
        for _,field in ipairs(fields) do
            for _,record in ipairs(index[field] or {}) do if record==id then jobs[job]=true;break end end
        end
    end
    if kind=="item" or kind=="npc" then
        for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
            local ft,fi,tt,ti=A.Edge(n)
            local recipe=(ft=="recipe" and D.Recipes[fi]) or (tt=="recipe" and D.Recipes[ti])
            if recipe and recipe.profession then
                jobs[recipe.profession]=true
                linkedRecipes[ft=="recipe" and fi or ti]=true
            end
        end
    end
    for _,job in ipairs(sorted(jobs)) do destination("Open "..job.." browser","Recipes",job) end
    if kind=="item" then
        if D.CrateBundles[id] or id==248549 then destination("Waylaid crates","Specials","Crates") end
        if D.StorageBags[id] or id==211527 then destination("Bags & Storage","Specials","Bags & Storage") end
        if ({[269681]=1,[269683]=1,[274930]=1,[269671]=1,[269678]=1,[274933]=1})[id] then destination("Skyborne","Specials","Skyborne") end
    end
    for item,v in pairs(D.LibraryBooks) do
        if (kind=="item" and id==item) or (kind=="quest" and id==v.quest) or (kind=="npc" and (id==v.Alliance or id==v.Horde)) then
            destination("Library books","Specials","Books");break
        end
    end
    for item,v in pairs(D.CraftsmanWrits) do
        if (kind=="item" and (id==item or id==v[4])) or (kind=="quest" and id==v[1]) or (kind==v[9] and id==v[10]) then
            destination("Craftsman's writs","Specials","Writs");break
        end
    end
    for _,v in ipairs(D.CampBlueprints) do
        if (kind=="recipe" and v[1]==id) or (kind=="item" and linkedRecipes[v[1]]) then
            destination("Camping","Specials","Camping");break
        end
    end
    if kind=="quest" then
        for _,name in ipairs(sorted(D.DungeonQuestTargets or {})) do
            for _,qid in ipairs(D.DungeonQuestTargets[name]) do
                if qid==id then destination(name.." quests","Loot Journal",name);break end
            end
        end
        destination("Quest browser","Database","Quests")
    elseif not next(added) then
        destination(kind=="npc" and "NPC browser" or "Database browser","Database",({npc="NPCs",item="Items",object="Objects",recipe="Recipes"})[kind] or "All")
    end
end

local function professionReference(profession)
    local c=profession=="All" and {recipes=D.Recipes} or A.ProfessionCatalog(profession)
    state.professionSections=state.professionSections or {}
    local direct=(state.professionView or "Recipes")=="Recipes"
    local section=direct and "recipes" or state.professionSections[profession] or "recipes"
    local tabs={{value="recipes",label="Recipes"},{value="Leveling",label="Easy guide"}}
    local extra=(D.SecondaryGuides or {})[profession]
    if extra then tabs[#tabs+1]={value="notes",label="Field notes"} end
    if not direct then tabStrip(tabs,section,function(value) state.professionSections[profession]=value;state.referencePage=1;ui.detailScroll:SetVerticalScroll(0);render() end,#tabs) end
    if section=="notes" and extra then secondaryGuide(profession,extra);return true end
    if section=="Leveling" then return false end
    local previewCount=0
    local function source(kind,id,prefix)
        local entity=A.Entity(kind,id)
        local side=entity and entity.faction
        if kind=="quest" and (not side or side=="Unknown") then side=((D.QuestGuide or {})[id] or {}).faction end
        if section=="recipes" and not A.RecipeFactionAllows(side) then return end
        previewCount=previewCount+1
        if previewCount>4 then return end
        if kind=="quest" and section~="recipes" then journalQuest(id);return end
        local caption=(prefix or "")..inlineGuideLink({kind=kind,id=id})
        local area,x,y
        if kind=="npc" then
            area,x,y=A.NPCLocation(id,(section=="trainers" or section=="vendors") and ui.activeProfessionMap or nil)
            local n=D.NPCs[id]
            if n and n.faction then caption=caption.." • "..(({A="Alliance",H="Horde",AH="Both"})[n.faction] or n.faction) end
            if area then caption=caption.." • "..((C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)) or tostring(area))..string.format(" %.1f, %.1f",x,y) end
        end
        local r=guideLine(caption)
        if area then
            r.text:SetWidth(r:GetWidth()-48)
            fitRow(ui.detail,r,28,8)
            A.SourcePin(r,kind,id,area,x,y)
        end
    end
    local function acquisitions(kind,id)
        local found=false
        for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
            local ft,fi,tt,ti,k=A.Edge(n)
            if tt==kind and ti==id and (k=="Teaches" or k=="Sells" or k=="Drops" or k=="Contains" or k=="Rewards") then
                found=true;if kind~="recipe" or ft~="quest" then source(ft,fi,A.RelationLabel(k,true)) end
                if ft=="item" and k=="Teaches" then
                    for _,sn in ipairs(A.EdgesFor("item",fi) or {}) do
                        local st,si,dt,di,sk=A.Edge(sn)
                        if dt=="item" and di==fi and (sk=="Sells" or sk=="Drops" or sk=="Contains" or sk=="Rewards") and st~="quest" then source(st,si,A.RelationLabel(sk,true)) end
                    end
                end
            end
        end
        if not found and kind=="recipe" then
            local recipe=D.Recipes[id]
            for _,method in ipairs(recipe.acquisition or {}) do
                local label=method:sub(1,1):upper()..method:sub(2)
                guideLine(method=="trainer" and (A.L("Training: ")..(recipe.profession or A.L("Profession"))..A.L(" trainer")) or (A.L("Source: ")..label))
                found=true
            end
        end
        if not found then text(A.L("Acquisition details are being added. A missing source does not mean unavailable."),30) end
    end
    local kind=section=="recipes" and "recipe" or section=="quests" and "quest" or (section=="trainers" or section=="vendors") and "npc" or "item"
    local low,high
    if section=="recipes" then
        state.recipeTypes=state.recipeTypes or {}
        local types={};for id in pairs(c.recipes) do types[(D.Recipes[id] or {}).recipeType or "Other"]=true end
        local order=profession=="Alchemy" and {"Flasks","Elixirs","Potions","Other","Camping"} or sorted(types)
        local buttons={{value="All",label="All"}}
        for _,name in ipairs(order) do buttons[#buttons+1]={value=name,label=name} end
        local function refresh() state.referencePage=1;ui.detailScroll:SetVerticalScroll(0);render() end
        tabStrip(buttons,state.recipeTypes[profession] or "All",function(v) state.recipeTypes[profession]=v;refresh() end,math.min(7,#buttons))
        local sources={{"All","All sources"},{"Vendor","Vendors"},{"Favor","Merchant's Favor"},{"Drop","Drops"},{"Trainer","Trainers"},{"Quest","Quests"}}
        local sourceName="All sources"
        for _,option in ipairs(sources) do if option[1]==state.recipeSource then sourceName=option[2] end end
        local known=ForeverDB_Config.hideKnownRecipes and "Unlearned" or (state.onlyKnown and "Known" or "All recipes")
        local faction=state.recipeFaction or (UnitFactionGroup and UnitFactionGroup("player")) or "Both"
        tabStrip({{value="source",label=sourceName.."  v"},{value="known",label=known.."  v"},{value="faction",label=faction.."  v"},{value="columns",label="Columns"}},nil,function(key,b)
            if key=="source" then choose(b,sources,function(v) state.recipeSource=v;refresh() end)
            elseif key=="known" then choose(b,{"All recipes","Known","Unlearned"},function(v)
                ForeverDB_Config.hideKnownRecipes=v=="Unlearned";state.onlyKnown=v=="Known";refresh()
            end)
            elseif key=="faction" then choose(b,{"Alliance","Horde","Both"},function(v) state.recipeFaction=v;refresh() end)
            elseif key=="columns" then A.ToggleColumnPicker("recipesTable") end
        end,4)
    end
    local ids,summaries={},{}
    for id in pairs(c[section] or {}) do
        local e=A.Entity(kind,id)
        if kind=="recipe" then
            local mode=state.recipeSource or "All"
            local match=A.NameMatches(e.name,state.query,id)
            local entries=A.RecipeSources(id)
            local eligible=mode=="All" and #entries==0
            for _,entry in ipairs(entries) do
                local favor=entry.label=="Vendor" and (e.favorOffers or {})[entry.id]
                local entity=A.Entity(entry.kind,entry.id)
                local side=entity and entity.faction
                if entry.kind=="quest" and (not side or side=="Unknown") then side=((D.QuestGuide or {})[entry.id] or {}).faction end
                if A.RecipeFactionAllows(side) and (mode=="All" or entry.label==mode or (mode=="Favor" and favor)) then
                    eligible=true
                    local caption=recipeSourceText(id,entry)
                    if not summaries[id] or A.NameMatches(caption,state.query) and state.query~="" then summaries[id]=caption end
                    if A.NameMatches(caption,state.query) then match=true end
                    if match and (not state.query or state.query=="") then break end
                end
            end
            if #entries==0 and mode~="Favor" then
                for _,method in ipairs(e.acquisition or {}) do
                    if mode=="All" or method==mode:lower() then
                        eligible=true;summaries[id]=method:sub(1,1):upper()..method:sub(2);break
                    end
                end
            end
            local typ=state.recipeTypes[profession]
            if eligible and match and (not typ or typ=="All" or typ==(e.recipeType or "Other")) then
                local learned=A.RecipeLearned(id)
                if ForeverDB_Config.hideKnownRecipes and not learned or not ForeverDB_Config.hideKnownRecipes and (not state.onlyKnown or learned) then ids[#ids+1]=id end
            end
        else
            if (kind~="npc" or not ui.activeProfessionMap or A.ProfessionNPCArea(e,ui.activeProfessionMap)) and (not low or (e and e.skill and e.skill>=low and e.skill<=high)) and A.NameMatches(A.Name(kind,id),state.query,id) and (kind~="quest" or A.QuestVisible(id)) and (kind~="npc" or A.FactionVisible(e and (({A="Alliance",H="Horde",AH="Both"})[e.faction] or e.faction))) then ids[#ids+1]=id end
        end
    end
    local layout
    if kind=="recipe" then
        layout=A.BrowseHeader("recipesTable",{"Item created","Recipe","Skill","Source"},{.31,.30,.08,.31})
        A.BrowseSort(layout,ids,function(id,column)
            local e=D.Recipes[id]
            if column==3 then return e.skill end
            if column==4 then return summaries[id] end
            local output,manual=A.RecipeTableItems(id)
            if column==1 then return output and A.Name("item",output) end
            return manual and A.Name("item",manual) or e.name
        end,function(id) return D.Recipes[id].name end)
    else
        table.sort(ids,function(a,b) return A.Name(kind,a)<A.Name(kind,b) end)
    end
    local pages=math.max(1,math.ceil(#ids/40));state.referencePage=math.min(state.referencePage or 1,pages)
    listPager("referencePage",pages,#ids)
    for pos=(state.referencePage-1)*40+1,math.min(#ids,state.referencePage*40) do
        local id=ids[pos];local e=A.Entity(kind,id);local key="profession:"..profession..":"..section..":"..id
        if kind=="quest" then journalQuest(id)
        else
            local zone
            if kind=="npc" and e and e.zone then
                zone=C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(e.zone)
                if not zone and D.Maps[e.zone] then zone=professionZoneName(D.Maps[e.zone]) end
            end
            local r=row(ui.detail,(state.expanded[key] and "[-] " or "[+] ")..A.Label(kind,id)..(e and e.skill and (A.L(" • Skill ")..e.skill) or "")..(kind=="recipe" and ("    "..(summaries[id] or A.L("Source unknown"))) or (zone and (" · "..zone) or "")),function()
                if kind=="recipe" and state.openRecipe and state.openRecipe~=key then state.expanded[state.openRecipe]=nil end
                state.expanded[key]=not state.expanded[key]
                if kind=="recipe" then state.openRecipe=state.expanded[key] and key or nil end
                render()
            end,kind,id,0,30)
            if kind=="recipe" then
                local output,manual=A.RecipeTableItems(id)
                local learned=A.RecipeLearned(id)
                if output then
                    local _,_,_,icon=A.Item(output)
                    r.icon:SetTexture(icon)
                else
                    r.icon:Hide();r.iconBorder:Hide()
                end
                local recipeLabel=e.name
                if manual then
                    local name,_,_,icon=A.Item(manual)
                    recipeLabel="|T"..icon..":18:18|t "..name
                end
                r.recipeChevron=r.recipeChevron or r:CreateFontString(nil,"OVERLAY","GameFontNormal")
                r.recipeChevron:SetPoint("LEFT",r,"LEFT",8,0)
                r.recipeChevron:SetText(A.L(state.expanded[key] and "-" or ">"));r.recipeChevron:Show()
                r.iconBorder:ClearAllPoints();r.iconBorder:SetPoint("LEFT",25,0)
                local marker=learned and "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t " or "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14:14|t "
                A.BrowseCells(layout,r,{marker..(output and A.Name("item",output) or "—"),
                    recipeLabel,tostring(e.skill or "—"),summaries[id] or "Source unknown"})
                if learned then r:SetBackdropColor(.07,.21,.12,1);r.accent:SetColorTexture(.27,.82,.46,1)
                else r:SetBackdropColor(.22,.07,.07,1);r.accent:SetColorTexture(1,.1,.1,1) end
            else favoriteButton(r,kind,id) end
            if state.expanded[key] then
                previewCount=0
                if kind=="recipe" then
                    local mats={};for _,iid in ipairs(sorted(e.reagents)) do mats[#mats+1]=inlineGuideLink({kind="item",id=iid}).." × "..e.reagents[iid] end
                    if #mats>0 then guideLine(A.L("Reagents: ")..table.concat(mats," • ")) end
                    for _,n in ipairs(A.EdgesFor(kind,id) or {}) do local ft,fi,tt,ti,k=A.Edge(n);if ft=="recipe" and fi==id and k=="Crafts" then source(tt,ti,"Creates: ") end end
                    local shown=0
                    local _,manual=A.RecipeTableItems(id)
                    if manual then source("item",manual,"Learned from: ") end
                    for _,entry in ipairs(A.RecipeSources(id)) do
                        local npc=entry.kind=="npc" and D.NPCs[entry.id]
                        local quest=entry.kind=="quest" and D.Quests[entry.id]
                        if A.RecipeFactionAllows(npc and npc.faction or quest and quest.faction) then
                            shown=shown+1
                            if shown<=2 then source(entry.kind,entry.id,entry.label.."  •  ") end
                        end
                    end
                    row(ui.detail,shown>2 and A.L("Show all sources  ›") or A.L("Open recipe card  ›"),function()
                        A.Open(kind,id,nil,shown>2 and "sources" or nil)
                    end)
                elseif kind=="npc" then
                    source(kind,id)
                    for _,rank in ipairs(e and e.professionRanks or {}) do guideLine(inlineGuideLink({kind="spell",id=rank.spellID,label=rank.name.." — "..rank.rank})..(rank.requiredSkill and (A.L(" • Skill ")..rank.requiredSkill) or "")) end
                    local found=false
                    for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
                        local ft,fi,tt,ti,k=A.Edge(n)
                        if ft=="npc" and fi==id and ((k=="Teaches" and tt=="recipe" and c.recipes[ti]) or (k=="Sells" and tt=="item" and c.manuals[ti])) then found=true;source(tt,ti,A.RelationLabel(k,false)) end
                    end
                    if not found then text(A.L("Service details are being added in updates."),28) end
                elseif section=="items" then
                    for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
                        local ft,fi,tt,ti,k=A.Edge(n)
                        if ft=="recipe" and tt=="item" and ti==id and k=="Crafts" and c.recipes[fi] then
                            source(ft,fi,"Created by: ");acquisitions(ft,fi)
                        elseif ft=="item" and fi==id and k=="Reagent" then source(tt,ti,"Used for: ")
                        elseif tt=="item" and ti==id and k=="Drops" then source(ft,fi,"Dropped by: ") end
                    end
                else acquisitions(kind,id) end
                if kind~="recipe" and previewCount>4 then row(ui.detail,A.L("Show all on card  ›"),function() A.Open(kind,id) end) end
            end
        end
    end
    if #ids==0 then text(A.L("No recorded entries match. More relationships will be added as they are verified."),35) end
    return true
end

-- Rank-specific directions from the Forever WoW-professions guides.
-- Keep these leveling hints separate from captured NPC training services.
local rankVisits={
    Alchemy={Expert={{4160,"Darnassus"}},Artisan={{7948,"Feathermoon Stronghold, Feralas"},{1386,"Stonard, Swamp of Sorrows"},{259585,"Emerald Sanctuary, Felwood"}}},
    Blacksmithing={Artisan={{2836,"Booty Bay, Stranglethorn Vale"}}},
    Enchanting={Artisan={{11073,"Uldaman, Badlands. Clear her room to make her appear"}}},
    Engineering={Expert={{5174,"Ironforge"}},Artisan={{8736,"Gadgetzan, Tanaris, outside the inn"},{249235,"Mount Hyjal"}}},
    Leatherworking={Journeyman={{5564,"Stormwind City"}},Expert={{4212,"Darnassus"}},
        Artisan={{11097,"Aerie Peak, The Hinterlands"},{11098,"Camp Mojache, Feralas"}}},
    Tailoring={Expert={{1346,"Stormwind City"}},Artisan={{11052,"Theramore, Dustwallow Marsh"},{2399,"Tarren Mill, Hillsbrad Foothills"}}}
}
local function levelingTip(profession,stage)
    local function ref(kind,id) return inlineGuideLink({kind=kind,id=id}) end
    local function side(faction,content)
        if A.FactionVisible(faction) then guideLine(faction.." • "..content) end
    end
    if profession=="First Aid" and stage==3 then
        guideLine(A.L("Read ")..ref("item",16084)..A.L(" to raise your cap to 225. Buy the next two manuals on the same trip."))
        side("Alliance",ref("npc",2805).." in Stromgarde Keep, Arathi Highlands.")
        side("Horde",ref("npc",13476).." in Brackenwall Village, Dustwallow Marsh.")
        guideLine(A.L("At 180 read ")..ref("item",16112)..A.L(". At 210 read ")..ref("item",16113)..".")
    elseif profession=="First Aid" and stage==4 then
        guideLine(A.L("At character level 35 and First Aid 225, complete your faction’s Triage quest to raise your cap to 300."))
        side("Alliance",ref("quest",6624).." with "..ref("npc",12939).." in Theramore, Dustwallow Marsh.")
        side("Horde",ref("quest",6622).." with "..ref("npc",12920).." in Hammerfall, Arathi Highlands.")

    elseif profession=="Fishing" and stage==3 then
        guideLine(A.L("Buy ")..ref("item",16083)..A.L(" from ")..ref("npc",2626)..A.L(" in Booty Bay, Stranglethorn Vale. Read it to raise your cap to 225."))
    elseif profession=="Fishing" and stage==4 then
        guideLine(A.L("At level 35 and Fishing 225, visit ")..ref("npc",12919)..A.L(" in Dustwallow Marsh. Accept ")..ref("quest",6607)..A.L(", catch the four quest fish and return to him."))
    elseif profession=="Cooking" and stage==3 then
        guideLine(A.L("Read ")..ref("item",16072)..A.L(" to raise your Cooking cap to 225."))
        side("Alliance",ref("npc",3955).." sells the book in Ashenvale.")
        side("Horde",ref("npc",12033).." sells the book in Shadowprey Village, Desolace.")
    elseif profession=="Cooking" and stage==4 then
        guideLine(A.L("At level 35 and Cooking 225, take ")..ref("quest",6610)..A.L(" from ")..ref("npc",8125)..A.L(" in Gadgetzan, Tanaris."))
        guideLine(A.L("Bring 12 ")..ref("item",12207)..", 10 "..ref("item",7974)..A.L(" and 20 ")..ref("item",8932)..".")
    else
        local rank=({"Apprentice","Journeyman","Expert","Artisan"})[stage]
        local cap=({75,150,225,300})[stage]
        guideLine(A.L("Learn ")..rank.." "..profession..A.L(" to raise your skill cap to ")..cap..".")
        local shown={}
        local labels={A="Alliance",H="Horde",AH="Both factions"}
        local visits=rankVisits[profession] and rankVisits[profession][rank]
        for _,visit in ipairs(visits or {}) do
            local npc=D.NPCs[visit[1]]
            if npc and A.FactionVisible(npc.faction) then
                local label=labels[npc.faction] or "Trainer"
                guideLine(label.." • "..ref("npc",visit[1])..A.L(" in ")..visit[2])
                shown[label]=true
            end
        end
        if visits and stage==4 then guideLine(A.L("You can learn Artisan at character level 35 and profession skill 200.")) end
        for _,id in ipairs(sorted(A.ProfessionCatalog(profession).trainers)) do
            local n=D.NPCs[id]
            for _,service in ipairs(n and n.professionRanks or {}) do
                if service.name==profession and service.rank and service.rank:match("^%s*(.-)%s*$")==rank and A.FactionVisible(n.faction) then
                    local faction=labels[n.faction] or "Trainer"
                    if not shown[faction] then
                        shown[faction]=true
                        local area=A.NPCLocation(id)
                        local map=area and D.Maps[area]
                        guideLine(faction.." • "..ref("npc",id)..(map and (A.L(" in ")..professionZoneName(map)) or "")..(service.requiredSkill and (A.L(" • Available at skill ")..service.requiredSkill) or ""))
                    end
                end
            end
        end
        if not next(shown) then
            row(ui.detail,A.L("Browse ")..profession..A.L(" trainers and check available ranks"),function()
                state.professionSections[profession]="trainers";state.referencePage=1
                ui.detailScroll:SetVerticalScroll(0);render()
            end)
        end
    end
end
local function professionGuide()
    ui.page:SetText("")
    local guides={}
    for name,steps in pairs(D.ProfessionGuides or {}) do guides[name]=steps end
    for _,r in pairs(D.Recipes) do if r.profession then guides[r.profession]=guides[r.profession] or {} end end
    for _,n in pairs(D.NPCs) do if n.trainerProfession then guides[n.trainerProfession]=guides[n.trainerProfession] or {} end end
    for name in pairs(D.SecondaryGuides or {}) do guides[name]=guides[name] or {} end
    local profession=state.pageFilter
    if profession=="All" then
        heading(A.L("Profession Guides"))
        local names=sorted(professionIcons)
        local width=ui.detail:GetWidth()/4
        for i=1,#names,4 do
            local base=row(ui.detail,"",nil,nil,nil,0,84)
            base.controls=base.controls or {}
            for col=0,3 do
                local name=names[i+col]
                if name then
                    local chosen=name
                    local b=base.controls[col+1]
                    if not b then b=button(base,"",0,0,width-6,function() end);base.controls[col+1]=b end
                    resetControl(b)
                    b:ClearAllPoints();b:SetPoint("TOPLEFT",col*width,0);b:SetSize(width-6,78)
                    b:SetText(A.L("|cffffd100"..name.."|r"));b.caption:SetFontObject(HeadingFont);b.professionTile=name
                    b.picture=b.picture or b:CreateTexture(nil,"ARTWORK")
                    b.picture:ClearAllPoints();b.picture:SetPoint("LEFT",12,0);b.picture:SetSize(42,42)
                    b.picture:SetTexture(professionIcons[name]);b.picture:SetTexCoord(.08,.92,.08,.92);b.picture:Show()
                    b.caption:ClearAllPoints();b.caption:SetPoint("LEFT",64,0);b.caption:SetWidth(width-80);b.caption:SetJustifyH("LEFT")
                    b:SetScript("OnClick",function()
                        A.CaptureNavigationScroll();state.professionSections=state.professionSections or {};state.professionSections[chosen]="recipes";state.pageFilter=chosen;state.professionRange="All skills"
                        ui.detailScroll:SetVerticalScroll(0);render()
                    end)
                    b:Show()
                end
            end
        end
        return
    end
    heading((professionIcons[profession] and ("|T"..professionIcons[profession]..A.L(":20:20|t  ")) or "")..profession..A.L(" • Profession reference"))
    if professionReference(profession) then return end
    local steps=guides[profession] or {}
    local fishing=profession=="Fishing" and D.SecondaryGuides and D.SecondaryGuides.Fishing
    local ranges={{value="All skills",label="All skills"},{value="1–75",label="1–75"},{value="75–150",label="75–150"},{value="150–225",label="150–225"},{value="225–300",label="225–300"}}
    tabStrip(ranges,state.professionRange or "All skills",function(value) state.professionRange=value;ui.detailScroll:SetVerticalScroll(0);render() end,5)
    local low,high=(state.professionRange or ""):match("(%d+)%D+(%d+)")
    low=tonumber(low)
    local count=0
    for stage=1,4 do
        local first=({1,75,150,225})[stage]
        local last=stage*75
        if not low or low==first then
            heading(first.."–"..last.." • "..({"Apprentice","Journeyman","Expert","Artisan"})[stage])
            levelingTip(profession,stage)
            for _,route in ipairs(A.GatheringRoutes[profession] or {}) do
                if route[1]<last and route[2]>first and A.NameMatches(route[3],state.query) then
                    guideLine(math.max(first,route[1]).."–"..math.min(last,route[2]).." • "..route[3])
                    count=count+1
                end
            end
            for _,route in ipairs(fishing and fishing.routes or {}) do
                if route.low<last and route.high>first and A.NameMatches(route.text,state.query) then
                    guideLine(route.low.."–"..route.high.." • "..route.text);count=count+1
                end
            end
            for _,step in ipairs(steps) do
                if step.low<last and (step.low>=first or (stage==1 and step.low==0) or (low and step.high>first)) and (A.NameMatches(step.name,state.query,step.id) or A.NameMatches(step.materials,state.query)) then
                    count=count+1
                    guideLine("|cffbbbbbb"..step.low.."–"..step.high..A.L("|r  •  ")..inlineGuideLink({kind=step.kind=="spell" and D.Recipes[step.id] and "recipe" or step.kind,id=step.id,label=step.name})..(step.crafts and ("  × "..step.crafts..A.L(" crafts")) or ""))
                    if profession=="First Aid" and (step.low==240 or step.low==260 or step.low==290) then
                        if A.FactionVisible("Alliance") then guideLine(A.L("After Triage • ")..inlineGuideLink({kind="npc",id=12939})..A.L(" in Theramore, Dustwallow Marsh • ")..step.low..A.L(" First Aid")) end
                        if A.FactionVisible("Horde") then guideLine(A.L("After Triage • ")..inlineGuideLink({kind="npc",id=12920})..A.L(" in Hammerfall, Arathi Highlands • ")..step.low..A.L(" First Aid")) end
                    end
                    local materials=step.materials
                    -- Substitute known material labels once, without interpreting names as Lua patterns.
                    local pieces={}; local cursor=1
                    while cursor<=#materials do
                        local first,last,chosen
                        for _,ref in ipairs(step.materialLinks or {}) do
                            local a,b=materials:find(ref.name,cursor,true)
                            if a and (not first or a<first) then first,last,chosen=a,b,ref end
                        end
                        if not first then pieces[#pieces+1]=materials:sub(cursor);break end
                        pieces[#pieces+1]=materials:sub(cursor,first-1)
                        pieces[#pieces+1]=inlineGuideLink({kind="item",id=chosen.id,label=chosen.name})
                        cursor=last+1
                    end
                    guideLine(A.L("Materials: ")..table.concat(pieces))
                end
            end
        end
    end
    if count==0 and state.query~="" then text(A.L("No recorded steps match this search."),30) end
end
local function listRows(entries)
    local last=math.max(1,math.ceil(#entries/PAGE_ROWS)); state.page=math.min(state.page,last)
    state.results=entries
    local browser=databaseBrowser()
    if browser and state.entity then return end
    if browser or ui.leftPanel:IsShown() then listPager("page",last,#entries) end
    if browser then professionTabs() end
    for i=(state.page-1)*PAGE_ROWS+1,math.min(#entries,state.page*PAGE_ROWS) do
        local e=entries[i]
        local r=row(browser and ui.detail or ui.list,((state.tab=="Database" and (state.dbType or "All")=="All") and ("|cffababab"..(e.kindLabel or e.kind)..A.L("|r  ")) or "")..(e.label or (e.kind and A.Label(e.kind,e.id)) or e.name),function(mouse)
            if e.action then e.action(mouse) elseif e.kind=="quest" then A.OpenQuestOutcomes(e.id) else A.Open(e.kind,e.id) end
        end,e.kind,e.id,0,29)
        r.text:SetWidth(r:GetWidth()-105)
        if not r.meta then
            r.meta=label(r,"",0,0,70,"GameFontDisableSmall")
            r.meta:SetJustifyH("RIGHT"); r.meta:SetJustifyV("MIDDLE")
        end
        local entity=e.kind and A.Entity(e.kind,e.id)
        local shortMeta=""
        if e.faction then shortMeta=factionLabel(e.faction)
        elseif entity then
            if e.kind=="quest" and A.QuestDone(e.id) then shortMeta="|cff34d399Done|r"
            elseif entity.skill then shortMeta=skillColor(entity.skill).."Sk "..entity.skill.."|r"
            elseif entity.level and entity.level>0 then shortMeta="|cffffd100Lv "..entity.level.."|r" end
        end
        r.meta:SetText(A.L(shortMeta)); r.meta:Show()
        if browser and state.tab=="Database" then
            r.text:SetWidth(r:GetWidth()*.43)
            r.meta:ClearAllPoints();r.meta:SetPoint("RIGHT",r,"RIGHT",-10,0)
            r.meta:SetWidth(r:GetWidth()*.53);r.meta:SetJustifyH("LEFT")
            r.meta:SetText(A.L(A.DatabaseSummary(e)))
        elseif browser then
            local fields={}
            if entity then
                if entity.profession or entity.trainerProfession then
                    fields[#fields+1]="|cffffd100"..(entity.profession or entity.trainerProfession).."|r"
                end
                if e.kind=="npc" and entity.faction then
                    local fl=({A="|cff60a5faAlliance|r",Alliance="|cff60a5faAlliance|r",H="|cfff87171Horde|r",Horde="|cfff87171Horde|r",AH="|cffa3a3a8Both|r"})[entity.faction]
                    if fl then fields[#fields+1]=fl end
                end
                local areas=sorted(entity.spawns)
                if e.kind=="npc" and ui.activeProfessionMap then areas[1]=A.ProfessionNPCArea(entity,ui.activeProfessionMap) or areas[1] end
                if areas[1] then
                    fields[#fields+1]="|cffa3a3a8"..((C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(areas[1])) or tostring(areas[1])).."|r"
                end
                if e.kind=="quest" and A.QuestDone(e.id) then
                    fields[#fields+1]="|cff34d399Completed|r"
                end
                if entity.skill then
                    fields[#fields+1]=skillColor(entity.skill).."Skill "..entity.skill.."|r"
                elseif entity.level and entity.level>0 then
                    fields[#fields+1]="|cffffd100"..(e.kind=="item" and "iLvl " or "Lv ")..entity.level.."|r"
                end
                if e.kind=="item" and entity.required and entity.required>0 then
                    fields[#fields+1]="|cffa3a3a8Req "..entity.required.."|r"
                end
            end
            r.text:SetWidth(r:GetWidth()-420);r.meta:ClearAllPoints();r.meta:SetPoint("RIGHT",r,"RIGHT",-12,0);r.meta:SetWidth(390);r.meta:SetText(A.L(table.concat(fields,"  •  ")));r.meta:SetJustifyH("RIGHT")
        else
            r.meta:ClearAllPoints();r.meta:SetPoint("RIGHT",r,"RIGHT",-10,0);r.meta:SetWidth(72)
        end
        if e.faction then
            if e.faction=="Alliance" then
                r:SetBackdropColor(.07,.11,.18,.98); r.accent:SetColorTexture(.28,.60,.98,1); r.accent:Show()
            elseif e.faction=="Horde" then
                r:SetBackdropColor(.18,.08,.09,.98); r.accent:SetColorTexture(.92,.30,.30,1); r.accent:Show()
            else
                r:SetBackdropColor(.10,.10,.11,.98); r.accent:SetColorTexture(unpack(Style.Gold)); r.accent:Show()
            end
        end
    end
end
-- Summaries resolve only the visible page through the shared relationship index.
function A.DatabaseSummary(entry)
    if entry.summary then return entry.summary end
    local kind,id=entry.kind,entry.id
    local entity=A.Entity(kind,id)
    local function zone(area)
        return area and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
    end
    local function join(a,b)
        if a and a~="" and b and b~="" then return a.."  •  "..b end
        return a and a~="" and a or b or ""
    end
    local function source(label,k,i)
        return join(label.." "..A.Name(k,i),k=="npc" and (zone((D.NPCs[i] or {}).zone) or zone(A.NPCLocation(i))) or nil)
    end
    if kind=="item" then
        local water=D.FishingLocations[id] and D.FishingLocations[id][1]
        if water then return join("Fish in "..(zone(water[1]) or water[3]),water[2]) end
        if D.LibraryBooks[id] then return join("Library book",D.LibraryBooks[id].zone) end
        if id==11040 then return "Turn in 10 for "..A.Name("item",11887) end
    elseif kind=="npc" then
        return join(entity.trainerProfession and entity.trainerProfession.." trainer" or entity.title,zone(entity.zone) or zone(A.NPCLocation(id))) 
    elseif kind=="recipe" then
        local first=A.RecipeSources(id)[1]
        return join(join(entity.profession,entity.skill and ("Skill "..entity.skill)),first and source(first.label,first.kind,first.id) or (entity.acquisition or {})[1])
    end
    local best,rank= nil,99
    for _,n in ipairs(A.EdgesFor(kind,id) or {}) do
        local ft,fi,tt,ti,rel=A.Edge(n)
        local incoming=tt==kind and ti==id
        local k,i=incoming and ft or tt,incoming and fi or ti
        local priority,label
        if incoming then
            if rel=="Starts" and kind=="quest" then priority,label=1,"Starts at"
            elseif rel=="Sells" then priority,label=2,"Sold by"
            elseif rel=="Rewards" then priority,label=3,"Reward from"
            elseif rel=="Crafts" then priority,label=4,"Made by"
            elseif rel=="Contains" then priority,label=5,"Found in"
            elseif rel=="Drops" then priority,label=6,"Drop from" end
        elseif rel=="Teaches" then priority,label=1,"Teaches"
        elseif rel=="Starts" then priority,label=2,"Starts"
        elseif rel=="QuestItem" then priority,label=3,"Used for"
        elseif rel=="Contains" then priority,label=7,"Contains"
        elseif rel=="Reagent" then priority,label=8,"Reagent for" end
        if priority and priority<rank then
            rank,best=priority,{label,k,i}
            if rank==1 then break end
        end
    end
    local answer=best and source(unpack(best))
    if kind=="object" then return join(zone(sorted(entity.spawns)[1]),answer) end
    if kind=="quest" then return join(answer,A.QuestDone(id) and "Completed" or nil) end
    return answer or (entity.level and entity.level>0 and "Item level "..entity.level) or ""
end

function A.DrawDatabaseResults()
    local scope=state.dbType or "All"
    local query=(state.query or ""):match("^%s*(.-)%s*$")
    if scope=="Books" and query=="" then A.DrawBookCollection();return end
    if scope=="Recipes" then
        row(ui.detail,A.L("Browse profession trainers and vendors"),function() selectTab("Recipes") end,nil,nil,0,26)
    end
    if scope=="All" and query=="" then
        state.results={}
        text(A.L("Search by name or ID, or choose a type above to browse."),32)
        return
    end
    local cache=ui.databaseSearch
    if not cache or cache.query~=query or cache.scope~=scope or cache.filter~=state.pageFilter or cache.quality~=state.quality or cache.slot~=state.slot then
        local found={}
        for _,kind in ipairs({"item","npc","quest","object","recipe"}) do
            if scope=="All" or dbKinds[scope]==kind or (scope=="Books" and kind=="item") then
                for _,e in ipairs(A.Search(kind,query,scope=="Equipment")) do
                    if (scope~="Books" or D.LibraryBooks[e.id]) and (scope=="All" or A.Matches(kind,e.id,state.pageFilter,state.quality,state.slot)) then
                        found[#found+1]=e
                    end
                end
            end
        end
        if scope=="Attunements" or scope=="All" then
            for id,guide in ipairs(D.Attunements) do
                local match=A.NameMatches(guide.name,query,nil)
                local clue
                if not match and scope=="Attunements" then
                    for _,chain in ipairs(guide.chains) do
                        for _,step in ipairs(chain.steps) do
                            if A.NameMatches(step.name,query,step.id) and A.QuestVisible(step.id) then
                                match=true;clue=step.name;break
                            end
                        end
                        if match then break end
                    end
                end
                if A.FactionVisible(guide.faction) and match then
                    local index=id
                    found[#found+1]={name=guide.name,kindLabel="Attunement",summary=clue or (#guide.chains.." chains  •  "..factionLabel(guide.faction)),
                        action=function() state.attune=index;ui.detailScroll:SetVerticalScroll(0);render() end}
                end
            end
        end
        if scope=="All" then
            local exact=query:lower()
            table.sort(found,function(a,b)
                local an,bn=a.name:lower(),b.name:lower()
                local ae,be=(an==exact or a.exactAlias or false),(bn==exact or b.exactAlias or false)
                if ae~=be then return ae end
                if an~=bn then return an<bn end
                if a.kind~=b.kind then return (a.kind or "")<(b.kind or "") end
                return (a.id or 0)<(b.id or 0)
            end)
        end
        cache={query=query,scope=scope,filter=state.pageFilter,quality=state.quality,slot=state.slot,rows=found}
        ui.databaseSearch=cache
    end
    listRows(cache.rows)
    if #cache.rows==0 then text(A.L("No matches. Try another name, ID, or type."),32) end
end
local function filterEntries(entries)
    local out={}; local q=string.lower(state.query)
    for _,e in ipairs(entries) do if A.NameMatches(e.name or e.label,q,e.id) then out[#out+1]=e end end
    return out
end
local qualities={{"All qualities","All qualities"},{0,"Poor"},{1,"Common"},{2,"Uncommon"},{3,"Rare"},{4,"Epic"},{5,"Legendary"}}
local slots={{"All slots","All slots"},{1,"Head"},{2,"Neck"},{3,"Shoulder"},{5,"Chest"},{6,"Waist"},{7,"Legs"},{8,"Feet"},{9,"Wrist"},{10,"Hands"},{11,"Finger"},{12,"Trinket"},{16,"Back Armor"},{13,"One-hand"},{17,"Two-hand"},{21,"Main hand"},{22,"Off hand"},{14,"Shield"},{15,"Ranged"},{28,"Relic"},{18,"Bag"}}
local pageFilters={Items={"All","Gear","Recipes","Drops","Vendors","Containers","Quests"},Gear={"All","Drops","Vendors","Quests"},NPCs={"All","Drops","Vendors","Quests"},Quests={"All","Completed","Not completed"},Objects={"All","Containers","Quests"},Recipes={"All","Vendors","Drops","Quests"},Attunements={"All","Alliance","Horde","Both"}}
local function choiceLabel(options,value)
    for _,o in ipairs(options) do if type(o)=="table" and o[1]==value then return o[2] end end
    return tostring(value)
end
local levelOptions={"All levels","My level","10–19","20–29","30–39","40–49","50–60","Unknown range"}
function A.DungeonMatchesLevel(name,filter,playerLevel)
    if not filter or filter=="All levels" then return true end
    local range=(D.DungeonLevels or {})[name]
    if filter=="Unknown range" then return not range end
    if not range then return false end
    local low,high
    if filter=="My level" then low=playerLevel or (UnitLevel and UnitLevel("player")); high=low
    else low,high=filter:match("(%d+)%D+(%d+)"); low=tonumber(low);high=tonumber(high) end
    return low and high and range.min<=high and range.max>=low or false
end
function A.JournalCount(count, singular, plural)
    return count.." "..A.L(count==1 and singular or plural)
end
local function dungeonLabel(name)
    local r=(D.DungeonLevels or {})[name]
    return name..(r and (" ("..r.min.."–"..r.max..")") or " (?)")
end
local function journalMatches(name)
    if A.NameMatches(name,state.query) then return true end
    for boss,items in pairs(D.Journal[name] or {}) do
        if A.NameMatches(boss,state.query) then return true end
        for _,id in ipairs(items) do if A.ItemNameMatches(id,state.query) then return true end end
    end
    for _,id in ipairs((D.DungeonQuests or {})[name] or {}) do if A.NameMatches(A.Name("quest",id),state.query,id) then return true end end
    return false
end
local function journalPreferences()
    ForeverDB_Config.journalHidden=ForeverDB_Config.journalHidden or {}
    local hidden=ForeverDB_Config.journalHidden
    if ForeverDB_Config.journalSectionsHidden and ForeverDB_Config.journalSectionsHidden.dungeons then
        for name in pairs(D.Journal) do hidden[name]=true end
        ForeverDB_Config.journalSectionsHidden.dungeons=nil
    end
    return hidden
end
function A.JournalVisible(name)
    return not journalPreferences()[name]
end
function A.JournalDirectory(includeHidden)
    local names={}
    for name in pairs(D.Journal) do
        local range=D.DungeonLevels[name]
        local level60=not ForeverDB_Config.journalOnly60 or (range and range.min<=60 and range.max>=60)
        if includeHidden or (level60 and A.JournalVisible(name) and A.DungeonMatchesLevel(name,state.dungeonLevel) and journalMatches(name)) then names[#names+1]=name end
    end
    table.sort(names,function(a,b)
        local x,y=(D.DungeonLevels or {})[a],(D.DungeonLevels or {})[b]
        local ax,by=x and x.max or -1,y and y.max or -1
        if ax~=by then return ax>by end
        local al,bl=x and x.min or -1,y and y.min or -1
        if al~=bl then return al>bl end
        return a<b
    end)
    return names
end
local function journalSearchActive()
    return state.tab=="Loot Journal" and not state.entity and not state.questTrace and not (state.journalLanding~=false and D.JournalOffers[state.journalCollection])
end
local function selectJournalSuggestion(name)
    if not name or not D.Journal[name] then return end
    state.query="";state.journal=name;state.journalLanding=false;state.boss=nil;state.journalQuest=nil
    state.searchScope="This page";ui.search:SetText(name);ui.search:ClearFocus()
    if menu then menu:Hide() end
    ui.suggestionNames=nil;ui.detailScroll:SetVerticalScroll(0);render()
end
local function journalSuggestions(delta)
    if not journalSearchActive() then return end
    local names=A.JournalDirectory();ui.suggestionNames=names
    ui.suggestionIndex=math.max(1,math.min(#names,(delta and (ui.suggestionIndex or 1)+delta) or 1))
    local options={}
    for i,name in ipairs(names) do options[#options+1]={name,(i==ui.suggestionIndex and "> " or "")..dungeonLabel(name)} end
    if #options==0 then options={{false,"No matching dungeons"}} end
    if menu then menu:Hide() end
    choose(ui.search,options,selectJournalSuggestion,ui.suggestionIndex)
end
function A.DrawJournalOffers(mode)
    local records=D.JournalOffers[mode]
    local groups,visible={},{}
    ui.search:Show()
    local query=state.query or ""
    local group=state.collectionSet or "All groups"
    for _,offer in ipairs(records) do
        groups[offer[3]]=true
        if group=="All groups" or group==offer[3] then
            if query=="" or A.ItemNameMatches(offer[1],query) or A.NameMatches(A.Name("npc",offer[2]),query,offer[2]) then
                visible[#visible+1]=offer
            end
        end
    end
    local pages=math.max(1,math.ceil(#visible/20))
    local page=math.min(state.collectionPage or 1,pages)
    local controls={}
    if page>1 then controls[#controls+1]={label="Previous",value=page-1} end
    controls[#controls+1]={label=page.." / "..pages.."  •  "..#visible.." offers",value="pages"}
    if page<pages then controls[#controls+1]={label="Next",value=page+1} end
    local function refresh()
        state.openJournalOffer=nil
        ui.detailScroll:SetVerticalScroll(0)
        render()
    end
    heading(mode=="PvP rewards" and A.L("Reward groups") or A.L("Factions"),ui.journalRail)
    local choices={{label="All groups",value="All groups"}}
    for _,name in ipairs(sorted(groups)) do choices[#choices+1]={label=name,value=name} end
    tabStrip(choices,group,function(name)
        state.collectionSet=name;state.collectionPage=1;refresh()
    end,1,ui.journalRail)
    tabStrip(controls,nil,function(v,b)
        if v=="pages" then
            local options={}
            for i=1,pages do options[i]={i,"Page "..i} end
            choose(b,options,function(i) state.collectionPage=i;refresh() end)
        else
            state.collectionPage=v
            refresh()
        end
    end,#controls)
    local widths={.31,.24,.24,.17}
    A.TableColumns(row(ui.detail," ",nil,nil,nil,0,26),{"Item","Cost","Vendor","Zone"},widths)
    for i=(page-1)*20+1,math.min(#visible,page*20) do
        local offer=visible[i]
        local item,vendor=offer[1],offer[2]
        local key=vendor.."/"..item
        local open=state.openJournalOffer==key
        local area,x,y=A.NPCLocation(vendor)
        local location=D.JournalVendorLocations[vendor]
        if not area and location then
            area=location[1]
            if D.Maps[area]==location[5] then x,y=location[2],location[3] end
        end
        area=area or D.NPCs[vendor].zone
        local zone=area and area>0 and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
        zone=zone or (location and area==location[1] and location[4]) or (D.Maps[area] and professionZoneName(D.Maps[area])) or "Unrecorded"
        local r=row(ui.detail,A.Name("item",item),function() A.Open("item",item) end,"item",item,0,30)
        r.controls=r.controls or {}
        local more=r.controls.offerDetails
        if not more then more=button(r,"",0,0,24,function() end);r.controls.offerDetails=more end
        more:ClearAllPoints();more:SetPoint("RIGHT",r,"RIGHT",-3,0);more:SetSize(24,22)
        more:SetText(A.L(open and "-" or "+"));more:Show()
        more:SetScript("OnClick",function()
            state.openJournalOffer=not open and key or nil
            render()
        end)
        local shortCost=offer[4]:gsub("Honor Points",function() return A.L("Honor") end):gsub("Warsong Gulch Mark of Honor",function() return A.L("WSG marks") end):gsub("Arathi Basin Mark of Honor",function() return A.L("AB marks") end):gsub("Alterac Valley Mark of Honor",function() return A.L("AV marks") end):gsub("Darkspear Islands Mark of Honor",function() return A.L("DI marks") end)
        A.TableColumns(r,{A.Label("item",item),shortCost,A.Name("npc",vendor),zone},widths)
        if open then
            guideLine(inlineGuideLink({kind="item",id=item}).."  •  "..offer[4])
            guideLine(inlineGuideLink({kind="npc",id=vendor}).."  •  "..zone.."  •  "..offer[3])
            if offer[5]~="" then guideLine(offer[5]) end
            if area and x and y and x>=0 and y>=0 then
                row(ui.detail,string.format("Pin  •  %.1f, %.1f",x,y),function() A.Pin(area,x,y) end,nil,nil,18,24)
            end
            text(offer[6],24)
        end
    end
end


local function journalLanding()
    local mode=state.journalCollection or "Dungeons"
    if mode~="Tiers" and not D.JournalOffers[mode] then mode="Dungeons";state.journalCollection=mode end
    local entries={}
    for _,name in ipairs({"Dungeons","Tiers","PvP rewards","Faction vendors"}) do entries[#entries+1]={label=name,value=name} end
    tabStrip(entries,mode,function(v)
        A.CaptureNavigationScroll()
        if D.JournalOffers[v] or D.JournalOffers[mode] then
            if not D.JournalOffers[mode] then state.directoryQuery=state.query end
            state.query=D.JournalOffers[v] and "" or state.directoryQuery or ""
            state.searchScope="This page"
            ui.search:SetText(state.query)
        end
        ui.journalRailScroll:SetVerticalScroll(0)
        state.journalCollection=v;state.collectionPage=1;state.collectionSet=nil;state.openJournalOffer=nil
        ui.detailScroll:SetVerticalScroll(0);render()
    end,#entries)
    if mode~="Dungeons" then
        ui.search:Hide();ui.searchHint:Hide();ui.searchButton:Hide();ui.journalDropdown:Hide()
        ui.levelFilter:Hide();ui.journal60Button:Hide()
        if D.JournalOffers[mode] then A.DrawJournalOffers(mode);return end
        heading(A.L("Tier sets"),ui.journalRail)
        local choices,selected={},D.JournalTiers[1]
        for _,tier in ipairs(D.JournalTiers) do
            choices[#choices+1]={label=tier[1],value=tier[1]}
            if state.collectionSet==tier[1] then selected=tier end
        end
        if selected then
            tabStrip(choices,selected[1],function(name)
                state.collectionSet=name;ui.detailScroll:SetVerticalScroll(0);render()
            end,1,ui.journalRail)
            heading(selected[1])
            text(A.L("Crafted Artisan's Tier  •  One piece can be equipped"),26)
            for _,id in ipairs(selected[2]) do link("item",id) end
            if #selected[3]>0 then heading(A.L("Set bonuses")) end
            for _,bonus in ipairs(selected[3]) do text(bonus,44) end
        end
        return
    end
    local names=A.JournalDirectory()
    local hidden=journalPreferences()
    if #names==0 then text(A.L("No dungeons match your selections."),32) end
    local columns,gap=3,6
    local width=(ui.detail:GetWidth()-(columns-1)*gap)/columns
    for i=1,#names,columns do
        local base=row(ui.detail,"",nil,nil,nil,0,86);base:SetBackdropColor(0,0,0,0);base:SetBackdropBorderColor(0,0,0,0);base.controls=base.controls or {}
        for col=0,columns-1 do
            local name=names[i+col]
            if name then
                local b=base.controls[col+1]
                if not b then b=button(base,"",0,0,500,function() end);base.controls[col+1]=b end
                resetControl(b)
                b:SetBackdropColor(unpack(Style.Canvas))
                b:SetScript("OnLeave",function(self)
                    self:SetBackdropColor(unpack(Style.Canvas));self:SetBackdropBorderColor(unpack(Style.ButtonBorder))
                end)
                b:ClearAllPoints();b:SetPoint("TOPLEFT",col*(width+gap),0);b:SetSize(width,80)
                b.caption:ClearAllPoints();b.caption:SetPoint("LEFT",b,"LEFT",83,0);b.caption:SetWidth(width-112);b.caption:SetJustifyH("LEFT")
                b.caption:SetFontObject(BodyFont)
                local count=0;for _,id in ipairs(A.DungeonQuestRoots(name)) do if A.QuestVisible(id) then count=count+1 end end
                local bossCount=0;for _ in pairs(D.Journal[name] or {}) do bossCount=bossCount+1 end
                local range=(D.DungeonLevels or {})[name]
                local level=range and (A.L("Level").." "..range.min.."–"..range.max) or A.L("Level unknown")
                b:SetText("|cffffd100"..name.."|r\n"..level.."\n|cffb5b8bf"..A.JournalCount(bossCount,"boss","bosses").."|r\n|cff70c1f5"..A.JournalCount(count,"quest chain","quest chains").."|r")
                if not b.dungeonFav then
                    b.dungeonFav=CreateFrame("Button",nil,b)
                    b.dungeonFav:SetSize(24,24)
                    b.dungeonFav:SetPoint("RIGHT",b,"RIGHT",-9,0)
                    local star=b.dungeonFav:CreateTexture(nil,"ARTWORK")
                    star:SetTexture("Interface\\COMMON\\ReputationStar")
                    star:SetTexCoord(0,0.5,0,0.5)
                    star:SetPoint("CENTER",0,0);star:SetSize(17,17)
                    b.dungeonFav:SetScript("OnEnter",function(self)
                        GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(A.L("Hide this dungeon"));GameTooltip:Show()
                    end)
                    b.dungeonFav:SetScript("OnLeave",function() GameTooltip:Hide() end)
                end
                b.dungeonFav:SetScript("OnClick",function() GameTooltip:Hide();hidden[name]=true;render() end)
                b.dungeonFav:Show()
                if not b.picture then b.picture=b:CreateTexture(nil,"ARTWORK") end
                b.picture:ClearAllPoints();b.picture:SetPoint("LEFT",b,"LEFT",6,0);b.picture:SetSize(70,64)
                local art=((D.JournalVisuals or {}).dungeonTextures or {})[name]
                if art and b.picture:SetTexture(art) then b.picture:SetTexCoord(.05,.95,.27,.83)
                else b.picture:SetTexture("Interface\\AddOns\\F1Forever\\Media\\Navigation\\Dungeons.tga");b.picture:SetTexCoord(0,1,42/256,213/256) end
                b.picture:Show();b:Show();b:SetScript("OnClick",function()
                    state.directoryScroll=ui.detailScroll:GetVerticalScroll();state.journal=name;state.journalLanding=false;state.boss=nil;state.journalQuest=nil
                    ui.detailScroll:SetVerticalScroll(0);render()
                end)
            end
        end
    end
    local count,base=0,nil
    for _,name in ipairs(A.JournalDirectory(true)) do
        if hidden[name] then
            if count==0 then heading(A.L("Hidden dungeons")) end
            local col=count%3
            if col==0 then base=row(ui.detail,"",nil,nil,nil,0,32);base.controls=base.controls or {} end
            local key="restoreDungeon"..col
            local c=base.controls[key]
            if not c then
                c=CreateFrame("CheckButton",nil,base,"UICheckButtonTemplate")
                c.label=c:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                c.label:SetPoint("LEFT",c,"RIGHT",4,0)
                base.controls[key]=c
            end
            c:SetSize(26,26);c:ClearAllPoints();c:SetPoint("LEFT",base,"LEFT",6+col*ui.detail:GetWidth()/3,0)
            c:SetChecked(false);c.label:SetText(A.L(name));c:Show()
            c:SetScript("OnClick",function() hidden[name]=nil;render() end)
            count=count+1
        end
    end
end
local function refreshFilters()
    ui.classSelf:Hide();ui.classArrow:Hide()
    local options=pageFilters[state.tab=="Database" and (state.dbType=="Equipment" and "Gear" or state.dbType) or state.tab]
    if state.tab=="Class Guides" or state.tab=="Talents" or state.tab=="BiS" then options={"All","Druid","Hunter","Mage","Paladin","Priest","Rogue","Shaman","Warlock","Warrior"} end
    if state.tab=="Loot Journal" then
        options={"All"}
        for _,name in ipairs(A.JournalDirectory()) do options[#options+1]={name,dungeonLabel(name)} end
        if state.journal and not A.JournalVisible(state.journal) then state.journal=nil;state.journalLanding=true end
        if state.journalLanding==false and (not state.journal or not A.DungeonMatchesLevel(state.journal,state.dungeonLevel) or not journalMatches(state.journal)) then
            state.journal=options[2] and options[2][1] or nil;state.boss=nil
        end
        ui.levelFilter:Show();ui.levelFilter:SetText(A.L(state.dungeonLevel or A.L("All levels")))
    else ui.levelFilter:Hide() end
    if state.tab=="Favorites" then options={"All","Items","Gear","NPCs","Recipes","Quests","Other"} end
    if state.tab=="Talents" or state.tab=="BiS" or state.tab=="Class Guides" then options=nil end
    if state.tab=="Recipes" then
        options={"All"};local seen={}
        for _,recipe in pairs(D.Recipes) do if recipe.profession then seen[recipe.profession]=true end end
        for _,npc in pairs(D.NPCs) do if npc.trainerProfession then seen[npc.trainerProfession]=true end end
        for _,name in ipairs(sorted(seen)) do options[#options+1]=name end
    end
    ui.filterOptions=options
    if options then ui.filter:Show(); ui.filter:SetText(A.L(A.L("Filter: ")..(state.tab=="Favorites" and state.filter or state.pageFilter).."  v")) else ui.filter:Hide() end
    local itemPage=state.tab=="Items" or state.tab=="Gear" or state.tab=="Recipes" or state.tab=="Loot Journal"
    if itemPage then
        ui.quality:Show(); ui.slot:Show()
        ui.quality:SetText(A.L(choiceLabel(qualities,state.quality).."  v")); ui.slot:SetText(A.L(choiceLabel(slots,state.slot).."  v"))
    else ui.quality:Hide(); ui.slot:Hide() end
    if state.tab=="Loot Journal" then ui.quality:Hide() end
    if state.tab=="Recipes" then ui.quality:Hide();ui.slot:Show();ui.slot:SetText(A.L((state.professionView or A.L("Recipes")).."  v")) end
    if options then ui.reset:Show() else ui.reset:Hide() end
    ui.listMetaHeader:SetText(A.L(state.tab=="Attunements" and A.L("FACTION") or A.L("LEVEL")))
    ui.listMetaHeader:Show()
    local globalSearch=state.searchScope=="All database" and state.query~=""
    local browser=databaseBrowser()
    local wide=state.tab=="Specials" or state.tab=="Books" or state.questTrace or (state.entity and state.entity.kind=="quest") or browser or (not globalSearch and (state.tab=="Overview" or state.tab=="Settings" or state.tab=="Loot Journal" or state.tab=="Talents" or state.tab=="BiS" or state.tab=="Class Guides"))
    local topY=(state.tab=="Specials" or state.tab=="Class Guides" or navGroup(state.tab)=="Settings & Credits") and -115 or -223
    local panelH=(state.tab=="Specials" or state.tab=="Class Guides" or navGroup(state.tab)=="Settings & Credits") and 605 or 497
    if state.tab=="Database" then topY=-182;panelH=538 end
    if state.tab=="Books" then topY=-152;panelH=568 end
    ui.leftPanel:ClearAllPoints(); ui.leftPanel:SetPoint("TOPLEFT",20,-223); ui.leftPanel:SetSize(335,497)
    ui.rightPanel:ClearAllPoints(); ui.rightPanel:SetPoint("TOPLEFT",wide and 20 or 365,topY); ui.rightPanel:SetSize(wide and 1060 or 715,panelH)
    ui.detailScroll:ClearAllPoints(); ui.detailScroll:SetPoint("TOPLEFT",wide and 30 or 375,topY-4); ui.detailScroll:SetPoint("BOTTOMRIGHT",-42,52)
    ui.detail:SetWidth(wide and 1015 or 670)
    if wide then ui.leftPanel:Hide(); ui.previous:Hide(); ui.next:Hide() else ui.leftPanel:Show(); ui.previous:Show(); ui.next:Show() end
    local function place(control,x,y,w)
        control:ClearAllPoints();control:SetPoint("TOPLEFT",ui,"TOPLEFT",x,y);control:SetWidth(w)
        if control.caption then control.caption:SetWidth(w-16) end
    end
    place(ui.category,20,-113,335);place(ui.search,22,-149,238);place(ui.searchButton,266,-149,68);place(ui.searchScope,342,-149,125)
    place(ui.filter,20,-185,335);place(ui.quality,365,-185,160);place(ui.slot,533,-185,160);place(ui.reset,701,-185,130)
    place(ui.levelFilter,365,-185,160)
    ui.resultsButton:Hide();ui.footerNote:SetShown(A.UILocale=="enUS")
    ui.zoneButton:Hide()
    ui.activeProfessionMap=nil
    if state.tab=="Recipes" then
        ui.professionMaps=ui.professionMaps or {}
        if not next(ui.professionMaps) then for _,id in pairs(D.Maps) do ui.professionMaps[id]=true end end
        local mine=not state.professionZone
        local map=state.professionZone
        if mine then map=playerProfessionZone() end
        if type(map)=="number" then ui.activeProfessionMap=map end
        local caption=mine and (map and ("My zone • "..professionZoneName(map)) or "My zone unavailable • All zones") or
            (map=="All" and "All zones" or professionZoneName(map))
        ui.zoneButton:SetText(A.L(caption.."  v"));tabStyle(ui.zoneButton,mine)
        place(ui.zoneButton,746,-119,232);ui.zoneButton:Show()
    end
    if browser then
        place(ui.category,20,-119,158);place(ui.search,188,-119,196);place(ui.searchButton,392,-119,66);place(ui.searchScope,466,-119,112)
        place(ui.filter,586,-119,152);place(ui.quality,746,-119,112);place(ui.slot,866,-119,112);place(ui.reset,986,-119,94)
        ui.rightPanel:ClearAllPoints();ui.rightPanel:SetPoint("TOPLEFT",20,-157);ui.rightPanel:SetSize(1060,523)
        ui.detailScroll:ClearAllPoints();ui.detailScroll:SetPoint("TOPLEFT",30,-161);ui.detailScroll:SetPoint("BOTTOMRIGHT",-42,90)
        if state.tab=="Recipes" then ui.slot:Hide() end
        if state.entity then ui.resultsButton:Show();ui.previous:Hide();ui.next:Hide();ui.page:Hide()
        else ui.previous:Show();ui.next:Show();ui.page:Show() end
        ui.footerNote:Hide()
    else ui.page:Show() end
    if state.tab=="Database" then
        ui.rightPanel:ClearAllPoints();ui.rightPanel:SetPoint("TOPLEFT",20,topY);ui.rightPanel:SetSize(1060,498)
        ui.detailScroll:ClearAllPoints();ui.detailScroll:SetPoint("TOPLEFT",30,topY-4);ui.detailScroll:SetPoint("BOTTOMRIGHT",-42,90)
    end
    local journal=state.tab=="Loot Journal" and not state.entity and not state.questTrace and not globalSearch
    ui.bisHeader:Hide();ui.journalHeader:Hide();ui.journalRailScroll:Hide();ui.journalSearchLabel:Hide()
    ui.journal60Button:Hide();ui.journalSectionLabel:Hide()
    ui.brandLabel:Show();ui.versionLabel:Show()
    ui.journalDropdown:Hide()
    ui.journalRailScroll:ClearAllPoints()
    if state.tab=="Class Guides" and not state.entity and not state.questTrace and not globalSearch then
        ui.bisHeader:ClearAllPoints();ui.bisHeader:SetPoint("TOPLEFT",20,topY);ui.bisHeader:Show()
        local contentY=topY-77
        local section=state.guideSection or "BiS"
        local withRail=section=="BiS" or section=="Enchants" or section=="Guide"
        if withRail then
            ui.journalRailScroll:SetPoint("TOPLEFT",765,contentY-4)
            ui.journalRailScroll:SetSize(300,panelH-81);ui.journalRailScroll:Show()
        end
        ui.rightPanel:ClearAllPoints();ui.rightPanel:SetPoint("TOPLEFT",20,contentY);ui.rightPanel:SetSize(withRail and 730 or 1060,panelH-77)
        ui.detailScroll:ClearAllPoints();ui.detailScroll:SetPoint("TOPLEFT",30,contentY-4);ui.detailScroll:SetPoint("BOTTOMRIGHT",ui.rightPanel,"BOTTOMRIGHT",-20,4)
        ui.detail:SetWidth(withRail and 700 or 1015)
    else
        ui.journalRailScroll:SetPoint("TOPLEFT",765,-269);ui.journalRailScroll:SetSize(300,451)
    end
    if journal and state.journalLanding==false then
        place(ui.search,20,-119,230);place(ui.searchButton,258,-119,68);place(ui.searchScope,334,-119,125)
        place(ui.filter,467,-119,280);place(ui.levelFilter,755,-119,120);place(ui.slot,883,-119,100);place(ui.reset,991,-119,89)
        ui.filter:SetText(A.L((state.journal or A.L("Choose dungeon")).."  v"))
        ui.leftPanel:Hide();ui.previous:Hide();ui.next:Hide();ui.page:Hide()
        ui.journalHeader:Show();ui.journalRailScroll:Show()
        -- Reset rail scroll when switching between boss list and a quest's chain, not when picking a step.
        local railKey=(state.boss=="__quests") and "questtree" or "bosses"
        if state.railDungeon~=state.journal or state.railKey~=railKey then
            ui.journalRailScroll:SetVerticalScroll(0);state.railDungeon=state.journal;state.railKey=railKey
        end
        -- The boss title or step title heads the panel; the generic DETAILS band is not repeated.
        ui.rightPanel:ClearAllPoints();ui.rightPanel:SetPoint("TOPLEFT",20,-269);ui.rightPanel:SetSize(730,451)
        ui.detailScroll:ClearAllPoints();ui.detailScroll:SetPoint("TOPLEFT",30,-277);ui.detailScroll:SetPoint("BOTTOMRIGHT",ui.rightPanel,"BOTTOMRIGHT",-20,4)
        ui.detail:SetWidth(700)
    end
    if journal and (state.journalLanding~=false) then
        place(ui.levelFilter,210,-119,160)
        ui.filter:Hide();ui.slot:Hide();ui.reset:Hide();ui.previous:Hide();ui.next:Hide();ui.page:Hide()
        ui.rightPanel:ClearAllPoints();ui.rightPanel:SetPoint("TOPLEFT",20,-159);ui.rightPanel:SetSize(1060,561)
        ui.detailScroll:ClearAllPoints();ui.detailScroll:SetPoint("TOPLEFT",30,-165);ui.detailScroll:SetPoint("BOTTOMRIGHT",-42,52);ui.detail:SetWidth(1015)
        ui.journal60Button:SetText(A.L((ForeverDB_Config.journalOnly60 and A.L("[x] ") or "[ ] ")..A.L("Show only 60")));tabStyle(ui.journal60Button,ForeverDB_Config.journalOnly60);ui.journal60Button:Show()
    else ui.search:SetHeight(27) end
    if journal then
        ui.brandLabel:Hide();ui.versionLabel:Hide()
        place(ui.search,28,-119,390);ui.search:SetHeight(28)
        place(ui.journalDropdown,420,-119,30);ui.journalDropdown:Show()
        place(ui.searchScope,340,-119,110)
        ui.journalSectionLabel:Hide()
        place(ui.levelFilter,470,-119,160)
        if state.journalLanding==false then
            ui.filter:Hide();place(ui.levelFilter,470,-119,160);place(ui.slot,635,-119,125);place(ui.reset,942,-119,115)
            if state.boss~="__quests" then
                place(ui.classSelf,770,-119,130);place(ui.classArrow,902,-119,28)
                local selection=A.LootClassFilter()
                local label=selection=="SELF" and "Self" or "All classes"
                for _,c in ipairs(A.LootClasses) do if selection==c[1] then label=c[2] end end
                ui.classSelf:SetText(A.L(label));ui.classSelf:Show();ui.classArrow:Show()
                tabStyle(ui.classSelf,selection=="SELF")
            end
            -- Slot only filters loot; Reset appears once something differs from the defaults.
            if state.boss=="__quests" then ui.slot:Hide() end
            local changed=A.LootClassFilter()~="SELF" or (state.dungeonLevel and state.dungeonLevel~="All levels") or (state.slot and state.slot~="All slots") or (state.query and state.query~="")
            if changed then ui.reset:Show() else ui.reset:Hide() end
        end
    end
    local questInspector=state.questTrace or (state.entity and state.entity.kind=="quest") or
        (journal and state.journalLanding==false and state.boss=="__quests")
    ui.journalRail:SetWidth(300)
    local collection=journal and state.journalLanding~=false and
        (state.journalCollection=="Tiers" or D.JournalOffers[state.journalCollection])
    if collection or questInspector or state.entity then
        local y=collection and -159 or journal and -269 or topY
        local height=collection and 561 or journal and 451 or panelH
        ui.leftPanel:Hide()
        ui.previous:Hide();ui.next:Hide();ui.page:Hide()
        local list=journal and state.boss=="__quests" and state.journalLanding==false and
            (not state.questFocusStep or state.questTreeDungeon~=state.journal)
        if list then ui.journalRailScroll:Hide() else
            ui.journalRail:SetWidth(265)
            ui.journalRailScroll:ClearAllPoints();ui.journalRailScroll:SetPoint("TOPLEFT",799,y-4)
            ui.journalRailScroll:SetSize(265,height-4);ui.journalRailScroll:Show()
        end
        ui.rightPanel:ClearAllPoints();ui.rightPanel:SetPoint("TOPLEFT",20,y);ui.rightPanel:SetSize(list and 1060 or 753,height)
        ui.detailScroll:ClearAllPoints();ui.detailScroll:SetPoint("TOPLEFT",30,y-4);ui.detailScroll:SetPoint("BOTTOMRIGHT",ui.rightPanel,"BOTTOMRIGHT",-24,4)
        ui.detail:SetWidth(list and 1015 or 715)
    end
    local activeNav=(state.tab=="Recipes" and state.professionView=="Guide") and "Profession Guides" or navGroup(state.tab)
    for tab,b in pairs(ui.nav) do tabStyle(b,activeNav==tab) end
    ui.category:Hide()
    for category,b in pairs(ui.dbButtons) do
        if state.tab=="Database" then
            b:Show()
            if category==(state.dbType or "All") then b.selected:Show();b:LockHighlight()
            else b.selected:Hide();b:UnlockHighlight() end
        else b:Hide() end
    end
end
local function favorites()
    local entries={}
    for _,list in ipairs(ForeverDB_Favorites.lists) do
        local l=list
        entries[#entries+1]={name=l.name,action=function() state.list=l.id; state.entity=nil; render() end}
    end
    listRows(entries)
    local list
    for _,l in ipairs(ForeverDB_Favorites.lists) do if l.id==state.list then list=l end end
    if not list then text(A.L("Create a named list above to get started.")); return end
    heading(list.name)
    text(A.L("Right-click an entry to manage its list memberships. Items can belong to multiple lists. Click an item status to change it."),62)
    local fs={"All","Items","Gear","NPCs","Recipes","Quests","Other"}
    row(ui.detail,A.L("Filter: ")..state.filter..A.L(" • Click to change"),function()
        for i,f in ipairs(fs) do if f==state.filter then state.filter=fs[i%#fs+1]; break end end
        render()
    end)
    for _,key in ipairs(sorted(list.entries)) do
        local e=list.entries[key]; local item=e.kind=="item" and D.Items[e.id]
        local f=state.filter
        local visible=f=="All" or (f=="Items" and item) or (f=="Gear" and item and (item.slot or 0)>0) or (f=="Recipes" and item and (item.cls or item.class)==9) or (f=="NPCs" and e.kind=="npc") or (f=="Quests" and e.kind=="quest") or (f=="Other" and e.kind=="object")
        if visible and A.NameMatches(A.Name(e.kind,e.id),state.query,e.id) then
            row(ui.detail,A.Label(e.kind,e.id),function(mouse)
                if mouse=="RightButton" then list.entries[key]=nil; render() else A.Open(e.kind,e.id) end
            end,e.kind,e.id)
            if item then row(ui.detail,A.L("    Status: ")..e.status,function()
                e.status=e.status=="Wanted" and "Obtained" or e.status=="Obtained" and "Equipped" or "Wanted"; render()
            end) end
        end
    end
end
do
    local function control(r,index,caption,x,width,selected,callback)
        r.controls=r.controls or {}
        local key="settings"..index
        local b=r.controls[key]
        if not b then
            b=CreateFrame("Button",nil,r,"UIPanelButtonTemplate")
            r.controls[key]=b
            b.selected=b:CreateTexture(nil,"OVERLAY")
            b.selected:SetPoint("BOTTOMLEFT",4,2);b.selected:SetPoint("BOTTOMRIGHT",-4,2)
            b.selected:SetHeight(2);b.selected:SetColorTexture(1,.79,.16,1)
        end
        b:ClearAllPoints();b:SetPoint("LEFT",r,"LEFT",x,0);b:SetSize(width,24)
        b:SetText(A.L(caption));b:SetScript("OnClick",callback)
        if selected then b.selected:Show();b:LockHighlight() else b.selected:Hide();b:UnlockHighlight() end
        b:Show()
    end

    local function toggle(label,on,save)
        local r=row(ui.detail,label,nil,nil,nil,0,32)
        r.text:SetWidth(r:GetWidth()-170)
        local function set(value)
            if value~=on then save(value);render() end
        end
        control(r,1,"On",r:GetWidth()-153,70,on,function() set(true) end)
        control(r,2,"Off",r:GetWidth()-79,70,not on,function() set(false) end)
    end

    local function preference(label,key,default,after)
        local value=ForeverDB_Config[key]
        if value==nil then value=default end
        toggle(label,value,function(on)
            ForeverDB_Config[key]=on
            if after then after(on) end
        end)
    end

    function A.DrawSettings()
        local section=state.settingsSection or "General"
        local bar=row(ui.detail,"",nil,nil,nil,0,34)
        local sections={"General","Tooltips","Inventory","Prices","Credits"}
        local width=bar:GetWidth()/#sections
        for i,name in ipairs(sections) do
            control(bar,i,name,(i-1)*width,width-4,name==section,function()
                state.settingsSection=name;ui.detailScroll:SetVerticalScroll(0);render()
            end)
        end
        if section=="General" then
            local key=GetBindingKey("CLICK ForeverDBHelpButton:LeftButton") or "Unbound"
            local language=row(ui.detail,A.L("Interface language"),nil,nil,nil,0,34)
            control(language,1,A.UILanguageName.."  v",language:GetWidth()-245,230,false,function(self) A.ShowLanguageMenu(self) end)
            local searchLanguage=row(ui.detail,A.L("Database search language"),nil,nil,nil,0,34)
            control(searchLanguage,1,A.SearchLanguageName.."  v",searchLanguage:GetWidth()-245,230,false,function(self) A.ShowLanguageMenu(self,true) end)
            row(ui.detail,A.L("Help translate on GitHub"),A.CopyTranslationGuide,nil,nil,0,30)
            heading(A.L("Navigation"))
            local r=row(ui.detail,A.L("Lookup key  •  ")..key,nil,nil,nil,0,34)
            local x=r:GetWidth()-402
            control(r,1,"Change keybinding",x,146,false,changeKeybinding)
            control(r,2,"Reset to F1",x+150,116,false,function() A.Bind("F1");render() end)
            control(r,3,"Clear binding",x+270,124,false,function() A.Bind(nil);render() end)
            local favKey=GetBindingKey(A.favoriteAction) or A.L("Unbound")
            local fav=row(ui.detail,A.L("Favorites").."  •  "..favKey,nil,nil,nil,0,34)
            control(fav,1,"Bind",x,146,false,function() changeKeybinding(true) end)
            control(fav,2,"Clear binding",x+270,124,false,function() A.Bind(nil,true);render() end)
            heading(A.L("Quest browsing"))
            local companion=_G["4EVR_NPCon"]
            if companion then
                local r=row(ui.detail,"4EVR_NPCon",nil,nil,nil,0,34)
                control(r,1,"Settings",r:GetWidth()-140,130,false,companion.OpenSettings)
            end
            local function visibilityChanged() state.attune=nil;ui.databaseSearch=nil end
            preference(A.L("Alliance content"),"showAlliance",true,visibilityChanged)
            preference(A.L("Horde content"),"showHorde",true,visibilityChanged)
            preference(A.L("Hide completed quests"),"hideCompletedQuests",false,visibilityChanged)
            text(A.L("Shared and unknown factions remain visible."),28)
        elseif section=="Tooltips" then
            heading(A.L("Item tooltips"))
            preference("WH BiS","showRankTooltips",true)
            preference(A.L("Calculated BiS ranks on tooltips"),"showCalculatedBiS",false)
            local _,wearer=UnitClass("player")
            local char=A.CharacterGear()
            local extraClasses=row(ui.detail,A.L("Additional BiS tooltip classes"),nil,nil,nil,0,34)
            local enabled=0
            for token,on in pairs(char.extraBiSClasses or {}) do if token~=wearer and on then enabled=enabled+1 end end
            local caption=(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[wearer] or wearer).."  +"..enabled.."  v"
            control(extraClasses,1,caption,extraClasses:GetWidth()-220,210,false,function(self)
                local options={}
                for _,class in ipairs(sorted(D.ClassBible)) do
                    local token=class:upper()
                    if token~=wearer then
                        local checked=char.extraBiSClasses and char.extraBiSClasses[token]
                        options[#options+1]={token,(checked and "[x] " or "[ ] ")..A.L(class)}
                    end
                end
                choose(self,options,function(token)
                    char.extraBiSClasses=char.extraBiSClasses or {}
                    char.extraBiSClasses[token]=not char.extraBiSClasses[token] or nil
                    render()
                end)
            end)
            preference(A.L("Weighted gear comparison"),"showComparisonTooltips",true)
            preference(A.L("Show the F1-Forever lookup hint"),"showLookupHint",true)
            preference(A.L("Inventory counts"),"inventoryCounts",true)
            local r=row(ui.detail,A.L("Scoring profile"),nil,nil,nil,0,34)
            control(r,1,(A.CharacterGear().epProfile or "My spec").."  v",r:GetWidth()-400,392,false,function(self)
                choose(self,A.EPOptions(),function(value) A.CharacterGear().epProfile=value;render() end)
            end)
            preference("Compare drops with saved gear sets","compareGearSets",false,A.RefreshGearSets)
            preference("Mark gear-set items in Blizzard bags","markGearSets",false,A.RefreshGearSets)
            if ForeverDB_Config.compareGearSets or ForeverDB_Config.markGearSets then
                local sets=A.ReadGearSets()
                if not sets then text("Equipment Manager data unavailable.",30)
                elseif not next(sets) then text("Save an equipment set in the character window first.",30)
                else
                    local ids={}
                    for id in pairs(sets) do ids[#ids+1]=id end
                    table.sort(ids)
                    local options={{"Off","Off"}}
                    local healer=A.SetHealingProfile()
                    if healer then options[#options+1]={"Healing power only",healer.spec.." • "..A.L("Healing power only")} end
                    local _,class=UnitClass("player")
                    for _,name in ipairs(A.EPOptions()) do
                        local p=D.StatProfiles[name]
                        if p and p.class==class then options[#options+1]={name,name} end
                    end
                    for _,id in ipairs(ids) do
                        local set=sets[id]
                        local r=row(ui.detail,set.number.."  •  "..set.name,nil,nil,nil,0,34)
                        if ForeverDB_Config.compareGearSets then
                        control(r,1,(set.profile or "Off").."  v",r:GetWidth()-400,392,false,function(self)
                            choose(self,options,function(value)
                                local entry=(A.CharacterGear().equipmentSets or {})[id]
                                if entry then entry.profile=value~="Off" and value or nil end
                                render()
                            end)
                        end)
                        end
                    end
                end
            end
            preference(A.L("Share slot estimates with party or guild"),"epShare",false)
            local sample={"Example tooltip  •  Ring"}
            if ForeverDB_Config.showRankTooltips~=false then sample[#sample+1]="WH BiS" end
            if ForeverDB_Config.showComparisonTooltips~=false then sample[#sample+1]="Feral Cat  •  +4.8 vs equipped" end
            local key=GetBindingKey("CLICK ForeverDBHelpButton:LeftButton")
            if ForeverDB_Config.showLookupHint~=false then sample[#sample+1]=key and ("Press "..key.." • F1-Forever") or "/f1 • F1-Forever" end
            text(table.concat(sample,"\n"),12+#sample*18)
        elseif section=="Prices" then
            heading(A.L("Auction price source"))
            tabStrip({{value="Auctionator",label="Auctionator cache"},{value="Built-in",label="Built-in scanner"}},A.PriceProvider(),function(value)
                ForeverDB_Config.cratePriceSource=value;render()
            end,2)
            if A.PriceProvider()=="Built-in" then
                guideLine(A.MarketStatus())
                row(ui.detail,A.L("Scan auction house"),function() A.StartPriceScan();render() end,nil,nil,0,32)
            else
                guideLine(A.L("Uses Auctionator’s saved prices for this market. Scan in Auctionator to refresh them."))
            end
        elseif section=="Inventory" then
            heading(A.L("Gear tracking"))
            preference(A.L("Track bags, equipment and bank visits"),"trackInventory",true,function(on)
                if on then A.RefreshOwnedInventory() end
            end)
            preference(A.L("Compare BoE drops for my cached characters"),"altBoE",false)
            local owner=ForeverDB_Config.trackInventory~=false and A.OwnedInventory()
            if owner then
                heading(A.L("Compare drops for these specs"))
                text(A.L("Uses equipped gear, bags and your last bank visit. Off-spec estimates use preset hit weights."),32)
                owner.trackedSpecs=owner.trackedSpecs or {}
                local active=A.EPProfile("My spec")
                local hasRestoration=false
                for _,entry in ipairs(A.OwnedProfiles()) do
                    local spec=entry.spec
                    if spec=="Restoration" then hasRestoration=true end
                    local selected=owner.trackedSpecs[spec]
                    toggle(spec,selected==true or (selected==nil and active and active.spec==spec),function(on)
                        owner.trackedSpecs[spec]=on
                    end)
                end
                if select(2,UnitClass("player"))=="DRUID" and not hasRestoration then
                    toggle("Restoration (awaiting Forever weights)",owner.trackedSpecs.Restoration==true,function(on)
                        owner.trackedSpecs.Restoration=on
                    end)
                end
            end
        else
            homeLanding()
            heading(A.L("Credits & contact"))
            text(A.L("F1 Forever ")..A.version..A.L("  •  Wild Sarcasm on Forever USA  •  Discord @sarcasm"),32)
            text(A.L("Itemization uses F1 Forever’s in-game item reads and reviewed Forever data. Thanks to Questie contributors, WoWSims contributors and our community testers."),50)
        end
    end
end

local function renderContent()
    if not ui then return end
    A.hovered=nil
    clear(ui.list); clear(ui.detail); clear(ui.journalHeader); clear(ui.bisHeader); clear(ui.journalRail); ui.copy:Hide()
    refreshFilters()
    ui.changeListPage=nil
    ui.previous:Hide();ui.next:Hide();ui.page:Hide()
    ui.title:SetText(A.L("|cffffffff"..((state.tab=="Recipes" and state.professionView=="Guide") and A.L("Profession Guides") or navGroup(state.tab)).."|r")); ui.listName:Hide(); ui.newList:Hide(); ui.renameList:Hide()
    if state.tab=="Specials" or state.tab=="Class Guides" or navGroup(state.tab)=="Settings & Credits" then ui.search:Hide();ui.searchButton:Hide();ui.searchHint:Hide();ui.searchScope:Hide()
    else ui.searchScope:Show();ui.searchScope:SetText(A.L((state.searchScope or A.L("This page")).."  v"));ui.search:Show();ui.searchButton:Show();if state.tab=="Favorites" then ui.searchHint:Hide() else ui.searchHint:Show() end end
    if state.tab=="Loot Journal" then
        ui.searchHint:Hide()
        ui.searchScope:Hide()
        if not state.entity and not state.questTrace and not (state.searchScope=="All database" and state.query~="") then ui.searchButton:Hide() end
        if state.journalLanding~=false then ui.searchScope:Hide() end
    end
    if state.tab=="Recipes" and state.professionView=="Guide" and not state.entity then
        ui.category:Hide();ui.searchScope:Hide();ui.reset:Hide();ui.zoneButton:Hide();ui.slot:Hide()
        ui.filter:ClearAllPoints();ui.filter:SetPoint("TOPLEFT",ui,"TOPLEFT",20,-119);ui.filter:SetWidth(158)
        ui.filter:SetText(A.L((state.pageFilter=="All" and A.L("All professions") or state.pageFilter).."  v"))
    end
    if state.tab=="Database" then
        ui.searchScope:Hide();ui.searchHint:Hide()
        if state.pageFilter=="All" and state.slot=="All slots" and state.quality=="All qualities" then ui.reset:Hide() end
        if state.dbType=="Recipes" or state.dbType=="Attunements" then ui.filter:Hide() end
        ui.search:ClearAllPoints();ui.search:SetPoint("TOPLEFT",20,-114);ui.search:SetWidth(420)
        ui.searchButton:ClearAllPoints();ui.searchButton:SetPoint("TOPLEFT",446,-114)
        local gear=state.dbType=="Equipment" or state.dbType=="Items"
        if gear then
            ui.quality:Show();ui.quality:SetText(A.L(choiceLabel(qualities,state.quality).."  v"))
            ui.slot:Show();ui.slot:SetText(A.L(choiceLabel(slots,state.slot).."  v"))
        end
        if state.questTrace then questTraceView(state.questTrace)
        elseif state.entity and state.entity.kind=="quest" then questTraceView(state.entity.id)
        elseif state.entity then entityDetail(state.entity.kind,state.entity.id)
        elseif state.attune then attuneDetail(D.Attunements[state.attune])
        else A.DrawDatabaseResults() end
        return
    end
    if state.tab=="Specials" then
        if state.questTrace or (state.entity and state.entity.kind=="quest") then questTraceView(state.questTrace or state.entity.id)
        elseif state.entity then entityDetail(state.entity.kind,state.entity.id)
        else A.DrawSpecials() end
        return
    end
    if state.entity and state.entity.kind~="quest" and not state.questTrace then entityDetail(state.entity.kind,state.entity.id);return end
    if state.tab=="Books" then
        ui.search:Hide();ui.searchButton:Hide();ui.searchHint:Hide();ui.searchScope:Hide()
        if not state.questTrace and not state.entity then A.DrawBookCollection();return end
        if not state.questTrace and state.entity and state.entity.kind~="quest" then
            entityDetail(state.entity.kind,state.entity.id);return
        end
    end
    if state.questTrace or (state.entity and state.entity.kind=="quest") then
        questTraceView(state.questTrace or state.entity.id);return
    end
    if state.searchScope=="All database" and state.query~="" then
        local found={}
        for _,kind in ipairs({"item","npc","quest","object","recipe"}) do
            for _,e in ipairs(A.Search(kind,state.query,false)) do
                e.label=A.Label(kind,e.id).."  |cffa3a3a8("..kind..")|r";found[#found+1]=e
            end
        end
        table.sort(found,function(a,b) if a.name==b.name then return a.kind<b.kind end return a.name<b.name end)
        listRows(found)
        if not databaseBrowser() and not state.entity then heading(A.L("Search all database"));text(A.L("Items, NPCs, quests, objects and recipes • ")..#found..A.L(" matches"),30) end
    elseif state.tab=="Recipes" and state.professionView=="Guide" and not state.entity then
        professionGuide()
    elseif state.tab=="Recipes" and (state.professionView or "Recipes")=="Recipes" and not state.entity then
        professionTabs();professionReference(state.pageFilter or "All")
    elseif state.tab=="Favorites" then
        ui.listName:Show(); ui.newList:Show(); ui.renameList:Show()
        favorites()
    elseif state.tab=="Items" or state.tab=="Gear" or state.tab=="NPCs" or state.tab=="Quests" or state.tab=="Objects" or state.tab=="Recipes" then
        local kinds={Items="item",Gear="item",NPCs="npc",Quests="quest",Objects="object",Recipes="item"}
        local found={}
        for _,e in ipairs(A.Search(kinds[state.tab],state.query,state.tab=="Gear")) do
            if A.Matches(e.kind,e.id,state.pageFilter,state.quality,state.slot) then found[#found+1]=e end
        end
        if state.tab=="Recipes" then
            local selected={};found={}
            for id,recipe in pairs(D.Recipes) do
                if state.pageFilter=="All" or recipe.profession==state.pageFilter then selected[id]=true end
            end
            local view=state.professionView or "Recipes"
            if view=="Recipes" then
                A.RecipeFilterRow()
                for _,e in ipairs(A.Search("recipe",state.query,false)) do
                    if selected[e.id] and (not ForeverDB_Config.hideKnownRecipes or not A.RecipeLearned(e.id)) then
                        local recipe=D.Recipes[e.id]
                        e.label="|cfff6d365"..e.name.."|r"..(recipe.skill and ("  "..skillColor(recipe.skill).."("..recipe.skill..")|r") or "")
                        found[#found+1]=e
                    end
                end
            else
                local scrolls,npcSet={},{}
                for ft,fi,tt,ti,relation in A.AllEdges() do
                    if relation=="Teaches" and tt=="recipe" and selected[ti] then
                        if ft=="item" then scrolls[fi]=true elseif ft=="npc" and view=="Trainers" then npcSet[fi]=true end
                    end
                end
                if view=="Vendors" then
                    for ft,fi,tt,ti,relation in A.AllEdges() do
                        if relation=="Sells" and ft=="npc" and tt=="item" and scrolls[ti] then npcSet[fi]=true end
                    end
                end
                if view=="Trainers" then
                    for id,npc in pairs(D.NPCs) do
                        if npc.trainerProfession and (state.pageFilter=="All" or state.pageFilter==npc.trainerProfession) then npcSet[id]=true end
                    end
                end
                if view=="Vendors" then
                    for id in pairs(A.ProfessionSuppliers(state.pageFilter)) do npcSet[id]=true end
                end
                for _,e in ipairs(A.Search("npc",state.query,false)) do
                    if npcSet[e.id] and (not ui.activeProfessionMap or A.ProfessionNPCArea(D.NPCs[e.id],ui.activeProfessionMap)) then
                        found[#found+1]=e
                    end
                end
            end
        end
        listRows(found)
        if #found==0 and (state.professionView=="Trainers" or state.professionView=="Vendors") and state.tab=="Recipes" and ui.activeProfessionMap and not state.entity then
            text(A.L("No recorded matches in ")..professionZoneName(ui.activeProfessionMap)..A.L(". Choose All zones to search farther."),32)
        end
        if not databaseBrowser() and not state.entity and state.tab=="Recipes" then heading(A.L("Professions"));text(A.L("Choose a profession and browse recipes, known trainers or recipe vendors. Select an entry for reagents, acquisition links and available map pins."),62);text(A.L("Trainer coverage is incomplete across factions. Missing trainers may still teach a recipe. Required skill is shown when known."),38)
        elseif not databaseBrowser() and not state.entity then heading(A.L("Explore Forever")); text(A.L("Search by name or ID, then select an entry. Use the relationship links to move between loot, vendors, containers and quests."),85) end
    elseif state.tab=="Loot Journal" then
        ui.page:SetText("")
        if state.journalLanding~=false then journalLanding();return end
        if not state.journal then journalLanding();return end
        local info=(D.DungeonDetails or {})[state.journal] or {}
        local bosses=sorted(D.Journal[state.journal])
        local order={};for i,name in ipairs(info.bossOrder or {}) do order[name]=i end
        table.sort(bosses,function(a,b) local x,y=order[a] or 999,order[b] or 999;if x==y then return a<b end;return x<y end)
        local detailPanel=ui.detail;ui.detail=ui.journalHeader
        local banner=row(ui.detail,"|cffffffff"..dungeonLabel(state.journal).."|r",nil,nil,nil,0,66)
        banner:SetBackdropColor(unpack(Style.Canvas));banner:SetBackdropBorderColor(unpack(Style.PanelBorder))
        banner.controls=banner.controls or {}
        local art=banner.controls[1]
        if not art then art=button(banner,"",0,0,340,function() end);banner.controls[1]=art end
        resetControl(art);art:ClearAllPoints();art:SetPoint("TOPLEFT",banner,"TOPLEFT",1,-1);art:SetPoint("BOTTOMLEFT",banner,"BOTTOMLEFT",1,1);art:SetWidth(340);art:SetText("")
        art:SetFrameLevel(banner:GetFrameLevel())
        art:SetBackdropColor(0,0,0,0);art:SetBackdropBorderColor(0,0,0,0)
        if art.sheen then art.sheen:Hide() end
        if art.topHighlight then art.topHighlight:Hide() end
        art:SetScript("OnEnter",nil);art:SetScript("OnLeave",nil)
        art:SetScript("OnClick",nil)
        if not art.picture then art.picture=art:CreateTexture(nil,"BACKGROUND") end
        art.picture:SetDrawLayer("BACKGROUND")
        -- The addon's own art is always drawn underneath, so a native texture that loads blank still leaves a picture.
        art.picture:ClearAllPoints();art.picture:SetAllPoints(art);art.picture:SetTexture("Interface\\AddOns\\F1Forever\\Media\\Navigation\\Dungeons.tga");art.picture:SetTexCoord(0,1,42/256,213/256);art.picture:SetVertexColor(.80,.82,.86,1);art.picture:Show()
        if not art.nativePicture then art.nativePicture=art:CreateTexture(nil,"BACKGROUND",nil,1) end
        art.nativePicture:Hide()
        local nativeArt=((D.JournalVisuals or {}).dungeonTextures or {})[state.journal]
        if nativeArt then
            art.nativePicture:ClearAllPoints();art.nativePicture:SetAllPoints(art)
            local ok=art.nativePicture:SetTexture(nativeArt)
            if ok~=false then art.nativePicture:SetTexCoord(.04,.96,.28,.70);art.nativePicture:SetVertexColor(1,1,1,1);art.nativePicture:Show() end
        end
        if not art.fadeOverlay then
            art.fadeOverlay=art:CreateTexture(nil,"BORDER")
            art.fadeOverlay:SetAllPoints(art)
            local c=Style.Canvas
            applyGradient(art.fadeOverlay,"HORIZONTAL",c[1],c[2],c[3],.12,c[1],c[2],c[3],1)
        end
        if not art.fadeBottom then
            art.fadeBottom=art:CreateTexture(nil,"BORDER",nil,1)
            art.fadeBottom:SetPoint("BOTTOMLEFT",art,"BOTTOMLEFT",0,0);art.fadeBottom:SetPoint("BOTTOMRIGHT",art,"BOTTOMRIGHT",0,0);art.fadeBottom:SetHeight(28)
            local c=Style.Canvas
            applyGradient(art.fadeBottom,"VERTICAL",c[1],c[2],c[3],.85,c[1],c[2],c[3],0)
        end
        art.fadeBottom:Show()
        art.fadeOverlay:SetDrawLayer("BORDER")
        art.fadeOverlay:Show();art:Show()
        banner.text:SetDrawLayer("OVERLAY")
        banner.text:ClearAllPoints();banner.text:SetPoint("LEFT",banner,"LEFT",210,0);banner.text:SetWidth(banner:GetWidth()-375)
        banner.text:SetFontObject(HeadingFont);banner.text:SetShadowOffset(1,-1);banner.text:SetShadowColor(0,0,0,1)
        local questCount=0;for _,id in ipairs(A.DungeonQuestRoots(state.journal)) do if A.QuestVisible(id) then questCount=questCount+1 end end
        banner.text:SetText("|cffffd100"..dungeonLabel(state.journal).."|r\n|cffb5c2d3"..A.JournalCount(#bosses,"boss","bosses").."  •  "..A.JournalCount(questCount,"quest chain","quest chains").."|r")
        if info.entrance then
            local pin=banner.controls[2]
            if not pin then pin=button(banner,A.L("Entrance map"),0,0,136,function() end);banner.controls[2]=pin end
            resetControl(pin);pin:ClearAllPoints();pin:SetPoint("RIGHT",banner,"RIGHT",-8,0);pin:SetSize(136,30);pin:SetText(A.L("Entrance map"))
            pin:SetScript("OnClick",function() local e=info.entrance;A.PinMap(e.map,e.x,e.y) end);pin:Show()
        end
        local back=banner.controls[3]
        if not back then back=button(banner,A.L("All dungeons"),0,0,136,function() end);banner.controls[3]=back end
        resetControl(back);back:ClearAllPoints();back:SetPoint("RIGHT",banner,"RIGHT",-8,-18);back:SetSize(136,25);back:SetText(A.L("All dungeons"))
        back:SetScript("OnClick",function() state.journalLanding=true;render();ui.detailScroll:SetVerticalScroll(state.directoryScroll or 0) end);back:Show()
        if banner.controls[2] and info.entrance then banner.controls[2]:ClearAllPoints();banner.controls[2]:SetPoint("RIGHT",banner,"RIGHT",-8,16);banner.controls[2]:SetHeight(25) end
        local entries={}
        for _,boss in ipairs(bosses) do
            local matches=A.NameMatches(state.journal,state.query) or A.NameMatches(boss,state.query)
            for _,id in ipairs(D.Journal[state.journal][boss]) do if A.ItemNameMatches(id,state.query) then matches=true;break end end
            if matches then entries[#entries+1]={value=boss,label=boss} end
        end
        local dungeonQuests={}
        for _,id in ipairs(A.DungeonQuestRoots(state.journal)) do if A.QuestVisible(id) then dungeonQuests[#dungeonQuests+1]=id end end
        local bossVisible=state.boss=="__quests"
        for _,entry in ipairs(entries) do if entry.value==state.boss then bossVisible=true end end
        if not bossVisible then state.boss=entries[1] and entries[1].value or "__loot" end
        local section=(state.boss=="__quests") and state.boss or "__loot"
        tabStrip({{value="__loot",label="Bosses & Loot ("..#entries..")"},{value="__quests",label="Quests ("..#dungeonQuests..")"}},section,function(value)
            state.boss=value=="__loot" and ((D.Journal[state.journal] or {})[state.lastJournalBoss] and state.lastJournalBoss or (entries[1] and entries[1].value)) or value
            state.questTree=nil;state.questFocus=nil;state.questFocusStep=nil;state.questFocusRoot=nil
            ui.detailScroll:SetVerticalScroll(0);render()
        end,2)
        ui.detail=detailPanel
        local function railEntry(caption,selected,action,kind,id)
            local r=row(ui.journalRail,caption,action,kind,id,0,58)
            if selected then r:SetBackdropColor(unpack(Style.RowSelected));r:SetBackdropBorderColor(unpack(Style.RowSelectedBorder));r.accent:SetColorTexture(unpack(Style.Bullet)) end
            return r
        end
        local visibleQuests={}
        for _,id in ipairs(dungeonQuests) do
            if A.NameMatches(A.Name("quest",id),state.query,id) or A.NameMatches(state.journal,state.query) then
                visibleQuests[#visibleQuests+1]=id
            end
        end
        local tree=state.boss=="__quests"
        if tree and state.questTreeDungeon~=state.journal then
            state.questTreeDungeon=state.journal;state.questFocusStep=nil;state.questFocusRoot=nil;state.dungeonQuestListScroll=0
        end
        if state.boss~="__quests" then
            for _,entry in ipairs(entries) do
                local boss=entry.value
                local nid=(info.bossIDs or {})[boss];local npc=nid and D.NPCs[nid]
                local lvl=npc and npc.level and npc.level>0 and npc.level or nil
                local r=railEntry(boss.."\n|cffa3a3a8"..A.JournalCount(#(D.Journal[state.journal][boss] or {}),"recorded item","recorded items").."|r",state.boss==boss,function() state.boss=boss;ui.detailScroll:SetVerticalScroll(0);render() end)
                r.icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull");r.icon:SetTexCoord(0,1,0,1);r.icon:SetSize(24,24);r.icon:Show()
                nativeBossPortrait(r,nid,44)
                frameBossSlot(r,44,lvl)
                r.text:ClearAllPoints();r.text:SetPoint("LEFT",62,0);r.text:SetWidth(r:GetWidth()-72)
            end
        end
        if state.boss=="__quests" and tree then
            if state.questFocusStep then questTraceView(state.questFocusStep,true) else
                local widths={.37,.09,.09,.25,.20}
                A.TableColumns(row(ui.detail,"",nil,nil,nil,0,26),{"Quest","Level","Requires","Starts at","Status"},widths)
                for _,qid in ipairs(visibleQuests) do
                    local q=questState(qid)
                    local contacts=questStarts(qid)
                    local giver=contacts[1]
                    if not giver then
                        local facts=D.QuestFacts[qid]
                        local npc=facts and facts.starts and facts.starts[1]
                        if npc then giver=A.Name("npc",npc) end
                    end
                    local r=row(ui.detail,A.Name("quest",qid),function()
                        A.CaptureNavigationScroll();state.dungeonQuestListScroll=ui.detailScroll:GetVerticalScroll()
                        state.questFocusRoot=qid;state.questFocusStep=qid
                        state.questMode=D.QuestTips[qid] and "comments" or "details"
                        ui.journalRailScroll:SetVerticalScroll(0);ui.detailScroll:SetVerticalScroll(0);render()
                    end,"quest",qid,0,32)
                    A.TableColumns(r,{A.Name("quest",qid),q.q.level and q.q.level>0 and q.q.level or "—",
                        q.q.required and q.q.required>0 and q.q.required or "—",giver or "—",
                        q.color..(q.done and "Done" or q.active and "In log" or q.reason or "Open").."|r"},widths)
                end
                if #visibleQuests==0 then text(A.L("No matching dungeon quests."),32) end
            end
        elseif #entries==0 then
            text(A.L("No recorded encounters match your search."),38)
        else
            state.lastJournalBoss=state.boss
            local nid=(info.bossIDs or {})[state.boss]
            local npc=nid and D.NPCs[nid]
            local bossTitle=row(ui.detail,"|cffffffff"..(state.boss or A.L("Choose an encounter")).."|r",nil,nil,nil,0,66)
            titleStyle(bossTitle)
            bossTitle.icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull");bossTitle.icon:SetTexCoord(0,1,0,1);bossTitle.icon:SetSize(28,28);bossTitle.icon:Show()
            nativeBossPortrait(bossTitle,nid,52)
            frameBossSlot(bossTitle,52,npc and npc.level)
            bossTitle.text:ClearAllPoints();bossTitle.text:SetPoint("LEFT",72,0);bossTitle.text:SetWidth(bossTitle:GetWidth()-84);bossTitle.text:SetFontObject("GameFontNormalLarge")
            if nid then
                local npc=D.NPCs[nid]
                local level=npc and npc.level and npc.level>0 and (" • "..A.L("Level").." "..npc.level) or ""
                row(ui.detail,A.L("NPC details").." • "..A.Name("npc",nid)..level.."  ›",function() A.Open("npc",nid) end,nil,nil,0,30)
            end
            tableHeader("ITEM","TYPE / SLOT")
            local loot=(D.Journal[state.journal] or {})[state.boss] or {}
            local shown=0
            for _,id in ipairs(loot) do
                local query=state.query
                if A.ItemClassMatches(id) and A.Matches("item",id,"All","All qualities",state.slot) and (A.ItemNameMatches(id,query) or (query~="" and (A.NameMatches(state.journal,query) or A.NameMatches(state.boss,query)))) then
                shown=shown+1
                local r=link("item",id,nil,nil,true)
                local extra=52-r:GetHeight();r:SetHeight(52);ui.detail.y=ui.detail.y+extra;ui.detail:SetHeight(ui.detail.y)
                r.icon:SetSize(34,34);r.iconBorder:SetSize(36,36);r.text:ClearAllPoints();r.text:SetPoint("LEFT",52,0)
                r.controls=r.controls or {}
                local fav=r.controls[1]
                if not fav then fav=button(r,A.L("+ Fav"),0,0,58,function() end);r.controls[1]=fav end
                resetControl(fav)
                local saved=isFavorited("item",id)
                fav:ClearAllPoints();fav:SetPoint("RIGHT",r,"RIGHT",-6,0);fav:SetSize(58,22);fav:SetText(A.L("+ Fav"));fav.caption:SetWidth(48);tabStyle(fav,saved)
                fav:SetScript("OnClick",function(self)
                    local options={}
                    for _,list in ipairs(ForeverDB_Favorites.lists) do options[#options+1]={list,(list.entries[A.Key("item",id)] and "[x] " or "[ ] ")..list.name} end
                    choose(self,options,function(list) A.ToggleFavorite(list,"item",id);render() end)
                end);fav:Show()
                local getInfo=C_Item and C_Item.GetItemInfo or GetItemInfo
                local subtype,slot
                if getInfo then local _,_,_,_,_,_,sub,_,equip=getInfo(id); subtype=sub; slot=equip end
                r.text:SetWidth(r:GetWidth()-260)
                r.meta:SetWidth(170); r.meta:ClearAllPoints(); r.meta:SetPoint("RIGHT",r,"RIGHT",-76,0)
                r.meta:SetText(A.L(subtype or (slot and _G[slot]) or "—"))
                end
            end
            if #loot>0 and shown==0 then text(A.L("No loot matches these filters."),32) end
            if #loot==0 then text(A.L("Loot not recorded yet."),32) end
        end
    elseif state.tab=="Attunements" then
        local entries={}
        for i,g in ipairs(D.Attunements) do local id=i; local visible=false;for _,c in ipairs(g.chains) do for _,step in ipairs(c.steps) do if A.QuestVisible(step.id) then visible=true;break end end end; if visible and A.FactionVisible(g.faction) and (state.pageFilter=="All" or g.faction==state.pageFilter or (state.pageFilter=="Both" and (g.faction=="" or g.faction=="Both"))) then entries[#entries+1]={name=g.name,faction=g.faction or "Both",action=function() state.attune=id; state.entity=nil; render() end} end end
        listRows(filterEntries(entries))
        if state.attune then attuneDetail(D.Attunements[state.attune]) else heading(A.L("Attunements & dungeon quests")); text(A.L("Select a guide. Quest completion is read from this character. Each chain and each quest expands separately."),70) end
    elseif state.tab=="Class Guides" or state.tab=="BiS" then
        ui.page:SetText("");bisGuide()
    elseif state.tab=="Talents" then
        ui.page:SetText("");talentGuide()
    elseif state.tab=="Class Guides" or state.tab=="Talents" or state.tab=="BiS" then
        local entries={}
        for i,g in ipairs(A.Guides) do local id=i; if state.pageFilter=="All" or state.pageFilter==g.class then entries[#entries+1]={name=g.class.." • "..g.spec,action=function() state.guide=id; state.entity=nil; render() end} end end
        listRows(filterEntries(entries))
        if state.guide then guideDetail(A.Guides[state.guide]) else
            heading(state.tab); text(A.L("Select a class and specialization to see its draft guide, stat considerations, talent resources and BiS status."),75)
            text(A.L("BiS lists will follow when level 60 dungeon loot is confirmed and simulated. No final gear rankings are included in this draft."),75)
        end
    elseif state.tab=="Settings" or state.tab=="Overview" then
        ui.page:SetText("")
        A.DrawSettings()
    else
        ui.page:SetText("")
        heading(A.L("Your Forever field guide"))
        text("Hover an item or NPC and press |cffffd166F1|r to open its page. Browse the journal, follow item and NPC relationships, and build named Favorites lists.",85)
        heading(A.L("Lean draft: where to get it"))
        text(A.L("Dropped by, sold by, quest rewards, containers and source locations. Native tooltips supply item stats. Client-defined crafting, reagents and recipe-scroll teaching are linked; drop rates and disenchanting are deferred."),95)
        heading(A.L("A first draft, built to grow"))
        text(A.L("Some locations and acquisition details still need live confirmation. Report missing or incorrect content so we can improve the next build."),105)
        heading(A.L("Class guides, talents & BiS"))
        text(A.L("Every class and spec has a home here. Provisional notes and talent resources come first; gear lists follow confirmed level 60 dungeon loot and simulation."),80)
        heading(A.L("F1 Forever by Sarcasm"))
        text(A.L("Forever ")..A.version.."\nWild Sarcasm on Forever USA\nDiscord: |cffc4b5fd@sarcasm|r",75)
        heading(A.L("Credits"))
        text(A.L("Created by Sarcasm. Thanks to Questie contributors, WoWSims Forever client-data tools, Napalmsteak's WoW Classic Item Caches, and community testers and contributors. Source details and acknowledgments are maintained with the project documentation."),75)
    end
    if state.entity then clear(ui.detail); if databaseBrowser() then professionTabs() end; entityDetail(state.entity.kind,state.entity.id) end
end
local function updateDetailScrolling()
    if not ui or not ui.detail then return end
    local scroll=ui.detailScroll
    local overflow=ui.detail:GetHeight()>scroll:GetHeight()+1
    scroll:EnableMouseWheel(overflow)
    if scroll.ScrollBar then
        if overflow then scroll.ScrollBar:Show() else scroll.ScrollBar:Hide() end
    end
    if not overflow then scroll:SetVerticalScroll(0) end
end
render=function()
    navRendering=true
    renderContent()
    local nextView=navSnapshot()
    if not navRestoring then
        if navCurrent and not sameNav(navCurrent,nextView) then
            pushNav(state.history,navCurrent);state.future={}
        elseif navCurrent then
            nextView.scroll=navCurrent.scroll;nextView.railScroll=navCurrent.railScroll
        end
        navCurrent=nextView
    end
    local previous=state.history[#state.history]
    local destination
    if previous then
        if previous.entity then destination=A.Name(previous.entity.kind,previous.entity.id)
        elseif previous.questTrace then destination=A.Name("quest",previous.questTrace)
        elseif previous.tab=="Recipes" and previous.pageFilter~="All" and previous.pageFilter then
            local section=(previous.professionSections or {})[previous.pageFilter]
            destination=previous.pageFilter.." "..(section=="Leveling" and "guide" or section=="notes" and "notes" or "recipes")
        elseif previous.tab=="Loot Journal" and previous.journal and not previous.journalLanding then destination=previous.journal
        else destination=navGroup(previous.tab) end
    end
    ui.navBack:SetText(A.L(destination and (A.L("Back to ")..destination) or A.L("Back")))
    ui.navBack:SetEnabled(#state.history>0);ui.navForward:SetEnabled(#state.future>0)
    ui.navBack:SetAlpha(#state.history>0 and 1 or .35);ui.navForward:SetAlpha(#state.future>0 and 1 or .35)
    ui.resultsButton:Hide()
    if ui and ui.updateSearchPlaceholder then ui.updateSearchPlaceholder() end
    -- Finalize even when a content branch returns early (quest trace/empty results).
    if ui and ui.detailScroll.UpdateScrollChildRect then ui.detailScroll:UpdateScrollChildRect() end
    updateDetailScrolling()
    if ui and ui.journalRailScroll:IsShown() then
        local scroll=ui.journalRailScroll
        if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
        local overflow=ui.journalRail:GetHeight()>scroll:GetHeight()+1
        scroll:EnableMouseWheel(overflow)
        if scroll.ScrollBar then if overflow then scroll.ScrollBar:Show() else scroll.ScrollBar:Hide() end end
        if not overflow then scroll:SetVerticalScroll(0) end
        -- Opening a quest from the table scrolls the tree to it once.
        if state.railScrollTarget then
            local target=state.railScrollTarget;state.railScrollTarget=nil
            local maximum=scroll:GetVerticalScrollRange()
            if overflow and type(maximum)=="number" then scroll:SetVerticalScroll(math.min(maximum,target)) end
        end
    end
    navRendering=false
end
selectTab=function(tab)
    ui.databaseSearch=nil;state.results=nil
    if menu then menu:Hide() end
    state.searchScope=tab=="Database" and "All database" or "This page"
    if tab=="Database" then state.dbType="All";state.attune=nil end
    if tab=="Profession Guides" then tab="Recipes";state.professionView="Guide";state.professionSections={};state.searchScope="This page";state.professionRange="All skills"
    elseif tab=="Recipes" then state.professionView="Recipes" end
    if tab=="Class Guides" then state.guideSection="BiS" end
    state.questTrace=nil;state.questMode="chain"
    if tab=="Loot Journal" then state.journalLanding=true;state.searchScope="This page" end
    state.tab=tab; state.page=1; state.entity=nil; state.query=""; state.edgePage=1; state.pageFilter="All"; state.quality="All qualities"; state.slot="All slots"; state.relation="All"
    ui.search:SetText(""); ui.detailScroll:SetVerticalScroll(0); render()
end
function A.Open(kind,id,back,relation)
    if state.tab=="Specials" and state.specialSection=="Fish" and kind=="item" and (D.FishingLocations[id] or D.FishNotes[id]) then return A.OpenFishPage(id) end
    A.CaptureNavigationScroll()
    A.Show(true)
    state.revealQuest=kind=="quest" and id or nil
    state.questTrace=nil;state.questMode="chain"
    if databaseBrowser() and not state.entity then local scroll=ui.detailScroll:GetVerticalScroll();state.resultsScroll=type(scroll)=="number" and scroll or 0 end
    state.entity={kind=kind,id=id}; state.edgePage=1; state.relation=relation or ((kind=="npc" or kind=="recipe" or kind=="item") and "Summary" or nil)
    ui.detailScroll:SetVerticalScroll(0); render()
end
function A.OpenQuestOutcomes(id)
    A.CaptureNavigationScroll()
    A.Show(true)
    state.revealQuest=id
    state.questTrace=id;state.questMode=D.QuestTips[id] and "comments" or "details"
    ui.detailScroll:SetVerticalScroll(0);render()
end
function A.TraceQuest(id)
    A.CaptureNavigationScroll()
    A.Show(true)
    state.revealQuest=id
    if not state.questTrace then local y=ui.detailScroll:GetVerticalScroll();state.traceReturnScroll=type(y)=="number" and y or 0 end
    state.questTrace=id;state.questMode="chain";ui.detailScroll:SetVerticalScroll(0);render()
end
function A.OpenLookup(kind,id)
    if kind=="item" and (D.FishingLocations[id] or D.FishNotes[id]) then A.OpenFishPage(id)
    else A.OpenContext(kind,id) end
end
function A.OpenContext(kind,id)
    if kind=="quest" and state.tab=="Loot Journal" and state.journalLanding==false and state.boss=="__quests" then
        A.OpenQuestOutcomes(id);return
    end
    A.Show(true)
    state.tab="Database";state.dbType="All";state.attune=nil
    state.pageFilter="All";state.quality="All qualities";state.slot="All slots"
    state.searchScope="All database";state.query=tostring(id);state.page=1;ui.search:SetText(state.query)
    if kind=="quest" then A.OpenQuestOutcomes(id) else A.Open(kind,id) end
end
A.GetView=function() return state end
function A.Show(deferFirstRender)
    if ui then ui:Show(); return end
    ui=CreateFrame("Frame","ForeverDBWindow",UIParent,"BackdropTemplate")
    A.window=ui; ui:SetSize(1100,765); ui:SetPoint("CENTER"); ui:SetFrameStrata("DIALOG")
    ui:SetClampedToScreen(true); ui:SetMovable(true); ui:EnableMouse(true); ui:RegisterForDrag("LeftButton")
    ui:SetScript("OnDragStart",ui.StartMoving); ui:SetScript("OnDragStop",ui.StopMovingOrSizing)
    backdrop(ui,Style.Canvas[1],Style.Canvas[2],Style.Canvas[3],Style.CanvasBorder[1],Style.CanvasBorder[2],Style.CanvasBorder[3])
    ui:SetBackdropColor(unpack(Style.Canvas))
    local headerBar=CreateFrame("Frame",nil,ui,"BackdropTemplate")
    headerBar:SetPoint("TOPLEFT",1,-1); headerBar:SetPoint("TOPRIGHT",-1,-1); headerBar:SetHeight(44)
    headerBar:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    headerBar:SetBackdropColor(unpack(Style.HeaderBg))
    local headerLine=headerBar:CreateTexture(nil,"OVERLAY")
    headerLine:SetPoint("BOTTOMLEFT",0,0); headerLine:SetPoint("BOTTOMRIGHT",0,0); headerLine:SetHeight(2)
    headerLine:SetColorTexture(unpack(Style.PanelBorder));headerLine:SetHeight(1)
    local zoomBar=CreateFrame("Frame",nil,ui)
    zoomBar:SetSize(162,27);zoomBar:SetPoint("BOTTOMRIGHT",-20,19)
    local percent
    local function applyZoom(delta)
        local maximum=math.max(1,math.floor(100*math.min(1.5,(UIParent:GetWidth()-20)/1100,(UIParent:GetHeight()-20)/765)))
        local minimum=math.min(50,maximum)
        local saved=tonumber(ForeverDB_Config.windowZoomPercent)
        local desired=saved or 100
        if delta then desired=percent+delta end
        percent=math.max(minimum,math.min(maximum,math.floor(desired+.5)))
        if delta then ForeverDB_Config.windowZoomPercent=percent end
        ui:SetScale(percent/100)
        zoomBar.value:SetText(A.L(A.L("Zoom  ")..percent.."%"))
        zoomBar.minus:SetEnabled(percent>minimum);zoomBar.plus:SetEnabled(percent<maximum)
        zoomBar.minus:SetAlpha(percent>minimum and 1 or .35);zoomBar.plus:SetAlpha(percent<maximum and 1 or .35)
    end
    zoomBar.minus=button(zoomBar,"−",0,0,30,function() applyZoom(-5) end)
    zoomBar.value=label(zoomBar,"",34,-7,94,"GameFontHighlightSmall");zoomBar.value:SetJustifyH("CENTER")
    zoomBar.plus=button(zoomBar,"+",132,0,30,function() applyZoom(5) end)
    ui.zoomBar=zoomBar
    zoomBar:RegisterEvent("DISPLAY_SIZE_CHANGED");zoomBar:RegisterEvent("UI_SCALE_CHANGED")
    zoomBar:SetScript("OnEvent",function() applyZoom() end)
    zoomBar:SetScript("OnShow",function() applyZoom() end)
    applyZoom()
    table.insert(UISpecialFrames,"ForeverDBWindow")
    ui.brandLabel=label(ui,"|cffffd100F1 FOREVER|r  |cffa3a3a8by Sarcasm|r",20,-13,420,"GameFontNormalLarge")
    ui.versionLabel=label(ui,"|cff8a8a90FOREVER  •  "..A.version.."|r",310,-16,280,"GameFontDisableSmall")
    local close=CreateFrame("Button",nil,ui,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT",-4,-4)
    ui.nav={}
    local navStep=1064/#tabs
    for i,tab in ipairs(tabs) do
        local t=tab;local control=button(ui,t,20+(i-1)*navStep,-52,navStep-4,function() selectTab(destinations[t]) end)
        ui.nav[t]=control;control:SetHeight(52)
        illustratedButton(control,t)
    end
    ui.category=button(ui,"",20,-113,335,function(self) choose(self,ui.categoryOptions,function(value) selectTab(value) end) end)
    ui.dbButtons={}
    for i,category in ipairs(dbTypes) do
        local b=CreateFrame("Button",nil,ui,"UIPanelButtonTemplate")
        b:SetSize(114,26);b:SetPoint("TOPLEFT",20+(i-1)*118,-149);b:SetText(A.L(category))
        b.selected=b:CreateTexture(nil,"OVERLAY")
        b.selected:SetPoint("BOTTOMLEFT",3,1);b.selected:SetPoint("BOTTOMRIGHT",-3,1)
        b.selected:SetHeight(2);b.selected:SetColorTexture(1,.79,.16,1)
        b:SetScript("OnClick",function()
            A.CaptureNavigationScroll()
            state.dbType=category;state.pageFilter="All";state.page=1;state.entity=nil;state.questTrace=nil;state.attune=nil
            state.quality="All qualities";state.slot="All slots"
            ui.detailScroll:SetVerticalScroll(0);render()
        end)
        ui.dbButtons[category]=b
    end
    ui.resultsButton=button(ui,A.L("< Results"),20,-729,145,function()
        state.entity=nil;render();ui.detailScroll:SetVerticalScroll(state.resultsScroll or 0)
    end)
    ui.title=label(ui,A.L("Overview"),760,-13,290,"GameFontNormalLarge")
    ui.title:SetJustifyH("RIGHT")
    ui.search=CreateFrame("EditBox",nil,ui,"InputBoxTemplate"); ui.search:SetSize(238,27); ui.search:SetPoint("TOPLEFT",22,-149); ui.search:SetAutoFocus(false)
    styleEditBox(ui.search)
    A.ApplyLocaleFont(ui.search,A.SearchLocale)
    -- Placeholder explains the search; hidden while focused or when text is present.
    ui.searchPlaceholder=ui.search:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    ui.searchPlaceholder:SetPoint("LEFT",ui.search,"LEFT",8,0);ui.searchPlaceholder:SetJustifyH("LEFT")
    ui.searchPlaceholder:SetTextColor(.55,.55,.58,1)
    function ui.updateSearchPlaceholder()
        local p=ui.searchPlaceholder
        if not p then return end
        p:SetWidth(math.max(40,(ui.search:GetWidth() or 200)-16))
        p:SetText(A.L(state.tab=="Loot Journal" and state.journalLanding~=false and D.JournalOffers[state.journalCollection] and A.L("Search rewards or vendors by name or ID") or state.tab=="Loot Journal" and A.L("Search dungeons, bosses, loot or quests") or A.L("Search by name or ID")))
        if ui.search:GetText()=="" and not ui.search.hasFocus then p:Show() else p:Hide() end
    end
    ui.search:HookScript("OnEditFocusLost",function(self) self.hasFocus=false;ui.updateSearchPlaceholder() end)
    local function searchFor(value)
        state.attune=nil
        if state.questTrace or (state.entity and state.entity.kind=="quest") then
            if state.tab~="Database" and state.searchScope~="All database" then state.tab="Quests";state.pageFilter="All";state.quality="All qualities";state.slot="All slots" end
            state.questTrace=nil;state.questTree=nil
        end
        if state.tab=="Loot Journal" and state.journalLanding~=false and D.JournalOffers[state.journalCollection] then state.collectionPage=1;state.openJournalOffer=nil end
        state.query=value;state.page=1;state.entity=nil
        ui.detailScroll:SetVerticalScroll(0)
    end
    ui.search:SetScript("OnEnterPressed",function(self)
        if journalSearchActive() and menu and menu:IsShown() and menu.anchor==self and ui.suggestionNames then selectJournalSuggestion(ui.suggestionNames[ui.suggestionIndex or 1]);return end
        searchFor(self:GetText()); self:ClearFocus(); render()
    end)
    ui.search:SetScript("OnEscapePressed",function(self) if menu then menu:Hide() end;ui.suggestionNames=nil;self:ClearFocus() end)
    ui.search:SetScript("OnEditFocusGained",function(self)
        self.hasFocus=true;ui.updateSearchPlaceholder()
        -- Selecting the shown dungeon name lets typing replace it instead of appending.
        if journalSearchActive() and self:GetText()~="" and self.HighlightText then self:HighlightText() end
        if journalSearchActive() then journalSuggestions() end
    end)
    ui.search:SetScript("OnArrowPressed",function(_,key) if journalSearchActive() then journalSuggestions(key=="UP" and -1 or 1) end end)
    ui.search:SetScript("OnTabPressed",function() if journalSearchActive() and ui.suggestionNames then selectJournalSuggestion(ui.suggestionNames[ui.suggestionIndex or 1]) end end)
    ui.journalDropdown=button(ui,A.L("v"),420,-119,30,function()
        if menu and menu:IsShown() and menu.anchor==ui.search then menu:Hide();return end
        ui.search:SetFocus();journalSuggestions()
    end)
    ui.searchButton=button(ui,A.L("Search"),266,-149,68,function() searchFor(ui.search:GetText()); ui.search:ClearFocus(); render() end)
    ui.searchHint=label(ui,"",478,-156,80,"GameFontDisableSmall")
    ui.searchScope=button(ui,A.L("This page  v"),342,-149,125,function(self)
        choose(self,{"This page","All database"},function(value) state.searchScope=value;state.page=1;state.entity=nil;render() end)
    end)
    local searchGeneration=0
    ui.search:SetScript("OnTextChanged",function(self,userInput)
        ui.updateSearchPlaceholder()
        if not userInput then return end
        searchGeneration=searchGeneration+1;local generation=searchGeneration;local tab=state.tab;local value=self:GetText()
        C_Timer.After(.2,function()
            if generation~=searchGeneration or state.tab~=tab or ui.search:GetText()~=value then return end
            searchFor(value)
            if menu then menu:Hide() end
            render()
            if journalSearchActive() then journalSuggestions() end
        end)
    end)
    ui.navBar=CreateFrame("Frame",nil,ui)
    ui.navBar:SetSize(380,30);ui.navBar:SetPoint("BOTTOM",ui,"BOTTOM",0,16)
    ui.navBack=button(ui.navBar,A.L("Back"),0,0,240,function() A.Navigate("back") end);ui.navBack:Show()
    ui.navForward=button(ui.navBar,A.L("Forward"),250,0,112,function() A.Navigate("forward") end);ui.navForward:Show();ui.navBar:Show()
    for _,b in ipairs({ui.navBack,ui.navForward}) do
        b:SetBackdropBorderColor(.15,.60,1,1)
        b:SetScript("OnEnter",function(self)
            self:SetBackdropColor(unpack(Style.ButtonHoverBg));self:SetBackdropBorderColor(1,.82,0,1)
        end)
        b:SetScript("OnLeave",function(self)
            self:SetBackdropColor(unpack(Style.ButtonBg));self:SetBackdropBorderColor(.15,.60,1,1)
        end)
    end
    ui:HookScript("OnUpdate",function() A.CaptureNavigationScroll() end)
    ui.filter=button(ui,A.L("Filter: All"),20,-185,335,function(self) choose(self,ui.filterOptions,function(value) if state.tab=="Favorites" then state.filter=value else state.pageFilter=value end; if state.tab=="Recipes" and state.professionView=="Guide" then state.professionSections=state.professionSections or {};state.professionSections[value]="recipes";state.professionRange="All skills";ui.detailScroll:SetVerticalScroll(0) end; if state.tab=="Loot Journal" then state.journal=value~="All" and value or nil;state.journalLanding=value=="All"; state.boss=nil end; state.page=1; state.entity=nil; render() end) end)
    ui.levelFilter=button(ui,A.L("All levels"),365,-185,160,function(self)
        choose(self,levelOptions,function(value) state.dungeonLevel=value;state.pageFilter="All";state.entity=nil;state.boss=nil;ui.detailScroll:SetVerticalScroll(0);render() end)
    end)
    ui.quality=button(ui,A.L("All qualities"),365,-185,160,function(self) choose(self,qualities,function(value) state.quality=value; state.page=1; state.entity=nil; render() end) end)
    ui.slot=button(ui,A.L("All slots"),533,-185,160,function(self) if state.tab=="Recipes" then choose(self,{"Recipes","Trainers","Vendors"},function(value) state.professionView=value;state.page=1;state.entity=nil;render() end);return end; choose(self,slots,function(value) state.slot=value; state.page=1; state.entity=nil; render() end) end)
    ui.classSelf=button(ui,A.L("Self"),770,-119,130,function()
        A.SetLootClassFilter(A.LootClassFilter()=="SELF" and "ALL" or "SELF")
        ui.detailScroll:SetVerticalScroll(0);render()
    end)
    ui.classSelf:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        local class=UnitClass("player") or "your class"
        GameTooltip:SetText(A.L("Class loot filter"))
        GameTooltip:AddLine(A.L(A.L("Self: ")..class..A.L(". Click to toggle Self / All; another class returns to Self.")),1,1,1,true)
        GameTooltip:AddLine(A.L("Arrow selects a class. Shows class restrictions and learnable equipment types, not stat recommendations. Unknown items remain visible."),.75,.75,.75,true)
        GameTooltip:Show()
    end)
    ui.classSelf:SetScript("OnLeave",function() GameTooltip:Hide() end)
    ui.classArrow=button(ui,A.L("v"),902,-119,28,function()
        if menu and menu:IsShown() then menu:Hide();return end
        menu=CreateFrame("Frame",nil,ui,"BackdropTemplate")
        menu:SetFrameStrata("TOOLTIP");menu:SetClampedToScreen(true)
        menu:SetPoint("TOPRIGHT",ui.classArrow,"BOTTOMRIGHT",0,-4);menu:SetSize(282,192)
        backdrop(menu,.065,.065,.065)
        local popup=menu
        label(menu,A.L("Show loot usable by"),10,-8,260,"GameFontNormalSmall")
        local options={{"SELF",A.L("Self").." ("..(UnitClass("player") or A.L("player"))..")"},{"ALL","All classes"}}
        for _,c in ipairs(A.LootClasses) do options[#options+1]={c[1],c[2]} end
        for i,o in ipairs(options) do
            local value=o[1];local selected=A.LootClassFilter()==value
            local b=button(popup,(selected and "• " or "")..o[2],8+((i-1)%2)*135,-28-math.floor((i-1)/2)*26,131,function()
                popup:Hide();A.SetLootClassFilter(value);ui.detailScroll:SetVerticalScroll(0);render()
            end)
            b:SetHeight(23);tabStyle(b,selected)
        end
        local wasDown=IsMouseButtonDown and IsMouseButtonDown("LeftButton")
        popup:SetScript("OnUpdate",function(self)
            local down=IsMouseButtonDown and IsMouseButtonDown("LeftButton")
            if down and not wasDown and not self:IsMouseOver() and not ui.classArrow:IsMouseOver() then self:Hide() end
            wasDown=down
        end)
        popup:Show()
    end)
    ui.zoneButton=button(ui,A.L("My zone"),746,-119,232,function(self)
        local options={{"my","My zone"},{"All","All zones"}}
        local maps={}
        for id in pairs(ui.professionMaps or {}) do maps[#maps+1]={id,professionZoneName(id)} end
        table.sort(maps,function(a,b) return a[2]<b[2] end)
        for _,entry in ipairs(maps) do options[#options+1]=entry end
        choose(self,options,function(value)
            state.professionZone=value
            if value=="my" then state.professionZone=nil end
            state.searchScope="This page";state.page=1;state.referencePage=1
            ui.detailScroll:SetVerticalScroll(0);render()
        end)
    end)
    ui.reset=button(ui,A.L("Reset filters"),701,-185,130,function() if state.tab=="Recipes" then state.professionZone=nil end; if state.tab=="Loot Journal" then A.SetLootClassFilter("SELF") end; state.pageFilter="All"; state.dungeonLevel="All levels"; state.quality="All qualities"; state.slot="All slots"; if state.tab~="Database" then state.query="";ui.search:SetText("") end; state.page=1;state.entity=nil;render() end)
    ui.leftPanel=CreateFrame("Frame",nil,ui,"BackdropTemplate"); ui.leftPanel:SetPoint("TOPLEFT",20,-223); ui.leftPanel:SetSize(335,497); backdrop(ui.leftPanel,Style.PanelBg[1],Style.PanelBg[2],Style.PanelBg[3]);ui.leftPanel:SetBackdropColor(unpack(Style.PanelBg));ui.leftPanel:SetBackdropBorderColor(unpack(Style.PanelBorder))
    ui.rightPanel=CreateFrame("Frame",nil,ui,"BackdropTemplate"); ui.rightPanel:SetPoint("TOPLEFT",365,-223); ui.rightPanel:SetSize(715,497); backdrop(ui.rightPanel,Style.PanelBg[1],Style.PanelBg[2],Style.PanelBg[3]);ui.rightPanel:SetBackdropColor(unpack(Style.PanelBg));ui.rightPanel:SetBackdropBorderColor(unpack(Style.PanelBorder))
    local leftHead=CreateFrame("Frame",nil,ui.leftPanel,"BackdropTemplate")
    leftHead:SetPoint("TOPLEFT",1,-1); leftHead:SetPoint("TOPRIGHT",-1,-1); leftHead:SetHeight(26)
    leftHead:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); leftHead:SetBackdropColor(unpack(Style.PanelHeader))
    label(leftHead,"|cffa3a3a8BROWSE|r",10,-7,160,"GameFontDisableSmall")
    ui.listMetaHeader=label(leftHead,"",250,-7,75,"GameFontDisableSmall"); ui.listMetaHeader:SetJustifyH("RIGHT")
    ui.list=CreateFrame("Frame",nil,ui.leftPanel); ui.list:SetPoint("TOPLEFT",6,-32); ui.list:SetSize(323,1); ui.list.rows={}
    ui.detailScroll=CreateFrame("ScrollFrame",nil,ui,"UIPanelScrollFrameTemplate")
    ui.detailScroll:SetPoint("TOPLEFT",375,-255); ui.detailScroll:SetPoint("BOTTOMRIGHT",-42,52)
    styleScrollBar(ui.detailScroll)
    ui.detailScroll:EnableMouseWheel(true)
    ui.detailScroll:HookScript("OnScrollRangeChanged",updateDetailScrolling)
    ui.detailScroll:SetScript("OnMouseWheel",function(self,delta)
        local sb=self.ScrollBar
        if sb and sb.GetValue and sb.SetValue then
            sb:SetValue(math.max(0,(sb:GetValue() or 0)-delta*60))
        else
            local cur=type(self:GetVerticalScroll())=="number" and self:GetVerticalScroll() or 0
            local max=type(self:GetVerticalScrollRange())=="number" and self:GetVerticalScrollRange() or 0
            self:SetVerticalScroll(math.max(0,math.min(max,cur-delta*60)))
        end
    end)
    ui.detail=CreateFrame("Frame",nil,ui.detailScroll); ui.detail:SetSize(670,1); ui.detail.rows={}; ui.detailScroll:SetScrollChild(ui.detail)
    ui.journalSearchLabel=label(ui,A.L("Search dungeons, bosses or loot"),240,-113,480,"GameFontDisableSmall")
    ui.journalSearchLabel:SetJustifyH("CENTER")
    ui.journalSectionLabel=label(ui,A.L("Dungeons & Raids"),30,-126,170,"GameFontNormal")
    ui.journal60Button=button(ui,A.L("Show only 60"),850,-119,220,function()
        ForeverDB_Config.journalOnly60=not ForeverDB_Config.journalOnly60;ui.detailScroll:SetVerticalScroll(0);render()
    end)
    ui.bisHeader=CreateFrame("Frame",nil,ui);ui.bisHeader:SetSize(1060,72);ui.bisHeader.rows={};ui.bisHeader:Hide()
    ui.journalHeader=CreateFrame("Frame",nil,ui);ui.journalHeader:SetPoint("TOPLEFT",20,-159);ui.journalHeader:SetSize(1060,102);ui.journalHeader.rows={}
    ui.journalRailScroll=CreateFrame("ScrollFrame",nil,ui,"UIPanelScrollFrameTemplate")
    ui.journalRailScroll:SetPoint("TOPLEFT",765,-269);ui.journalRailScroll:SetSize(300,451)
    styleScrollBar(ui.journalRailScroll)
    ui.journalRailScroll:EnableMouseWheel(true)
    ui.journalRailScroll:SetScript("OnMouseWheel",function(self,delta)
        local cur=self:GetVerticalScroll() or 0;local maximum=self:GetVerticalScrollRange() or 0
        self:SetVerticalScroll(math.max(0,math.min(maximum,cur-delta*54)))
    end)
    ui.journalRail=CreateFrame("Frame",nil,ui.journalRailScroll);ui.journalRail:SetSize(300,1);ui.journalRail.rows={}
    ui.journalRailScroll:SetScrollChild(ui.journalRail)
    ui.previous=button(ui,A.L("Previous page"),30,-687,106,function() if ui.changeListPage then ui.changeListPage(-1) end end)
    ui.next=button(ui,A.L("Next page"),142,-687,94,function() if ui.changeListPage then ui.changeListPage(1) end end)
    ui.page=label(ui,"",244,-694,230,"GameFontDisableSmall")
    ui.footerNote=label(ui,"|cffffd100F1 FOREVER|r  •  Right-click for Favorites",26,-737,370,"GameFontDisableSmall")
    if A.UILocale~="enUS" then
        ui.footerNote:Hide()
        ui.translationReport=button(ui,A.L("AI translation • Report a bug"),20,-730,300,A.CopyTranslationReport)
        ui.translationReport:ClearAllPoints()
        ui.translationReport:SetPoint("BOTTOMLEFT",ui,"BOTTOMLEFT",16,12)
    end
    ui.listName=CreateFrame("EditBox",nil,ui,"InputBoxTemplate"); ui.listName:SetPoint("TOPLEFT",480,-149); ui.listName:SetSize(165,27); ui.listName:SetAutoFocus(false)
    styleEditBox(ui.listName)
    ui.listName:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    ui.newList=button(ui,A.L("New list"),655,-149,90,function()
        local l=A.NewList(ui.listName:GetText()); if l then state.list=l.id; ui.listName:SetText(""); ui.listName:ClearFocus(); render() end
    end)
    ui.renameList=button(ui,A.L("Rename"),753,-149,90,function()
        local name=ui.listName:GetText():match("^%s*(.-)%s*$")
        if name~="" then for _,l in ipairs(ForeverDB_Favorites.lists) do if l.id==state.list then l.name=name:sub(1,60) end end end
        ui.listName:ClearFocus(); render()
    end)
    ui.copy=CreateFrame("EditBox",nil,ui,"InputBoxTemplate"); ui.copy:SetPoint("BOTTOMLEFT",375,14); ui.copy:SetSize(460,27); ui.copy:SetAutoFocus(false)
    styleEditBox(ui.copy)
    ui.copy:SetScript("OnEscapePressed",function(self) self:ClearFocus(); self:Hide() end)
    if deferFirstRender==true then navCurrent=navSnapshot() else render() end
end
A.Refresh=function() if ui and ui:IsShown() then render() end end
