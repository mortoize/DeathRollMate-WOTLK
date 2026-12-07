-- Mortoize's DeathRoll Mate. Original WotLK 3.3.5a / Lua 5.1.
local E = ElvUI and ElvUI[1]
if not E then return end
local M = E:NewModule("DeathRollMate")
E.DeathRollMate = M
M.version = "2.2.0-RC4"
M.displayName = "Mortoize's |cffd7b56dDeathRoll|r |cff76b8e7Mate|r"
M.frame = CreateFrame("Frame")
_G.DeathRollMate = M.frame
local C = {state="IDLE",participants={},order={},history={},audit={},settlement={},peers={},
    helloTimes={},peerCount=0,revision=0,round=1,epoch=0,rollSerial=0,serial=0,
    seen={},seenOrder={},expiredTurn=nil,pendingRequests={},offerTimes={},lastTick=0}
M.C=C;M.ui={};M.settlementUi={}
M.PREFIX,M.MAX_PLAYERS,M.MAX_MONEY="DRMATE",50,1000000000
M.defaults={startRoll=1000,minRoll=1,oneMeans="WIN",gameMode="REVERSE",betMode="POT",
    autoJoin=true,validateRange=true,lockParticipants=false,lockFrame=false,reportChannel="AUTO",
    watchScope="SAY",inviteScope="PARTY",joinScope="SAY",requireJoinRequest=true,autoReportResult=true,
    timeoutEnabled=true,timeoutSeconds=10,showCountdown=true,soundEnabled=true,minimapEnabled=true,
    minimapAngle=225,language="enUS",betGold=0,betSilver=0,betCopper=0,commEnabled=true,
    acceptRemoteSync=true,scale=1,point="CENTER",relativePoint="CENTER",x=0,y=0,visible=false,
    countdownPoint="CENTER",countdownRelativePoint="CENTER",countdownX=0,countdownY=170,
    settlementPoint="CENTER",settlementRelativePoint="CENTER",settlementX=0,settlementY=-60}
M.ruleKeys={"startRoll","minRoll","oneMeans","gameMode","betMode","autoJoin","validateRange",
    "watchScope","inviteScope","requireJoinRequest","autoReportResult","timeoutEnabled","timeoutSeconds",
    "betGold","betSilver","betCopper","commEnabled","acceptRemoteSync","reportChannel"}
local enums={oneMeans=" WIN LOSE ",gameMode=" REVERSE CLASSIC ELIMINATION FREE ",
    betMode=" POT WINNER_TAKES LOSER_PAYS ",reportChannel=" AUTO SAY PARTY RAID SELF ",
    watchScope=" SAY PARTY RAID NEARBY ",inviteScope=" TARGET PARTY RAID ",language=" enUS huHU "}
local settings
function M:Int(value,low,high)
    local n=tonumber(value)
    return n and n==n and n~=math.huge and n~=-math.huge and n==math.floor(n) and n>=low and n<=high and n or nil
end
function M:Enum(key,value) return type(value)=="string" and enums[key] and enums[key]:find(" "..value.." ",1,true)~=nil end
function M:Name(value)
    if type(value)~="string" or #value==0 or #value>80 or value:find("[|%s%c]") then return nil end
    local name,realm=value:match("^([^%-]+)%-(.+)$")
    if name and realm and realm:gsub("%s+",""):lower()==(GetRealmName() or ""):gsub("%s+",""):lower() then value=name end
    return (value:gsub("^%l",string.upper))
end
function M:OwnName() return self:Name(UnitName("player")) or "Player" end
function M:Owner() return {character=self:OwnName(),realm=GetRealmName() or "",guid=UnitGUID and UnitGUID("player") or nil} end
function M:IsOwner(owner)
    local mine=self:Owner()
    return type(owner)=="table" and owner.character==mine.character and owner.realm==mine.realm
        and (not owner.guid or not mine.guid or owner.guid==mine.guid)
end
function M:Copy(value,depth,budget)
    if type(value)~="table" then return value end
    depth=(depth or 0)+1;if depth>8 then return nil end
    budget=budget or {left=20000};local out={}
    for k,v in pairs(value) do budget.left=budget.left-1;if budget.left<0 then break end
        if type(k)=="number" or type(k)=="string" then out[k]=self:Copy(v,depth,budget) end
    end
    return out
end
function M:Clear(t) for k in pairs(t) do t[k]=nil end end
function M:NormalizeSettings()
    if type(DeathRollMateDB)~="table" then DeathRollMateDB={} end
    settings=DeathRollMateDB
    if settings.inviteScope==nil and (settings.joinScope=="RAID" or settings.joinScope=="PARTY") then settings.inviteScope=settings.joinScope end
    for k,v in pairs(self.defaults) do if settings[k]==nil then settings[k]=v end end
    if not settings.joinApprovalMigrated144 then settings.requireJoinRequest=true;settings.joinApprovalMigrated144=true end
    if settings.watchScope=="ME" then settings.watchScope="SAY" end
    for k in pairs(enums) do if not self:Enum(k,settings[k]) then settings[k]=self.defaults[k] end end
    for k,v in pairs(self.defaults) do if type(v)=="boolean" and type(settings[k])~="boolean" then settings[k]=v end end
    settings.startRoll=self:Int(settings.startRoll,2,1000000) or 1000
    settings.minRoll=self:Int(settings.minRoll,1,settings.startRoll-1) or 1
    settings.timeoutSeconds=self:Int(settings.timeoutSeconds,0,300) or 10
    local g=self:Int(settings.betGold,0,1000000000) or 0
    local s=self:Int(settings.betSilver,0,1000000000) or 0
    local c=self:Int(settings.betCopper,0,1000000000) or 0
    local sum=g*10000+s*100+c
    if sum>self.MAX_MONEY and not settings.legacyBetBefore210 then settings.legacyBetBefore210={gold=settings.betGold,silver=settings.betSilver,copper=settings.betCopper} end
    local money=math.min(self.MAX_MONEY,sum)
    settings.betGold=math.floor(money/10000);settings.betSilver=math.floor(money/100)%100;settings.betCopper=money%100
    local scale=tonumber(settings.scale);settings.scale=scale and scale==scale and math.min(1.5,math.max(.7,scale)) or 1
    local angle=tonumber(settings.minimapAngle);settings.minimapAngle=angle and angle==angle and math.abs(angle)~=math.huge and angle%360 or 225
    local anchors={CENTER=true,TOP=true,BOTTOM=true,LEFT=true,RIGHT=true,TOPLEFT=true,TOPRIGHT=true,BOTTOMLEFT=true,BOTTOMRIGHT=true}
    for _,prefix in ipairs({"","countdown","settlement"}) do
        local x=prefix=="" and "x" or prefix.."X";local y=prefix=="" and "y" or prefix.."Y"
        for _,key in ipairs({x,y}) do local n=tonumber(settings[key]);settings[key]=n and n==n and math.abs(n)<100000 and n or self.defaults[key] end
        for _,tail in ipairs({"point","relativePoint"}) do local key=prefix=="" and tail or prefix..tail:gsub("^%l",string.upper)
            if not anchors[settings[key]] then settings[key]=self.defaults[key] end
        end
    end
    return settings
end
function M:Settings() if settings~=DeathRollMateDB or not settings then return self:NormalizeSettings() end;return settings end
function M:Rules() return C.rules or self:Settings() end
function M:FreezeRules() C.rules={};for _,k in ipairs(self.ruleKeys) do C.rules[k]=self:Settings()[k] end end
function M:IsPlaying() return C.state=="ARMED" or C.state=="ACTIVE" end
function M:IsRemote() return C.remoteHost~=nil end
function M:IsHost() return C.hostName==self:OwnName() and not C.remoteHost end
function M:Print(message) E:Print(self.displayName..": "..tostring(message)) end
function M:Audit(message)
    C.audit[#C.audit+1]="["..(date and date("%H:%M:%S") or "").."] "..tostring(message)
    if #C.audit>120 then table.remove(C.audit,1) end
end
function M:Warn(message) C.warning=message;if message then self:Print(message) end end
function M:Refresh() if self.Draw then self:Draw() end;if self.UpdateLauncher then self:UpdateLauncher() end end
function M:Sound(kind)
    if not self:Settings().soundEnabled or not PlaySound then return end
    pcall(PlaySound,kind=="warn" and "RaidWarning" or kind=="timeout" and "igQuestFailed" or kind=="result" and "LEVELUPSOUND" or "igMainMenuOptionCheckBoxOn")
end
function M:UnitToken(name)
    name=self:Name(name);if name==self:OwnName() then return "player" end
    for _,u in ipairs({"target","mouseover"}) do if UnitExists(u) and self:Name(UnitName(u))==name then return u end end
    for _,g in ipairs({{"party",GetNumPartyMembers and GetNumPartyMembers() or 0},{"raid",GetNumRaidMembers and GetNumRaidMembers() or 0}}) do
        for i=1,g[2] do local u=g[1]..i;if UnitExists(u) and self:Name(UnitName(u))==name then return u end end
    end
end
function M:RebuildGroups()
    local g={raid={},party={},raidCount=GetNumRaidMembers() or 0,partyCount=GetNumPartyMembers() or 0}
    local mine=self:OwnName();g.raid[mine]=true;g.party[mine]=true
    if g.raidCount>0 then
        local subgroups={};local ownSubgroup
        for i=1,g.raidCount do
            local name,_,sub=GetRaidRosterInfo(i);name=self:Name(name or UnitName("raid"..i))
            if name then g.raid[name]=true;subgroups[name]=sub;if name==mine then ownSubgroup=sub end end
        end
        if ownSubgroup then for name,sub in pairs(subgroups) do if sub==ownSubgroup then g.party[name]=true end end end
    else
        for i=1,g.partyCount do local name=self:Name(UnitName("party"..i));if name then g.party[name]=true end end
    end
    self.groups=g;return g
end
function M:GroupCache()
    local g=self.groups
    if not g or g.raidCount~=(GetNumRaidMembers() or 0) or g.partyCount~=(GetNumPartyMembers() or 0) then return self:RebuildGroups() end
    return g
end
function M:InRaid(name) return self:GroupCache().raid[self:Name(name)]==true end
function M:InParty(name) return self:GroupCache().party[self:Name(name)]==true end
function M:InScope(name,scope)
    if scope=="PARTY" then return self:InParty(name) elseif scope=="RAID" then return self:InRaid(name) elseif scope=="NEARBY" then
        local unit=self:UnitToken(name);if not unit then return false end
        if CheckInteractDistance and CheckInteractDistance(unit,4) then return true end
        local range=UnitInRange and UnitInRange(unit);return range==true or range==1
    end
    return true
end
function M:Bet() local d=self:Rules();return d.betGold*10000+d.betSilver*100+d.betCopper end
function M:ModeName(mode) return ({REVERSE="Reverse",CLASSIC="Classic",ELIMINATION="Elimination",FREE="Free"})[mode] or mode end
function M:BetModeName(mode) return self:T(({POT="Pot",WINNER_TAKES="Winner takes",LOSER_PAYS="Loser pays"})[mode] or mode) end
function M:Money(n) n=math.max(0,math.floor(tonumber(n) or 0));return math.floor(n/10000).."g "..math.floor(n/100)%100 .."s "..n%100 .."c" end
function M:Truncate(text,limit)
    text=tostring(text or "");limit=math.max(0,math.floor(limit));if #text<=limit then return text end
    if limit<=3 then return string.rep(".",limit) end
    local p=math.max(0,limit-3)
    while p>0 and (text:byte(p+1) or 0)>=128 and (text:byte(p+1) or 0)<192 do p=p-1 end
    return text:sub(1,p).."..."
end
function M:Encode(text) return tostring(text or ""):gsub("|","/"):gsub("[\r\n]"," ") end
function M:SafeChat(text)
    local channel=self:Rules().reportChannel
    if channel=="AUTO" then channel=(GetNumRaidMembers() or 0)>0 and "RAID" or (GetNumPartyMembers() or 0)>0 and "PARTY" or "SAY" end
    if channel=="SELF" then self:Print(text);return end
    if channel=="PARTY" and (GetNumPartyMembers() or 0)==0 and (GetNumRaidMembers() or 0)==0 then channel="SAY" end
    if channel=="RAID" and (GetNumRaidMembers() or 0)==0 then channel="SAY" end
    SendChatMessage(self:Truncate(text,255),channel)
end
function M:Changed()
    self:NormalizeSettings();if C.state=="IDLE" then C.rules=nil end
    if self.ApplyPositions then self:ApplyPositions() end
    if self.Restyle then self:Restyle() end
    self:Refresh()
end
function M:Stats() return {state=C.state,participants=#C.order,history=#C.history,audit=#C.audit,peers=C.peerCount,settlement=#C.settlement,timer=C.deadline~=nil} end
