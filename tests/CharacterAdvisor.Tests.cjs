const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const assert = require('node:assert/strict');
let runtime;
for (const candidate of ['tools/preview-runtime/node_modules/fengari',
    path.join(os.tmpdir(), 'fc-lua-test-runtime/node_modules/fengari')]) {
    try { runtime = require(path.resolve(candidate)); break; } catch {}
}
assert.ok(runtime, 'Fengari test runtime is required');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = runtime;
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
function run(source) {
    const result = lauxlib.luaL_dostring(state, to_luastring(source));
    if (result !== lua.LUA_OK) throw Error(to_jsstring(lua.lua_tostring(state, -1)));
}
run(fs.readFileSync('tests/CombatReviewHarness.lua', 'utf8'));
for (const file of ['Data/SupportedDungeons.lua', 'UI/WarcraftLogs.lua', 'Core/ProfessionItems.lua',
    'Core/ProfessionProgress.lua', 'Core/ProgressionState.lua','Core/CharacterAdvisor.lua']) {
    run(fs.readFileSync(path.join('addons/ForeverCoaching', file), 'utf8'));
}
const progressionCatalog = fs.readFileSync('addons/ForeverCoaching/Data/ProgressionCatalog.lua', 'utf8');
run(`
local fc=ForeverCoaching
local advisor=fc.CharacterAdvisor
local function find(rows,title)
 for _,row in ipairs(rows) do if row[1]==title then return row end end
end
local rows=advisor:GetActions(20)
assert(#rows==#fc:GetDungeonsForLevel(20) and #rows>3)
assert(find(rows,"Hall of Thanes").gearStatus=="Install SimGearForever")
assert(not find(rows,"Gnomeregan"))
local open, completed
local selected
ForeverDungeonJournalFrame=CreateFrame("Frame")
ForeverDungeonJournal_NS={DB={["Hall of Thanes"]={icon="Journal icon",quests={
 {id=96395,name="An Ancient Grudge",requires=10,rewardItems={{279899,"Catacomb Cloak"}}},
 {id=96403,name="Important Heirlooms",requires=10},
}},["Scarlet Monastery: Armory"]={},["Scarlet Monastery: Cathedral"]={}},
 DUNGEON_HOME_ART={["Hall of Thanes"]="Hall art",["Scarlet Monastery: Armory"]="Armory art",["Scarlet Monastery: Cathedral"]="Cathedral art"},
 DUNGEON_HOME_TEXCOORD={["Hall of Thanes"]={0,1,.1,.9}},
 GetSelectedDungeon=function()return selected end,
 QuestChainUnlocked=function(quest)return quest.id==96403 and not completed end,
 OpenBossPage=function(name,index)selected=name;open=name..":"..index end,
 OpenQuestPage=function(name,id)selected=name;open=name..":"..id end}
C_QuestLog={GetLogIndexForQuestID=function(id)return id==96395 and 1 or nil end,
 IsQuestFlaggedCompleted=function()return completed==true end,IsComplete=function()return false end}
assert(not find(advisor:GetActions(60),"Hall of Thanes"),"An active quest cannot bypass the recommended maximum")
ForeverDungeonJournal_NS.DB["Krol'dok Stronghold"]={quests=ForeverDungeonJournal_NS.DB["Hall of Thanes"].quests}
assert(find(advisor:GetActions(45),"Krol'dok Stronghold"))
assert(not find(advisor:GetActions(60),"Krol'dok Stronghold"))
local hall=find(advisor:GetActions(20),"Hall of Thanes")
assert(hall and hall.hasActiveQuests==true and hall.questCount==2 and hall[2]:find("Catacomb Cloak",1,true))
assert(hall[2]:find("Quest prerequisites met",1,true))
assert(hall.destination.dungeon=="hall-of-thanes" and hall.art=="Hall art")
local mid=advisor:GetActions(37)
assert(not find(mid,"Hall of Thanes") and find(mid,"Gnomeregan") and find(mid,"Scarlet Monastery: Armory"))
assert(find(mid,"Scarlet Monastery: Armory")[2]:find("No active quests",1,true))
assert(not find(mid,"Scarlet Monastery: Cathedral"))
C_AddOns={IsAddOnLoaded=function(name)return name=="SimGearForever" end}
assert(find(advisor:GetActions(37),"Gnomeregan").gearStatus:find("does not share dungeon results",1,true))
C_AddOns.GetAddOnInfo=function()return "SimGearForever" end
C_AddOns.IsAddOnLoaded=function()return false end
assert(find(advisor:GetActions(37),"Gnomeregan").gearStatus:find("enable SimGearForever",1,true))
C_AddOns.IsAddOnLoaded=function()return true end
local evaluation={state="pending"}
SimGearForeverAPI={dungeonEvaluationVersion=1,GetDungeonEvaluation=function(dungeon)
 if dungeon.journalName=="Scarlet Monastery: Armory" then
  assert(dungeon.name:find("Arm",1,true) and dungeon.key)
  return evaluation
 end
 return {state="unavailable",reason="No verified dungeon match"}
end}
local function armoryGear() return find(advisor:GetActions(37),"Scarlet Monastery: Armory") end
assert(armoryGear().gearStatus=="Evaluating equipment" and armoryGear().hasActiveQuests==false)
evaluation={state="ready",count=2,items={{name="Boss drop"},{name="Quest reward"}}}
local upgrades=armoryGear()
assert(upgrades.gearStatus=="Gear worth checking out" and upgrades.gearCount==2 and #upgrades.gearItems==2)
evaluation={state="ready",count=0}
assert(armoryGear().gearStatus=="No equipment upgrades found")
evaluation={state="ready"}
assert(armoryGear().gearStatus:find("no usable result",1,true) and not armoryGear().gearCount)
assert(find(advisor:GetActions(37),"Gnomeregan").gearReason=="No verified dungeon match")
SimGearForeverAPI=nil
assert(advisor:OpenDungeon(hall.destination)==ForeverDungeonJournalFrame)
assert(open=="Hall of Thanes:1")
advisor:OpenDungeon({journalName=hall.destination.journalName,quest=hall.quest})
assert(open=="Hall of Thanes:96395")
assert(not advisor:OpenDungeon({journalName="Missing dungeon"}))
local _,armory=fc:GetJournalDungeonEntry({name="Scarlet Monastery: Armoury",aliases={"Scarlet Monastery: Armory"}})
local _,cathedral=fc:GetJournalDungeonEntry({name="Scarlet Monastery: Cathedral"})
assert(armory=="Armory art" and cathedral=="Cathedral art")
local texture={
 SetSize=function(self,w,h)self.width,self.height=w,h end,
 SetTexture=function(self,art)self.art=art end,
 SetTexCoord=function(self,...)self.coords={...} end,
}
fc:SetJournalArtwork(texture,hall.art,hall.artCoords,94,52)
assert(texture.width==94 and math.abs(texture.height-37.6)<.01 and texture.coords[3]==.1)
fc:SetJournalArtwork(texture,nil,nil,94,52)
assert(texture.width==52 and texture.height==52 and texture.coords[3]==0)
completed=true
assert(not find(advisor:GetActions(60),"Hall of Thanes"))
local questless=find(advisor:GetActions(20),"Hall of Thanes")
assert(questless.questCount==0 and questless.hasActiveQuests==false)
assert(not find(rows,"Enchant your chest"))
assert(not find(rows,"Stock up on healing potions"))
local enchant = 0
GetInventoryItemLink=function(_,slot)
 if slot==5 then return "|Hitem:123:"..enchant..":0|h[Chest]|h" end
 if slot==17 then return "|Hitem:456:0:0|h[Held Item]|h" end
end
C_Item={GetItemInfo=function(item)
 if type(item)=="number" then return "Potion",nil,nil,nil,10 end
 if item:find("123",1,true) then return "Chestplate",item,2,20,10,nil,nil,nil,"INVTYPE_CHEST",12345 end
 return "Held Item",item,2,20,10,nil,nil,nil,"INVTYPE_HOLDABLE",45678
end,GetItemCount=function()return 0 end}
rows=advisor:GetActions(20)
assert(find(rows,"Chest / Chestplate").destination.simGear=="enchants")
assert(not find(rows,"Off Hand / Held Item"))
enchant=123
assert(not find(advisor:GetActions(20),"Chest / Chestplate"))
assert(find(advisor:GetActions(60),"Off Hand / Held Item"))
assert(find(rows,"Stock up on healing potions").destination.professionView=="preparation")
fc.ForeverSpellCatalog={classes={MAGE={spells={Fireball={ids={133}}}}}}
GetNumTrainerServices=function()return 2 end
GetTrainerServiceInfo=function(index)return "Fireball",index==1 and "available" or "used",nil,nil,"Rank 2" end
assert(#advisor:TrainingActions("MAGE")==0)
advisor.trainerOpen=true
local training=advisor:TrainingActions("MAGE")
assert(#training==1 and training[1][2]=="Fireball (Rank 2)" and training[1].destination.spell=="Fireball")
GetProfessions=function()return 1,nil,2 end
GetProfessionInfo=function(index)
 if index==1 then return "Tailoring",nil,50,75,nil,nil,197 end
 return "Cooking",nil,150,150,nil,nil,185
end
local rank,cap=fc.CraftedItems:GetProfessionRank(197,3908)
assert(rank==50 and cap==75)
fc.ProfessionSkills={Tailoring={197,3908}}
fc.SecondaryProfessionSkills={Cooking={185,2550}}
local progress=fc.ProfessionProgress
local cloth={name="Linen Cloth",amount=2}
local bolts={name="Bolt of Linen Cloth",amount=1}
local belt={name="Linen Belt",color="optimal",reagents={[1]=cloth,[2]=bolts}}
local book={line="Tailoring",recipes={belt},producers={[2]={yield=1,reagents={[1]=cloth}}}}
local list=progress:ShoppingList(book,belt,2,function(id)return id==1 and 5 or 1 end)
assert(#list==1 and list[1].name=="Linen Cloth" and list[1].amount==1)
progress.book=book
C_Item.GetItemCount=function(id)return id==1 and 5 or id==2 and 1 or 10 end
local plan=progress:ForProfession({name="Tailoring",rank=50,cap=75})
assert(plan.ready and plan.capacity==1 and plan.recipe.name=="Linen Belt")
local professions={{name="Tailoring",rank=50,cap=75},{name="Cooking",rank=150,cap=150,secondary=true},
 {name="Fishing",rank=100,cap=150,secondary=true},{name="First Aid",rank=300,cap=300,secondary=true}}
local two=advisor:GetProfessionActions(20,nil,professions)
assert(find(two,"Tailoring").priority==2)
assert(find(two,"Cooking")[2]:find("Trainer required",1,true))
assert(find(two,"Fishing") and find(two,"First Aid"))
assert(not find(advisor:GetActions(20,nil,professions),"Tailoring"))
local originalGUID=UnitGUID
UnitGUID=function() return "Character A" end
for _,row in ipairs(two) do advisor:HideRecommendation(row) end
local hall=assert(find(advisor:GetActions(20),"Hall of Thanes"))
advisor:HideRecommendation(hall)
assert(advisor:HiddenRecommendations()[hall.id].title=="Hall of Thanes")
local enchantment=assert(find(rows,"Chest / Chestplate"))
local potion=assert(find(rows,"Stock up on healing potions"))
advisor:HideRecommendation(enchantment)
advisor:HideRecommendation(potion)
advisor:HideRecommendation(training[1])
assert(advisor:HiddenRecommendations()[enchantment.id].group=="Gear")
assert(advisor:HiddenRecommendations()[potion.id].icon==potion[5])
assert(advisor:HiddenRecommendations()[training[1].id].name=="Fireball (Rank 2)")
local itemCount=C_Item.GetItemCount
C_Item.GetItemCount=function() return 0 end
assert(find(advisor:GetActions(60),"Stock up on healing potions").id==potion.id)
C_Item.GetItemCount=itemCount
for _,row in ipairs({enchantment,potion,training[1]}) do
 advisor:RestoreRecommendation(row.id)
 assert(not advisor:HiddenRecommendations()[row.id])
end
professions[3].rank=125
local fish=assert(find(advisor:GetProfessionActions(20,nil,professions),"Fishing"))
assert(advisor:HiddenRecommendations()[fish.id].title=="Fishing")
UnitGUID=function() return "Character B" end
assert(not advisor:HiddenRecommendations())
advisor:HideRecommendation(fish)
UnitGUID=function() return "Character A" end
advisor:RestoreRecommendation(fish.id)
assert(not advisor:HiddenRecommendations()[fish.id] and advisor:HiddenRecommendations()[hall.id])
advisor:RestoreRecommendation()
assert(not next(advisor:HiddenRecommendations()))
UnitGUID=function() return "Character B" end
assert(advisor:HiddenRecommendations()[fish.id])
UnitGUID=originalGUID
assert(progress:ForProfession({name="Tailoring",rank=300,cap=300}).status=="Maximum skill reached")
progress.book=nil
local before=progress:ForProfession({name="Tailoring",rank=50,cap=75})
assert(before.recipe.name=="Linen Belt" and before.capacity==10 and not before.ready)
local armorKit={name="Light Armor Kit",color="medium",output=2304,reagents={[2318]={name="Light Leather",amount=1}}}
fc.ProfessionSkills.Leatherworking={165,2108}
progress.book={line="Leatherworking",rank=35,recipes={armorKit},producers={}}
local alternate=progress:ForProfession({name="Leatherworking",rank=35,cap=75})
assert(alternate.recipe.name=="Light Armor Kit" and alternate.substituted and alternate.ready)
C_Item.GetItemCount=function()return 0 end
local blocked=progress:ForProfession({name="Leatherworking",rank=35,cap=75})
assert(blocked.recipe.name=="Cured Light Hide" and not blocked.ready and blocked.status=="Missing materials")
`);
run(fs.readFileSync('addons/ForeverCoaching/Core/CharacterAdvisor.lua', 'utf8'));
run(`
local originalGUID=UnitGUID
UnitGUID=function() return "Character B" end
assert(ForeverCoaching.CharacterAdvisor:HiddenRecommendations()["profession:Fishing"].title=="Fishing",
    "A new advisor instance reads hidden cards from the character's SavedVariables")
UnitGUID=function() return "Character A" end
assert(not next(ForeverCoaching.CharacterAdvisor:HiddenRecommendations()))
UnitGUID=originalGUID
`);
run(`
local advisor=ForeverCoaching.CharacterAdvisor
local originalGUID=UnitGUID
UnitGUID=function() return "Roadmap Player" end
local function find(id, actions)
 for _, row in ipairs(actions) do if row.id==id then return row end end
end
local stage, rows=advisor:BuildRoadmap(5,{class="MAGE"},{needsBuild=true})
assert(stage=="roadmap.stage.early" and rows[1].id=="talent:leveling-route")
advisor.trainerOpen=true
local _, training=advisor:BuildRoadmap(20,{class="MAGE"})
assert(training[1].id=="training:MAGE:Fireball:2" and training[1].roadmapValues.ability=="Fireball (Rank 2)")
advisor.trainerOpen=false
local _, away=advisor:BuildRoadmap(20,{class="MAGE"})
assert(not find("training:MAGE:Fireball:2",away),"Trainer-only advice is suppressed when availability is unknown")
stage=advisor:BuildRoadmap(35,{class="MAGE"})
assert(stage=="roadmap.stage.middle")
stage=advisor:BuildRoadmap(50,{class="MAGE"})
assert(stage=="roadmap.stage.pre_raid")
UnitFactionGroup=function() return "Horde" end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
C_Item.GetItemCount=function() return 0 end
local _, low=advisor:BuildRoadmap(54,{class="MAGE"})
assert(not find("raid:onyxia-attunement",low))
local _, prep=advisor:BuildRoadmap(55,{class="MAGE"})
assert(find("raid:onyxia-attunement",prep).detailValues.level==55)
UnitFactionGroup=function()return "Alliance" end
local _, alliance=advisor:BuildRoadmap(48,{class="MAGE"})
assert(find("raid:onyxia-attunement",alliance).detailValues.level==48)

local lockoutNames={"Barrow Deeps","Hyjal Summit"}
GetNumSavedInstances=function() return #lockoutNames end
GetSavedInstanceInfo=function(i)
 return lockoutNames[i],123,1000,1,true,false,nil,true,10,nil,8,i==1 and 8 or 2
end
stage, rows=advisor:BuildRoadmap(60,{class="MAGE"},{bestGear=true})
assert(stage=="roadmap.stage.endgame" and #rows<=4)
assert(not find("raid:prepare:barrow-deeps",rows) and not find("equipment:preraid",rows))
local raid=assert(find("raid:prepare:hyjal-summit",rows))
assert(raid.detailValues.defeated==2 and raid.destination.raid=="raid:hyjal-summit")
local hidden=assert(find("raid:onyxia-attunement",rows))
advisor:HideRecommendation(hidden)
local _, hiddenRows=advisor:BuildRoadmap(60,{class="MAGE"},{bestGear=true})
assert(not find(hidden.id,hiddenRows))
advisor:RestoreRecommendation(hidden.id)
C_Item.GetItemCount=function(id) return id==16309 and 1 or 0 end
local _, keyedRows=advisor:BuildRoadmap(60,{class="MAGE"},{bestGear=true})
assert(not find(hidden.id,keyedRows),"Carrying the amulet completes the access objective")
advisor:HideRecommendation(raid)
local _, alternate=advisor:BuildRoadmap(60,{class="MAGE"},{bestGear=true})
assert(find("raid:prepare:onyxias-lair",alternate),"Hiding one raid leaves other raids eligible")

local progress=ForeverCoaching.ProfessionProgress
local originalRecipes=progress.RareRecipes
progress.RareRecipes=function()return {{recipe={pattern=20253},known=false}} end
C_Reputation={GetFactionDataByID=function(id) assert(id==576); return {reaction=4} end}
local _, reputation=advisor:BuildRoadmap(60,{class="DRUID"},{bestGear=true,professions={{name="Leatherworking",rank=250}}})
assert(find("reputation:576:20253",reputation))
C_Reputation.GetFactionDataByID=function()return {reaction=5} end
local _, friendly=advisor:BuildRoadmap(60,{class="DRUID"},{bestGear=true,professions={{name="Leatherworking",rank=250}}})
assert(not find("reputation:576:20253",friendly),"An earned reputation threshold is not recommended again")
progress.RareRecipes=originalRecipes
UnitGUID=originalGUID
`);
run(progressionCatalog);
run(`
local advisor=ForeverCoaching.CharacterAdvisor
UnitGUID=function() return "Catalog Player" end
C_Reputation=nil
local done={}
C_QuestLog={IsQuestFlaggedCompleted=function(id)return done[id]==true end,
 GetQuestsOnMap=function(id)return id==1413 and {{questID=200}} or {} end,
 GetLogIndexForQuestID=function(id)return id==200 and 1 end,
 GetTitleForQuestID=function(id)return id==200 and "Local task" end}
C_Item.GetItemCount=function() return 0 end
UnitFactionGroup=function()return "Horde" end
C_Map={GetBestMapForUnit=function()return 1413 end}
local function lookup(level,class,id)
 local _,rows=advisor:BuildRoadmap(level,{class=class})
 for _,row in ipairs(rows) do if row.id==id then return row end end
end
assert(lookup(20,"ROGUE","zone:1413").roadmapValues.quest=="Local task")
assert(not lookup(60,"ROGUE","zone:1413"))
assert(lookup(30,"WARRIOR","chain:warrior-stance").roadmapValues.quest=="The Islander")
done[1718]=true
assert(lookup(30,"WARRIOR","chain:warrior-stance").roadmapValues.quest=="The Affray")
done[1719]=true
assert(not lookup(30,"WARRIOR","chain:warrior-stance"))
assert(lookup(32,"MAGE","chain:dalaran-key").roadmapValues.quest=="Prison Break In")
done[544]=true
assert(lookup(32,"MAGE","chain:dalaran-key").roadmapValues.quest=="Key to the City")
UnitFactionGroup=function() return "Alliance" end
assert(lookup(32,"MAGE","chain:dalaran-key").roadmapValues.quest=="An Alarming Request")
assert(not lookup(35,"MAGE","chain:dalaran-key"))
C_Item.GetItemInfo=function()return "Cape","cape",3,24,16,nil,nil,nil,"INVTYPE_CLOAK" end
C_Item.GetItemStats=function(link)return {ITEM_MOD_AGILITY_SHORT=link=="cape" and 6 or 2} end
GetInventoryItemLink=function(_,slot)if slot==15 then return "old" end end
GetInventoryItemID=function(_,slot)if slot==15 then return 123 end end
local function findCape()
 for _,row in ipairs(advisor:GetActions(20,{class="ROGUE"})) do
  if row.id=="dungeon:deadmines" then return row.potentialItem end
 end
end
assert(findCape() and findCape().id==5193)
C_Item.GetItemStats=function(link)return {ITEM_MOD_AGILITY_SHORT=link=="cape" and 6 or 9} end
assert(not findCape(),"Skip an inferior item")
`);
run(fs.readFileSync('addons/ForeverCoaching/Core/ProgressionSystems.lua','utf8'));
run(`
local advisor=ForeverCoaching.CharacterAdvisor
UnitGUID=function() return "PvP Player" end
assert(advisor:GetProgressionFocus()=="balanced")
advisor:SetProgressionFocus("pvp")
advisor:SetProgressionFocus("unknown")
assert(advisor:GetProgressionFocus()=="pvp")
UnitGUID=function() return "Other Character" end
assert(advisor:GetProgressionFocus()=="balanced")
UnitGUID=function() return "PvP Player" end
UnitFactionGroup=function() return "Alliance" end
C_QuestLog.GetLogIndexForQuestID=function()end
local function lookup(level,id)
 local _,rows=advisor:BuildRoadmap(level,{class="MAGE"})
 for _,row in ipairs(rows) do if row.id==id then return row end end
end
assert(not lookup(9,"pvp:queue"))
assert(lookup(10,"pvp:queue").roadmapValues.maps=="Warsong Gulch")
assert(lookup(30,"pvp:queue").roadmapValues.maps:find("Darkspear Islands",1,true))
assert(not lookup(50,"pvp:queue").roadmapValues.maps:find("Alterac Valley",1,true))
assert(lookup(51,"pvp:queue").roadmapValues.maps:find("Alterac Valley",1,true))
C_QuestLog.GetLogIndexForQuestID=function(id)if id==96913 then return 3 end end
C_QuestLog.IsComplete=function()return true end
local quest=lookup(60,"pvp:quest:96913")
assert(quest and quest.roadmapBody=="roadmap.pvp.quest.turnin")
advisor:HideRecommendation(quest)
assert(not lookup(60,"pvp:quest:96913"))
advisor:RestoreRecommendation(quest.id)
assert(lookup(60,"pvp:quest:96913"))
C_QuestLog.IsQuestFlaggedCompleted=function(id)return id==96913 end
assert(not lookup(60,"pvp:quest:96913"))
C_CurrencyInfo={GetCurrencyInfo=function(id)assert(id==1792);return {quantity=5250,maxQuantity=25000} end}
C_MajorFactions={GetMajorFactionData=function(id)assert(id==2800);return {renownLevel=2,renownReputationEarned=10,renownLevelThreshold=900} end}
GetMoney=function()return 15000 end
C_Item.GetItemCount=function()return 0 end
GetInventoryItemID=function(_,slot)if slot==13 then return 123 end end
assert(lookup(60,"pvp:insignia"))
GetInventoryItemID=function()return 123 end
assert(not lookup(60,"pvp:insignia"))
assert(lookup(60,"pvp:queue").roadmapValues.rank==2)
`);
run(`
local advisor=ForeverCoaching.CharacterAdvisor
UnitGUID=function() return "Level 60 Enhancement" end
UnitFactionGroup=function() return "Horde" end
local now, reset=120000,120120
GetServerTime=function() return now end
C_DateAndTime={GetSecondsUntilDailyReset=function()return reset-now end}
C_CurrencyInfo.GetCurrencyInfo=function(id)return {quantity=id==3469 and 35 or 0} end
C_Reputation={GetFactionDataByID=function(id)
 if id==2798 then return {reaction=5,currentStanding=48000,currentReactionThreshold=45000,nextReactionThreshold=51000} end
end}
C_QuestLog={IsQuestFlaggedCompleted=function()return false end,IsComplete=function(id)return id==96075 end,
 GetLogIndexForQuestID=function(id)if id==96075 then return 1 end end}
C_Item.GetItemCount=function() return 0 end
GetInventoryItemID=function(_,slot)if slot==11 or slot==13 then return 123 end end
GetInventoryItemLink=function(_,slot)
 if slot==1 then return "|Hitem:101:0:0:|h[Test helm]|h" end
 if slot==7 then return "|Hitem:102:0:0:|h[Test legs]|h" end
end
C_Item.GetItemInfo=function(link)
 return "Test gear",link,3,60,55,nil,nil,nil,link:find(":101:",1,true) and "INVTYPE_HEAD" or "INVTYPE_LEGS"
end
local function lookup()
 local _,rows=advisor:BuildRoadmap(60,{class="SHAMAN",tree=2},{full=true,completedDungeons={scholomance=true}})
 local byID={}
 for _,row in ipairs(rows) do byID[row.id]=row end
 return byID,rows[1]
end
local rows=lookup()
assert(rows["daily-reals:scholomance"].dailyReward and not rows["daily-reals:scholomance"].dailyChecked)
assert(rows["enchant:1:101"].roadmapValues.enchant=="Arcanum of Rapidity")
assert(rows["enchant:7:102"])
assert(rows["gear:maelstrom"].roadmapValues.balance==35)
assert(rows["reputation:darkspear-signet"].roadmapValues.remaining==3000)
assert(rows["weekly:96075"].roadmapBody=="roadmap.reals.weekly.turnin")
C_QuestLog.IsComplete=function()return false end
C_QuestLog.GetQuestObjectives=function() return {{finished=true},{finished=false},{finished=true}} end
rows=lookup()
assert(rows["daily-reals:lower-blackrock-spire"].roadmapValues.boss=="Overlord Wyrmthalak")
assert(not rows["daily-reals:upper-blackrock-spire"].roadmapValues.boss)
local dailyID="daily-reals:lower-blackrock-spire"
advisor:HideRecommendation(rows[dailyID])
rows=lookup()
assert(not rows[dailyID] and rows["dungeon:lower-blackrock-spire"].roadmapLane=="weekly",
 "Hiding the daily card must preserve a separate weekly objective")
advisor:RestoreRecommendation(dailyID)
advisor:ToggleDailyReward(dailyID)
rows=lookup()
local weeklyDungeon=rows["dungeon:lower-blackrock-spire"]
assert(rows["daily-reals:lower-blackrock-spire"].dailyChecked)
assert(weeklyDungeon and weeklyDungeon.roadmapLane=="weekly" and weeklyDungeon.hint:find("Overlord Wyrmthalak",1,true),
 "Claiming daily Reals must keep the unfinished weekly boss document actionable")
advisor:ToggleRoadmapPin("enchant:7:102")
local _,first=lookup()
assert(first.id=="enchant:7:102")
advisor:ToggleDailyReward("daily-reals:scholomance")
rows=lookup()
assert(rows["daily-reals:scholomance"].dailyChecked)
now,reset=120121,206520
rows=lookup()
assert(not rows["daily-reals:scholomance"].dailyChecked)
assert(rows[dailyID].roadmapValues.boss=="Overlord Wyrmthalak")
local duplicate=rows["dungeon:lower-blackrock-spire"]
assert(not duplicate or duplicate.roadmapLane~="weekly","After reset only one card should carry the weekly objective")
C_CurrencyInfo.GetCurrencyInfo=function()return {quantity=50} end
rows=lookup()
assert(not rows["daily-reals:scholomance"])
assert(rows["gear:maelstrom"].roadmapBody=="roadmap.goal.buy")
assert(rows["dungeon:lower-blackrock-spire"].roadmapLane=="weekly",
 "The boss document remains actionable after the currency target is affordable")
C_CurrencyInfo.GetCurrencyInfo=function()return {quantity=35,maxQuantity=35} end
assert(not lookup()["daily-reals:scholomance"],"A capped balance must not generate earning activities")
C_CurrencyInfo.GetCurrencyInfo=function()return nil end
rows=lookup()
assert(not rows["daily-reals:scholomance"] and rows["gear:maelstrom"].roadmapBody=="roadmap.reals.totem.body")
C_Item.GetItemCount=function(item) return item==272432 and 1 or 0 end
rows=lookup()
assert(not rows["gear:maelstrom"] and not rows["daily-reals:scholomance"])
local achievements=advisor:RoadmapHistory()
assert(#achievements==1 and achievements[1].today and not achievements[1].manual)
assert(achievements[1].label=="Totem of the Maelstrom")
lookup()
assert(#advisor:RoadmapHistory()==1)
C_QuestLog.GetLogIndexForQuestID=function(id)if id==4974 then return 1 end end
C_QuestLog.IsComplete=function(id)return id==4974 end
rows=lookup()
assert(rows["raid:onyxia-attunement"][1]=="For The Horde!")
assert(rows["raid:onyxia-attunement"][2]=="roadmap.onyxia.step.turnin")
assert(not rows["raid:prepare:hyjal-summit"])
C_QuestLog.GetLogIndexForQuestID=function()end
C_Item.GetItemCount=function(item)return item==272432 and 1 or 0 end
local originalInfo=C_Item.GetItemInfo
C_Item.GetItemInfo=function(item)
 if item==22321 then return "Heart of Wyrmthalak","item:22321",3,61,56,nil,nil,nil,"INVTYPE_TRINKET" end
 if type(item)=="string" then return originalInfo(item) end
end
rows=lookup()
assert(rows["dungeon:lower-blackrock-spire"].potentialItem.id==22321)
C_Item.GetItemCount=function(item)return (item==272432 or item==22321) and 1 or 0 end
assert(not lookup()["dungeon:lower-blackrock-spire"],"An owned trinket must retire an otherwise empty activity")
C_Reputation.GetFactionDataByID=function(id)if id==729 then return {reaction=8} end end
GetMoney=function()return 10000 end
assert(lookup()["reputation:item:19325"].roadmapBody=="roadmap.av.save")
GetMoney=function()return 2000000 end
assert(lookup()["reputation:item:19325"].roadmapBody=="roadmap.av.buy")
GetInventoryItemID=function(_,slot)if slot==11 then return 123 end end
C_Item.GetItemCount=function()return 0 end
C_CurrencyInfo.GetCurrencyInfo=function()return {quantity=54,maxQuantity=165} end
rows=lookup()
assert(rows["gear:maelstrom"].roadmapBody=="roadmap.reals.purchase")
assert(rows["gear:adaptive-assistant"].roadmapValues.total==175)
assert(rows["daily-reals:scholomance"].roadmapValues.remaining==121)
assert(advisor:RealsFocus("both")=="both" and not lookup()["economy:undermine-crate"])
assert(advisor:RealsFocus("crates")=="crates")
rows=lookup()
assert(rows["economy:undermine-crate"].roadmapValues.available==54 and not rows["gear:maelstrom"])
assert(not rows["daily-reals:scholomance"])
C_CurrencyInfo.GetCurrencyInfo=function()return {quantity=4,maxQuantity=165} end
rows=lookup()
assert(rows["daily-reals:scholomance"].roadmapValues.remaining==1)
assert(advisor:RealsFocus()=="crates")
advisor:RealsFocus("both")
C_Item.GetItemCount=function(id)if id==272437 then return 1 end return 0 end
C_CurrencyInfo.GetCurrencyInfo=function()return {quantity=55,maxQuantity=165} end
rows=lookup()
assert(not rows["economy:undermine-crate"] and rows["equipment:reals-coverage"])
assert(not rows["gear:adaptive-assistant"])
UnitRace=function() return "Orc","Orc" end
IsPlayerSpell=function() return false end
GetMoney=function() return 1700000 end
advisor:ToggleRoadmapPin("riding:33391")
advisor:SetProgressionFocus("completionist")
local fishing,cosmetic
C_Reputation.GetFactionDataByID=function(id)if id==889 then return {reaction=5} end end
local _,roadmap=advisor:BuildRoadmap(60,{class="SHAMAN",tree=2},
 {full=true,professions={{name="Fishing",rank=300},{name="Skinning",rank=250}}})
for _,row in ipairs(roadmap) do
 if row.id=="gold:riding:tanaris-fishing" then fishing=row end
 if row.id=="reputation:889" then cosmetic=row end
end
assert(fishing and fishing.roadmapValues.remaining==830)
assert(cosmetic and cosmetic.optional and not cosmetic.roadmapPrimaryEligible)
C_CurrencyInfo.GetCurrencyInfo=function()return {quantity=58,maxQuantity=165} end
GetInventoryItemID=function(_,slot)return 1000+slot end
rows=lookup()
assert(rows["equipment:reals-coverage"] and not rows["economy:undermine-crate"])
assert(rows["gear:review:22321"].roadmapValues.worn:find("1013",1,true))
C_QuestLog.GetLogIndexForQuestID=function(id) if id==4974 then return 1 end end
C_QuestLog.IsComplete=function() return false end
rows=lookup()
assert(rows["dungeon:upper-blackrock-spire"].activityReasons[1].values.where:find("Thrall",1,true))
assert(not rows["raid:onyxia-attunement"],"An active dungeon step belongs on its wing's activity card")
C_QuestLog.IsComplete=function(id) return id==4974 end
rows=lookup()
assert(rows["raid:onyxia-attunement"][2]=="roadmap.onyxia.step.turnin")
assert(not rows["dungeon:upper-blackrock-spire"],"Ready to turn in no longer requires a dungeon run")
GetInventoryItemID=function() end
C_Reputation.GetFactionDataByID=function(id)
 if id==729 then return {reaction=7,currentStanding=31000,nextReactionThreshold=42000} end
end
rows=lookup()
assert(rows["reputation:item:19325"].activityReasons[1].values.item=="The Unstoppable Force")
assert(not rows["reputation:item:19323"])
C_Item.GetItemCount=function(id) return id==19325 and 1 or 0 end
rows=lookup()
assert(not rows["reputation:item:19325"] and rows["reputation:item:19323"])
`);
run(`
local state=ForeverCoaching.ProgressionState
local known,reads=nil,0
C_QuestLog={IsQuestFlaggedCompleted=function() reads=reads+1;return known end}
local function safe(api,...)
 if not api then return end
 local ok,a,b,c,d=pcall(api,...)
 if ok then return a,b,c,d end
end
for _, level in ipairs({1,10,25,40,50,60}) do
 local character=state.Capture(safe,level,{class="SHAMAN",tree=2})
 assert(character.level==level and character.account.legacy=="unknown")
 character.quest(123);character.quest(123)
end
assert(reads==6,"Quest evidence is read once per evaluation")
local before=state.Capture(safe,60)
assert(before.quest(123).state=="unknown")
known=true
local after=state.Capture(safe,60)
assert(before.quest(123).state=="unknown" and after.quest(123).state=="complete")
assert(state.Funding(nil,50,0,true)=="unknown")
assert(state.Funding({amount=50},50,nil,true)=="unknown")
assert(state.Funding({amount=50},50,0,false)=="not_applicable")
assert(state.Funding(nil,50,1,true)=="complete")
local owned, occupied = {}, {}
local sample={
 level=60,
 owned=function(id)return owned[id] end,
 slot=function(id)return occupied[id] end,
 currency=function()return {amount=80,cap=100} end,
}
local first={id=101,slots={13,14},currency=1,cost=50,group="first"}
local alternate={id=102,slots={13,14},currency=1,cost=60,group="first"}
local second={id=103,slots={11,12},currency=1,cost=50}
assert(state.EquipmentTarget(sample,first)=="ownership unavailable")
owned[101],owned[102],owned[103]=0,0,0
assert(state.EquipmentTarget(sample,first)=="slot unavailable")
occupied[13],occupied[11]={empty=true},{empty=true}
local budget=state.CurrencyBudget(sample,{first,first,alternate,second},1)
assert(budget.required==100 and budget.remaining==20)
assert(budget.entries[101].state=="purchase" and not budget.entries[102])
assert(budget.entries[103].state=="earn" and budget.entries[103].remaining==20)
occupied[13]={item=101}
assert(state.EquipmentTarget(sample,first)=="equipped")
occupied[13]={item=120}
assert(state.EquipmentTarget(sample,first)=="replacement comparison unavailable")
`);
