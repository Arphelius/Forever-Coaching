ForeverCoaching=ForeverCoaching or {}
local FC=ForeverCoaching
local unpack=unpack or table.unpack
local L={languages={{code='en',name='English'},{code='ro',name='Română'},{code='es',name='Español'},{code='fr',name='Français'},{code='de',name='Deutsch'},{code='pt',name='Português'},{code='it',name='Italiano'}},bindings=setmetatable({},{__mode='k'})}
FC.Localization=L
for _, language in ipairs({
 {code='zhcn',name='简体中文'},{code='ru',name='Русский'},{code='da',name='Dansk'},
 {code='nb',name='Norsk bokmål'},{code='sv',name='Svenska'},{code='ja',name='日本語'},{code='ar',name='العربية'},
}) do L.languages[#L.languages+1]=language end
local languageCodes={}
for _,language in ipairs(L.languages) do languageCodes[language.name]=language.code end
local clientLocales={enUS='en',enGB='en',itIT='it',esES='es',esMX='es',frFR='fr',deDE='de',ptBR='pt',ptPT='pt',
 zhCN='zhcn',ruRU='ru',roRO='ro',daDK='da',nbNO='nb',svSE='sv',jaJP='ja',arSA='ar'}
function L:GetClientLanguage()
 return GetLocale and clientLocales[GetLocale()]
end
function L:GetLanguage()
 local code=ForeverCoachingDB and ForeverCoachingDB.settings and ForeverCoachingDB.settings.language
 for _,language in ipairs(self.languages)do if language.code==code then return code end end
 return self:GetClientLanguage() or 'en'
end
local function boundary(text,start,finish)
 return (start==1 or not text:sub(start-1,start-1):match('[%w_]')) and (finish==#text or not text:sub(finish+1,finish+1):match('[%w_]'))
end
function L:GetProtectedNames()
 local names={['Forever Coaching']=true,['Forever Logs']=true,['MythicSim']=true,['Mobalytics']=true}
 for _,name in ipairs({'Druid','Hunter','Mage','Paladin','Priest','Rogue','Shaman','Warlock','Warrior','DRUID','HUNTER','MAGE','PALADIN','PRIEST','ROGUE','SHAMAN','WARLOCK','WARRIOR'})do names[name]=true end
 for _,class in pairs(FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes or {})do for name in pairs(class.spells)do names[name]=true end;for name in pairs(class.talents or {})do names[name]=true end end
 for _,trees in pairs(FC.TalentTrees or {})do for _,tree in ipairs(trees)do names[tree.name]=true;for _,node in ipairs(tree.nodes)do names[node.name]=true end end end
 for _,profiles in pairs(FC.SpecScenarioProfiles or {})do for _,profile in ipairs(profiles)do names[profile.name]=true end end
 for _,builds in pairs(ForeverCoachingDB and ForeverCoachingDB.customTalentBuilds or {})do for _,build in ipairs(builds)do if type(build.title)=='string' then names[build.title]=true end end end
 local result={};for name in pairs(names)do result[#result+1]=name end
 table.sort(result,function(a,b)return #a>#b end);return result
end
local function replaceLiteral(text,key,callback,eligible)
 local from,out=1,{}
 while true do
  local first,last=text:find(key,from,true)
  if not first then out[#out+1]=text:sub(from);break end
  out[#out+1]=text:sub(from,first-1)
  out[#out+1]=boundary(text,first,last) and (not eligible or eligible(text,first,last)) and callback(key) or key
  from=last+1
 end
 return table.concat(out)
end
local function labelBoundary(text,first,last)
 local before=text:sub(1,first-1):gsub('[ \t]+$','')
 local after=text:sub(last+1):gsub('^[ \t]+','')
 return (before=='' or before:match('[\n:/\002]$') or before:sub(-2)=='·')
    and (after=='' or after:match('^[\n:/%d\001]') or after:sub(1,2)=='·')
end
local partialLocales={zhcn=true,ru=true,da=true,nb=true,sv=true,ja=true,ar=true,it=true}
function L:Text(value,code)
 if type(value)~='string' or value=='' then return value end
 code=code or self:GetLanguage();if code=='en' then return value end
 self.cache=self.cache or {};self.cache[code]=self.cache[code] or {}
 if self.cache[code][value] then return self.cache[code][value] end
 local dictionary=FC.LocaleMessages and FC.LocaleMessages[code];if not dictionary then return value end
 if languageCodes[value] then return value end
 if not self.protected then self.protected=self:GetProtectedNames() end
 local function maskNames(input)
  for index,name in ipairs(self.protected)do if input:find(name,1,true)then input=replaceLiteral(input,name,function()return '\003'..index..'\004'end)end end
  return input
 end
 local tokens={};local function hold(text)tokens[#tokens+1]=text;return '\001'..#tokens..'\002' end
 local text=value:gsub('|H.-|h.-|h',hold):gsub('|T.-|t',hold):gsub('|A.-|a',hold)
  :gsub('https?://[^%s]+',hold):gsub('|c%x%x%x%x%x%x%x%x',hold):gsub('|r',hold)
 text=maskNames(text)
 self.keys=self.keys or {};local keys=self.keys[code]
 if not keys then keys={};for key,translation in pairs(dictionary)do local masked=maskNames(key);if not masked:match('^\003%d+\004$')then keys[#keys+1]={key=masked,target=translation}end end;table.sort(keys,function(a,b)return #a.key>#b.key end);self.keys[code]=keys end
 for _,entry in ipairs(keys)do
  if text:find(entry.key,1,true) then
   local standalone=partialLocales[code] and not entry.key:find('[.!?]$') and labelBoundary or nil
   text=replaceLiteral(text,entry.key,function()return hold(entry.target)end,standalone)
  end
 end
 local result=text:gsub('\001(%d+)\002',function(index)return tokens[tonumber(index)]end)
 result=result:gsub('\003(%d+)\004',function(index)return self.protected[tonumber(index)]end)
 self.cacheCount=(self.cacheCount or 0)+1;if self.cacheCount>2000 then self.cache={};self.cache[code]={};self.cacheCount=0 end
 self.cache[code][value]=result
 return result
end
function FC:Text(value)return L:Text(value)end

function L:Message(template,values,code)
 code=code or self:GetLanguage()
 local translated=code~='en' and FC.LocaleMessages and FC.LocaleMessages[code] and FC.LocaleMessages[code][template] or template
 return (translated:gsub('{([%a_][%w_]*)}',function(key)
  local value=values[key]
  return value==nil and '{'..key..'}' or tostring(value)
 end))
end

-- Display only. Gameplay lookups continue to use original IDs and keys.
function L:GameName(kind,id,canonical)
 if type(id)~='number' or self:GetLanguage()~=self:GetClientLanguage() then return canonical end
 local api=kind=='spell' and ((C_Spell and C_Spell.GetSpellName) or GetSpellInfo)
  or kind=='item' and ((C_Item and C_Item.GetItemNameByID) or GetItemInfo)
 if not api then return canonical end
 local ok,name=pcall(api,id)
 if ok and not (issecretvalue and issecretvalue(name)) and type(name)=='string' and name~='' then return name end
 return canonical
end

local measureArabic
local function displayArabic(text,font)
 local forms=FC.ArabicForms
 if not forms or not text:find('[\216-\219][\128-\191]') then return text end
 local function shapeLine(line)
  local chars={}
  for char in line:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
   if not char:match('^\217[\139-\159]$') then chars[#chars+1]=char end
  end
  local output={}
  local i=1
  while i<=#chars do
   local char=chars[i]
   local variants=forms[char]
   if variants then
    local previous, following=forms[chars[i-1]],forms[chars[i+1]]
    local joinsPrevious=previous and #previous>=12 and #variants>=6
    local joinsFollowing=following and #following>=6 and #variants>=12
    local form=joinsPrevious and (joinsFollowing and 4 or 2) or (joinsFollowing and 3 or 1)
    output[#output+1]=variants:sub(form*3-2,form*3)
   elseif char:match('[%w]') then
    local last=i
    while chars[last+1] and chars[last+1]:match('^[%w .:/%%_+%-]$') do last=last+1 end
    while last>i and not chars[last]:match('[%w%%]') do last=last-1 end
    output[#output+1]=table.concat(chars,'',i,last)
    i=last
   else
    output[#output+1]=char=='(' and ')' or char==')' and '(' or char
   end
   i=i+1
  end
  local reversed={}
  for i=#output,1,-1 do reversed[#reversed+1]=output[i] end
  return table.concat(reversed)
 end
 -- Keep WoW formatting delimiters in their original order.
 local function shapeBlock(block)
  return (block:gsub('[^\n]+',function(line)
   if not line:find('[\216-\219][\128-\191]') then return line end
   local path,size,flags
   if font and font.GetFont then path,size,flags=font:GetFont() end
   local width=font and font.GetWidth and font:GetWidth()
   if #line<125 or not width or width<160 or not path or text:find('|',1,true) then return shapeLine(line) end
   if not measureArabic then
    local probe=CreateFrame('Frame')
    probe:Hide()
    measureArabic=probe:CreateFontString()
   end
   if not measureArabic.GetUnboundedStringWidth or not measureArabic:SetFont(path,size,flags) then return shapeLine(line) end
   local lines,current={},nil
   for word in line:gmatch('%S+') do
    local candidate=current and current..' '..word or word
    measureArabic:SetText(shapeLine(candidate))
    if current and measureArabic:GetUnboundedStringWidth()>width then
     lines[#lines+1]=shapeLine(current)
     current=word
    else
     current=candidate
    end
   end
   if current then lines[#lines+1]=shapeLine(current) end
   return table.concat(lines,'\n')
  end))
 end
 local cursor,out=1,{}
 local tags={'|c%x%x%x%x%x%x%x%x','|r','|T.-|t','|A.-|a','|H.-|h.-|h'}
 while true do
  local first,last
  for _,pattern in ipairs(tags) do
   local start,finish=text:find(pattern,cursor)
   if start and (not first or start<first) then first,last=start,finish end
  end
  if not first then break end
  out[#out+1]=shapeBlock(text:sub(cursor,first-1))
  out[#out+1]=text:sub(first,last)
  cursor=last+1
 end
 out[#out+1]=shapeBlock(text:sub(cursor))
 return table.concat(out)
end

local fontFiles={zhcn='Chinese.ttf',ja='Japanese.ttf',ar='Arabic.ttf'}
local function setWidgetText(widget,record,value,code)
 local font=widget.GetFontString and widget:GetFontString() or widget
 if font and font.GetFont and font.SetFont then
  local path,size,flags=font:GetFont()
  if path and size then
   if path~=record.activeFont then record.originalFont=path end
   local locale=languageCodes[value] or code
   local file=locale~='en' and (fontFiles[locale] or 'Latin.ttf')
   local chosen=file and 'Interface\\AddOns\\ForeverCoaching\\Media\\Fonts\\'..file or record.originalFont
   if chosen and chosen~=path and font:SetFont(chosen,size,flags) then record.activeFont=chosen end
  end
 end
 local translated
 if record.formatArgs then
  local dictionary=FC.LocaleMessages and FC.LocaleMessages[code]
  local template=dictionary and dictionary[value]
  translated=template and string.format(template,unpack(record.formatArgs,1,record.formatArgs.n))
   or L:Text(string.format(value,unpack(record.formatArgs,1,record.formatArgs.n)),code)
 else
  translated=record.values and L:Message(value,record.values,code) or L:Text(value,code)
 end
 return record.set(widget,(code=='ar' or languageCodes[value]=='ar') and type(translated)=='string' and displayArabic(translated,font) or translated)
end
function L:Bind(widget)
 if not widget or self.bindings[widget] or type(widget.SetText)~='function' then return widget end
 -- Edit boxes hold user input, links, talent codes and exported JSON.
 if widget.IsObjectType and widget:IsObjectType('EditBox') then return widget end
 local original=widget.SetText;local record={set=original};self.bindings[widget]=record
 widget.SetText=function(target,value)record.source=value;record.values=nil;record.formatArgs=nil;return setWidgetText(target,record,value,L:GetLanguage())end
 widget.SetMessage=function(target,template,values)
  record.source=template;record.values=values;record.formatArgs=nil
  return setWidgetText(target,record,template,L:GetLanguage())
 end
 if widget.SetFormattedText then
  widget.SetFormattedText=function(target,format,...)
   record.source=format;record.values=nil;record.formatArgs={n=select('#',...),...}
   return setWidgetText(target,record,format,L:GetLanguage())
  end
 end
 return widget
end
function L:RefreshWidget(widget)
 local record=self.bindings[widget]
 if record and record.source~=nil then setWidgetText(widget,record,record.source,self:GetLanguage()) end
end
local rawCreateFrame=CreateFrame
function FC.CreateLocalizedFrame(...)
 local frame=rawCreateFrame(...);L:Bind(frame)
 local createFont=frame.CreateFontString
 if createFont then frame.CreateFontString=function(owner,...)return L:Bind(createFont(owner,...))end end
 if frame.TitleText then L:Bind(frame.TitleText)end
 return frame
end
function L:SetLanguage(code)
 local valid=false;for _,language in ipairs(self.languages)do if language.code==code then valid=true end end
 if not valid then return false end
 ForeverCoachingDB=ForeverCoachingDB or {};ForeverCoachingDB.settings=ForeverCoachingDB.settings or {};ForeverCoachingDB.settings.language=code
 self.protected=nil;self.keys=nil;self.cache=nil;self.cacheCount=0
 for widget,record in pairs(self.bindings)do if record.source~=nil then setWidgetText(widget,record,record.source,code)end end
 -- Re-translated labels change width; let open windows re-fit and re-lay out.
 for _,listener in ipairs(FC.languageListeners or {})do pcall(listener,code)end
 return true
end
function FC:OpenLanguageSettings()
 -- The dashboard's Language dropdown is the one place to choose; this window is only a fallback.
 if self.OpenLanguageMenu then return self:OpenLanguageMenu() end
 if self.languageSettings then self.languageSettings:Show();return end
 local frame=FC.CreateLocalizedFrame('Frame','ForeverCoachingLanguageSettings',UIParent,'BasicFrameTemplateWithInset')
 frame:SetSize(320,45+#L.languages*31);frame:SetPoint('CENTER');frame:SetFrameStrata('FULLSCREEN_DIALOG');frame.TitleText:SetText('Language')
 self.languageSettings=frame
 for index,language in ipairs(L.languages)do
  local button=FC.CreateLocalizedFrame('Button',nil,frame,'UIPanelButtonTemplate');button:SetSize(270,27);button:SetPoint('TOPLEFT',25,-35-(index-1)*31)
  -- Native language labels are deliberately independent of the chosen language.
  button:SetText(language.name);button:SetScript('OnClick',function()L:SetLanguage(language.code);frame:Hide()end)
 end
end
if not SlashCmdList then SlashCmdList = {} end;SLASH_FOREVERCOACHINGLANGUAGE1='/fclanguage'
SlashCmdList.FOREVERCOACHINGLANGUAGE=function(message)
 local code=(message or ''):lower():match('^%s*(%S*)')
 if code=='' then FC:OpenLanguageSettings()elseif not L:SetLanguage(code)then
  local codes={}
  for _,language in ipairs(L.languages)do codes[#codes+1]=language.code end
  print('/fclanguage '..table.concat(codes,' | '))
 end
end
local events=rawCreateFrame('Frame');events:RegisterEvent('ADDON_LOADED')
events:SetScript('OnEvent',function(_,_,addon)if addon=='ForeverCoaching' then L:SetLanguage(L:GetLanguage())end end)
