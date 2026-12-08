local M=ElvUI[1].DeathRollMate
local C=M.C
function M:AddParticipant(name,status)
    name=self:Name(name);if not name then return nil end
    local p=C.participants[name]
    if not p then
        if #C.order>=self.MAX_PLAYERS then return nil end
        p={name=name,rolls=0,status=status or "Active",eliminated=false,accepted=false}
        C.participants[name]=p;C.order[#C.order+1]=name
    end
    if status then p.status=status end
    if status=="Accepted" or status=="Host" or status=="Active" then p.accepted=true;p.requested=false end
    if status=="Requested" then p.requested=true end
    return p
end
function M:ActiveNames(except)
    local names={};except=self:Name(except)
    for _,n in ipairs(C.order) do local p=C.participants[n];if p and not p.eliminated and n~=except then names[#names+1]=n end end
    return names
end
function M:NextPlayer(after)
    local start=1
    for i,n in ipairs(C.order) do if n==self:Name(after) then start=i+1;break end end
    for offset=0,#C.order-1 do local n=C.order[(start+offset-1)%#C.order+1];local p=C.participants[n];if p and not p.eliminated then return n end end
end
function M:History(name,roll,low,high,note,kind)
    C.history[#C.history+1]={player=name,roll=roll,low=low,high=high,note=note,kind=kind or "roll",stamp=date and date("%H:%M:%S") or ""}
    if #C.history>50 then table.remove(C.history,1) end
end
function M:Touch() C.revision=C.revision+1;C.sessionTouched=true end
function M:StopTimeout()
    C.deadline=nil;C.timeoutStart=nil;C.timeoutTarget=nil;C.timeoutKind=nil
    self.frame:SetScript("OnUpdate",nil)
    if self.DrawTimer then self:DrawTimer() end
end
function M:StartTimeout(target,kind,remaining,key)
    local r=self:Rules()
    if not r.timeoutEnabled or r.gameMode=="FREE" or r.timeoutSeconds<=0 or C.state~="ACTIVE" then self:StopTimeout();return end
    if self:IsRemote() and (not C.participants[self:OwnName()] or not C.participants[self:OwnName()].accepted) then return end
    key=key or C.epoch..":"..C.revision..":"..C.round
    if self:IsRemote() and C.turnKey==key then return end
    C.turnKey=key;C.expiredTurn=nil;C.lastTick=0;C.soundSecond=nil
    local seconds=remaining~=nil and math.max(0,math.min(r.timeoutSeconds,remaining)) or r.timeoutSeconds
    if seconds==0 and self:IsRemote() then C.expiredTurn=key;self:StopTimeout();return end
    C.timeoutStart=GetTime();C.deadline=C.timeoutStart+seconds;C.timeoutTarget=target;C.timeoutKind=kind or "TURN"
    self.frame:SetScript("OnUpdate",function(_,elapsed) M:Tick(elapsed) end)
    if self.DrawTimer then self:DrawTimer() end
end
function M:Remaining() return C.deadline and math.max(0,math.ceil(C.deadline-GetTime())) or nil end
function M:Tick(elapsed)
    if not C.deadline then self.frame:SetScript("OnUpdate",nil);return end
    if GetTime()>=C.deadline then self:Timeout();return end
    C.lastTick=C.lastTick+(elapsed or 0)
    if C.lastTick>=.1 then
        C.lastTick=0;local n=self:Remaining()
        if n and n<=3 and n~=C.soundSecond then C.soundSecond=n;self:Sound("warn") end
        if self.DrawTimer then self:DrawTimer() end
    end
end
function M:AddPayment(from,to,amount,reason)
    from=self:Name(from);to=self:Name(to);amount=self:Int(amount,1,self.MAX_MONEY)
    if not from or not to or from==to or not amount or #C.settlement>=1250 then return end
    C.settlement[#C.settlement+1]={id=(C.gameId or "local")..":"..(#C.settlement+1),from=from,to=to,amount=amount,reason=reason,paid=false}
end
function M:Settle(who,winner)
    local bet=self:Bet();if bet<=0 then return end
    if self:Rules().gameMode~="ELIMINATION" then self:Clear(C.settlement) end
    for _,other in ipairs(self:ActiveNames(who)) do
        self:AddPayment(winner and other or who,winner and who or other,bet,winner and "Winner takes bet" or "Loser pays bet")
    end
end
function M:LedgerSummary()
    local total=0;for _,p in ipairs(C.settlement) do total=total+p.amount end
    return #C.settlement>0 and self:T("%d payments; total %s. /dr settlement",#C.settlement,self:Money(total)) or self:T("No bet configured.")
end
function M:Finish(message)
    C.state="DONE";C.nextPlayer=nil;C.result=message;C.warning=nil;C.terminalRevision=C.revision
    self:StopTimeout();self:InvalidatePending();self:Audit(message);self:Sound("result")
end
function M:Loss(name,reason,pay)
    local p=C.participants[name];if not p or p.eliminated then return false end
    if pay then self:Settle(name,false) end
    p.eliminated=true;p.status=reason
    if reason~="Rolled minimum" then self:History(name,nil,nil,nil,reason,"out") end
    local alive=self:ActiveNames()
    if self:Rules().gameMode=="ELIMINATION" and #alive>1 then
        C.round=C.round+1;C.currentMax=self:Rules().startRoll;C.locked=true;self:Settings().lockParticipants=true
        C.nextPlayer=self:NextPlayer(name);C.result=nil
        self:StartTimeout(C.nextPlayer,"TURN")
    else
        local result=#alive==1 and self:T("%s wins. %s is out.",alive[1],name) or self:T("%s loses. Game finished.",name)
        self:Finish(result)
    end
    return true
end
function M:Commit(roll,out)
    if roll then self:SendRoll(roll) end
    if out then self:SendOut(out) end
    if C.state=="DONE" then
        self:SendResult(C.result.." "..self:LedgerSummary())
        self:Print(C.result.." "..self:LedgerSummary())
        if self:Rules().autoReportResult then self:SafeChat("[DeathRoll] "..C.result.." "..self:LedgerSummary()) end
    else self:SendTurn() end
    self:SaveSession();self:Refresh()
end
function M:Timeout()
    local loser=C.timeoutTarget or C.nextPlayer;local key=C.turnKey
    self:StopTimeout()
    if self:IsRemote() then C.expiredTurn=key;C.warning=self:T("Waiting for host confirmation.");self:Refresh();return end
    if C.state~="ACTIVE" then return end
    if #self:ActiveNames()<2 then
        self:CancelGame(true);self:Warn(self:T("Only one player joined. Game cancelled."));return
    end
    loser=loser and C.participants[loser] and not C.participants[loser].eliminated and loser or self:NextPlayer(C.lastPlayer)
    if not loser then return end
    self:Touch();self:Sound("timeout");self:Loss(loser,"Timed out",true);self:Commit(nil,loser)
end
function M:InvalidatePending()
    C.pendingOffer=nil;C.pendingResume=nil;C.requestedHost=nil;C.requestedId=nil;C.requestNonce=nil;C.requestedOffer=nil
    self:Clear(C.pendingRequests)
    if self.CloseDialog then self:CloseDialog("invite");self:CloseDialog("approval");self:CloseDialog("resume") end
    if StaticPopup_Hide then StaticPopup_Hide("DEATHROLLMATE_JOIN");StaticPopup_Hide("DEATHROLLMATE_ACCEPT_JOIN") end
end
function M:ClearGame(keepLedger)
    self:ClearSyncQueue()
    self:StopTimeout();self:InvalidatePending()
    for _,t in ipairs({C.participants,C.order,C.history,C.seen,C.seenOrder}) do self:Clear(t) end
    if not keepLedger then self:Clear(C.settlement) end
    C.state="IDLE";C.currentMax=nil;C.lastPlayer=nil;C.lastRoll=nil;C.lastRange=nil;C.nextPlayer=nil
    C.result=nil;C.warning=nil;C.rules=nil;C.gameId=nil;C.hostName=nil;C.remoteHost=nil
    C.protocol=nil;C.recovering=nil;C.allowLegacyRound=nil;C.pendingHistory=nil
    C.locked=false;C.revision=0;C.epoch=0;C.round=1;C.rollSerial=0;C.turnKey=nil;C.expiredTurn=nil;C.terminalRevision=nil;C.remoteRevision=0
    self:Settings().lockParticipants=false
end
function M:CancelGame(confirmed)
    if not confirmed and self:IsPlaying() then local id=C.gameId;return self:Confirm("cancel",function() if C.gameId==id and M:IsPlaying() then M:CancelGame(true) end end) end
    if self:IsHost() and self:IsPlaying() then self:Touch();self:SendCancel() end
    if self:IsRemote() and self:IsPlaying() then self:Send("LEAVE|"..tostring(C.gameId).."|"..self:OwnName(),C.remoteHost) end
    self:ClearGame(true);self:SaveSession();self:Refresh();return true
end
function M:HasUnpaid()
    for _,p in ipairs(C.settlement) do if not p.paid then return true end end
    return false
end
function M:NewGame(confirmed,start)
    if self:IsPlaying() then self:Warn(self:T("Finish or cancel the current game first."));return false end
    if self:HasUnpaid() and not confirmed then local id=C.gameId;return self:Confirm("newLedger",function() if C.gameId==id then M:NewGame(true,start) end end) end
    local d=self:NormalizeSettings()
    if start then if not self:Int(start,d.minRoll+1,1000000) then return false end;d.startRoll=start end
    if #C.settlement>0 then d.previousSettlement={owner=self:Owner(),entries=self:Copy(C.settlement),savedAt=time(),gameId=C.gameId,result=C.result,rules=self:Copy(self:Rules())} end
    self:ClearGame(false);self:FreezeRules();C.serial=C.serial+1
    C.gameId=self:OwnName().."-"..time().."-"..C.serial;C.hostName=self:OwnName()
    C.state="ARMED";C.currentMax=d.startRoll;self:AddParticipant(self:OwnName(),"Host");self:Touch()
    self:Audit(self:T("New game armed."));self:SaveSession();self:Refresh();return true
end
function M:RejectRoll(name,reason,roll,low,high)
    local now=GetTime()
    if not C.rejectWindow or now-C.rejectWindow>=1 then C.rejectWindow=now;C.rejectCount=0 end
    if C.rejectCount>=4 then return end
    C.rejectCount=C.rejectCount+1;C.warning=reason
    self:History(name,roll,low,high,reason,"rejected");self:Audit(self:T("Rejected roll from %s: %s",name,reason))
    self:SendReject(name,reason,roll,low,high);self:Sound("warn");self:Refresh()
end
function M:HandleRoll(name,roll,low,high)
    name=self:Name(name);if not name or not self:IsPlaying() or self:IsRemote() or not self:InScope(name,self:Rules().watchScope) then return false end
    local r=self:Rules();local max=C.currentMax or r.startRoll
    if not self:Int(roll,1,1000000) or not self:Int(low,1,1000000) or not self:Int(high,low,1000000) or roll<low or roll>high or roll>max then return false end
    if r.validateRange and (low~=r.minRoll or high~=max) then self:RejectRoll(name,self:T("Wrong range; expected /roll %d-%d",r.minRoll,max),roll,low,high);return false end
    if roll<r.minRoll then return false end
    local p=C.participants[name]
    if p and p.eliminated then self:RejectRoll(name,self:T("Player is eliminated."),roll,low,high);return false end
    if not p and (C.locked or not r.autoJoin) then self:RejectRoll(name,self:T("Registration is closed."),roll,low,high);return false end
    if p and C.nextPlayer and #self:ActiveNames()>=2 and C.nextPlayer~=name then self:RejectRoll(name,self:T("Not your turn; expected %s",C.nextPlayer),roll,low,high);return false end
    local isNew=not p;p=self:AddParticipant(name,"Active");if not p then return false end
    self:Touch();C.rollSerial=C.rollSerial+1;p.rolls=p.rolls+1;p.last=roll;p.accepted=true;p.requested=false
    C.lastPlayer=name;C.lastRoll=roll;C.lastRange="("..low.."-"..high..")";C.warning=nil;C.currentMax=roll;C.state="ACTIVE"
    self:History(name,roll,low,high,nil,"roll");self:Audit(name.." /roll "..low.."-"..high..": "..roll)
    if isNew then self:SendJoined(name,"Active") end
    local out
    if roll==r.minRoll then
        if r.oneMeans=="WIN" then self:Settle(name,true);self:Finish(self:T("%s wins by rolling %d.",name,roll))
        else out=name;self:Loss(name,"Rolled minimum",true) end
    else
        C.result=nil;C.nextPlayer=#self:ActiveNames()>=2 and self:NextPlayer(name) or nil
        self:StartTimeout(C.nextPlayer,C.nextPlayer and "TURN" or "JOIN")
    end
    self:Commit({player=name,roll=roll,low=low,high=high,event=C.rollSerial},out)
    return true
end
function M:CanRoll()
    if not self:IsPlaying() then return false end
    local p=C.participants[self:OwnName()]
    return not (p and p.eliminated) and (not C.nextPlayer or C.nextPlayer==self:OwnName()) and not C.expiredTurn
end
function M:RollNow()
    if C.state=="IDLE" then if not self:NewGame(false) then return end end
    if not self:CanRoll() then self:Warn(self:T("It is not your turn."));return false end
    RandomRoll(self:Rules().minRoll,C.currentMax or self:Rules().startRoll);return true
end
function M:SetMode(mode)
    if self:IsPlaying() or not self:Enum("gameMode",mode) then return false end
    local d=self:Settings();d.gameMode=mode;d.oneMeans=(mode=="CLASSIC" or mode=="ELIMINATION") and "LOSE" or "WIN"
    d.betMode=d.oneMeans=="LOSE" and "LOSER_PAYS" or "POT";d.autoJoin=true;d.validateRange=true
    d.timeoutEnabled=mode~="FREE";if d.timeoutSeconds<=0 then d.timeoutSeconds=10 end
    self:Changed();return true
end
function M:SetSetting(key,value)
    local d=self:Settings()
    if d[key]==nil then return false end
    for _,k in ipairs(self.ruleKeys) do if key==k and self:IsPlaying() then return false end end
    if ({oneMeans=true,gameMode=true,betMode=true,reportChannel=true,watchScope=true,inviteScope=true,language=true})[key] and not self:Enum(key,value) then return false end
    if type(self.defaults[key])=="boolean" and type(value)~="boolean" then return false end
    if key=="scale" then value=tonumber(value);if not value or value~=value or value<.7 or value>1.5 then return false end end
    local bounds={startRoll={d.minRoll+1,1000000},minRoll={1,d.startRoll-1},timeoutSeconds={0,300},betGold={0,100000},betSilver={0,99},betCopper={0,99}}
    if bounds[key] then value=self:Int(value,bounds[key][1],bounds[key][2]);if not value then return false end end
    if key=="betGold" or key=="betSilver" or key=="betCopper" then
        local g=key=="betGold" and value or d.betGold;local s=key=="betSilver" and value or d.betSilver;local c=key=="betCopper" and value or d.betCopper
        if g*10000+s*100+c>self.MAX_MONEY then return false end
    end
    d[key]=value;self:Changed();return true
end
function M:Admin(action,name)
    if not self:IsHost() or not self:IsPlaying() then return false end
    name=self:Name(name);local p=name and C.participants[name]
    if action=="add" then
        if C.locked or not name or p then return false end
        if not self:AddParticipant(name,"Admin-added") then return false end;self:Touch();self:SendJoined(name,"Admin-added")
    elseif action=="next" then
        if not p or p.eliminated then return false end;self:Touch();C.nextPlayer=name;self:StartTimeout(name,"TURN")
    elseif action=="correct" then
        local n=self:Int(name,self:Rules().minRoll,self:Rules().startRoll);if not n or C.state~="ACTIVE" then return false end
        self:Touch();C.currentMax=n
    elseif action=="out" or action=="remove" then
        if not p or p.eliminated or (action=="remove" and name==self:OwnName()) then return false end
        self:Touch()
        if action=="out" then p.eliminated=true;p.status="Admin eliminated";self:History(name,nil,nil,nil,"Admin eliminated","out");self:SendOut(name)
        else C.participants[name]=nil;for i=#C.order,1,-1 do if C.order[i]==name then table.remove(C.order,i) end end;self:SendRemoved(name) end
        local alive=self:ActiveNames()
        if #alive<=1 then self:Finish(#alive==1 and self:T("%s wins.",alive[1]) or self:T("Game finished."))
        elseif C.nextPlayer==name then C.nextPlayer=self:NextPlayer(name);self:StartTimeout(C.nextPlayer,"TURN") end
    else return false end
    self:Audit(action..": "..tostring(name));self:Commit();return true
end
function M:ToggleRegistration()
    if not self:IsHost() or not self:IsPlaying() then return false end
    C.locked=not C.locked;self:Settings().lockParticipants=C.locked;self:Touch();self:Commit();return true
end
function M:Announce()
    if C.state=="DONE" then self:SafeChat("[DeathRoll] "..(C.result or "").." "..self:LedgerSummary())
    else self:SafeChat("[DeathRoll] "..self:ModeName(self:Rules().gameMode).." /roll "..self:Rules().minRoll.."-"..(C.currentMax or self:Rules().startRoll).."; "..self:T("%s / player",self:Money(self:Bet()))) end
end
local rollPattern
function M:ParseRoll(text)
    if type(text)~="string" then return end
    local name,r,a,b=text:match("^(.+) rolls (%d+) %((%d+)%s*%-%s*(%d+)%)$")
    if not name and type(RANDOM_ROLL_RESULT)=="string" then
        if not rollPattern then rollPattern=RANDOM_ROLL_RESULT:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])","%%%1"):gsub("%%%%s","(.+)"):gsub("%%%%d",function() return "(%d+)" end);rollPattern="^"..rollPattern.."$" end
        name,r,a,b=text:match(rollPattern)
    end
    if name then return self:Name(name),tonumber(r),tonumber(a),tonumber(b) end
end
