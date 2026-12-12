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

-- Verified Forever spell, pattern and output IDs.  Quality here is the
-- crafted item's quality; pattern quality is read separately from the client.
local rareRecipes = {
    -- https://www.wow-professions.com/forever/npc/meilosh
    Leatherworking = {
        {spell=19068, pattern=20253, output=15064, name="Warbear Harness", quality=3, patternQuality=1, skill=250,
            source="Meilosh, Timbermaw Hold", reputation="Friendly", requirement="Tribal Leatherworking", profile="physical", bear=true},
        -- https://www.wowhead.com/forever/item=252893/pattern-timbermaw-tunic
        {spell=1255014, pattern=252893, output=252484, name="Timbermaw Tunic", quality=4, patternQuality=4, skill=300,
            source="Blackmaw Druid, Blackmaw Hold", profile="physical"},
        -- https://www.wowhead.com/forever/item=18518/pattern-hide-of-the-wild
        {spell=22927, pattern=18518, output=18510, name="Hide of the Wild", quality=4, skill=300,
            source="Knot Thimblejack's Cache, Dire Maul", requirement="Tribal Leatherworking", profile="healer"},
    },
    -- https://www.wowhead.com/forever/item=14513/pattern-robe-of-the-archmage
    Tailoring = {
        {spell=18457, pattern=14513, output=14152, name="Robe of the Archmage", quality=4, skill=295,
            source="Firebrand Pyromancer, Blackrock Spire", class="MAGE", profile="caster"},
    },
    Blacksmithing = {
        -- https://www.wowhead.com/forever/spell=2675/shining-silver-breastplate
        {spell=2675, output=2870, name="Shining Silver Breastplate", quality=3, skill=120,
            source="Blacksmithing trainer", profile="tank", classes={WARRIOR=true,PALADIN=true}},
        -- https://www.wowhead.com/forever/item=12727/plans-enchanted-thorium-breastplate
        {spell=16745, pattern=12727, output=12618, name="Enchanted Thorium Breastplate", prefix="Plans: ",
            quality=3, patternQuality=3, skill=300, requirement="Armorsmith", profile="tank",
            source="Enchanted Thorium Platemail: Volume I", classes={WARRIOR=true,PALADIN=true}},
    },
}

local difficulty = {optimal=1, medium=2, easy=3}
-- Selected Forever guide brackets, with original acquisition notes.
-- https://www.wow-professions.com/forever
local trainer = "Check your profession trainer for this recipe."
local customSources = {
    ["Bolt of Mageweave"]="mageweave", ["Azure Silk Cloak"]="azure_cloak",
    ["Black Mageweave Shoulders"]="mageweave_shoulders", ["Runecloth Gloves"]="runecloth_gloves",
    ["Brightcloth Cloak"]="brightcloth", ["Runecloth Cuffs"]="runecloth_cuffs",
    ["Runecloth Shoulders"]="runecloth_shoulders", ["Wizardweave Turban"]="wizardweave",
    ["Rage Potion"]="rage_potion", ["Runed Copper Rod"]="copper_rod",
    ["Smelt Copper"]="smelt_copper", ["Smelt Tin"]="smelt_tin", ["Smelt Bronze"]="smelt_bronze",
    ["Brilliant Smallfish"]="smallfish", ["Slitherskin Mackerel"]="mackerel",
}
local function guideRecipe(name, output, estimate, reagents, source, spell)
    local materials = {}
    for _, reagent in ipairs(reagents) do materials[reagent[1]] = {name=reagent[2],amount=reagent[3]} end
    local sourceID=source and customSources[name]
    return {name=name, output=output, estimate=estimate, reagents=materials, source=source or trainer,
        sourceKey=sourceID and ("professions.recipe."..sourceID) or not source and "professions.recipe.trainer", spell=spell}
end
local function mat(id,name,amount) return {id,name,amount or 1} end
local linen, rough, copper = "Linen Cloth", "Rough Stone", "Copper Bar"
local vendor = "Buy thread and dye from a trade supplier."
local function tailor(name,output,estimate,reagents,source)
    local recipe=guideRecipe(name,output,estimate,reagents,source or trainer.." "..vendor)
    if not source then recipe.sourceKey="professions.recipe.tailoring_supplier" end
    return recipe
end
Progress.routes = {
    Tailoring={
        {1,30,tailor("Bolt of Linen Cloth",2996,30,{mat(2589,linen,2)})},
        {30,55,tailor("Linen Belt",7026,28,{mat(2996,"Bolt of Linen Cloth"),mat(2320,"Coarse Thread")})},
        {55,80,tailor("Bolt of Woolen Cloth",2997,37,{mat(2592,"Wool Cloth",3)})},
        {80,95,tailor("Woolen Cape",2584,22,{mat(2997,"Bolt of Woolen Cloth"),mat(2321,"Fine Thread")})},
        {95,100,tailor("Double-stitched Woolen Shoulders",4314,5,{mat(2997,"Bolt of Woolen Cloth",3),mat(2321,"Fine Thread",2)})},
        {100,120,tailor("Bolt of Silk Cloth",4305,55,{mat(4306,"Silk Cloth",4)})},
        {120,125,tailor("Azure Silk Hood",7048,5,{mat(4305,"Bolt of Silk Cloth",2),mat(6260,"Blue Dye",2),mat(2321,"Fine Thread")})},
        {125,140,tailor("Small Silk Pack",4245,15,{mat(4305,"Bolt of Silk Cloth",3),mat(4234,"Heavy Leather",2),mat(2321,"Fine Thread",3)})},
        {140,150,guideRecipe("Bolt of Mageweave",4339,23,{mat(4338,"Mageweave Cloth",5)},"Train with Josef Gregorian in Undercity or Georgio Bolero in Stormwind.",3865)},
        {150,171,tailor("Crimson Silk Vest",7058,21,{mat(4305,"Bolt of Silk Cloth",4),mat(2604,"Red Dye",2),mat(2321,"Fine Thread",2)}),
            tailor("Azure Silk Cloak",7053,26,{mat(4305,"Bolt of Silk Cloth",3),mat(6260,"Blue Dye",2),mat(2321,"Fine Thread",2)},
                "Buy the bind-on-pickup pattern from Jun'ha in Hammerfall or Norvin Alderman in Dalaran.")},
        {171,185,tailor("Crimson Silk Pantaloons",7062,16,{mat(4305,"Bolt of Silk Cloth",4),mat(2604,"Red Dye",2),mat(4291,"Silken Thread",2)})},
        {185,200,tailor("Black Mageweave Leggings",9999,22,{mat(4339,"Bolt of Mageweave",2),mat(4291,"Silken Thread",3)})},
        {200,205,tailor("Black Mageweave Shoulders",10027,5,{mat(4339,"Bolt of Mageweave",3),mat(8343,"Heavy Silken Thread",2)},
            "Train with Daryl Stack in Tarren Mill or Timothy Worthington in Theramore.")},
        {205,215,tailor("Bolt of Runecloth",14048,23,{mat(14047,"Runecloth",5)})},
        {215,225,tailor("Red Mageweave Bag",10051,17,{mat(4339,"Bolt of Mageweave",5),mat(2604,"Red Dye",2),mat(8343,"Heavy Silken Thread",2)}),
            tailor("Runecloth Belt",13856,10,{mat(14048,"Bolt of Runecloth",3),mat(14341,"Rune Thread")})},
        {225,240,tailor("Runecloth Belt",13856,24,{mat(14048,"Bolt of Runecloth",3),mat(14341,"Rune Thread")})},
        {240,250,tailor("Runecloth Gloves",13863,11,{mat(14048,"Bolt of Runecloth",4),mat(8170,"Rugged Leather",4),mat(14341,"Rune Thread")},
            "Buy the bind-on-pickup pattern from Qia in Winterspring."),
            tailor("Brightcloth Cloak",14103,11,{mat(14048,"Bolt of Runecloth",4),mat(3577,"Gold Bar",2),mat(14341,"Rune Thread")},
                "Look for Pattern: Brightcloth Cloak on the Auction House.")},
        {250,280,guideRecipe("Runecloth Cuffs",nil,39,{mat(14048,"Bolt of Runecloth",5),mat(14227,"Ironweb Spider Silk"),mat(14341,"Rune Thread")},
            "Buy the pattern from Pexmit in Mount Hyjal, or check the Horde quest Threading a Solution.",1257487)},
        {280,300,guideRecipe("Runecloth Shoulders",13867,58,{mat(14048,"Bolt of Runecloth",7),mat(14227,"Ironweb Spider Silk",2),mat(8170,"Rugged Leather",4),mat(14341,"Rune Thread")},
            "Look for Pattern: Runecloth Shoulders on the Auction House.",18449),
            guideRecipe("Wizardweave Turban",nil,58,{mat(14048,"Bolt of Runecloth",6),mat(11176,"Dream Dust",4),mat(7910,"Star Ruby"),mat(14341,"Rune Thread")},
                "Check the Auction House for this rare pattern.")},
    },
    Alchemy={
        {1,11,guideRecipe("Elixir of Minor Force",nil,10,{mat(765,"Silverleaf"),mat(3371,"Empty Vial")})},
        {11,56,guideRecipe("Elixir of Minor Defense",5997,45,{mat(765,"Silverleaf"),mat(2447,"Peacebloom"),mat(3371,"Empty Vial")})},
        {56,70,guideRecipe("Minor Mana Potion",2455,15,{mat(785,"Mageroyal"),mat(2447,"Peacebloom"),mat(3371,"Empty Vial")})},
        {70,90,guideRecipe("Elixir of Minor Fortitude",2458,23,{mat(2449,"Earthroot",2),mat(2447,"Peacebloom"),mat(3371,"Empty Vial")}),
            guideRecipe("Rage Potion",5631,20,{mat(5635,"Sharp Claw"),mat(2450,"Briarthorn"),mat(3371,"Empty Vial")},
                "Check Hagrus in Orgrimmar, Ranik in Ratchet, or Xandar Goodbeard in Loch Modan for the limited-stock recipe.")},
    },
    Blacksmithing={
        {1,25,guideRecipe("Rough Sharpening Stone",2862,30,{mat(2835,rough)})},
        {25,75,guideRecipe("Rough Grinding Stone",3470,84,{mat(2835,rough,2)})},
    },
    Enchanting={
        {1,2,guideRecipe("Runed Copper Rod",6218,1,{mat(6217,"Copper Rod"),mat(247786,"Mote of Magic")},
            "Buy the Copper Rod and Mote of Magic from an Enchanting supplier.")},
        {2,21,guideRecipe("Enchant Bracer - Inferior Stamina",nil,19,{mat(247786,"Mote of Magic")})},
    },
    Engineering={
        {1,35,guideRecipe("Rough Blasting Powder",4357,56,{mat(2835,rough)})},
        {35,55,guideRecipe("Handful of Copper Bolts",4359,28,{mat(2840,copper)})},
        {55,56,guideRecipe("Arclight Spanner",6219,1,{mat(2840,copper,6)})},
        {56,75,guideRecipe("Rough Copper Bomb",4360,28,{mat(2840,copper),mat(4359,"Handful of Copper Bolts"),mat(4357,"Rough Blasting Powder",2),mat(2589,linen)})},
    },
    Leatherworking={
        {1,30,guideRecipe("Light Leather",2318,35,{mat(2934,"Ruined Leather Scraps",3)})},
        {30,40,guideRecipe("Cured Light Hide",4231,10,{mat(783,"Light Hide"),mat(4289,"Salt")}),
            guideRecipe("Light Armor Kit",2304,14,{mat(2318,"Light Leather")})},
        {40,70,guideRecipe("Embossed Leather Gloves",4239,30,{mat(2318,"Light Leather",3),mat(2320,"Coarse Thread",2)})},
    },
    Mining={
        {1,65,guideRecipe("Smelt Copper",2840,140,{mat(2770,"Copper Ore")},"Learn Smelting from a Mining trainer and use a forge.")},
        {65,75,guideRecipe("Smelt Tin",3576,70,{mat(2771,"Tin Ore")},"Learn Smelt Tin from a Mining trainer and use a forge.")},
        {75,105,guideRecipe("Smelt Bronze",2841,70,{mat(2840,copper),mat(3576,"Tin Bar")},"Learn Smelt Bronze from a Mining trainer and use a forge.")},
    },
    ["First Aid"]={
        {1,40,guideRecipe("Linen Bandage",1251,50,{mat(2589,linen)})},
        {40,80,guideRecipe("Heavy Linen Bandage",2581,49,{mat(2589,linen,2)})},
        {80,115,guideRecipe("Wool Bandage",3530,43,{mat(2592,"Wool Cloth")})},
    },
    Cooking={
        {1,50,guideRecipe("Brilliant Smallfish",6887,55,{mat(6291,"Raw Brilliant Smallfish")},
            "Buy the recipe from Sewa or Naal Mistrunner in Thunder Bluff, or Catherine Leland in Stormwind."),
            guideRecipe("Slitherskin Mackerel",787,55,{mat(6303,"Raw Slitherskin Mackerel")},
                "Use the vendor recipe and cook at a fire.")},
    },
}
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
    local book = {line=line, rank=rank, recipes={}, producers={}, learnedOutputs={}}
    for index=1,count do
        local name, second, third = read(adapter.info,index)
        local color = craft and third or second
        local size = read(adapter.countReagents,index)
        if type(name)=="string" and color and color~="header" and color~="subheader" and color~="unavailable" then
            local output=itemID(read(adapter.output,index))
            if output then book.learnedOutputs[output]=true end
            if type(size)=="number" and size>0 then
                local recipe = {name=name, output=output, index=index, color=color, reagents={}, requiresCheck=craft,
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
                    local minimum = read(adapter.yield,index)
                    if output and type(minimum) == "number" and minimum >= 1 and not book.producers[output] then
                        recipe.yield = minimum
                        book.producers[output] = recipe
                    end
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

function Progress:ProfessionSpell(profession)
    if profession=="Mining" then return 2656 end
    if profession=="Fishing" or profession=="Skinning" or profession=="Herbalism" then return end
    local skills = FC.ProfessionSkills and FC.ProfessionSkills[profession]
        or FC.SecondaryProfessionSkills and FC.SecondaryProfessionSkills[profession]
    return skills and skills[2]
end

function Progress:SelectObserved(recipe)
    if not recipe or not recipe.index or not self.book then return end
    local info=recipe.requiresCheck and GetCraftInfo or GetTradeSkillInfo
    local selectRecipe=recipe.requiresCheck and SelectCraft or SelectTradeSkill
    if read(info,recipe.index)~=recipe.name or type(selectRecipe)~="function" then return end
    return pcall(selectRecipe,recipe.index)
end

local function cache(create)
    local id = read(UnitGUID,"player")
    if type(id)~="string" or not ForeverCoachingDB then return end
    if create then
        ForeverCoachingDB.professionRecipeScans=ForeverCoachingDB.professionRecipeScans or {}
        local entries=ForeverCoachingDB.professionRecipeScans
        entries[id]=entries[id] or {}
    end
    return ForeverCoachingDB.professionRecipeScans and ForeverCoachingDB.professionRecipeScans[id]
end

function Progress:RareRecipes(profession, context)
    local results={}
    if not context then return results end
    local guide=FC.GearGuide
    local profile=guide and guide.RecipeProfile and guide:RecipeProfile(context)
    local line=localizedName(profession)
    local entries=cache()
    local book=line and (self.books[line] or entries and entries[line])
    local api=C_TradeSkillUI
    local externalBook=read(api and api.IsTradeSkillLinked or IsTradeSkillLinked) or read(api and api.IsTradeSkillGuild)
    for _,recipe in ipairs(rareRecipes[profession] or {}) do
        local bear=recipe.bear and profile=="tank" and context.class=="DRUID" and context.tree==2
        if (recipe.profile==profile or bear) and (not recipe.class or recipe.class==context.class)
            and (not recipe.classes or recipe.classes[context.class]) then
            local known=read(IsSpellKnown,recipe.spell)
            if known~=true then known=read(IsPlayerSpell,recipe.spell) or known end
            if book then
                if book.learnedOutputs and book.learnedOutputs[recipe.output] then known=true end
                for _,entry in ipairs(book.recipes or {}) do
                    if entry.output==recipe.output then known=true;break end
                end
            end
            local info=not externalBook and read(api and api.GetRecipeInfo,recipe.spell)
            if info and type(info.learned)=="boolean" and known~=true then known=info.learned end
            local _,_,quality=read(C_Item and C_Item.GetItemInfo or GetItemInfo,recipe.output)
            local patternQuality=recipe.patternQuality
            if recipe.pattern then
                local _,_,liveQuality=read(C_Item and C_Item.GetItemInfo or GetItemInfo,recipe.pattern)
                patternQuality=liveQuality or patternQuality
            end
            quality=quality or recipe.quality
            results[#results+1]={recipe=recipe,known=known,quality=quality,patternQuality=patternQuality,
                qualifies=quality==3 or quality==4 or patternQuality==3 or patternQuality==4}
        end
    end
    return results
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
        return {status="Gathering practice", hint="Use the gathering route for your current skill.",
            hintKey="professions.progress.gathering_hint"}
    end
    local routes, bracket, upcoming = self.routes[profession.name] or {}
    for i, step in ipairs(routes) do
        if rank>=step[1] and rank<step[2] then bracket,upcoming=step,routes[i+1];break end
    end
    if not bracket then return {status="Guide bracket details unavailable",
        hint="Check the suggested skill bracket and the Forever profession reference for your next recipe.",
        hintKey="professions.progress.missing_bracket_hint"} end
    local name = profession.name=="Mining" and (read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,2656) or "Smelting")
        or localizedName(profession.name)
    local saved = cache()
    local book = self.books[name] or saved and saved[name]
    local live = self.book and self.book.line==name and (not self.book.rank or self.book.rank==rank)
    if live then book=self.book end
    local count, options = inventory(), {}
    for i=3,#bracket do
        local recipe, known = bracket[i], nil
        local localized = recipe.spell and read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,recipe.spell)
        for _, observed in ipairs(book and book.recipes or {}) do
            if observed.name==recipe.name or observed.name==localized or recipe.output and recipe.output==observed.output then
                known=observed;break
            end
        end
        local reagents=known and known.reagents or recipe.reagents
        local capacity, materials = math.huge, {}
        for id,material in pairs(reagents) do
            local have = count(id)
            materials[#materials+1] = {name=material.name, amount=material.amount, have=have}
            if type(have)=="number" and capacity then capacity=math.min(capacity,math.floor(have/material.amount))
            else capacity=nil end
        end
        table.sort(materials,function(a,b)return a.name<b.name end)
        options[#options+1] = {recipe=recipe, capacity=capacity, materials=materials, observed=known,
            reagents=reagents, live=live, eligible=known and (live and difficulty[known.color] or not live),
            ready=known and live and difficulty[known.color] and capacity and capacity>0 and not known.cooldown and not known.requiresCheck}
    end
    local primary,best=options[1],options[1]
    for i=2,#options do
        if not best.ready and options[i].ready then best=options[i];break end
    end
    local batch=math.min(best.recipe.estimate,bracket[2]-rank,type(cap)=="number" and cap>rank and cap-rank or math.huge)
    best.shopping=self:ShoppingList(book or {producers={}},best,batch,count)
    best.batch=batch
    best.bracket, best.upcoming, best.alternatives=bracket,upcoming,options[2] and options or nil
    best.substituted=best~=primary
    best.status=best.observed and live and not best.eligible and "Recipe no longer grants skill"
        or best.observed and best.observed.cooldown and "Additional requirements"
        or best.capacity==0 and "Missing materials"
        or best.ready and "Materials ready"
        or not best.observed and "Recipe learning unverified"
        or live and "Additional requirements" or "Cached recipe"
    return best
end

local frame=CreateFrame("Frame")
for kind in pairs(adapters) do
    for _,suffix in ipairs({"SHOW","UPDATE","CLOSE"}) do pcall(frame.RegisterEvent,frame,kind.."_"..suffix) end
end
pcall(frame.RegisterEvent,frame,"NEW_RECIPE_LEARNED")
pcall(frame.RegisterEvent,frame,"TRADE_SKILL_LIST_UPDATE")
local activeKind
frame:SetScript("OnEvent",function(_,event)
    local kind,suffix=event:match("^(.+)_([^_]+)$")
    if event=="NEW_RECIPE_LEARNED" then kind=activeKind end
    if event=="TRADE_SKILL_LIST_UPDATE" then kind="TRADE_SKILL" end
    if not adapters[kind] then
        if event=="NEW_RECIPE_LEARNED" and FC.CheckJourneyRecipeMilestone then FC:CheckJourneyRecipeMilestone() end
        return
    end
    if suffix=="CLOSE" then
        if activeKind==kind then Progress.book,activeKind=nil,nil end
        return
    end
    local api={}
    for field,name in pairs(adapters[kind]) do api[field]=_G[name] end
    local trade=C_TradeSkillUI
    if read(trade and trade.IsTradeSkillLinked or IsTradeSkillLinked) or read(trade and trade.IsTradeSkillGuild) then return end
    local book=Progress:ReadRecipeBook(api,kind=="CRAFT")
    if book then
        Progress.book,activeKind=book,kind
        Progress.books[book.line]=book
        local entries=cache(true)
        if entries then entries[book.line]=book end
    end
    if FC.CheckJourneyRecipeMilestone then FC:CheckJourneyRecipeMilestone() end
end)
