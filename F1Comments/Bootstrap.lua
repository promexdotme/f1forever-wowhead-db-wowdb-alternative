local _, A = ...
local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
local metadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
-- OptionalDeps loads an enabled full edition first. 10.1.8 already owns these tips.
local version = loaded and loaded("F1Forever") and metadata and metadata("F1Forever", "Version")
local major, minor, patch = string.match(version or "", "^(%d+)%.(%d+)%.?(%d*)")
A.skipComments = major and (tonumber(major)>10 or (tonumber(major)==10 and
    (tonumber(minor)>1 or (tonumber(minor)==1 and (tonumber(patch) or 0)>=8)))) or false
A.Data = {}
function A.Safe(value)
    return not (issecretvalue and issecretvalue(value))
end
