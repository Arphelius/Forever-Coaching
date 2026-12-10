local FC = ForeverCoaching
local Progress = {books={}}
FC.ProfessionProgress = Progress

local function read(api, ...)
    if type(api) ~= "function" then return end
    local ok, a, b, c, d = pcall(api, ...)
    if not ok then return end
    for _, value in pairs({a,b,c,d}) do
        if issecretvalue and issecretvalue(value) then return end
    end
    return a,b,c,d
end

local function itemID(link)
    if type(link) == "string" then return tonumber(link:match("item:(%d+)")) end
end

local difficulty = {optimal=1, medium=2, easy=3}
local adapters = {
    TRADE_SKILL={line="GetTradeSkillLine", count="GetNumTradeSkills", info="GetTradeSkillInfo",
        output="GetTradeSkillItemLink", yield="GetTradeSkillNumMade", countReagents="GetTradeSkillNumReagents",
        reagent="GetTradeSkillReagentInfo", link="GetTradeSkillReagentItemLink", cooldown="GetTradeSkillCooldown"},
    CRAFT={line="GetCraftDisplaySkillLine", count="GetNumCrafts", info="GetCraftInfo",
        countReagents="GetCraftNumReagents", reagent="GetCraftReagentInfo", link="GetCraftReagentItemLink"},
}

function Progress:ReadRecipeBook(adapter, craft)
    local line, rank = read(adapter.line)
    local count = read(adapter.count)
    if type(line) ~= "string" or type(count) ~= "number" then return end
    local book = {line=line, rank=rank, recipes={}, producers={}}
    for index=1,count do
        local name, second, third = read(adapter.info,index)
        local color = craft and third or second
        local size = read(adapter.countReagents,index)
        if type(name) == "string" and color ~= "header" and color ~= "subheader"
            and color ~= "unavailable" and type(size) == "number" and size > 0 then
            local recipe = {name=name, color=color, reagents={}, requiresCheck=craft,
                cooldown=(tonumber(read(adapter.cooldown,index)) or 0) > 0}
            local complete = true
            for reagentIndex=1,size do
                local label, _, amount = read(adapter.reagent,index,reagentIndex)
                local id = itemID(read(adapter.link,index,reagentIndex))
                if not id or type(amount) ~= "number" or amount < 1 then complete=false; break end
                local material = recipe.reagents[id] or {name=label or tostring(id), amount=0}
                material.amount = material.amount + amount
                recipe.reagents[id] = material
            end
            if complete then
                book.recipes[#book.recipes+1] = recipe
                local output = itemID(read(adapter.output,index))
                local minimum = read(adapter.yield,index)
                if output and type(minimum) == "number" and minimum >= 1 and not book.producers[output] then
                    recipe.yield = minimum
                    book.producers[output] = recipe
                end
            end
        end
    end
    return book
end

local function localizedName(profession)
    local skills = FC.ProfessionSkills and FC.ProfessionSkills[profession]
        or FC.SecondaryProfessionSkills and FC.SecondaryProfessionSkills[profession]
    return skills and (read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,skills[2]) or profession)
end

local function inventory()
    local counts = {}
    return function(id)
        if counts[id] == nil then
            local count = read(C_Item and C_Item.GetItemCount or GetItemCount,id,false,false,false)
            counts[id] = type(count) == "number" and math.max(0,count) or false
        end
        return counts[id]
    end
end

-- Reserve stock once per shopping list, including ingredients shared by intermediates.
function Progress:ShoppingList(book, recipe, quantity, count)
    local stock, need, active = {}, {}, {}
    local function consume(reagents, multiplier)
        local ids = {}
        for id in pairs(reagents) do ids[#ids+1] = id end
        table.sort(ids)
        for _,id in ipairs(ids) do
            local material = reagents[id]
            local have = stock[id]
            if have == nil then have = count(id) end
            if type(have) ~= "number" then return false end
            local required = material.amount * multiplier
            local missing = math.max(0,required-have)
            stock[id] = math.max(0,have-required)
            local producer = book.producers[id]
            if missing > 0 then
                if producer and not producer.cooldown and not producer.requiresCheck and not active[id] then
                    local crafts = math.ceil(missing/producer.yield)
                    active[id] = true
                    if not consume(producer.reagents,crafts) then return false end
                    active[id] = nil
                    stock[id] = crafts*producer.yield-missing
                else
                    local row = need[id] or {name=material.name, amount=0}
                    row.amount = row.amount + missing
                    need[id] = row
                end
            end
        end
        return true
    end
    if not consume(recipe.reagents,quantity) then return end
    local list = {}
    for _,row in pairs(need) do list[#list+1] = row end
    table.sort(list,function(a,b)return a.name<b.name end)
    return list
end

function Progress:ForProfession(profession)
    local rank, cap = profession.rank, profession.cap
    if rank >= 300 then return {status="Maximum skill reached"} end
    if type(cap) == "number" and cap >= rank and rank == cap then return {status="Trainer required"} end
    if profession.name == "Fishing" or profession.name == "Herbalism" or profession.name == "Skinning" then
        return {status="Gathering practice", hint="Use the gathering route for your current skill."}
    end
    local name = localizedName(profession.name)
    local book = self.books[name]
    if self.book and self.book.line == name then book=self.book end
    if not book or type(book.rank)=="number" and book.rank~=rank then
        return {status="Recipe availability unknown", hint="Open this profession in WoW to check learned recipes and bag materials."}
    end
    local count, options = inventory(), {}
    for _, recipe in ipairs(book.recipes) do
        if difficulty[recipe.color] then
            local capacity, materials = math.huge, {}
            for id,material in pairs(recipe.reagents) do
                local have = count(id)
                materials[#materials+1] = {name=material.name, amount=material.amount, have=have}
                if type(have)=="number" and capacity then capacity=math.min(capacity,math.floor(have/material.amount))
                else capacity=nil end
            end
            table.sort(materials,function(a,b)return a.name<b.name end)
            options[#options+1] = {recipe=recipe, capacity=capacity,materials=materials,
                ready=capacity and capacity>0 and not recipe.cooldown and not recipe.requiresCheck}
        end
    end
    table.sort(options,function(a,b)
        if (a.ready==true) ~= (b.ready==true) then return a.ready==true end
        local first,second=difficulty[a.recipe.color],difficulty[b.recipe.color]
        if first~=second then return first<second end
        if a.capacity~=b.capacity then return (a.capacity or -1)>(b.capacity or -1) end
        return a.recipe.name<b.recipe.name
    end)
    local best=options[1]
    if not best then return {status="No visible skill-up recipes", hint="Clear recipe filters or check a trainer for new recipes."} end
    local batch=math.min(5,type(cap)=="number" and cap>rank and cap-rank or 5)
    best.shopping=self:ShoppingList(book,best.recipe,batch,count)
    best.batch=batch
    best.alternative=options[2] and options[2].recipe.name
    best.status=best.recipe.cooldown and "Additional requirements"
        or best.capacity==0 and "Missing materials"
        or best.ready and "Materials ready"
        or "Additional requirements"
    return best
end

local frame=CreateFrame("Frame")
for kind in pairs(adapters) do
    for _,suffix in ipairs({"SHOW","UPDATE","CLOSE"}) do pcall(frame.RegisterEvent,frame,kind.."_"..suffix) end
end
frame:SetScript("OnEvent",function(_,event)
    local kind,suffix=event:match("^(.+)_([^_]+)$")
    if suffix=="CLOSE" then Progress.book=nil
    else
        local api={}
        for field,name in pairs(adapters[kind]) do api[field]=_G[name] end
        Progress.book=Progress:ReadRecipeBook(api,kind=="CRAFT")
        if Progress.book then Progress.books[Progress.book.line]=Progress.book end
    end
end)
