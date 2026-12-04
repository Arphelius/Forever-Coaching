ForeverCoaching = ForeverCoaching or {}

function ForeverCoaching:GetCharacterInfo()
    local _, class = UnitClass("player")
    local info = {
        name = UnitName("player"),
        level = UnitLevel("player"),
        className = class and class:sub(1,1)..class:sub(2):lower(),
    }

    return info
end
