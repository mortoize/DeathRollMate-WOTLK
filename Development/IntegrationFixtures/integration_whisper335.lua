Frames={};Sent={};Now=100;Me="Officer";Notes={officer="N:100 B:200",requester="",mortoize="N:120 B:450"}
strmatch=string.match
GuildNames={"Officer","Requester","Mortoize"};CanWrite=true;GRMCan=true
local frameMethods={}
function frameMethods:RegisterEvent(e) self.events[e]=true end
function frameMethods:UnregisterEvent(e) self.events[e]=nil end
function frameMethods:UnregisterAllEvents() self.events={} end
function frameMethods:SetScript(e,f) self.scripts[e]=f end
function frameMethods:GetScript(e) return self.scripts[e] end
function CreateFrame()
    local f=setmetatable({scripts={},events={}},{__index=frameMethods})
    Frames[#Frames+1]=f;return f
end
function GetTime() return Now end
function time() return 100000+math.floor(Now) end
function IsLoggedIn() return true end
function GetRealmName() return "Icecrown" end
function UnitName(unit) if unit=="player" then return Me end end
function UnitInRaid() return false end
function UnitInParty() return false end
function IsIgnored() return false end
function GetNumFriends() return 0 end
function UnitIsInMyGuild(name)
    for _,n in ipairs(GuildNames)do if n:lower()==name:lower()then return 1 end end
end
function GetNumGuildMembers() return #GuildNames end
function GetGuildRosterInfo(i)
    local n=GuildNames[i];if n then return n,"Officer",1,80,"Paladin","Dalaran","",Notes[n:lower()],true end
end
function SendChatMessage(text,channel,language,target)
    assert(#text<=255,"chat byte limit");Sent[#Sent+1]={text=text,channel=channel,target=target}
end
function Event(e,...)
    for _,f in ipairs(Frames) do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...) end end
end
function Advance(seconds)
    Now=Now+seconds
    for _,f in ipairs(Frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,seconds) end end
end
function Drain() for i=1,40 do Advance(1) end end
function Count(t) local n=0 for _ in pairs(t or {}) do n=n+1 end return n end
function Copy(v) if type(v)~="table" then return v end local t={} for k,x in pairs(v)do t[k]=Copy(x)end return t end
function Trim(v) return type(v)=="string" and v:match("^%s*(.-)%s*$") or "" end
function Character(v) if type(v)~="string" or not v:match("^%a+$") then return end return v:lower() end
function GetBuildInfo() return "3.3.5a","12340","",30300 end
function InCombatLockdown() return false end
function IsAddOnLoaded() return false end
Metadata={};function GetAddOnMetadata(addon,key) if key=="Version" then return Metadata[addon] end end
function GetSpellInfo(id) return "Spell "..id end
Book={};Guild={}
A={version="test",settings={},Trim=Trim,Name=function(n)return n:lower()end,CharacterName=Character,
    ActiveBook=function()return Book end,CanWrite=function()return CanWrite end,
    Viewer=function()return Me end,PersonMain=function()end,
    FinancialBusy=function()return false end,Active=function()end,
    RequiredReason=function(v)return v end,OfficerEditable=function()return CanWrite end,
    OfficerRow=function(key)
        key=key:lower()
        for i,n in ipairs(GuildNames)do if n:lower()==key then return {name=n,raw=Notes[key],index=i} end end
    end,
    OfficerFields=function(v) if v and v:find("N:") then return tonumber(v:match("N:(%d+)")),tonumber(v:match("B:(%d+)")) end end,
    ResolveBank=function(name) if name:lower()=="mortoize" or name:lower()=="requester" then return {bank="mortoize",net=120,gross=450} end return nil,"UNKNOWN_BANK" end,
    SubmitOfficerNote=function(i,key,before,after) if not DeferNote then Notes[key]=after end return true end,
    Text=function(hu,en)return hu end,BankError=function(err)return err end}
GRM335={Enabled=true,Version="test",Modules={},
    Util={Trim=Trim,Now=time,NormalizeName=function(n)return n:lower()end,DeepCopy=Copy,HashHex=function(v)return v end,PlayerName=function()return Me end,TableCount=Count},
    Store={GetGuild=function()return Guild end,NextRevision=function()return time()end},
    Permissions={ready=true,Can=function()return GRMCan end,Member=function(n) for _,v in ipairs(GuildNames)do if v:lower()==n:lower()then return {online=true} end end end,
        PolicyValid=function()return true end,Policy=function()return {allowExternalRequests=false}end,guildKey="TestGuild"},
    Roster={ResolveCharacterKey=function()end},Profile={},Json={},Emit=function()end,Print=function()end}
MortoizesRaidCooldowns={version="test",db={enabled=true,raidManagement={invites={password="+",whisper=true,guild=true,minimumLevel=1}}},autoInviteEnabled=false}
local M=MortoizesRaidCooldowns
function M:ManagementSettings()return self.db.raidManagement end
function M:Text(en,hu)return hu end
function M:CanInvitePlayers()return CanWrite end
function M:InviteNameKey(name)return name:lower()end
function M:UpdateRaidServiceEvents()end
function M:RefreshWorkspace()end
function M:RefreshInviteGuild()end
function M:RequestInviteGuild()end
function M:CancelInviteSource()end
function M:QueuePlayerInvite(name) Invites=(Invites or 0)+1;return true end
function M:InviteSenderAllowed()return true end
