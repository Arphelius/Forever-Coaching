-- Run from the repository root with Lua 5.1+.
ForeverCoaching={}
UnitName=function() return 'Tester' end
local filters,click={},nil
ChatFrame_AddMessageEventFilter=function(channel,fn) filters[channel]=fn end
EventRegistry={RegisterCallback=function(_,event,fn)
 assert(event=='SetItemRef')
 click=fn
end}
SlashCmdList={}
dofile('addons/ForeverCoaching/Core/MyLogs.lua')
dofile('addons/ForeverCoaching/UI/MyLogs.lua')
local M=ForeverCoaching.MyLogs
local function share(name,n)
 local token=assert(M:FightLink({boss={name=name,spec='Shaman Enhancement',outcome='success',seconds=21}},n))
 local stop,msg,sender=filters.CHAT_MSG_PARTY(nil,nil,token,'Tester')
 assert(stop==false and sender=='Tester')
 assert(msg:find('|Haddon:ForeverCoaching:'..token..'|h',1,true))
 return msg,token
end
local msg,token=share("Antu'sul",2)
assert(msg:find("[FC · Antu'sul #2]",1,true),msg)
assert(share("Antu'sul",1)~=msg)
assert(share('Boss] [fake',3):find('[FC · Fight #3]',1,true))
assert(share(string.rep('A',49),4):find('[FC · Fight #4]',1,true))
assert(share('Boss',9999):find('[FC · Boss]',1,true))
assert(not M:FightLink({boss={name='|cAAAA'}}))
assert(select('#',filters.CHAT_MSG_GUILD(nil,nil,'FCF1:bad'))==1)
assert(select('#',filters.CHAT_MSG_RAID(nil,nil,'ordinary text'))==1)
local v={parent={IsVisible=function()return true end},refresh=function()end}
ForeverCoaching.myLogsView=v
click(nil,msg:match('|H(.-)|h'))
assert(v.shared[1]:find("Antu'sul",1,true) and v.shared[1]:find('Attempt 2',1,true))
v.shared=nil
SlashCmdList.FOREVERCOACHINGFIGHT(token)
assert(v.shared[1]==M:ReadFightLink(token)[1])
print('Fight chat passed')
