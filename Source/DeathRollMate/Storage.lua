local M=ElvUI[1].DeathRollMate
local C=M.C
local states={IDLE=true,ARMED=true,ACTIVE=true,DONE=true}
local function text(v,n) return type(v)=="string" and M:Truncate(v,n or 255) or nil end
function M:ReadSavedRules(raw)
    local r={};raw=type(raw)=="table" and raw or {}
    for _,k in ipairs(self.ruleKeys) do
        local v=raw[k];if v==nil then v=self:Settings()[k] end
        if type(self.defaults[k])=="boolean" and type(v)~="boolean" then return nil end
        if ({gameMode=true,oneMeans=true,betMode=true,watchScope=true,inviteScope=true,reportChannel=true})[k] and not self:Enum(k,v) then return nil end
        r[k]=v
    end
    if not self:Int(r.startRoll,2,1000000) or not self:Int(r.minRoll,1,r.startRoll-1) or not self:Int(r.timeoutSeconds,0,300) then return nil end
    if not self:Int(r.betGold,0,100000) or not self:Int(r.betSilver,0,99) or not self:Int(r.betCopper,0,99)
        or r.betGold*10000+r.betSilver*100+r.betCopper>self.MAX_MONEY then return nil end
    return r
end
function M:ReadLedger(raw,gid)
    local entries,ids={},{}
    if type(raw)~="table" then return entries end
    for i=1,math.min(1250,#raw) do
        local e=raw[i]
        if type(e)=="table" then
            local from,to=self:Name(e.from),self:Name(e.to);local amount=self:Int(e.amount,1,self.MAX_MONEY)
            local id=text(e.id,120) or (gid or "legacy")..":"..i
            if from and to and from~=to and amount and not ids[id] then
                entries[#entries+1]={id=id,from=from,to=to,amount=amount,reason=text(e.reason,120),paid=e.paid==true};ids[id]=true
            end
        end
    end
    return entries
end
function M:ValidateSnapshot(raw)
    if type(raw)~="table" or not states[raw.state] then return nil,self:T("Invalid saved game.") end
    if raw.owner~=nil and (type(raw.owner)~="table" or not self:Name(raw.owner.character) or type(raw.owner.realm)~="string" or #raw.owner.realm>80
        or raw.owner.guid~=nil and (type(raw.owner.guid)~="string" or #raw.owner.guid>80)) then return nil,self:T("Invalid saved game.") end
    local rules=self:ReadSavedRules(raw.settings);if not rules then return nil,self:T("Invalid saved rules.") end
    local s={schema=3,version=self.version,state=raw.state,settings=rules,participants={},participantOrder={},history={},auditLog={},
        savedAt=self:Int(raw.savedAt,0,9999999999999) or 0,owner=self:Copy(raw.owner),hostName=self:Name(raw.hostName),remoteHost=self:Name(raw.remoteHost),
        gameId=text(raw.gameId,80),epoch=self:Int(raw.epoch,0,9007199254740000) or 0,revision=self:Int(raw.revision,0,1000000000) or 0,
        round=self:Int(raw.round,1,1000000) or 1,rollSerial=self:Int(raw.rollSerial,0,1000000000) or 0,locked=raw.locked==true,
        lastPlayer=self:Name(raw.lastPlayer),lastRoll=self:Int(raw.lastRoll,1,1000000),lastRange=text(raw.lastRange,64),
        warningText=text(raw.warningText),resultText=text(raw.resultText,1000),nextPlayer=self:Name(raw.nextPlayer)}
    if s.state=="ACTIVE" or s.state=="ARMED" then
        s.currentMax=self:Int(raw.currentMax,rules.minRoll,rules.startRoll)
        if not s.currentMax or not s.gameId or not (s.hostName or s.remoteHost) then return nil,self:T("Invalid saved game.") end
    else s.currentMax=self:Int(raw.currentMax,rules.minRoll,rules.startRoll) end
    local order=type(raw.participantOrder)=="table" and raw.participantOrder or {}
    local map=type(raw.participants)=="table" and raw.participants or {}
    if #order>50 then return nil,self:T("Invalid saved game.") end
    local count=0;for _ in pairs(map) do count=count+1;if count>50 then return nil,self:T("Invalid saved game.") end end
    for i=1,math.min(50,#order) do
        local name=self:Name(order[i]);local p=name and (map[order[i]] or map[name])
        if name and type(p)=="table" and not s.participants[name] then
            s.participantOrder[#s.participantOrder+1]=name
            s.participants[name]={name=name,rolls=self:Int(p.rolls,0,1000000000) or 0,last=self:Int(p.last,1,1000000),
                status=text(p.status,80) or "Active",eliminated=p.eliminated==true,accepted=p.accepted==true,requested=false}
        end
    end
    if #s.participantOrder~=#order or count~=#s.participantOrder then return nil,self:T("Invalid saved game.") end
    if s.hostName and s.state~="IDLE" and not s.participants[s.hostName] then return nil,self:T("Invalid saved game.") end
    if s.nextPlayer and (not s.participants[s.nextPlayer] or s.participants[s.nextPlayer].eliminated) then return nil,self:T("Invalid next player in saved game.") end
    local history=type(raw.history)=="table" and raw.history or {}
    for i=math.max(1,#history-49),#history do local h=history[i]
        if type(h)=="table" and self:Name(h.player) then
            s.history[#s.history+1]={player=self:Name(h.player),roll=self:Int(h.roll,1,1000000),low=self:Int(h.low,1,1000000),high=self:Int(h.high,1,1000000),
                note=text(h.note,200),kind=text(h.kind,20) or (h.roll=="TIMEOUT" and "out" or "roll"),stamp=text(h.stamp,32)}
        end
    end
    local audit=type(raw.auditLog)=="table" and raw.auditLog or {}
    for i=math.max(1,#audit-119),#audit do if type(audit[i])=="string" then s.auditLog[#s.auditLog+1]=text(audit[i],500) end end
    s.settlement=self:ReadLedger(raw.settlement,s.gameId);s.protocol=raw.protocol==3 and 3 or 2
    s.role=s.remoteHost and "FOLLOWER" or s.hostName and "HOST" or "LOCAL"
    if raw.locked==nil and type(raw.settings)=="table" then s.locked=raw.settings.lockParticipants==true end
    return s
end
function M:SaveSession()
    if not C.sessionTouched then return end
    local d=self:Settings()
    if C.state=="IDLE" and #C.settlement==0 then
        if type(d.lastSession)~="table" or self:IsOwner(d.lastSession.owner) then d.lastSession=nil end
        return
    end
    local rules={};for _,k in ipairs(self.ruleKeys) do rules[k]=self:Rules()[k] end
    d.lastSession={schema=3,version=self.version,owner=self:Owner(),savedAt=time(),state=C.state,currentMax=C.currentMax,
        lastPlayer=C.lastPlayer,lastRoll=C.lastRoll,lastRange=C.lastRange,warningText=C.warning,resultText=C.result,nextPlayer=C.nextPlayer,
        hostName=C.hostName,remoteHost=C.remoteHost,gameId=C.gameId,epoch=C.epoch,revision=C.revision,round=C.round,rollSerial=C.rollSerial,
        participants=self:Copy(C.participants),participantOrder=self:Copy(C.order),history=self:Copy(C.history),auditLog=self:Copy(C.audit),
        settings=rules,settlement=self:Copy(C.settlement),locked=C.locked,protocol=C.protocol or 3,role=self:IsRemote() and "FOLLOWER" or self:IsHost() and "HOST" or "LOCAL"}
end
function M:RestoreInfo()
    local raw=self:Settings().lastSession
    local s,err=self:ValidateSnapshot(raw)
    if not s then return nil,err end
    local mine=self:IsOwner(s.owner)
    local adopt=not s.owner and not s.remoteHost and s.hostName==self:OwnName()
    local message=not mine and self:T(s.owner and "This save belongs to another character." or "Confirm the owner of this legacy save before continuing.") or nil
    return s,message,mine,adopt
end
function M:AdoptLegacySnapshot()
    local d=self:Settings();local s,_,_,adopt=self:RestoreInfo()
    if not adopt or self:IsPlaying() then return false end
    if not d.legacyLastSession then d.legacyLastSession=d.lastSession end
    local bound=self:Copy(d.lastSession);bound.owner=self:Owner();d.lastSession=bound
    return true
end
function M:RestoreSession()
    if self:IsPlaying() then self:Warn(self:T("Finish or cancel the current game first."));return false end
    local s,err,mine=self:RestoreInfo()
    if not s or not mine then self:Warn(err or self:T("This save belongs to another character."));return false end
    if not self:Settings().legacyLastSession and type(self:Settings().lastSession)=="table" and not self:Settings().lastSession.schema then self:Settings().legacyLastSession=self:Settings().lastSession end
    self:ClearGame(false)
    local d=self:Settings();for _,k in ipairs(self.ruleKeys) do d[k]=s.settings[k] end
    self:NormalizeSettings();self:FreezeRules()
    for _,pair in ipairs({{C.participants,s.participants},{C.order,s.participantOrder},{C.history,s.history},{C.audit,s.auditLog},{C.settlement,s.settlement}}) do
        for k,v in pairs(pair[2]) do pair[1][k]=self:Copy(v) end
    end
    C.state=s.state;C.currentMax=s.currentMax;C.lastPlayer=s.lastPlayer;C.lastRoll=s.lastRoll;C.lastRange=s.lastRange
    C.warning=s.warningText;C.result=s.resultText;C.nextPlayer=s.nextPlayer;C.hostName=s.hostName;C.remoteHost=s.remoteHost;C.gameId=s.gameId
    C.epoch=s.epoch;C.round=s.round;C.revision=s.revision;C.rollSerial=s.rollSerial;C.locked=s.locked;d.lockParticipants=C.locked
    C.protocol=s.protocol
    C.sessionTouched=true
    if C.state=="ACTIVE" or C.state=="ARMED" then
        if self:IsHost() then
            C.serial=C.serial+1;C.epoch=math.max(s.epoch+1,time()*1000+C.serial);C.revision=1
            if C.state=="ACTIVE" then self:StartTimeout(C.nextPlayer,"TURN") end
            self:SendResume()
        elseif self:IsRemote() then C.recovering=true;C.remoteRevision=s.revision;self:Send("RESYNC|"..C.gameId.."|"..self:OwnName(),C.remoteHost)
        else self:ClearGame(true);return false end
    end
    self:Audit(self:T("Saved game restored."));self:SaveSession();self:Refresh();return true
end
function M:DiscardSession(confirmed)
    if self:IsPlaying() then return false end
    if not confirmed then local raw=self:Settings().lastSession;return self:Confirm("discard",function() if M:Settings().lastSession==raw then M:DiscardSession(true) end end) end
    self:Settings().lastSession=nil;self:Refresh();return true
end
function M:GetLedger()
    if self:IsRemote() then return C.settlement,false,false end
    if #C.settlement>0 then return C.settlement,not self:IsRemote(),false end
    local previous=self:Settings().previousSettlement
    if type(previous)=="table" and self:IsOwner(previous.owner) and type(previous.entries)=="table" then
        if self.validatedPrevious~=previous then
            local entries=self:ReadLedger(previous.entries,previous.gameId)
            if #entries~=#previous.entries and not self:Settings().legacyPreviousSettlement then self:Settings().legacyPreviousSettlement=previous.entries end
            previous.entries=entries;previous.result=text(previous.result,1000);self.validatedPrevious=previous
        end
        return previous.entries,true,true
    end
    return C.settlement,not self:IsRemote(),false
end
function M:SetPaid(id,paid)
    local entries,writable,previous=self:GetLedger();if not writable or type(paid)~="boolean" then return false end
    for _,e in ipairs(entries) do if e.id==id then e.paid=paid;if not previous then C.sessionTouched=true;self:SaveSession() end;self:Refresh();return true end end
    return false
end
