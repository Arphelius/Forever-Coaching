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
-- Opt-in, session-only audit. Keep production fallback and skip diagnostic work when off.
function L:AuditIssue(kind,key,code,context)
 local audit=self.audit
 if not audit then return end
 local origin=debugstack and debugstack(3,3,0) or ''
 local file,line
 for path,number in origin:gmatch('([%w_./\\-]+%.lua):(%d+)') do
  if not path:match('Localization%.lua$') then file,line=path,number;break end
 end
 context=context or self.auditContext or 'text lookup'
 local id=table.concat({kind,code,context,key,file or '',line or ''},'\t')
 local entry=audit.entries[id]
 if not entry then
  if audit.unique>=2000 then audit.dropped=audit.dropped+1;return end
  entry={kind=kind,key=key,locale=code,context=context,file=file,line=line,count=0}
  audit.entries[id]=entry;audit.unique=audit.unique+1
 end
 entry.count=entry.count+1
end
function L:SetAuditEnabled(enabled)
 self.audit=enabled and {entries={},fonts={},unique=0,dropped=0} or nil
end
function L:AuditTranslation(message,code,value)
 local english=FC.LocaleDefaults and FC.LocaleDefaults[message] or message
 if english==message and message:match('^[a-z_]+%.[%w_.]+$') and not value
  and not (FC.LocaleDefaults and FC.LocaleDefaults[message]) then
  self:AuditIssue('unregistered message ID',message,code)
 end
 if code~='en' and (not value or value=='' or value==english) then
  self:AuditIssue(not value and 'missing translation' or value=='' and 'empty translation' or 'identical to English',message,code)
 end
end
-- Legacy callers may supply exact English copy; explicit IDs use the same lookup.
function L:Text(message,code)
 if type(message)~='string' or message=='' or languageCodes[message] then return message end
 code=code or self:GetLanguage()
 local dictionary=FC.LocaleMessages and FC.LocaleMessages[code]
 local translated=dictionary and dictionary[message]
 if self.audit then self:AuditTranslation(message,code,translated) end
 return translated and translated~='' and translated or FC.LocaleDefaults and FC.LocaleDefaults[message] or message
end
function FC:Text(value)return L:Text(value)end

function L:Message(key,values,code)
 code=code or self:GetLanguage()
 local messages=FC.LocaleMessages and FC.LocaleMessages[code]
 local template=messages and messages[key]
 if self.audit then self:AuditTranslation(key,code,template) end
 if template=='' then template=nil end
 local argumentLanguage=template and code or 'en'
 local translated=template or self:Text(key,'en')
 return (translated:gsub('{([%a_][%w_]*)}',function(key)
  local value=values and values[key]
  if type(value)=='table' and value.message then value=self:Text(value.message,argumentLanguage) end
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

function L:SpellDescription(id)
 if type(id)~='number' or self:GetLanguage()~=self:GetClientLanguage() then return end
 local function read(api)
  if type(api)~='function' then return end
  local ok,value=pcall(api,id)
  if ok and not (issecretvalue and issecretvalue(value)) and type(value)=='string' and value:find('%S') then return value end
 end
 local modern=C_Spell and C_Spell.GetSpellDescription
 return read(modern) or (GetSpellDescription~=modern and read(GetSpellDescription) or nil)
end

function L:BeginBodyAudit(section)
 if self.bodyAudit then self.bodyAudit[section]={} end
end

function L:TraceBody(section,source,original,key,widget,translated)
 local rows=self.bodyAudit and self.bodyAudit[section]
 if not rows or not widget or not widget.GetText then return end
 local language=self:GetLanguage()
 local english=original or FC.LocaleDefaults and FC.LocaleDefaults[key] or ''
 local lookup=key or original
 local dictionary=FC.LocaleMessages and FC.LocaleMessages[language]
 local value=dictionary and lookup and dictionary[lookup]
 rows[#rows+1]={section=section,language=language,source=source,original=english,key=key,
  translated=translated or (lookup and self:Text(lookup)) or '',final=widget:GetText(),
  hasTranslation=type(value)=='string' and value~='' and value~=english}
end

local measureArabic
local function displayArabic(text,font)
 local forms=FC.ArabicForms
 if not forms or not text:find('[\216-\219][\128-\191]') then return text end
 local function shapeLine(line)
  local chars,marks={},{}
  for char in line:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
   if #chars>0 and (char:match('^\217[\139-\159]$') or char=='ٰ') then
    marks[#chars]=(marks[#chars] or '')..char
   else chars[#chars+1]=char end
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
    output[#output+1]=variants:sub(form*3-2,form*3)..(marks[i] or '')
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
local latinFont='Latin.ttf'
local latinTestPath
local fontsReady=false
local startupFontRejected
local function fontPath(file)
 return 'Interface\\AddOns\\ForeverCoaching\\Media\\Fonts\\'..file
end
local function localeFont(locale)
 if locale=='en' then return end
 if fontFiles[locale] then return fontPath(fontFiles[locale]) end
 return latinTestPath or fontPath(latinFont)
end
local function applyFont(font,record,locale)
 if not fontsReady or not font or not font.GetFont or not font.SetFont or record.settingFont then return end
 local path,size,flags=font:GetFont()
 if path and path~=record.activeFont then record.originalFont=path end
 local chosen=localeFont(locale) or record.originalFont or 'Fonts\\FRIZQT__.TTF'
 if chosen==path then return end
 record.settingFont=true
 local ok,accepted=pcall(font.SetFont,font,chosen,size and size>0 and size or 12,flags or '')
 local applied=font:GetFont()
 if ok and accepted~=false and applied and applied:lower():gsub('/','\\')==chosen:lower():gsub('/','\\') then
  record.activeFont=applied
 else
  if startupFontRejected~=nil then startupFontRejected=true end
  if L.audit then L:AuditIssue('font rejected',chosen,locale) end
  local fallback=record.originalFont or 'Fonts\\FRIZQT__.TTF'
  if applied~=fallback then pcall(font.SetFont,font,fallback,size and size>0 and size or 12,flags or '') end
 end
 record.settingFont=nil
end
local function setWidgetText(widget,record,value,code)
 local font=widget.GetFontString and widget:GetFontString() or widget
 local locale=record.nativeLocale or languageCodes[value] or code
 local previous=L.auditContext
 if L.audit then L.auditContext=record.context or (widget.GetName and widget:GetName()) or 'addon widget' end
 applyFont(font,record,locale)
 local translated
 if record.nativeLocale then
  translated=value
 elseif record.formatArgs then
  translated=string.format(L:Text(value,code),unpack(record.formatArgs,1,record.formatArgs.n))
 else
  translated=record.values and L:Message(value,record.values,code) or L:Text(value,code)
 end
 record.set(widget,fontsReady and locale=='ar' and type(translated)=='string' and displayArabic(translated,font) or translated)
 if widget.GetFontString then
  font=widget:GetFontString() or widget
  applyFont(font,record,locale)
 end
 if L.audit and font and font.GetFont and type(value)=='string' and value~='' then
  local path,size,flags=font:GetFont()
  if record.context then
   local probe=table.concat({locale,record.context,value},' | ')
   L.audit.fonts[probe]=table.concat({path or '(unassigned)',size or '?',flags or ''},' | ')
  end
  local expected=localeFont(locale)
  if expected and (not path or path:lower():gsub('/','\\')~=expected:lower():gsub('/','\\')) then
   L:AuditIssue('font mismatch',value,locale)
  end
 end
 L.auditContext=previous
end
function L:Bind(widget)
 if not widget or self.bindings[widget] or type(widget.SetText)~='function' then return widget end
 -- Edit boxes hold user input, links, talent codes and exported JSON.
 if widget.IsObjectType and widget:IsObjectType('EditBox') then return widget end
 local original=widget.SetText;local record={set=original};self.bindings[widget]=record
 if hooksecurefunc and widget.GetFont and widget.SetFont then
  local function restoreFont()
   if record.source~=nil then applyFont(widget,record,record.nativeLocale or languageCodes[record.source] or L:GetLanguage()) end
  end
  hooksecurefunc(widget,'SetFont',restoreFont)
  if widget.SetFontObject then hooksecurefunc(widget,'SetFontObject',restoreFont) end
 end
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
function L:SetNativeLabel(widget,language)
 self:Bind(widget)
 self.bindings[widget].nativeLocale=language.code
 widget:SetText(language.name)
end
function L:RefreshWidget(widget)
 local record=self.bindings[widget]
 if record and record.source~=nil then setWidgetText(widget,record,record.source,self:GetLanguage()) end
end
function L:SetAuditContext(widget,context)
 local record=self.bindings[widget]
 if record then record.context=context end
end
local rawCreateFrame=CreateFrame
local addonFrames=setmetatable({},{__mode='k'})
function FC.CreateLocalizedFrame(...)
 local frame=rawCreateFrame(...);L:Bind(frame)
 addonFrames[frame]=true
 if select(1,...)=='Button' and frame.HookScript then
  for _,event in ipairs({'OnEnter','OnLeave','OnShow','OnEnable','OnDisable'}) do
   -- Native button states can replace the managed FontString's FontObject.
   frame:HookScript(event,function(button) L:RefreshWidget(button) end)
  end
 end
 local createFont=frame.CreateFontString
 if createFont then frame.CreateFontString=function(owner,...)return L:Bind(createFont(owner,...))end end
 if frame.TitleText then L:Bind(frame.TitleText)end
 return frame
end
function L:AuditUnboundText()
 local code=self:GetLanguage()
 for frame in pairs(addonFrames) do
  if frame.GetRegions and frame.IsVisible and frame:IsVisible() then
   local managed=self.bindings[frame] and frame.GetFontString and frame:GetFontString()
   local context=frame.GetName and frame:GetName() or 'addon frame'
   for _,region in ipairs({frame:GetRegions()}) do
    if region~=managed and not self.bindings[region] and region.IsObjectType and region:IsObjectType('FontString')
     and region.IsVisible and region:IsVisible() then
     local value=region:GetText()
     if not (issecretvalue and issecretvalue(value)) and type(value)=='string' and value:match('%a%a') then
      self:AuditIssue('unbound font string',value,code,context)
     end
    end
   end
  end
 end
end
local function refreshLanguage(code)
 -- A refresh can rebuild the dashboard and bind new widgets. Snapshot the
 -- current bindings before repainting so those additions cannot change iteration.
 local widgets={}
 for widget in pairs(L.bindings)do widgets[#widgets+1]=widget end
 for _,widget in ipairs(widgets)do L:RefreshWidget(widget) end
 -- Re-translated labels change width; let open windows re-fit and re-lay out.
 for _,listener in ipairs(FC.languageListeners or {})do pcall(listener,code)end
end
function L:SetLanguage(code)
 local valid=false;for _,language in ipairs(self.languages)do if language.code==code then valid=true end end
 if not valid then return false end
 ForeverCoachingDB=ForeverCoachingDB or {};ForeverCoachingDB.settings=ForeverCoachingDB.settings or {};ForeverCoachingDB.settings.language=code
 refreshLanguage(code)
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
  local label=button:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
  label:SetPoint('CENTER')
  L:SetNativeLabel(label,language)
  button:SetScript('OnClick',function()L:SetLanguage(language.code);frame:Hide()end)
 end
end
if not SlashCmdList then SlashCmdList = {} end;SLASH_FOREVERCOACHINGLANGUAGE1='/fclanguage'
SLASH_FOREVERCOACHINGLOCALEAUDIT1='/fclocaleaudit'
SLASH_FOREVERCOACHINGBODYAUDIT1='/fcbodyaudit'
SlashCmdList.FOREVERCOACHINGBODYAUDIT=function(command)
 if command=='off' then L.bodyAudit=nil;return end
 if command=='on' then L.bodyAudit={};L:SetLanguage(L:GetLanguage());return end
 local sections=L.bodyAudit
 if not sections then print('/fcbodyaudit on | /fcbodyaudit | /fcbodyaudit off');return end
 for _,section in ipairs({'Learn','Professions'}) do
  for _,row in ipairs(sections[section] or {}) do
   print(('%s [%s] %s | key: %s | catalog: %s\nOriginal: %s\nLookup: %s\nFontString: %s'):format(
    row.section,row.language,row.source,row.key or '(English lookup)',row.hasTranslation and 'translated' or 'fallback',
    row.original,row.translated,row.final or ''))
  end
 end
end
local latinTestLabel
SlashCmdList.FOREVERCOACHINGLOCALEAUDIT=function(command)
 if command=='latin-game' or command=='latin-original' or command=='latin-reset' then
  local paths={['latin-game']='Fonts\\FRIZQT__.TTF',['latin-original']=fontPath(latinFont)}
  latinTestPath=paths[command]
  L:SetLanguage(L:GetLanguage())
  if not latinTestLabel then
   local parent=rawCreateFrame('Frame',nil,UIParent)
   parent:Hide()
   latinTestLabel=parent:CreateFontString()
  end
  local label=latinTestLabel
  local requested=localeFont('ro')
  local ok,result=pcall(label.SetFont,label,requested,12,'')
  local actual=label:GetFont()
  local width
  if actual then
   label:SetText('Română / Русский')
   width=label:GetStringWidth()
  end
  print('ForeverCoaching Latin font test', requested, 'SetFont', tostring(ok and result),
   'active', tostring(actual), 'width', tostring(width))
 elseif command=='on' then L:SetAuditEnabled(true);L:SetLanguage(L:GetLanguage())
 elseif command=='off' then L:SetAuditEnabled(false);if L.auditFrame then L.auditFrame:Hide() end
 elseif L.audit then
  L:AuditUnboundText()
  local rows={}
  for _,entry in pairs(L.audit.entries) do
   rows[#rows+1]=table.concat({entry.locale,entry.kind,entry.context,entry.file or '?',entry.line or '?',entry.count,entry.key},' | ')
  end
  for context,font in pairs(L.audit.fonts) do rows[#rows+1]='Font | '..context..' | '..font end
  table.sort(rows)
  local report=table.concat(rows,'\n')
  if not L.auditBox then
   local frame=rawCreateFrame('Frame',nil,UIParent,'BasicFrameTemplateWithInset')
   frame:SetSize(720,440);frame:SetPoint('CENTER');frame:SetFrameStrata('DIALOG')
   frame.TitleText:SetText('ForeverCoaching localization audit')
   local scroll=rawCreateFrame('ScrollFrame',nil,frame,'UIPanelScrollFrameTemplate')
   scroll:SetPoint('TOPLEFT',12,-35);scroll:SetPoint('BOTTOMRIGHT',-30,12)
   local box=rawCreateFrame('EditBox',nil,scroll)
   box:SetFontObject('ChatFontNormal');box:SetMultiLine(true);box:SetAutoFocus(false);box:SetWidth(662)
   box:SetScript('OnEscapePressed',function(self) self:ClearFocus();frame:Hide() end)
   scroll:SetScrollChild(box);L.auditBox,L.auditFrame=box,frame
  end
  L.auditBox:SetText('Unique entries: '..L.audit.unique..' | Dropped: '..L.audit.dropped..'\n'..report)
  L.auditFrame:Show();L.auditBox:SetFocus();L.auditBox:HighlightText()
 else print('/fclocaleaudit on | /fclocaleaudit | /fclocaleaudit off') end
end
SlashCmdList.FOREVERCOACHINGLANGUAGE=function(message)
 local code=(message or ''):lower():match('^%s*(%S*)')
 if code=='' then FC:OpenLanguageSettings()elseif not L:SetLanguage(code)then
  local codes={}
  for _,language in ipairs(L.languages)do codes[#codes+1]=language.code end
  print('/fclanguage '..table.concat(codes,' | '))
 end
end
local events=rawCreateFrame('Frame')
events:RegisterEvent('ADDON_LOADED')
events:RegisterEvent('PLAYER_LOGIN')
events:RegisterEvent('PLAYER_ENTERING_WORLD')
local loaded,scheduled
local function refreshStartupFonts()
 fontsReady=true
 startupFontRejected=false
 refreshLanguage(L:GetLanguage())
 local rejected=startupFontRejected
 startupFontRejected=nil
 return rejected
end
local function scheduleStartupRefresh()
 if scheduled then return end
 local function finish()
  scheduled=nil
  if refreshStartupFonts() and C_Timer and C_Timer.After then
   C_Timer.After(.25,refreshStartupFonts)
  end
 end
 if C_Timer and C_Timer.After then scheduled=true;C_Timer.After(0,finish) else finish() end
end
events:SetScript('OnEvent',function(self,event,addon)
 if event=='ADDON_LOADED' then
  if addon~='ForeverCoaching' then return end
  loaded=true
  self:UnregisterEvent('ADDON_LOADED')
  -- SavedVariables are available now. Restore text, but wait for login before
  -- applying bundled fonts to widgets created during file loading.
  refreshLanguage(L:GetLanguage())
  if IsLoggedIn and IsLoggedIn() then scheduleStartupRefresh() end
 elseif loaded then
  self:UnregisterEvent(event)
  if event=='PLAYER_ENTERING_WORLD' then self:UnregisterEvent('PLAYER_LOGIN') end
  scheduleStartupRefresh()
 end
end)
