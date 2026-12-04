ForeverCoaching = ForeverCoaching or {}

function ForeverCoaching:GetCharacterInfo()
    local _, class = UnitClass("player")
    -- On Forever, UnitName returns the given name and surname separately.
    local name, surname = UnitName("player")
    if issecretvalue and issecretvalue(name) then name = nil end
    if name and not (issecretvalue and issecretvalue(surname)) and surname and surname ~= "" then
        name = name .. " " .. surname
    end
    local info = {
        name = name,
        level = UnitLevel("player"),
        className = class and class:sub(1,1)..class:sub(2):lower(),
    }

    return info
end
