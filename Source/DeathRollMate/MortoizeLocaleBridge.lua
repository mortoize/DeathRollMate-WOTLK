-- Original 3.3.5a locale and EC adapter. No collector locale mutation.
local ADDON,NS=...
local L=_G["DeathRollMate_DocumentationLocale"]
local A=ElvUI and ElvUI[1].DeathRollMate
if not A then return end
L.legacySelection=function()return DeathRollMateDB and DeathRollMateDB.language end
L.rootKey="deathRollMate";L.helpKey="help"
L.standalone=false
L.title="|cff76b8e7Mortoize's|r |cffd7b56dDeathRoll Mate|r"
A.DocumentationLocale=L
local function text(en,hu,language)return L:Text(en,hu,language)end
local function branch()return L:Language()=="huHU"and"hu"or"en"end
local function open(first,second)return L:OpenHelp(first==A and second or first)end
A.T=function(_,key,...)local value=L:Source(key);if select("#",...)>0 then local ok,result=pcall(string.format,value,...);if ok then return result end end;return value end
A.ShowHelp=open
local function wrap(object,name)
 local old=object and object[name]
 if type(old)~="function"then return end
 object[name]=function(...)
  local function pack(...)return{n=select("#",...),...}end
  local result=pack(old(...));L:InstallOptions();return unpack(result,1,result.n)
 end
end
for _,name in ipairs({"InstallOptions","BuildOptions","InsertOptions","RebuildOptions","RegisterOptions"})do wrap(A,name)end
L:Start()
