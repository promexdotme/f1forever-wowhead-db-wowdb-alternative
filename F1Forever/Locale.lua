local addon, A = ...
local comments = addon == "F1Comments"
local function config()
    if comments then
        F1CommentsDB = F1CommentsDB or {}
        return F1CommentsDB
    end
    ForeverDB_Config = ForeverDB_Config or {}
    return ForeverDB_Config
end
A.UILanguages = {
    {"enUS","English"}, {"deDE","Deutsch"}, {"frFR","Français"},
    {"esES","Español (España)"}, {"esMX","Español (Latinoamérica)"},
    {"ptBR","Português (Brasil)"}, {"ruRU","Русский"}, {"koKR","한국어"},
    {"zhCN","简体中文"}, {"zhTW","繁體中文"}
}
local initial = config().interfaceLocale or (not comments and GetLocale and GetLocale()) or "enUS"
A.UILocale, A.UILanguageName = "enUS", "English"
for _, entry in ipairs(A.UILanguages) do
    if entry[1]==initial then A.UILocale,A.UILanguageName=unpack(entry);break end
end
if not comments then
    local requested=config().searchLocale or (GetLocale and GetLocale())
    A.SearchLocale,A.SearchLanguageName="enUS","English"
    for _,entry in ipairs(A.UILanguages) do
        if entry[1]==requested then A.SearchLocale,A.SearchLanguageName=unpack(entry);break end
    end
end
local scriptFonts = {deDE=false, ruRU="Fonts\\FRIZQT___CYR.TTF", koKR="Fonts\\2002.ttf", zhCN="Fonts\\ARKai_T.ttf", zhTW="Fonts\\bLEI00D.ttf"}
function A.ApplyLocaleFont(region, code)
    code = code or A.UILocale
    if not region or not scriptFonts[code] or (GetLocale and GetLocale()==code) then return end
    if region.GetFontString then region=region:GetFontString() or region end
    if region.GetFont and region.SetFont then
        local _,size,flags=region:GetFont()
        if type(size)=="number" then
            local applied=region:SetFont(scriptFonts[code],size,flags or "")
            if not applied and code=="zhTW" then region:SetFont(scriptFonts.zhCN,size,flags or "") end
        end
    end
end
function A.L(value)
    local dict=A.UIStrings
    if not dict or (A.Safe and not A.Safe(value)) or type(value)~="string" or value=="" then return value end
    if dict[value] then return dict[value] end
    local leading,key,trailing=value:match("^(%s*)(.-)(%s*)$")
    if dict[key] then return leading..dict[key]..trailing end
    -- Counts, menu arrows and link styling belong to the renderer.
    local label,suffix=key:match("^(.-)(%s+%([%d,]+%))$")
    if not label then label,suffix=key:match("^(.-)(%s+[v^›])$") end
    if not label then label,suffix=key:match("^(.-)(:%s*)$") end
    if label and dict[label] then return leading..dict[label]..suffix..trailing end
    local head,sep,tail=key:match("^(.-)(%s*•%s*)(.+)$")
    if head and head~="" and #key<512 and not key:find("|H",1,true) then
        return leading..A.L(head)..sep..A.L(tail)..trailing
    end
    local colour,inner=key:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    if colour and dict[inner] then return leading..colour..dict[inner].."|r"..trailing end
    if key:find("|H",1,true) then return value end
    local icon,caption=key:match("^(|T.-|t%s*)(.+)$")
    if icon and dict[caption] then return leading..icon..dict[caption]..trailing end
    local caption,detail=key:match("^([^:]+):(%s*.+)$")
    if caption and dict[caption] then return leading..dict[caption]..":"..detail..trailing end
    return value
end
local reportURL="https://github.com/promexdotme/f1forever-wowhead-db-wowdb-alternative/issues/new?title="..(comments and "F1%20Comments" or "F1%20Forever").."%20translation%20%28"..A.UILocale.."%29"
local translationGuide="https://github.com/promexdotme/f1forever-wowhead-db-wowdb-alternative/tree/HEAD/translations"
local function copyTranslationURL(url, caption)
    local key=addon:upper().."_TRANSLATION_REPORT"
    StaticPopupDialogs[key]={
        text=A.L(caption or "Copy the GitHub issues link with Ctrl+C (Mac: Cmd+C)."),
        button1=CLOSE, hasEditBox=true, editBoxWidth=340, timeout=0, whileDead=true, hideOnEscape=true,
        OnShow=function(self)
            local box=self.EditBox or self.editBox
            box:SetText(url);box:SetFocus();box:HighlightText()
        end,
        EditBoxOnEscapePressed=function(self) self:GetParent():Hide() end
    }
    StaticPopup_Show(key)
end
function A.CopyTranslationReport() copyTranslationURL(reportURL.."&body=Translation%20files%3A%20"..translationGuide) end
function A.CopyTranslationGuide() copyTranslationURL(translationGuide, "Help translate on GitHub") end
local function selectLanguage(code,search)
    if code==(search and A.SearchLocale or A.UILocale) then return end
    local valid=false
    for _,entry in ipairs(A.UILanguages) do if entry[1]==code then valid=true;break end end
    if not valid then return end
    local key=addon:upper().."_RELOAD_LANGUAGE"
    StaticPopupDialogs[key]={
        text=A.L(search and "Reload to apply the database search language?" or "Reload interface to apply this language?"),button1=A.L("Reload now"),button2=CANCEL,
        timeout=0,whileDead=true,hideOnEscape=true,
        OnAccept=function() config()[search and "searchLocale" or "interfaceLocale"]=code;ReloadUI() end
    }
    StaticPopup_Show(key)
end
function A.SelectInterfaceLanguage(code) selectLanguage(code,false) end
function A.ShowLanguageMenu(anchor, search)
    search=search==true and not comments
    local slot=search and "searchLanguageMenu" or "languageMenu"
    if A[slot] and A[slot]:IsShown() then A[slot]:Hide();return end
    local other=search and A.languageMenu or A.searchLanguageMenu
    if other then other:Hide() end
    if not A[slot] then
        local menu=CreateFrame("Frame",nil,anchor,"BackdropTemplate")
        A[slot]=menu
        local active=search and A.SearchLocale or A.UILocale
        menu:SetClampedToScreen(true);menu:SetFrameStrata("FULLSCREEN_DIALOG");menu:SetSize(235,28*#A.UILanguages+8)
        menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
        menu:SetBackdropColor(.07,.07,.08,1)
        for i,entry in ipairs(A.UILanguages) do
            local code=entry[1]
            local b=CreateFrame("Button",nil,menu,"UIPanelButtonTemplate")
            b:SetSize(225,26);b:SetPoint("TOP",0,-4-(i-1)*28)
            A.ApplyLocaleFont(b,code)
            b:SetText((code==active and "✓ " or "")..entry[2])
            b:SetScript("OnClick",function() menu:Hide();selectLanguage(code,search) end)
        end
    end
    local menu=A[slot]
    menu:SetParent(anchor);menu:ClearAllPoints();menu:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-2);menu:Show()
end
