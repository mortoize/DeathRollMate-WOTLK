-- Route only this addon's ElvUI pages through the optional owned adapter.
local function MortoizeSelectGroup(dialog, app, ...)
 local engine = ElvUI and ElvUI[1]
 if app == 'ElvUI' and engine and engine.Mortoize and type(engine.Mortoize.SelectOptionsPath) == 'function' and type(engine.MortoizeOpenOptions) == 'function' then
  return engine:MortoizeOpenOptions({...})
 end
 return dialog:SelectGroup(app, ...)
end
-- End owned options route adapter.
-- Addon-local localization; original WoW 3.3.5a / Lua 5.1. MIT.
-- No shared locale globals, network access, timers or SavedVariables ownership.
local L={catalogs={},englishIndex={},missing={},supported={
 enUS=true,deDE=true,frFR=true,esES=true,esMX=true,ruRU=true,koKR=true,zhCN=true,zhTW=true,huHU=true}}
L.order={"auto","enUS","deDE","frFR","esES","esMX","ruRU","koKR","zhCN","zhTW","huHU"}
local aliases={en="enUS",EN="enUS",enGB="enUS",hu="huHU",HU="huHU"}
local localeNames={
["enUS"]={["enUS"]="English",["huHU"]="Hungarian",["deDE"]="German",["frFR"]="French",["esES"]="Spanish (Spain)",["esMX"]="Spanish (Latin America)",["ruRU"]="Russian",["koKR"]="Korean",["zhCN"]="Chinese (Simplified)",["zhTW"]="Chinese (Traditional)"},
["huHU"]={["enUS"]="Angol",["huHU"]="Magyar",["deDE"]="Német",["frFR"]="Francia",["esES"]="Spanyol (Spanyolország)",["esMX"]="Spanyol (Latin-Amerika)",["ruRU"]="Orosz",["koKR"]="Koreai",["zhCN"]="Kínai (egyszerűsített)",["zhTW"]="Kínai (hagyományos)"},
["deDE"]={["enUS"]="Englisch",["huHU"]="Ungarisch",["deDE"]="Deutsch",["frFR"]="Französisch",["esES"]="Spanisch (Spanien)",["esMX"]="Spanisch (Lateinamerika)",["ruRU"]="Russisch",["koKR"]="Koreanisch",["zhCN"]="Chinesisch (vereinfacht)",["zhTW"]="Chinesisch (traditionell)"},
["frFR"]={["enUS"]="Anglais",["huHU"]="Hongrois",["deDE"]="Allemand",["frFR"]="Français",["esES"]="Espagnol (Espagne)",["esMX"]="Espagnol (Amérique latine)",["ruRU"]="Russe",["koKR"]="Coréen",["zhCN"]="Chinois (simplifié)",["zhTW"]="Chinois (traditionnel)"},
["esES"]={["enUS"]="Inglés",["huHU"]="Húngaro",["deDE"]="Alemán",["frFR"]="Francés",["esES"]="Español (España)",["esMX"]="Español (Latinoamérica)",["ruRU"]="Ruso",["koKR"]="Coreano",["zhCN"]="Chino (simplificado)",["zhTW"]="Chino (tradicional)"},
["esMX"]={["enUS"]="Inglés",["huHU"]="Húngaro",["deDE"]="Alemán",["frFR"]="Francés",["esES"]="Español (España)",["esMX"]="Español (Latinoamérica)",["ruRU"]="Ruso",["koKR"]="Coreano",["zhCN"]="Chino (simplificado)",["zhTW"]="Chino (tradicional)"},
["ruRU"]={["enUS"]="Английский",["huHU"]="Венгерский",["deDE"]="Немецкий",["frFR"]="Французский",["esES"]="Испанский (Испания)",["esMX"]="Испанский (Латинская Америка)",["ruRU"]="Русский",["koKR"]="Корейский",["zhCN"]="Китайский (упрощённый)",["zhTW"]="Китайский (традиционный)"},
["koKR"]={["enUS"]="영어",["huHU"]="헝가리어",["deDE"]="독일어",["frFR"]="프랑스어",["esES"]="스페인어 (스페인)",["esMX"]="스페인어 (라틴아메리카)",["ruRU"]="러시아어",["koKR"]="한국어",["zhCN"]="중국어 (간체)",["zhTW"]="중국어 (번체)"},
["zhCN"]={["enUS"]="英语",["huHU"]="匈牙利语",["deDE"]="德语",["frFR"]="法语",["esES"]="西班牙语 (西班牙)",["esMX"]="西班牙语 (拉丁美洲)",["ruRU"]="俄语",["koKR"]="韩语",["zhCN"]="简体中文",["zhTW"]="繁体中文"},
["zhTW"]={["enUS"]="英文",["huHU"]="匈牙利文",["deDE"]="德文",["frFR"]="法文",["esES"]="西班牙文 (西班牙)",["esMX"]="西班牙文 (拉丁美洲)",["ruRU"]="俄文",["koKR"]="韓文",["zhCN"]="簡體中文",["zhTW"]="繁體中文"},
}
local addonTitles={["Mortoize's ElvUI_CarboniteRevisited"]=true,["Mortoize's MortoizeStabilityMonitor"]=true,["Mortoize's Mortoizes_RaidCooldowns"]=true,["Mortoize's Mortoizes_WhisperHelper"]=true,["Mortoize MortoizeStabilityMonitor"]=true,["Mortoize ElvUI_CarboniteRevisited"]=true,["Mortoize Mortoizes_WhisperHelper"]=true,["Mortoize Mortoizes_RaidCooldowns"]=true,["Mortoize's Mortoizes_RaidHelper"]=true,["Mortoize's Guild Roster Manager"]=true,["Mortoize's Mortoizes_RaidFails"]=true,["Mortoize's Mortoizes_AutoFlood"]=true,["Mortoize's Carbonite Revisited"]=true,["Mortoize Guild Roster Manager"]=true,["Mortoize's Mortoizes_Auctions"]=true,["Mortoize's GuildRosterManager"]=true,["Mortoize Mortoizes_RaidHelper"]=true,["Mortoize's ElvUI_PlayerAlias"]=true,["Mortoize's ElvUI_InspectData"]=true,["Mortoize Mortoizes_RaidFails"]=true,["Mortoize Carbonite Revisited"]=true,["Mortoize's Stability Monitor"]=true,["Mortoize Mortoizes_AutoFlood"]=true,["Mortoize GuildRosterManager"]=true,["Mortoize's StabilityMonitor"]=true,["Mortoize Mortoizes_Auctions"]=true,["Mortoize's DataStore-WOTLK"]=true,["Mortoize ElvUI_InspectData"]=true,["Mortoize Stability Monitor"]=true,["Mortoize ElvUI_PlayerAlias"]=true,["Mortoize StabilityMonitor"]=true,["Mortoize's Raid Cooldowns"]=true,["Mortoize's ElvUI_GearLens"]=true,["Mortoize's DeathRoll Mate"]=true,["Mortoize's Whisper Helper"]=true,["Mortoize's ElvUI_GuildDKP"]=true,["Mortoize DataStore-WOTLK"]=true,["Mortoize's RaidCooldowns"]=true,["MortoizeStabilityMonitor"]=true,["Mortoize's WhisperHelper"]=true,["ElvUI_CarboniteRevisited"]=true,["Mortoize's DeathRollMate"]=true,["Mortoize Raid Cooldowns"]=true,["Mortoize ElvUI_GuildDKP"]=true,["Mortoize ElvUI_GearLens"]=true,["Mortoize Whisper Helper"]=true,["Mortoize's Role UI Sync"]=true,["Mortoize DeathRoll Mate"]=true,["Mortoize's Inspect Data"]=true,["Mortoizes_RaidCooldowns"]=true,["Mortoize's Player Alias"]=true,["Mortoizes_WhisperHelper"]=true,["Mortoize's PlayerAlias"]=true,["Mortoize's Raid Helper"]=true,["Mortoize RaidCooldowns"]=true,["Mortoize's InspectData"]=true,["Mortoize DeathRollMate"]=true,["Mortoize WhisperHelper"]=true,["Mortoize's RoleUISync"]=true,["Mortoize Player Alias"]=true,["Mortoize's RaidHelper"]=true,["Mortoize Role UI Sync"]=true,["Mortoize Inspect Data"]=true,["Mortoize's Raid Fails"]=true,["Mortoize's Auto Flood"]=true,["Mortoize PlayerAlias"]=true,["Mortoizes_RaidHelper"]=true,["Mortoize Raid Helper"]=true,["Mortoize's RaidFails"]=true,["Mortoize's ElvUI_GRM"]=true,["Mortoize's DataStore"]=true,["Mortoize's Carbonite"]=true,["Guild Roster Manager"]=true,["Mortoize InspectData"]=true,["Mortoize's AutoFlood"]=true,["Mortoize's Auctions"]=true,["Carbonite Revisited"]=true,["Mortoize RoleUISync"]=true,["Mortoizes_AutoFlood"]=true,["Mortoize's GuildDKP"]=true,["Mortoize's GearLens"]=true,["Mortoize Auto Flood"]=true,["Mortoize Raid Fails"]=true,["Mortoizes_RaidFails"]=true,["Mortoize RaidHelper"]=true,["GuildRosterManager"]=true,["Mortoize RaidFails"]=true,["Mortoizes_Auctions"]=true,["Mortoize Carbonite"]=true,["Mortoize AutoFlood"]=true,["Mortoize DataStore"]=true,["Mortoize ElvUI_GRM"]=true,["Mortoize GearLens"]=true,["Mortoize GuildDKP"]=true,["Stability Monitor"]=true,["ElvUI_InspectData"]=true,["ElvUI_PlayerAlias"]=true,["Mortoize Auctions"]=true,["StabilityMonitor"]=true,["DataStore-WOTLK"]=true,["ElvUI_GuildDKP"]=true,["DeathRoll Mate"]=true,["Mortoize's GRM"]=true,["Raid Cooldowns"]=true,["ElvUI_GearLens"]=true,["Whisper Helper"]=true,["RaidCooldowns"]=true,["WhisperHelper"]=true,["DeathRollMate"]=true,["Player Alias"]=true,["Mortoize GRM"]=true,["Inspect Data"]=true,["Role UI Sync"]=true,["PlayerAlias"]=true,["Raid Helper"]=true,["InspectData"]=true,["Auto Flood"]=true,["RaidHelper"]=true,["RoleUISync"]=true,["Raid Fails"]=true,["RaidFails"]=true,["DataStore"]=true,["Carbonite"]=true,["AutoFlood"]=true,["ElvUI_GRM"]=true,["GuildDKP"]=true,["GearLens"]=true,["Auctions"]=true,["GRM"]=true}
-- Names use the selected UI language, not scripts absent from its font.
-- Locale IDs stay ASCII and selectable even with an unsuitable profile font.
function L:LocaleName(code)
 local names=localeNames[self:Language()]or localeNames.enUS
 return names[code]or localeNames.enUS[code]or tostring(code)
end
function L:IsAddonTitle(value)
 if type(value)~="string"then return false end
 local text=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
 text=text:gsub("^ElvUI%s+",""):gsub("%s+$","")
 text=text:gsub("%s*|%s*$",""):gsub("%s*·%s*v$",""):gsub("%s+v$",""):gsub("%s+$","")
 return addonTitles[text]or false
end
function L:Normalize(value,allowAuto)
 value=aliases[value] or value
 if value=="auto" and allowAuto then return value end
 if self.supported[value] then return value end
end
function L:Resolve(selection)
 selection=self:Normalize(selection,true) or "auto"
 if selection~="auto" then return selection end
 return self:Normalize(GetLocale and GetLocale() or "enUS") or "enUS"
end
function L:Selection()
 return self:Normalize(self.getSelection and self.getSelection(),true) or "auto"
end
function L:Language() return self:Resolve(self:Selection()) end
function L:TextID(key,language,...)
 language=self:Resolve(language or self:Selection())
 local catalog=self.catalogs[language] or {}
 local english=self.catalogs.enUS or {}
 local value=catalog[key]
 if self:IsAddonTitle(english[key])then value=english[key]end
  if language=="huHU"and self.hungarianGameTerms and self.hungarianGameTerms[english[key]]then value=english[key]end
 if type(value)~="string" or value=="" then
  value=english[key]
  if language~="enUS" then self.missing[language]=self.missing[language] or {};self.missing[language][key]=true end
 end
 if type(value)~="string" then return tostring(key or "") end
 if select("#",...)==0 then return value end
 local ok,result=pcall(string.format,value,...)
 if ok then return result end
 local fallback=english[key]
 if fallback and fallback~=value then
  ok,result=pcall(string.format,fallback,...);if ok then return result end
 end
 return value
end
-- Compatibility bridge for existing English/Hungarian call sites. Message IDs
-- and all translations live in the generated catalog; user text is never scanned.
function L:Text(english,hungarian,language)
 if self:IsAddonTitle(english)then return english end
 if self:Resolve(language or self:Selection())=="huHU"and self.hungarianGameTerms and self.hungarianGameTerms[english]then return english end
 local reviewedKey=self.englishIndex[english]or self.sourceIndex and self.sourceIndex[english]
 if self.reviewedHungarian and self.reviewedHungarian[reviewedKey]and self:Resolve(language or self:Selection())=="huHU"then return self:TextID(reviewedKey,language)end
 if self:Resolve(language or self:Selection())=="huHU"and type(hungarian)=="string"then
  return self.hungarianGameTerms[english]and english or hungarian
 end
 local key=self.englishIndex[english]or self.sourceIndex and self.sourceIndex[english]
 if key then return self:TextID(key,language) end
 if self:Resolve(language or self:Selection())=="huHU" and type(hungarian)=="string" then return hungarian end
 return english
end
function L:Values()
 local values={}
 for code in pairs(self.supported)do
  local name=self:LocaleName(code)
  values[code]=name:sub(-1)==")"and(name:sub(1,-2)..", "..code..")")or(name.." ("..code..")")
 end
 local native=self:Resolve("auto")
 values.auto=self:TextID("LANGUAGE_AUTO").." ("..self:LocaleName(native)..", "..native..")"
 return values
end
local folded={}
local function characters(s)
 local result={};for c in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do result[#result+1]=c end;return result
end
local function map(from,to)
 local a,b=characters(from),characters(to)
 for i,c in ipairs(a) do folded[c]=b[i] end
end
map("ÁÀÂÄÃÅĀĂĄáàâäãåāăą","aaaaaaaaaaaaaaaaaa")
map("ÉÈÊËĒĖĘéèêëēėę","eeeeeeeeeeeeee")
map("ÍÌÎÏĪíìîïī","iiiiiiiiii")
map("ÓÒÔÖÕŐŌóòôöõőō","oooooooooooooo")
map("ÚÙÛÜŰŪúùûüűū","uuuuuuuuuuuu")
map("ÇĆČçćč","cccccc");map("ÑŃñń","nnnn");map("ÝŸýÿ","yyyy")
map("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ","абвгдеёжзийклмнопрстуфхцчшщъыьэюя")
folded["ß"]="ss"
function L:Fold(value)
 local result=tostring(value or ""):gsub("[%z\1-\127\194-\244][\128-\191]*",function(c)
  if folded[c] then return folded[c] end
  local byte=c:byte()
  if #c==1 and byte>=65 and byte<=90 then return string.char(byte+32) end
  return c
 end)
 return result
end
function L:Contains(value,query) return self:Fold(value):find(self:Fold(query),1,true)~=nil end

L.hungarianGameTerms={Warrior=true,Mage=true,Warlock=true,["Death Knight"]=true,Shaman=true,Hunter=true,Paladin=true,Priest=true,Druid=true,Rogue=true,Stormwind=true,["Stormwind City"]=true,Ranged=true}
L.addon="DeathRollMate"
L.product="DeathRollMate"
L.storageKey="MortoizeLocale_DeathRollMate"
_G["DeathRollMate_DocumentationLocale"]=L
L.classNames={
["WARRIOR"]={["deDE"]="Krieger",["frFR"]="Guerrier",["esES"]="Guerrero",["ruRU"]="Воин",["koKR"]="전사",["zhCN"]="战士",["zhTW"]="戰士",["enUS"]="Warrior",["huHU"]="Warrior",["esMX"]="Guerrero"},
["MAGE"]={["deDE"]="Magier",["frFR"]="Mage",["esES"]="Mago",["ruRU"]="Маг",["koKR"]="마법사",["zhCN"]="法师",["zhTW"]="法師",["enUS"]="Mage",["huHU"]="Mage",["esMX"]="Mago"},
["WARLOCK"]={["deDE"]="Hexenmeister",["frFR"]="Démoniste",["esES"]="Brujo",["ruRU"]="Чернокнижник",["koKR"]="흑마법사",["zhCN"]="术士",["zhTW"]="術士",["enUS"]="Warlock",["huHU"]="Warlock",["esMX"]="Brujo"},
["DEATHKNIGHT"]={["deDE"]="Todesritter",["frFR"]="Chevalier de la mort",["esES"]="Caballero de la Muerte",["ruRU"]="Рыцарь смерти",["koKR"]="죽음의 기사",["zhCN"]="死亡骑士",["zhTW"]="死亡騎士",["enUS"]="Death Knight",["huHU"]="Death Knight",["esMX"]="Caballero de la Muerte"},
["SHAMAN"]={["deDE"]="Schamane",["frFR"]="Chaman",["esES"]="Chamán",["ruRU"]="Шаман",["koKR"]="주술사",["zhCN"]="萨满祭司",["zhTW"]="薩滿",["enUS"]="Shaman",["huHU"]="Shaman",["esMX"]="Chamán"},
["HUNTER"]={["deDE"]="Jäger",["frFR"]="Chasseur",["esES"]="Cazador",["ruRU"]="Охотник",["koKR"]="사냥꾼",["zhCN"]="猎人",["zhTW"]="獵人",["enUS"]="Hunter",["huHU"]="Hunter",["esMX"]="Cazador"},
["PALADIN"]={["deDE"]="Paladin",["frFR"]="Paladin",["esES"]="Paladín",["ruRU"]="Паладин",["koKR"]="성기사",["zhCN"]="圣骑士",["zhTW"]="聖騎士",["enUS"]="Paladin",["huHU"]="Paladin",["esMX"]="Paladín"},
["PRIEST"]={["deDE"]="Priester",["frFR"]="Prêtre",["esES"]="Sacerdote",["ruRU"]="Жрец",["koKR"]="사제",["zhCN"]="牧师",["zhTW"]="牧師",["enUS"]="Priest",["huHU"]="Priest",["esMX"]="Sacerdote"},
["DRUID"]={["deDE"]="Druide",["frFR"]="Druide",["esES"]="Druida",["ruRU"]="Друид",["koKR"]="드루이드",["zhCN"]="德鲁伊",["zhTW"]="德魯伊",["enUS"]="Druid",["huHU"]="Druid",["esMX"]="Druida"},
["ROGUE"]={["deDE"]="Schurke",["frFR"]="Voleur",["esES"]="Pícaro",["ruRU"]="Разбойник",["koKR"]="도적",["zhCN"]="潜行者",["zhTW"]="盜賊",["enUS"]="Rogue",["huHU"]="Rogue",["esMX"]="Pícaro"},
}
function L:ClassName(token)local names=self.classNames[token];return names and(names[self:Language()]or names.enUS)or token end
-- Exact source strings are build inputs, never a global text interception hook.
function L:Source(value,language)
 if self:Resolve(language or self:Selection())=="huHU"and self.hungarianGameTerms and self.hungarianGameTerms[value]then return value end
 if self:IsAddonTitle(value)then return value end
 if type(value)~="string" then return value end
 local key=self.sourceIndex and self.sourceIndex[value]
 if key then return self:TextID(key,language) end
 return value
end
function L:StaticLabel(record)
 -- A label can also identify a policy/confirmation branch. Keep source records
 -- immutable and translate only the presentation callback that reads them.
 return record
end
function L:RefreshStaticLabels()
end
function L:InitializeSelection()
 if self.selectionReady then return end
 if not self.savedReady then return end
 local value=_G[self.storageKey]
 if value==nil and self.legacyReady and not self.legacyReady()then return end
 if value==nil and self.legacySelection then local ok,result=pcall(self.legacySelection);if ok then value=result end end
 self.selectionReady=true
 _G[self.storageKey]=self:Normalize(value,true)or"auto"
 self:RefreshStaticLabels()
end
function L:SavedVariablesLoaded()
 if self.savedReady then return end
 self.savedReady=true
 if self.prepareLegacy then pcall(self.prepareLegacy)end
 self:InitializeSelection()
end
function L:Selection()
 self:InitializeSelection()
 if not self.selectionReady then return self:Normalize(_G[self.storageKey],true)or"auto"end
 return self:Normalize(_G[self.storageKey],true)or"auto"
end
function L:SetSelection(value)
 value=self:Normalize(value,true)
 if not value then return false end
 if InCombatLockdown and InCombatLockdown()then return false end
 if self.canChange and not self.canChange()then return false end
 self:InitializeSelection();_G[self.storageKey]=value
 self:RefreshStaticLabels()
 if self.changed then self.changed()end
 self:Notify()
 return true
end
function L:Notify()
 local E=ElvUI and ElvUI[1]
 local registry=E and E.Libs and E.Libs.AceConfigRegistry
 if registry and registry.NotifyChange then registry:NotifyChange("ElvUI")end
end
function L:Pages(language)
 local guide=self.guide or{order={},locales={}}
 local code=self:Resolve(language or self:Selection())
 local selected=guide.locales[code]or{};local english=guide.locales.enUS or{}
 local pages={}
 for _,id in ipairs(guide.order)do
  local p=selected[id]or english[id]
  if p then pages[#pages+1]={id=id,title=p.title,text=p.text}end
 end
 return pages
end
function L:ResolveTopic(topic,legacy)
 local english=self.guide and self.guide.locales.enUS or{}
 if type(topic)=="string"and english[topic]then return topic end
 if type(topic)=="number"or type(topic)=="string"and topic:match("^topic%d+$")then
  local index=type(topic)=="number"and topic or tonumber(topic:match("%d+"))
  local n=0
  for _,id in ipairs(self.guide.order)do
   if id~="installation"and id~="localization"then n=n+1;if n==index then return id end end
  end
 end
 if type(topic)=="string"and topic~=""then
  local needle=self:Fold(topic):gsub("[^a-z0-9]",""):gsub("s$","")
  if needle~=""then for _,id in ipairs(self.guide.order)do
   local title=self:Fold(english[id].title):gsub("[^a-z0-9]","")
   if title:find(needle,1,true)then return id end
  end end
 end
end
function L:HelpText(topic)
 local pages=self:Pages();local q=self.query or"";local result={}
 if type(topic)=="number"then topic=self:ResolveTopic(topic,true)end
 topic=topic or self.guide and self.guide.order[1]
 for i,p in ipairs(pages)do
  if q~=""or not topic or topic==p.id or topic==i then
   if q==""or self:Contains(p.title.."\n"..p.text,q)then
    result[#result+1]="|cffd7b56d"..p.title.."|r\n\n"..p.text
   end
  end
 end
 return #result>0 and table.concat(result,"\n\n")or self:TextID("NO_MATCHES")
end
function L:LanguageOption(order)
 return{type="select",order=order or 1,width="normal",name=function()return self:TextID("LANGUAGE")end,
  values=function()return self:Values()end,sorting=self.order,
  get=function()return self:Selection()end,set=function(_,v)self:SetSelection(v)end,
  disabled=function()return(InCombatLockdown and InCombatLockdown())or(self.canChange and not self.canChange())or false end}
end
function L:InputControl()
 local E=ElvUI and ElvUI[1]
 local gui=E and E.Libs and E.Libs.AceGUI
 if not gui and LibStub then gui=LibStub("AceGUI-3.0-ElvUI",true)or LibStub("AceGUI-3.0",true)end
 if not(gui and gui.RegisterWidgetType and gui.GetWidgetVersion)then return end
 local kind=self.addon.."DocumentationInput"
 if not gui:GetWidgetVersion(kind)then
  gui:RegisterWidgetType(kind,function()
   local native=gui:GetWidgetVersion("EditBox-ElvUI")and"EditBox-ElvUI"or"EditBox"
   local w=gui:Create(native);w.type=kind
   local box=w.editbox;local original,blink,focused,painting
   local hooked=setmetatable({},{__mode="k"})
   local function surface()return box and(box.backdrop or box)end
   local function paint(f)
    painting=true;f:SetBackdropBorderColor(118/255,184/255,231/255,1);painting=nil
   end
   local function restore()
    focused=nil
    local f=surface();if original and f and f.SetBackdropBorderColor then f:SetBackdropBorderColor(unpack(original))end;original=nil
    if blink~=nil and box.SetBlinkSpeed then box:SetBlinkSpeed(blink)end;blink=nil
   end
   local function focus()
    local f=surface()
    if not(f and f.GetBackdropBorderColor and f.SetBackdropBorderColor)then return end
    original=original or{f:GetBackdropBorderColor()};focused=true
    if hooksecurefunc and not hooked[f]then
     hooked[f]=true
     hooksecurefunc(f,"SetBackdropBorderColor",function()
      if focused and not painting and f==surface()then original={f:GetBackdropBorderColor()};paint(f)end
     end)
    end
    paint(f)
    if box.SetBlinkSpeed then blink=blink or(box.GetBlinkSpeed and box:GetBlinkSpeed());box:SetBlinkSpeed(.5)end
   end
   if box and box.HookScript then
    box:HookScript("OnEditFocusGained",focus);box:HookScript("OnEditFocusLost",restore)
    box:HookScript("OnHide",function()box:ClearFocus();restore()end)
   end
   local release,disabled=w.OnRelease,w.SetDisabled
   w.OnRelease=function(self)if box then box:ClearFocus()end;restore();if release then release(self)end end
   w.SetDisabled=function(self,value)if value then if box then box:ClearFocus()end;restore()end;if disabled then disabled(self,value)end end
   return w
  end,1)
 end
 return kind
end
function L:SectionControl()
 local E=ElvUI and ElvUI[1];local gui=E and E.Libs and E.Libs.AceGUI
 if not gui and LibStub then gui=LibStub("AceGUI-3.0-ElvUI",true)or LibStub("AceGUI-3.0",true)end
 if not(gui and gui.RegisterWidgetType and gui.GetWidgetVersion)then return end
 local kind=self.addon.."DocumentationSection"
 if not gui:GetWidgetVersion(kind)then
  gui:RegisterWidgetType(kind,function()
   local w=gui:Create("Label");w.type=kind;local original,surface
   local function restore()if original and surface then surface:SetBackdropBorderColor(unpack(original))end;original=nil;surface=nil end
   local function show()
    local p=w.parent;local f=p and p.content and p.content:GetParent()
    if f and f.GetBackdropBorderColor and f.SetBackdropBorderColor then
     if surface~=f then restore();surface=f;original={f:GetBackdropBorderColor()}end
     f:SetBackdropBorderColor(215/255,181/255,109/255,1)
    end
   end
   w.frame:EnableMouse(false);w.frame:HookScript("OnShow",show);w.frame:HookScript("OnHide",restore)
   local release=w.OnRelease;w.OnRelease=function(self)restore();if release then release(self)end end
   return w
  end,1)
 end
 return kind
end
function L:Reader(topic)
 local section=self:SectionControl()
 return{
  reading={type="group",inline=true,order=1,name=function()return"|cffd7b56d"..self:TextID("READING").."|r"end,args={
   border=section and{type="description",name=" ",order=-100,width="full",dialogControl=section}or nil,
   language=self:LanguageOption(),
   search={type="input",order=2,width="double",dialogControl=self:InputControl(),name=function()return self:TextID("SEARCH")end,
    get=function()return self.query or""end,set=function(_,v)self.query=tostring(v or"");self:Notify()end}}},
  guide={type="group",inline=true,order=2,name=function()return"|cffd7b56d"..self:TextID("GUIDE").."|r"end,args={
   border=section and{type="description",name=" ",order=-100,width="full",dialogControl=section}or nil,
   content={type="description",order=1,width="full",fontSize="medium",name=function()return self:HelpText(topic)end}}}}
end
function L:HelpOptions()
 local root={type="group",order=990,childGroups="tree",name=function()return self:TextID("HELP")end,args=self:Reader()}
 for i,id in ipairs(self.guide.order)do
  local topic=id
  root.args[topic]={type="group",childGroups="tree",order=10+i,name=function()
   local code=self:Language();local page=(self.guide.locales[code]or{})[topic]or self.guide.locales.enUS[topic]
   return page.title
  end,args=self:Reader(topic)}
 end
 return root
end
function L:ConfigureOptions(root)
 if type(root)~="table"then return end
 -- Static source captions have explicit source adapters. Computed player names,
 -- custom titles and value-provider text are never translated by this traversal.
 for key,child in pairs(root.args or{})do
  if type(child)=="table"then
   local lower=tostring(key):lower()
   if child.type=="select"and lower=="announcements"and self.announcementOption then
    root.args[key]=self.announcementOption(child.order)
   elseif child.type=="select"and(lower=="language"or lower=="uilanguage"or lower=="helplanguage"or lower=="favoriteslanguage")then
    root.args[key]=self:LanguageOption(child.order)
   elseif lower~="help"and lower~="offlinehelp"then self:ConfigureOptions(child)end
  end
 end
end
function L:InstallOptions()
 local E=ElvUI and ElvUI[1]
 if not(E and E.Options and E.Options.args)then return false end
 local root=E.Options.args[self.rootKey]
 if not root then
  if not self.standalone then return false end
  root={type="group",name=self.title or self.addon,order=999,childGroups="tree",args={}}
  E.Options.args[self.rootKey]=root
 end
 self:ConfigureOptions(root)
 root.name=self.title or root.name -- Stable product identity across locale/rebuild.
 root.args=root.args or{}
 if not self.installedHelp or root.args[self.helpKey]~=self.installedHelp then
  self.installedHelp=self:HelpOptions();root.args[self.helpKey]=self.installedHelp
 end
 return true
end
function L:OpenHelp(topic)
 if self.guideState=="error"then self.guideState="not-ready"end
 if InCombatLockdown and InCombatLockdown()then self.pendingTopic=topic or true;return false end
 local E=ElvUI and ElvUI[1]
 if not E then
  if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(self:TextID("NO_ELVUI"))end
  return false
 end
 local dialog=E.Libs and E.Libs.AceConfigDialog
 if not(dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI)and E.MortoizeOpenOptions then E:MortoizeOpenOptions()end
 self:InstallOptions();dialog=E.Libs and E.Libs.AceConfigDialog
 if dialog and dialog.SelectGroup then
  topic=self:ResolveTopic(topic,true)
  if type(topic)=="string"and self.guide.locales.enUS[topic]then MortoizeSelectGroup(dialog, "ElvUI",self.rootKey,self.helpKey,topic)
  else MortoizeSelectGroup(dialog, "ElvUI",self.rootKey,self.helpKey)end
  return true
 end
 return false
end
function L:Start()
 local E=ElvUI and ElvUI[1]
 if E and E.MortoizeOpenOptions and hooksecurefunc then hooksecurefunc(E,"MortoizeOpenOptions",function()self:InstallOptions();self:Notify()end)end
 local plugin=LibStub and LibStub("LibElvUIPlugin-1.0",true)
 if plugin and plugin.RegisterPlugin then plugin:RegisterPlugin(self.addon.."Documentation",function()self:InstallOptions()end)end
 local f=CreateFrame("Frame");self.events=f
 for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_REGEN_ENABLED"})do f:RegisterEvent(event)end
 f:SetScript("OnEvent",function(_,event,name)
  if event=="ADDON_LOADED"and name==self.addon then self:SavedVariablesLoaded()end
  if event=="PLAYER_LOGIN"then self.savedReady=true;self:InitializeSelection()end
  if event=="PLAYER_LOGIN"or event=="ADDON_LOADED"then self:InstallOptions()end
  if event=="PLAYER_REGEN_ENABLED"and self.pendingTopic then local topic=self.pendingTopic;self.pendingTopic=nil;self:OpenHelp(topic~=true and topic or nil)end
 end)
 local registry=_G.MortoizeDocumentation or{addons={}}
 _G.MortoizeDocumentation=registry;registry.addons[self.addon]=self
 if self.product then registry.addons[self.product]=self end
 if not registry.commandInstalled then
  registry.commandInstalled=true
  SLASH_MORTOIZEDOCUMENTATION1="/mguide"
  SlashCmdList.MORTOIZEDOCUMENTATION=function(text)
   local addon,topic,value=tostring(text or""):match("^%s*(%S+)%s*(%S*)%s*(%S*)")
   local target=registry.addons[addon]
   if target and topic=="language"and target.SetSelection then
    local ok=target:SetSelection(value)
    if DEFAULT_CHAT_FRAME then
     if ok then DEFAULT_CHAT_FRAME:AddMessage(addon..": "..self:TextID("LANGUAGE").." = "..target:Selection())
     else DEFAULT_CHAT_FRAME:AddMessage(self:TextID("LANGUAGE_BUSY").." /mguide "..addon.." language <auto|enUS|huHU|deDE|frFR|esES|esMX|ruRU|koKR|zhCN|zhTW>")end
    end
   elseif target then target:OpenHelp(topic~=""and topic or nil)
   elseif DEFAULT_CHAT_FRAME then
    local names={};for name in pairs(registry.addons)do names[#names+1]=name end;table.sort(names)
    DEFAULT_CHAT_FRAME:AddMessage("/mguide "..table.concat(names," | "))
   end
  end
 end
end
-- This file precedes the addon initializer in the TOC. Capture saved choices
-- before an older initializer fills a fresh database with its legacy default.
L.savedEvents=CreateFrame("Frame")
L.savedEvents:RegisterEvent("ADDON_LOADED")
L.savedEvents:SetScript("OnEvent",function(_,_,name)if name==L.addon then L:SavedVariablesLoaded()end end)

-- Bound only addon-owned text buttons; never replace the profile font or text.
function L:FitButton(button,label)
 if not button or button.IsProtected and button:IsProtected() then return end
 label=label or button.GetFontString and button:GetFontString()
 if not(label and label.ClearAllPoints and label.SetPoint)then return end
 label:ClearAllPoints()
 label:SetPoint("LEFT",button,"LEFT",4,0)
 label:SetPoint("RIGHT",button,"RIGHT",-4,0)
 if label.SetWordWrap then label:SetWordWrap(false)end
 if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false)end
 if label.SetJustifyV then label:SetJustifyV("MIDDLE")end
 button.mortoizeFittedLabel=label
 -- Existing help/selection handlers retain ownership of their tooltip.
 if not(button.GetScript and button.SetScript)then return end
 if button:GetScript("OnEnter")or button:GetScript("OnLeave")then return end
 button:SetScript("OnEnter",function(self)
  local text=self.mortoizeFittedLabel
  if not(GameTooltip and text and text.GetStringWidth and text.GetWidth and text.GetText)then return end
  if text:GetStringWidth()<=text:GetWidth()then return end
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:SetText(text:GetText()or"",1,1,1,true)
  GameTooltip:Show()
 end)
 button:SetScript("OnLeave",function(self)
  if GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner()==self then GameTooltip:Hide()end
 end)
end

-- Exact game terms are static UI vocabulary, never a user-text filter.
L.hungarianGameTerms=L.hungarianGameTerms or{}
for _,term in ipairs({"Agility","Alt","Armor Penetration","Armor penetration","Attack power","Block","Block rating","Block value","Buff","Build","Class","Cooldown","Critical strike rating","DPS","Debuff","Defense","Defense rating","Dodge","Dodge rating","Dungeon","Enchant","Expertise","Expertise rating","Glyph","Guild","Guild Note","Haste","Haste rating","Healer","Hit","Hit rating","Intellect","Loot","Main","Mana / 5 sec","Melee","Officer","Officer Note","Parry","Parry rating","Party","Premade","Quest","Raid","Ranged","Resilience","Spec","Spell","Spell power","Spellbook","Spirit","Stamina","Strength","Talent","Tank","agility","alt","armor penetration","attack power","block","block rating","block value","buff","build","class","cooldown","critical strike rating","debuff","defense","defense rating","dodge","dodge rating","dps","dungeon","enchant","expertise","expertise rating","glyph","guild","guild note","haste","haste rating","healer","hit","hit rating","intellect","loot","main","mana / 5 sec","melee","officer","officer note","parry","parry rating","party","premade","quest","raid","ranged","resilience","spec","spell","spell power","spellbook","spirit","stamina","strength","talent","tank"})do L.hungarianGameTerms[term]=true end

-- Additional identifying vocabulary; authored labels only, never a user-text filter.
for _,term in ipairs({"Item","item","Defense skill","Engineering","Alchemy","Blacksmithing","Enchanting","Tailoring","Leatherworking","Inscription","Jewelcrafting","First Aid","Fishing","Cooking","Skinning","Herbalism","Mining"})do L.hungarianGameTerms[term]=true end
