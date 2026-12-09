-- Synthetic native primitives for a cached shared Hunter observation.
-- No real characters, SavedVariables, inspect requests or guild writes.
Modules={};Initializers={};SlashCmdList={};NoteRows={};NativeInspectRequests=0
local E=ElvUI[1]
function E:NewModule(name)local m={GetName=function()return name end};Modules[name]=m;return m end
function E:RegisterModule(name,callback)Initializers[name]=callback end
function GRM335.Initialize()end -- Store and permissions are initialized by the shared fixture.
function GRM335.LocalizeOptions()end
function UnitGUID(unit)
 if unit=='player'or unit=='Officer'then return 'OfficerGUID'end
 if unit=='target'or unit=='raid2'or unit=='Hunter'then return 'HunterGUID'end
end
function UnitExists(unit)return UnitGUID(unit)~=nil end
function UnitIsPlayer(unit)return UnitExists(unit)end
function UnitIsConnected()return true end
function UnitIsVisible()return true end
function UnitIsUnit(a,b)return UnitGUID(a)~=nil and UnitGUID(a)==UnitGUID(b)end
function UnitName(unit)return UnitGUID(unit)=='HunterGUID'and'Hunter'or'Officer'end
function UnitClass(unit)return UnitGUID(unit)=='HunterGUID'and'Hunter'or'Paladin',UnitGUID(unit)=='HunterGUID'and'HUNTER'or'PALADIN'end
function UnitLevel()return 80 end
function UnitFactionGroup()return 'Alliance'end
function UnitRace()return 'Dwarf','Dwarf'end
function GetNumTalentGroups()return 1 end
function GetActiveTalentGroup()return 1 end
function GetTalentTabInfo(tab)return ({'Beast Mastery','Marksmanship','Survival'})[tab],nil,({7,54,10})[tab]end
function GetNumTalents()return 15 end
function GetTalentInfo(tab,index)
 return 'Talent'..tab..':'..index,nil,math.floor((index-1)/3)+1,(index-1)%3+1,math.min(5,math.max(0,({7,54,10})[tab]-(index-1)*5))
end
function GetInventoryItemLink(unit,slot)
 if slot==4 or slot==17 then return end
 return 'item:'..(10000+slot)..':0:0:0:0:0:0:0:80'
end
local locations={[1]='INVTYPE_HEAD',[2]='INVTYPE_NECK',[3]='INVTYPE_SHOULDER',[5]='INVTYPE_CHEST',[6]='INVTYPE_WAIST',[7]='INVTYPE_LEGS',[8]='INVTYPE_FEET',[9]='INVTYPE_WRIST',[10]='INVTYPE_HAND',[11]='INVTYPE_FINGER',[12]='INVTYPE_FINGER',[13]='INVTYPE_TRINKET',[14]='INVTYPE_TRINKET',[15]='INVTYPE_CLOAK',[16]='INVTYPE_2HWEAPON',[18]='INVTYPE_RANGEDRIGHT'}
function GetItemInfo(link)
 local slot=tonumber(tostring(link):match('item:(%d+)'))-10000
 return 'Fixture item',link,4,200,80,'Armor','Mail',1,locations[slot],1
end
function GetItemStats()return {ITEM_MOD_AGILITY_SHORT=100,ITEM_MOD_STRENGTH_SHORT=10}end
function GetGuildRosterInfo(index)
 local n=GuildNames[index]
 if n then return n,index==1 and'Officer'or'Member',index==1 and 1 or 2,80,index==2 and'Hunter'or'Paladin','Dalaran',Notes[n:lower()]or'','',true,'',index==2 and'HUNTER'or'PALADIN'end
end
function GuildRosterSetPublicNote(index,note)
 NoteWrites=NoteWrites+1;NoteRows[#NoteRows+1]={index=index,note=note};Notes[GuildNames[index]:lower()]=note
end
function GuildRosterSetOfficerNote()error('Shared score intake must not write Officer Notes')end
function NotifyInspect()NativeInspectRequests=NativeInspectRequests+1 end
function CanInspect()return true end
InspectErrors={};function geterrorhandler()return function(message)InspectErrors[#InspectErrors+1]=message end end
