local M=ElvUI[1].DeathRollMate
local C=M.C
local function split(text) local p={};for v in (text.."|"):gmatch("(.-)|") do p[#p+1]=v end;return p end
local function gid(v) return type(v)=="string" and #v>0 and #v<=80 and not v:find("[|%c]") end
function M:MetaTail()
    local ms=C.deadline and math.max(0,math.ceil((C.deadline-GetTime())*1000)) or 0
    return "|3|"..C.epoch.."|"..C.revision.."|"..C.round.."|"..C.rollSerial.."|"..ms
end
function M:ReadMeta(p,index)
    if not p[index] then return {legacy=true} end
    if p[index]~="3" then return nil end
    local epoch=self:Int(p[index+1],0,9007199254740000);local rev=self:Int(p[index+2],0,1000000000)
    local round=self:Int(p[index+3],1,1000000);local event=self:Int(p[index+4],0,1000000000);local ms=self:Int(p[index+5],0,300000)
    if not epoch or not rev or not round or not event or not ms then return nil end
    return {epoch=epoch,revision=rev,round=round,event=event,remaining=ms/1000}
end
function M:Send(message,target,distribution)
    if not self:Settings().commEnabled or type(message)~="string" or #message==0 or #message>255 then return false end
    if target then target=self:Name(target);if not target or target==self:OwnName() then return false end;SendAddonMessage(self.PREFIX,message,"WHISPER",target);return true end
    if distribution then SendAddonMessage(self.PREFIX,message,distribution);return true end
    local raid=(GetNumRaidMembers() or 0)>0;local party=(GetNumPartyMembers() or 0)>0
    if raid or party then SendAddonMessage(self.PREFIX,message,raid and "RAID" or "PARTY") end
    local sent=raid or party
    if self:IsHost() then for _,name in ipairs(C.order) do local p=C.participants[name]
        if name~=self:OwnName() and p and p.accepted and not (raid and self:InRaid(name) or party and self:InParty(name)) then
            SendAddonMessage(self.PREFIX,message,"WHISPER",name);sent=true
        end
    end end
    return sent
end
function M:SendTurn(target)
    if not self:IsHost() or not self:IsPlaying() then return end
    self:Send("TURN|"..C.gameId.."|"..C.state.."|"..C.currentMax.."|"..(C.nextPlayer or "").."|"..(C.locked and 1 or 0)..self:MetaTail(),target)
end
function M:SendRoll(r)
    if not self:IsHost() then return end
    self:Send("ROLL|"..C.gameId.."|"..r.player.."|"..r.roll.."|"..r.low.."|"..r.high.."|"..C.currentMax.."|"..(C.nextPlayer or "").."|"..C.state.."|"..(C.locked and 1 or 0)..self:MetaTail())
end
function M:SendResult(message)
    if not self:IsHost() then return end
    local tail=self:MetaTail();local head="RESULT|"..C.gameId.."|"
    self:Send(head..self:Truncate(self:Encode(message),255-#head-#tail)..tail)
end
function M:SendOut(name,target)
    if self:IsHost() then local head="OUT|"..C.gameId.."|"..name..self:MetaTail().."|";local p=C.participants[name]
        self:Send(head..self:Truncate(self:Encode(p and p.status or "Eliminated"),255-#head),target)
    end
end
function M:SendRemoved(name) if self:IsHost() then self:Send("REMOVED|"..C.gameId.."|"..name..self:MetaTail()) end end
function M:SendCancel() if self:IsHost() then self:Send("CANCEL|"..C.gameId..self:MetaTail()) end end
function M:SendJoined(name,status,target)
    if self:IsHost() then
        local p=C.participants[name];local extra=target and p and ("|"..p.rolls.."|"..(p.last or "").."|"..(p.eliminated and 1 or 0)) or ""
        self:Send("JOINED|"..C.gameId.."|"..name.."|"..self:Encode(status or "Active")..self:MetaTail()..extra,target)
    end
end
function M:SendReject(name,reason,roll,low,high)
    if not self:IsHost() then return end
    local head="REJECT|"..C.gameId.."|"..name.."|";local tail="|"..roll.."|"..low.."|"..high..self:MetaTail()
    self:Send(head..self:Truncate(self:Encode(reason),255-#head-#tail)..tail)
end
function M:OfferPayload(kind)
    local r=self:Rules()
    return (kind or "OFFER").."|"..C.gameId.."|"..self:OwnName().."|"..r.startRoll.."|"..r.minRoll.."|"..r.oneMeans.."|"..(r.timeoutEnabled and r.gameMode~="FREE" and r.timeoutSeconds or 0).."|"..self:Bet().."|"..r.inviteScope.."|"..C.state.."|"..C.currentMax.."|"..(C.nextPlayer or "").."|"..(C.locked and 1 or 0).."|"..r.gameMode.."|"..r.betMode..self:MetaTail()
end
function M:ReadOffer(p,sender)
    if not gid(p[2]) or self:Name(p[3])~=sender then return nil end
    local start=self:Int(p[4],2,1000000);local minimum=self:Int(p[5],1,999999)
    local seconds=self:Int(p[7],0,300);local bet=self:Int(p[8],0,self.MAX_MONEY)
    if not start or not minimum or minimum>=start or not seconds or not bet or not self:Enum("oneMeans",p[6])
        or not self:Enum("inviteScope",p[9]) or (p[10]~="ARMED" and p[10]~="ACTIVE") or not self:Enum("gameMode",p[14]) or not self:Enum("betMode",p[15]) then return nil end
    local maximum=self:Int(p[11],minimum,start);local meta=self:ReadMeta(p,16)
    if not maximum or not meta or (p[13]~="0" and p[13]~="1") or (p[12]~="" and not self:Name(p[12])) then return nil end
    return {gameId=p[2],host=sender,startRoll=start,minRoll=minimum,oneMeans=p[6],timeoutSeconds=seconds,betCopper=bet,
        inviteScope=p[9],state=p[10],expectedMax=maximum,nextPlayer=self:Name(p[12]),locked=p[13]=="1",gameMode=p[14],betMode=p[15],meta=meta,expires=GetTime()+60}
end
function M:Invite()
    if self:IsRemote() then return false end
    if not self:IsPlaying() and not self:NewGame(false) then return false end
    local r=self:Rules();local payload=self:OfferPayload();local sent=false
    if r.inviteScope=="TARGET" then
        if UnitExists("target") and UnitIsPlayer("target") then sent=self:Send(payload,self:Name(UnitName("target"))) end
    elseif r.inviteScope=="RAID" and (GetNumRaidMembers() or 0)>0 then sent=self:Send(payload,nil,"RAID")
    elseif r.inviteScope=="PARTY" then
        if (GetNumRaidMembers() or 0)>0 then
            for i=1,GetNumRaidMembers() do local name=self:Name(UnitName("raid"..i));if name and name~=self:OwnName() and self:InParty(name) then sent=self:Send(payload,name) or sent end end
        elseif (GetNumPartyMembers() or 0)>0 then sent=self:Send(payload,nil,"PARTY") end
    end
    self:Warn(sent and self:T("Invitation sent.") or self:T("No eligible invitation recipient. Select a player or join the chosen group."));self:Refresh();return sent
end
function M:AcceptOffer(offer)
    self:ExpireRequest()
    offer=offer or C.pendingOffer
    if not offer or C.pendingOffer~=offer or GetTime()>offer.expires or self:IsPlaying() or C.requestedHost then return false end
    C.requestSerial=(C.requestSerial or 0)+1;C.requestNonce=self:OwnName()..":"..C.requestSerial..":"..math.floor(GetTime()*1000)
    C.requestedHost=offer.host;C.requestedId=offer.gameId;C.requestedOffer=offer
    if not self:Send("JOINREQ|"..offer.gameId.."|"..self:OwnName().."|3|"..C.requestNonce,offer.host) then C.requestedHost=nil;C.requestedId=nil;C.requestNonce=nil;return false end
    self:Warn(self:T("Join request sent. Waiting for host approval."));self:Refresh();return true
end
function M:ExpireRequest()
    if C.requestedOffer and GetTime()>C.requestedOffer.expires then
        C.requestedHost=nil;C.requestedId=nil;C.requestNonce=nil;C.requestedOffer=nil;C.pendingOffer=nil
        if self.CloseDialog then self:CloseDialog("invite") end
    end
end
function M:ApplyOffer(offer)
    local d=self:Settings()
    d.startRoll=offer.startRoll;d.minRoll=offer.minRoll;d.oneMeans=offer.oneMeans;d.timeoutSeconds=offer.timeoutSeconds
    d.timeoutEnabled=offer.timeoutSeconds>0;d.gameMode=offer.gameMode;d.betMode=offer.betMode;d.inviteScope=offer.inviteScope
    d.betGold=math.floor(offer.betCopper/10000);d.betSilver=math.floor(offer.betCopper/100)%100;d.betCopper=offer.betCopper%100
    self:FreezeRules();C.remoteHost=offer.host;C.hostName=nil;C.gameId=offer.gameId;C.state=offer.state
    C.currentMax=offer.expectedMax;C.nextPlayer=offer.nextPlayer;C.locked=offer.locked;d.lockParticipants=C.locked
    C.protocol=offer.meta.legacy and 2 or 3;C.epoch=offer.meta.epoch or 0;C.remoteRevision=offer.meta.revision or 0
    C.revision=C.remoteRevision;C.round=offer.meta.round or 1;C.rollSerial=offer.meta.event or 0
    C.sessionTouched=true;C.terminalRevision=nil;C.turnKey=nil;C.expiredTurn=nil;self:AddParticipant(self:OwnName(),"Accepted")
end
-- Bulk reconnect traffic has its own bounded, session-owned stream. Control
-- messages keep their existing ordering/latency; history cannot flood one frame.
local syncFrame
function M:ClearSyncQueue()
    self.syncJobs={};self.syncOrder={};self.syncCursor=1
    if syncFrame then syncFrame:Hide() end
end
function M:BuildSync(target)
    local job={target=target,gameId=C.gameId,epoch=C.epoch,revision=C.revision,index=1,packets={}}
    local function add(body,suffix,note)job.packets[#job.packets+1]={body=body,suffix=suffix or "",note=note}end
    for _,name in ipairs(C.order) do local p=C.participants[name]
        if p then
            add("JOINED|"..C.gameId.."|"..name.."|"..self:Encode(p.status or "Active"),
                "|"..p.rolls.."|"..(p.last or "").."|"..(p.eliminated and 1 or 0))
            if p.eliminated then add("OUT|"..C.gameId.."|"..name,"|"..self:Encode(p.status or "Eliminated")) end
        end
    end
    add("HTOTAL|"..C.gameId.."|"..#C.history)
    for i,h in ipairs(C.history) do
        add("HENTRY|"..C.gameId.."|"..i.."|"..h.player.."|"..(h.roll or "").."|"..(h.low or "").."|"..(h.high or "").."|"..(h.kind or "roll").."|"..self:Encode(h.stamp or "").."|",nil,self:Encode(h.note or ""))
    end
    add("TURN|"..C.gameId.."|"..C.state.."|"..C.currentMax.."|"..(C.nextPlayer or "").."|"..(C.locked and 1 or 0))
    return job
end
function M:QueueSync(target)
    target=self:Name(target)
    local p=target and C.participants[target]
    if not self:IsHost() or not self:IsPlaying() or not p or not p.accepted or target==self:OwnName() then return false end
    if not self.syncJobs then self:ClearSyncQueue() end
    local old=self.syncJobs[target]
    if old and old.gameId==C.gameId and old.epoch==C.epoch then return true end
    -- At most one stream per accepted participant (the game caps this at50).
    self.syncJobs[target]=self:BuildSync(target)
    if not old then self.syncOrder[#self.syncOrder+1]=target end
    if not syncFrame then
        syncFrame=CreateFrame("Frame");self.syncFrame=syncFrame
        syncFrame:SetScript("OnUpdate",function()M:PumpSync()end)
    end
    syncFrame:Show();return true
end
function M:PumpSync()
    local now=GetTime()
    if now<(self.syncNext or 0) then return end
    self.syncNext=now+.25 -- discard missed windows: never catch up after a stall
    local packets,bytes,visited=0,0,0
    local order=self.syncOrder or {}
    while #order>0 and packets<2 and visited<50 do
        self.syncCursor=self.syncCursor or 1
        if self.syncCursor>#order then self.syncCursor=1 end
        local target=order[self.syncCursor];local job=self.syncJobs[target]
        local p=C.participants[target]
        if not job or not self:IsHost() or not self:IsPlaying() or not self:Settings().commEnabled
            or job.gameId~=C.gameId or job.epoch~=C.epoch or not p or not p.accepted then
            self.syncJobs[target]=nil;table.remove(order,self.syncCursor)
        else
            -- Do not continue a stale roster after join/leave/roll/elimination.
            if job.revision~=C.revision then job=self:BuildSync(target);self.syncJobs[target]=job end
            local entry=job.packets[job.index];local tail=self:MetaTail()
            local message
            if entry.note~=nil then message=entry.body..self:Truncate(entry.note,255-#entry.body-#tail)..tail
            elseif entry.body:sub(1,4)=="OUT|" then
                message=entry.body..tail.."|"..self:Truncate(entry.suffix:sub(2),254-#entry.body-#tail)
            else message=entry.body..tail..entry.suffix end
            local cost=#message+#self.PREFIX+40
            if bytes+cost>320 then break end
            if self:Send(message,target) then packets=packets+1;bytes=bytes+cost end
            job.index=job.index+1
            if job.index>#job.packets then self.syncJobs[target]=nil;table.remove(order,self.syncCursor)
            else self.syncCursor=self.syncCursor+1 end
        end
        visited=visited+1
    end
    self.syncLastPackets=packets;self.syncLastBytes=bytes
    if #order==0 and syncFrame then syncFrame:Hide() end
end
function M:SyncRoster(target)
    if target then return self:QueueSync(target) end
    if not self:IsHost() then return end
    for _,name in ipairs(C.order) do local p=C.participants[name]
        self:SendJoined(name,p.status)
        if p.eliminated then self:SendOut(name) end
    end
end
function M:SyncHistory(target) return self:QueueSync(target) end
function M:AcceptJoin(data)
    if not data or not self:IsHost() or not self:IsPlaying() or data.gameId~=C.gameId or C.pendingRequests[data.requester]~=data then return false end
    local existing=C.participants[data.requester]
    local valid=GetTime()<=data.expires and not C.locked and not (existing and existing.eliminated) and (#C.order<50 or existing)
    C.pendingRequests[data.requester]=nil
    local nonce=data.nonce and "|3|"..data.nonce or ""
    if not valid then self:Send("JOINACK|"..C.gameId.."|"..data.requester.."|DENY"..nonce,data.requester);return false end
    self:AddParticipant(data.requester,"Accepted");self:Touch()
    self:Send("JOINACK|"..C.gameId.."|"..data.requester.."|OK"..nonce,data.requester)
    self:SendJoined(data.requester,"Accepted");self:SyncRoster(data.requester)
    -- A new participant never starts/restarts the host's current clock.
    if C.state=="ACTIVE" and not C.nextPlayer and #self:ActiveNames()>=2 then C.nextPlayer=self:NextPlayer(C.lastPlayer) end
    self:SendTurn();self:SaveSession();self:Refresh();return true
end
function M:DenyJoin(data)
    if not data or C.pendingRequests[data.requester]~=data or data.gameId~=C.gameId then return end
    C.pendingRequests[data.requester]=nil
    self:Send("JOINACK|"..C.gameId.."|"..data.requester.."|DENY"..(data.nonce and "|3|"..data.nonce or ""),data.requester)
end
function M:AcceptHostMeta(meta,kind)
    if not meta or (C.protocol==3 and meta.legacy) then return false end
    if not meta.legacy then
        if meta.epoch~=C.epoch or meta.revision<(C.remoteRevision or 0) then return false end
        if C.state=="DONE" and (kind=="TURN" or meta.revision~=(C.terminalRevision or C.remoteRevision)) then return false end
        C.remoteRevision=meta.revision;C.revision=meta.revision;C.round=meta.round;C.rollSerial=meta.event
    elseif C.state=="DONE" and kind~="ROLL" and kind~="OUT" then return false end
    return true
end
function M:Seen(key)
    if C.seen[key] then return true end
    C.seen[key]=true;C.seenOrder[#C.seenOrder+1]=key
    if #C.seenOrder>128 then C.seen[table.remove(C.seenOrder,1)]=nil end
    return false
end
function M:SendResume(target)
    if not self:IsHost() or not self:IsPlaying() then return end
    local payload=self:OfferPayload("RESUME")
    if target then self:Send(payload,target) else for _,n in ipairs(C.order) do local p=C.participants[n];if n~=self:OwnName() and p.accepted then self:Send(payload,n) end end end
end
function M:AcceptResume(offer)
    if not offer or C.pendingResume~=offer or offer.host~=C.remoteHost or offer.gameId~=C.gameId or GetTime()>offer.expires then return false end
    self:StopTimeout();self:Clear(C.participants);self:Clear(C.order);self:Clear(C.seen);self:Clear(C.seenOrder)
    self:ApplyOffer(offer);C.pendingResume=nil;C.recovering=true
    self:Send("RESUMEACK|"..C.gameId.."|"..C.epoch.."|"..self:OwnName(),C.remoteHost)
    self:SaveSession();self:Refresh();return true
end
function M:Receive(prefix,message,distribution,sender)
    if prefix~=self.PREFIX or not self:Settings().commEnabled or type(message)~="string" or #message==0 or #message>255 then return end
    sender=self:Name(sender);if not sender or sender==self:OwnName() then return end
    self:ExpireRequest()
    local p=split(message);local kind=p[1]
    if kind=="HELLO" or kind=="VERSION" then
        if not C.peers[sender] and C.peerCount>=50 then return end
        if kind=="HELLO" and C.helloTimes[sender] and GetTime()-C.helloTimes[sender]<5 then return end
        if not C.peers[sender] then C.peerCount=C.peerCount+1 end
        C.peers[sender]=self:Truncate(p[3] or "unknown",40)
        if kind=="HELLO" then C.helloTimes[sender]=GetTime();self:Send("VERSION|-|"..self.version,sender) end
        self:Refresh();return
    end
    if kind=="OFFER" then
        if self:IsPlaying() or C.requestedHost or not self:Settings().acceptRemoteSync then return end
        local offer=self:ReadOffer(p,sender);if not offer then return end
        if C.pendingOffer and C.pendingOffer.host==sender and C.pendingOffer.gameId==offer.gameId and GetTime()<C.pendingOffer.expires then return end
        C.pendingOffer=offer;self:Popup("invite",offer);self:Refresh();return
    end
    if kind=="JOINREQ" then
        if not self:IsHost() or not self:IsPlaying() or p[2]~=C.gameId or self:Name(p[3])~=sender then return end
        local now=GetTime();local count=0
        for name,r in pairs(C.pendingRequests) do if now>r.expires then C.pendingRequests[name]=nil else count=count+1 end end
        if count>=50 or C.pendingRequests[sender] then return end
        local nonce=p[4]=="3" and p[5] or nil
        if p[4] and (p[4]~="3" or not nonce or #nonce==0 or #nonce>64) then return end
        local data={gameId=C.gameId,requester=sender,expires=now+30,nonce=nonce};C.pendingRequests[sender]=data
        if C.locked or (#C.order>=50 and not C.participants[sender]) then self:DenyJoin(data)
        elseif self:Rules().requireJoinRequest then self:Popup("approval",data)
        else self:AcceptJoin(data) end
        return
    end
    if kind=="JOINACK" then
        if sender~=C.requestedHost or p[2]~=C.requestedId or self:Name(p[3])~=self:OwnName() or (p[4]~="OK" and p[4]~="DENY") then return end
        if p[5] and (p[5]~="3" or p[6]~=C.requestNonce) then return end
        local offer=C.requestedOffer;if not offer or GetTime()>offer.expires then return end
        if p[4]=="OK" then
            if #C.settlement>0 then self:Settings().previousSettlement={owner=self:Owner(),entries=self:Copy(C.settlement),savedAt=time(),gameId=C.gameId} end
            self:ClearGame(false);self:ApplyOffer(offer);self:StopTimeout();self:SaveSession()
        else C.requestedHost=nil;C.requestedId=nil;C.requestNonce=nil;self:Warn(self:T("Join denied by host.")) end
        C.pendingOffer=nil;C.requestedOffer=nil;if self.CloseDialog then self:CloseDialog("invite") end
        self:Refresh();return
    end
    if kind=="RESYNC" then
        if self:IsHost() and p[2]==C.gameId and self:Name(p[3])==sender and C.participants[sender] and C.participants[sender].accepted then self:SendResume(sender) end
        return
    end
    if kind=="RESUMEACK" then
        if self:IsHost() and self:IsPlaying() and p[2]==C.gameId and tonumber(p[3])==C.epoch and self:Name(p[4])==sender and C.participants[sender] and C.participants[sender].accepted then self:QueueSync(sender) end
        return
    end
    if kind=="LEAVE" then if self:IsHost() and p[2]==C.gameId and self:Name(p[3])==sender then self:Admin("remove",sender) end;return end
    if not C.remoteHost or sender~=C.remoteHost or p[2]~=C.gameId or not self:Settings().acceptRemoteSync then return end
    if kind=="RESUME" then
        local offer=self:ReadOffer(p,sender)
        if not offer or offer.meta.legacy or offer.meta.epoch<C.epoch then return end
        C.pendingResume=offer;if C.recovering then self:AcceptResume(offer) else self:Popup("resume",offer) end;return
    end
    if kind=="TURN" then
        local maximum=self:Int(p[4],self:Rules().minRoll,self:Rules().startRoll);local nextName=self:Name(p[5]);local meta=self:ReadMeta(p,7)
        if not maximum or (p[3]~="ACTIVE" and p[3]~="ARMED") or (p[5]~="" and not nextName) or (p[6]~="0" and p[6]~="1") then return end
        if meta and meta.legacy and C.currentMax and maximum>C.currentMax and not (self:Rules().gameMode=="ELIMINATION" and C.allowLegacyRound) then return end
        if not self:AcceptHostMeta(meta,kind) then return end
        local same=C.state==p[3] and C.currentMax==maximum and C.nextPlayer==nextName
        C.state=p[3];C.currentMax=maximum;C.nextPlayer=nextName;C.locked=p[6]=="1";self:Settings().lockParticipants=C.locked
        local key=meta.legacy and (C.state..":"..maximum..":"..tostring(nextName)) or (meta.epoch..":"..meta.revision..":"..meta.round)
        if not same or not C.turnKey then self:StartTimeout(nextName,nextName and "TURN" or "JOIN",meta.legacy and nil or meta.remaining,key) end
        C.recovering=nil;C.sessionTouched=true;self:SaveSession();self:Refresh();return
    end
    if kind=="ROLL" then
        local name=self:Name(p[3]);local roll=self:Int(p[4],1,1000000);local low=self:Int(p[5],1,1000000);local high=low and self:Int(p[6],low,self:Rules().startRoll)
        local maximum=self:Int(p[7],self:Rules().minRoll,self:Rules().startRoll);local nextName=self:Name(p[8]);local meta=self:ReadMeta(p,11)
        if not name or not roll or not low or not high or roll<low or roll>high or not maximum or (p[8]~="" and not nextName)
            or (p[9]~="ACTIVE" and p[9]~="DONE") or (p[10]~="0" and p[10]~="1") then return end
        if meta and meta.legacy and C.state~="DONE" and C.currentMax and high~=C.currentMax then return end
        if not self:AcceptHostMeta(meta,kind) then return end
        local event=meta.legacy and message or (meta.epoch..":"..meta.revision..":"..meta.event)
        if C.seen[event] or (#C.order>=50 and not C.participants[name]) then return end
        if meta.legacy and C.state=="DONE" and p[9]~="DONE" then return end
        self:Seen(event);local participant=self:AddParticipant(name,"Active")
        participant.rolls=participant.rolls+1;participant.last=roll;participant.accepted=true
        participant.eliminated=roll<=self:Rules().minRoll and self:Rules().oneMeans=="LOSE"
        if participant.eliminated then participant.status="Rolled minimum" end
        C.lastPlayer=name;C.lastRoll=roll;C.lastRange="("..low.."-"..high..")";C.currentMax=maximum;C.nextPlayer=nextName;C.locked=p[10]=="1"
        self:Settings().lockParticipants=C.locked;self:History(name,roll,low,high,nil,"roll")
        if C.state~="DONE" then C.state=p[9] end
        C.allowLegacyRound=participant.eliminated
        if C.state=="DONE" then C.terminalRevision=C.remoteRevision;self:StopTimeout()
        else self:StartTimeout(nextName,nextName and "TURN" or "JOIN",meta.legacy and nil or meta.remaining,meta.legacy and (C.state..":"..maximum..":"..tostring(nextName)) or event) end
        C.sessionTouched=true;self:SaveSession();self:Refresh();return
    end
    if kind=="JOINED" then
        local name=self:Name(p[3]);local meta=self:ReadMeta(p,5)
        local rolls=p[11] and self:Int(p[11],0,1000000000);local last=p[12] and p[12]~="" and self:Int(p[12],1,1000000)
        if not name or not p[4] or #p[4]>80 or p[11] and (not rolls or p[12]~="" and not last or (p[13]~="0" and p[13]~="1")) or not self:AcceptHostMeta(meta,kind) then return end
        local participant=self:AddParticipant(name,p[4])
        if participant and rolls then participant.rolls=rolls;participant.last=last;participant.eliminated=p[13]=="1" end
        C.sessionTouched=true;self:SaveSession();self:Refresh();return
    end
    if kind=="HTOTAL" then
        local total=self:Int(p[3],0,50);local meta=self:ReadMeta(p,4)
        if not total or not meta or meta.legacy or not self:AcceptHostMeta(meta,kind) then return end
        C.pendingHistory={epoch=meta.epoch,revision=meta.revision,total=total,items={},count=0}
        if total==0 then self:Clear(C.history);C.pendingHistory=nil;self:SaveSession();self:Refresh() end
        return
    end
    if kind=="HENTRY" then
        local pending=C.pendingHistory;local index=self:Int(p[3],1,50);local name=self:Name(p[4]);local meta=self:ReadMeta(p,11)
        local roll=p[5]~="" and self:Int(p[5],1,1000000) or nil;local low=p[6]~="" and self:Int(p[6],1,1000000) or nil;local high=p[7]~="" and self:Int(p[7],1,1000000) or nil
        if not pending or not index or index>pending.total or not name or not meta or meta.legacy or meta.epoch~=pending.epoch or meta.revision~=pending.revision
            or p[5]~="" and not roll or p[6]~="" and not low or p[7]~="" and not high or not p[8] or #p[8]>20 or not p[9] or #p[9]>32 or not p[10]
            or not self:AcceptHostMeta(meta,kind) then return end
        if not pending.items[index] then pending.count=pending.count+1 end
        pending.items[index]={player=name,roll=roll,low=low,high=high,kind=p[8],stamp=p[9],note=p[10]~="" and p[10] or nil}
        if pending.count==pending.total then
            self:Clear(C.history);for i=1,pending.total do C.history[i]=pending.items[i] end;C.pendingHistory=nil
            C.sessionTouched=true;self:SaveSession();self:Refresh()
        end
        return
    end
    if kind=="OUT" or kind=="REMOVED" then
        local name=self:Name(p[3]);local meta=self:ReadMeta(p,4)
        if not name or not C.participants[name] or not self:AcceptHostMeta(meta,kind) then return end
        if kind=="OUT" then
            local reason=not meta.legacy and p[10] and self:Truncate(p[10],80) or "Eliminated"
            if not C.participants[name].eliminated then self:History(name,nil,nil,nil,reason,"out") end
            C.participants[name].eliminated=true;C.participants[name].status=reason;C.allowLegacyRound=true
        else C.participants[name]=nil;for i=#C.order,1,-1 do if C.order[i]==name then table.remove(C.order,i) end end end
        C.sessionTouched=true;self:SaveSession();self:Refresh();return
    end
    if kind=="RESULT" then
        local meta=self:ReadMeta(p,4)
        if not p[3] or #p[3]==0 or not self:AcceptHostMeta(meta,kind) then return end
        if C.result==p[3] and C.state=="DONE" then return end
        C.result=p[3];C.state="DONE";C.nextPlayer=nil;C.terminalRevision=C.remoteRevision;self:StopTimeout();self:InvalidatePending()
        C.sessionTouched=true;self:SaveSession();self:Refresh();return
    end
    if kind=="CANCEL" then
        if not self:AcceptHostMeta(self:ReadMeta(p,3),kind) then return end
        self:ClearGame(true);C.sessionTouched=true;self:SaveSession();self:Warn(self:T("Host cancelled this game."));self:Refresh();return
    end
    if kind=="REJECT" then
        if not self:Name(p[3]) or not p[4] or not self:AcceptHostMeta(self:ReadMeta(p,8),kind) then return end
        C.warning=p[4];self:History(self:Name(p[3]),tonumber(p[5]),tonumber(p[6]),tonumber(p[7]),p[4],"rejected");self:Refresh()
    end
end
function M:CheckVersions()
    local now=GetTime();if C.lastVersionCheck and now-C.lastVersionCheck<5 then return false end;C.lastVersionCheck=now
    return self:Send("HELLO|-|"..self.version)
end
