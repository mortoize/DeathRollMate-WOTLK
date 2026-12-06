local E=ElvUI[1]
local M=E.DeathRollMate
local C=M.C
M.countdown={}
local function enabled(button,value) if value then button:Enable() else button:Disable() end end
local function shown(frame,value) if value then frame:Show() else frame:Hide() end end
local function position(frame,parent,x,y,w,h)
    frame:ClearAllPoints();frame:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);if w then frame:SetWidth(w) end;if h then frame:SetHeight(h) end
end
local function actions(parent,buttons,width,y)
    local x=10;local height=math.max(28,M:FontSize()+14);local start=y
    for _,b in ipairs(buttons) do
        local w=math.min(width-20,math.max(64,b:GetFontString():GetStringWidth()+18))
        if x+w>width-8 and x>10 then x=10;y=y+height+6 end
        position(b,parent,x,y,w,height);x=x+w+6
    end
    return y+height-start
end
local function scroll(parent,name)
    local f=CreateFrame("ScrollFrame",name,parent,"UIPanelScrollFrameTemplate")
    f.scrollBarHideable=true
    local content=CreateFrame("Frame",nil,f);content:SetSize(100,100);f:SetScrollChild(content);M:StyleScroll(f)
    return f,content
end
function M:EnsureGame()
    local ui=self.ui;if ui.frame then return end
    local f=self:Window("DeathRollMateMainFrame",self.displayName,560,720);ui.frame=f
    ui.bodyScroll,ui.body=scroll(f,"DeathRollMateBodyScrollFrame")
    ui.status=self:Label(f,"",250,"blue",-1);ui.host=self:Label(f,"",250,"body",-1);ui.host:SetJustifyH("RIGHT")
    ui.current=self:Section(f,self:T("Current round"))
    ui.next=self:Label(ui.current,"",410,"blue");ui.seconds=self:Label(ui.current,"",70,"gold",5);ui.seconds:SetJustifyH("RIGHT")
    ui.expected=self:Label(ui.current,"",510,"body",7);ui.last=self:Label(ui.current,"",510,"muted",-1);ui.bet=self:Label(ui.current,"",510,"gold",-1)
    ui.barBG=ui.current:CreateTexture(nil,"BACKGROUND");ui.barBG:SetTexture(1,1,1,.12)
    ui.bar=CreateFrame("StatusBar",nil,ui.current);ui.bar:SetStatusBarTexture(E.media.normTex);ui.bar:SetMinMaxValues(0,1);ui.bar:SetStatusBarColor(unpack(self.uiColors.blue))
    ui.controls=self:Section(f,self:T("Game controls"))
    ui.rollButton=self:Button(ui.controls,"",70,function() M:RollNow() end,true)
    ui.inviteButton=self:Button(ui.controls,"",80,function() M:Invite() end)
    ui.lockButton=self:Button(ui.controls,"",140,function() M:ToggleRegistration() end)
    ui.sessionButton=self:Button(ui.controls,"",150,function() if M:IsPlaying() then M:CancelGame(false) else M:NewGame(false) end end)
    ui.configButton=self:Button(ui.controls,self:T("Settings"),100,function() M:OpenOptions() end)
    ui.settlementButton=self:Button(ui.controls,self:T("Settlement"),100,function() M:ShowSettlement() end)
    ui.helpButton=self:Button(ui.controls,self:T("Help"),70,function() M:ShowHelp() end)
    ui.roleNote=self:Label(ui.controls,"",510,"muted",-1)
    ui.participantSection=self:Section(f,self:T("Participants"));ui.participantHeaders={}
    for i=1,4 do ui.participantHeaders[i]=self:Label(ui.participantSection,"",100,"gold",-1) end
    ui.participantScroll,ui.participantContent=scroll(ui.participantSection,"DeathRollMateParticipantsScrollFrame")
    ui.participantRows={};ui.participantLines={}
    for i=1,50 do
        local row=CreateFrame("Button",nil,ui.participantContent);row:RegisterForClicks("LeftButtonUp","RightButtonUp")
        row.bg=row:CreateTexture(nil,"BACKGROUND");row.bg:SetAllPoints();row.labels={}
        for col=1,4 do row.labels[col]=self:Label(row,"",100,"body",-1) end
        row:SetScript("OnClick",function(self,key)
            if not self.player then return end;ui.selected=self.player
            if key=="RightButton" and M:IsHost() then M:ParticipantMenu(self.player,self) else M:Draw() end
        end)
        row:SetScript("OnEnter",function(self)
            if not self.player then return end;GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(self.player)
            local p=C.participants[self.player];if p then GameTooltip:AddLine(M:T(p.status or "Active"));if M:IsHost() then GameTooltip:AddLine(M:T("Right click: player actions")) end end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function() GameTooltip:Hide() end);row:Hide();ui.participantRows[i]=row;ui.participantLines[i]=row.labels[1]
    end
    ui.historySection=self:Section(f,self:T("History"));ui.historyScroll,ui.historyContent=scroll(ui.historySection,"DeathRollMateHistoryScrollFrame")
    ui.historyRows={};ui.historyLines={}
    for i=1,50 do local row=CreateFrame("Frame",nil,ui.historyContent);row.stamp=self:Label(row,"",66,"muted",-1);row.text=self:Label(row,"",420,"body",-1);ui.historyRows[i]=row;ui.historyLines[i]=row.text;row:Hide() end
    ui.feedback=self:Label(f,"",535,"muted",-1);ui.feedback:SetJustifyV("TOP");ui.result=ui.feedback
    f:SetScript("OnEnter",function()
        GameTooltip:SetOwner(f,"ANCHOR_RIGHT");GameTooltip:SetText(M.displayName)
        GameTooltip:AddLine(ui.host:GetText(),1,1,1,true);GameTooltip:AddLine(ui.next:GetText(),118/255,184/255,231/255,true)
        GameTooltip:AddLine(C.result or C.warning or "",1,1,1,true);GameTooltip:Show()
    end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    for _,child in ipairs({ui.status,ui.host,ui.current,ui.controls,ui.participantSection,ui.historySection,ui.feedback}) do child:SetParent(ui.body) end
    f:HookScript("OnHide",function() M:Settings().visible=false;if ui.menu then ui.menu:Hide() end end)
    self:BindDrag("game",f)
end
function M:LayoutGame()
    local ui=self.ui;local f=ui.frame;if not f then return end
    local scale=self:Settings().scale;local width=math.min(560,math.max(320,UIParent:GetWidth()/scale-24))
    local height=math.min(720,math.max(160,UIParent:GetHeight()/scale-24))
    f:SetScale(scale);f:SetSize(width,height)
    local w=width-20-(ui.compact and 20 or 0);local delta=math.max(0,self:FontSize()-13);local rowHeight=24+delta;local body=ui.body
    position(ui.status,body,10,6,w*.46,20+delta);position(ui.host,body,10+w*.46,6,w*.54,20+delta)
    local currentY=80;local currentH=140+delta*3
    position(ui.current,body,10,currentY-38,w,currentH)
    position(ui.next,ui.current,10,16,w-90,24+delta);position(ui.seconds,ui.current,w-82,14,70,26+delta)
    position(ui.expected,ui.current,10,42+delta,w-20,32+delta)
    position(ui.barBG,ui.current,10,82+delta,w-20,5);position(ui.bar,ui.current,10,82+delta,w-20,5)
    position(ui.last,ui.current,10,96+delta,w-20,20+delta);position(ui.bet,ui.current,10,118+delta*2,w-20,20+delta)
    local controlY=currentY+currentH+18
    local first=actions(ui.controls,{ui.rollButton,ui.inviteButton,ui.lockButton,ui.sessionButton},w,18)
    local second=actions(ui.controls,{ui.configButton,ui.settlementButton,ui.helpButton},w,18+first+8)
    local roleY=18+first+8+second+7
    position(ui.roleNote,ui.controls,10,roleY,w-20,20+delta)
    local controlH=roleY+28+delta;position(ui.controls,body,10,controlY-38,w,controlH)
    ui.feedback:SetWidth(w);ui.feedback:SetHeight(0);local feedbackH=math.max(20,math.min(48,ui.feedback:GetStringHeight()+4))
    local listTop=controlY+controlH+18
    local logicalHeight=math.max(height,listTop+feedbackH+34+118+delta*2)
    local compact=logicalHeight>height
    if compact~=not not ui.compact then ui.compact=compact;return self:LayoutGame() end
    position(ui.bodyScroll,f,0,38,width-(compact and 20 or 0),height-46)
    ui.body:SetSize(width-(compact and 20 or 0),logicalHeight-46)
    shown(_G["DeathRollMateBodyScrollFrameScrollBar"],compact)
    if not compact then ui.bodyScroll:SetVerticalScroll(0) end
    local available=logicalHeight-listTop-feedbackH-34
    local rosterH=math.max(54,math.floor(available*.68));local historyH=math.max(32,available-rosterH-18)
    position(ui.participantSection,body,10,listTop-38,w,rosterH)
    local widths={.40,.14,.18,.28};local x=10
    for col,label in ipairs(ui.participantHeaders) do local cw=(w-44)*widths[col];position(label,ui.participantSection,x,13,cw-10,20+delta);if col==2 or col==3 then label:SetJustifyH("RIGHT") end;x=x+cw end
    position(ui.participantScroll,ui.participantSection,8,36+delta,w-36,math.max(16,rosterH-44-delta));ui.participantContent:SetWidth(w-36)
    ui.participantContent:SetHeight(math.max(20,math.max(1,#C.order)*rowHeight))
    for i,row in ipairs(ui.participantRows) do
        position(row,ui.participantContent,0,(i-1)*rowHeight,w-38,rowHeight);local xx=2
        for col,label in ipairs(row.labels) do local cw=(w-44)*widths[col];position(label,row,xx,0,cw-10,rowHeight);if col==2 or col==3 then label:SetJustifyH("RIGHT") end;xx=xx+cw end
    end
    position(ui.historySection,body,10,listTop+rosterH+18-38,w,historyH)
    position(ui.historyScroll,ui.historySection,8,14,w-36,math.max(16,historyH-22));ui.historyContent:SetWidth(w-36)
    ui.historyContent:SetHeight(math.max(20,math.max(1,#C.history)*(rowHeight-4)))
    for i,row in ipairs(ui.historyRows) do position(row,ui.historyContent,0,(i-1)*(rowHeight-4),w-38,rowHeight-4);position(row.stamp,row,2,0,66,rowHeight-4);position(row.text,row,72,0,w-114,rowHeight-4) end
    position(ui.feedback,body,10,logicalHeight-feedbackH-8-38,w,feedbackH)
    self:ApplyPosition("game")
end
function M:DrawGame()
    local ui=self.ui;if not ui.frame or not ui.frame:IsShown() then return end
    local r=self:Rules();local active=self:IsPlaying();local remote=self:IsRemote();local empty=C.state=="IDLE"
    self:SetText(ui.frame.title,self.displayName)
    local status=C.state=="IDLE" and "No active game" or C.state=="ARMED" and "Waiting for first roll" or C.state=="DONE" and "Game finished." or C.expiredTurn and "Waiting for host confirmation." or "Game active"
    self:SetText(ui.status,self:T(status));self:SetText(ui.host,self:T("Host")..": "..(C.remoteHost or C.hostName or "-").." · "..self:ModeName(r.gameMode))
    self:SetSectionTitle(ui.current,self:T("Current round"));self:SetSectionTitle(ui.controls,self:T("Game controls"))
    self:SetText(ui.next,C.state=="DONE" and self:T("Game finished.") or C.expiredTurn and self:T("Waiting for host confirmation.") or C.nextPlayer and self:T("%s is next",C.nextPlayer) or self:T(C.state=="ACTIVE" and "Waiting for another player" or "Waiting for first roll"))
    self:SetText(ui.expected,C.state=="DONE" and C.lastRoll and self:T("Final roll: %d",C.lastRoll) or "/roll "..r.minRoll.."-"..(C.currentMax or r.startRoll))
    self:SetText(ui.last,C.lastPlayer and self:T("Last: %s rolled %d %s",C.lastPlayer,C.lastRoll or 0,C.lastRange or "") or self:T("No countdown runs until the first valid roll."))
    self:SetText(ui.bet,self:T(r.oneMeans=="WIN" and "Minimum wins" or "Minimum loses").." · "..(self:Bet()>0 and self:T("%s / player",self:Money(self:Bet())) or self:T("Bet off")).." · "..self:BetModeName(r.betMode))
    ui.rollButton:SetText(self:T(empty and "New game and roll" or C.state=="ARMED" and "First roll" or "Roll"));enabled(ui.rollButton,empty or self:CanRoll())
    ui.inviteButton:SetText(self:T("Invite"));enabled(ui.inviteButton,self:IsHost() and active)
    ui.lockButton:SetText(self:T(C.locked and "Open registration" or "Close registration"));enabled(ui.lockButton,self:IsHost() and active)
    ui.sessionButton:SetText(self:T(not active and "New game" or remote and "Leave game" or "Cancel game"))
    ui.configButton:SetText(self:T("Settings"));ui.settlementButton:SetText(self:T("Settlement"));ui.helpButton:SetText(self:T("Help"))
    self:SetText(ui.roleNote,self:T(remote and "The host manages participants and rules." or C.locked and "Registration is closed." or "Registration is open; a valid manual /roll can join."))
    self:SetSectionTitle(ui.participantSection,self:T("Participants").." · "..#C.order)
    for col,key in ipairs({"Player","Rolls","Last","Status"}) do self:SetText(ui.participantHeaders[col],self:T(key)) end
    for i,row in ipairs(ui.participantRows) do local name=C.order[i];local p=name and C.participants[name]
        if p then
            row.player=name;self:SetText(row.labels[1],name);self:SetText(row.labels[2],p.rolls);self:SetText(row.labels[3],p.last or "-")
            self:SetText(row.labels[4],self:T(p.eliminated and "Eliminated" or C.nextPlayer==name and "Next" or (name==(C.remoteHost or C.hostName)) and "Host" or p.status or "Active"))
            local selected=C.nextPlayer==name or ui.selected==name
            local col=selected and self.uiColors.blue or E.media.backdropcolor;row.bg:SetTexture(col[1],col[2],col[3],selected and .25 or i%2==0 and .6 or .12)
            for _,label in ipairs(row.labels) do label:SetTextColor(unpack(selected and self.uiColors.blue or E.media.textcolor or self.uiColors.body)) end
            row:Show()
        elseif i==1 and #C.order==0 then row.player=nil;self:SetText(row.labels[1],self:T("No participants yet."));for k=2,4 do self:SetText(row.labels[k],"") end;row.bg:SetTexture(0,0,0,0);row:Show()
        else row.player=nil;row:Hide() end
    end
    self:SetSectionTitle(ui.historySection,self:T("History"))
    for i,row in ipairs(ui.historyRows) do local entry=C.history[#C.history-i+1]
        if entry then
            local text=entry.kind=="out" and (entry.player.." · "..self:T(entry.note or "Eliminated")) or entry.note and (entry.player.." · "..entry.note) or (entry.player.." "..self:T("rolled").." "..tostring(entry.roll).." ("..tostring(entry.low).."-"..tostring(entry.high)..")")
            self:SetText(row.stamp,entry.stamp or "");self:SetText(row.text,text);row:Show()
        elseif i==1 and #C.history==0 then self:SetText(row.stamp,"");self:SetText(row.text,self:T("Accepted rolls appear here."));row:Show() else row:Hide() end
    end
    self:SetText(ui.feedback,C.result or C.warning or self:T("The host decides the round result."))
    self:LayoutGame()
end
function M:EnsureCountdown()
    local d=self.countdown;if d.frame then return end
    local f=self:Window("DeathRollMateCountdownFrame",self:T("Separate countdown"),290,80);d.frame=f;f.close:Hide()
    d.title=f.title;d.number=self:Label(f,"",70,"gold",5);d.number:SetJustifyH("RIGHT");d.number:SetPoint("TOPRIGHT",f,"TOPRIGHT",-10,-7)
    d.barBG=f:CreateTexture(nil,"BACKGROUND");d.barBG:SetTexture(1,1,1,.12);d.barBG:SetPoint("TOPLEFT",f,"TOPLEFT",10,-41);d.barBG:SetSize(270,5)
    d.bar=CreateFrame("StatusBar",nil,f);d.bar:SetPoint("TOPLEFT",f,"TOPLEFT",10,-41);d.bar:SetSize(270,5);d.bar:SetStatusBarTexture(E.media.normTex);d.bar:SetMinMaxValues(0,1)
    d.range=self:Label(f,"",270,"muted",-1);d.range:SetPoint("TOPLEFT",10,-54);d.range:SetHeight(20)
    d.title:SetWidth(195);self:BindDrag("countdown",f)
    if f.mover then f.mover:HookScript("OnHide",function() d.preview=nil;M:DrawTimer() end) end
end
function M:DrawTimer()
    local n=self:Remaining();local d=self.countdown;local ui=self.ui
    local fraction=C.deadline and math.max(0,math.min(1,(C.deadline-GetTime())/math.max(.001,C.deadline-C.timeoutStart))) or 0
    if ui.frame and ui.frame:IsShown() then
        self:SetText(ui.seconds,n and n.." s" or C.expiredTurn and "0 s" or "-");ui.bar:SetValue(fraction)
    end
    local visible=self:Settings().showCountdown and (C.deadline or C.expiredTurn) or d.preview
    if not visible then if d.frame then d.frame:Hide() end;return end
    self:EnsureCountdown();d=self.countdown
    local r=self:Rules();local target=C.expiredTurn and self:T("Waiting for host confirmation.") or C.nextPlayer and self:T("%s is next",C.nextPlayer) or self:T(C.state=="ACTIVE" and "Waiting for another player" or "Separate countdown")
    self:SetText(d.title,target);self:SetText(d.number,(n or d.preview and r.timeoutSeconds or 0).." s");self:SetText(d.range,"/roll "..r.minRoll.."-"..(C.currentMax or r.startRoll))
    local danger=n~=nil and n<=3;local color=danger and self.uiColors.danger or self.uiColors.blue
    if danger~=d.danger then d.danger=danger;d.bar:SetStatusBarColor(unpack(color));d.number:SetTextColor(unpack(danger and self.uiColors.danger or self.uiColors.gold)) end
    d.bar:SetValue(d.preview and not C.deadline and 1 or fraction)
    local delta=math.max(0,self:FontSize()-13);local height=80+delta*2
    d.title:SetHeight(30+delta*2);d.bar:SetPoint("TOPLEFT",d.frame,"TOPLEFT",10,-41-delta*2);d.barBG:SetPoint("TOPLEFT",d.frame,"TOPLEFT",10,-41-delta*2);d.range:SetPoint("TOPLEFT",d.frame,"TOPLEFT",10,-54-delta*2)
    d.frame:SetHeight(height);d.frame:SetScale(self:Settings().scale)
    if not d.frame:IsShown() then d.frame:Show() end
end
function M:EnsureSettlement()
    local ui=self.settlementUi;if ui.frame then return end
    ui.page=1;ui.unpaid=false;ui.rows={};ui.lines={};ui.checks={}
    local f=self:Window("DeathRollMateSettlementFrame",self.displayName.." · "..self:T("Settlement"),700,560);ui.frame=f
    ui.context=self:Section(f,self:T("Closed game"));ui.result=self:Label(ui.context,"",640,"body");ui.note=self:Label(ui.context,"",640,"muted",-1)
    ui.payments=self:Section(f,self:T("Payments"));ui.summary=self:Label(ui.payments,"",340,"body",-1)
    ui.filter=self:Check(ui.payments,self:T("Unpaid only"),function(value) ui.unpaid=value;ui.page=1;M:DrawSettlement() end)
    ui.headers={};for i=1,4 do ui.headers[i]=self:Label(ui.payments,"",100,"gold",-1) end
    ui.scroll,ui.content=scroll(ui.payments,"DeathRollMateSettlementScroll")
    for i=1,8 do
        local row=CreateFrame("Frame",nil,ui.content);row.bg=row:CreateTexture(nil,"BACKGROUND");row.bg:SetAllPoints();row.labels={}
        for col=1,3 do row.labels[col]=self:Label(row,"",100,"body",-1) end
        row.check=self:Check(row,"",function(value,check) if check.entryId then M:SetPaid(check.entryId,value) end end);row.check.label:Hide()
        ui.rows[i]=row;ui.lines[i]=row.labels[1];ui.checks[i]=row.check
    end
    ui.previous=self:Button(ui.payments,self:T("Previous"),90,function() ui.page=ui.page-1;M:DrawSettlement() end)
    ui.next=self:Button(ui.payments,self:T("Next page"),90,function() ui.page=ui.page+1;M:DrawSettlement() end)
    ui.pageLabel=self:Label(ui.payments,"",80,"body",-1);ui.pageLabel:SetJustifyH("CENTER")
    ui.announce=self:Button(f,self:T("Announce unpaid"),180,function() M:AnnounceUnpaid() end)
    ui.game=self:Button(f,self:T("Game window"),100,function() M:ShowGame() end)
    ui.footer=self:Label(f,self:T("Local bookkeeping; no automatic gold transfer."),660,"muted",-1)
    self:BindDrag("settlement",f)
end
function M:DrawSettlement()
    local ui=self.settlementUi;if not ui.frame or not ui.frame:IsShown() then return end
    local entries,writable,previous=self:GetLedger();local filtered={};local unpaid,total=0,0
    for _,e in ipairs(entries) do if not e.paid then unpaid=unpaid+1;total=total+e.amount end;if not ui.unpaid or not e.paid then filtered[#filtered+1]=e end end
    local pages=math.max(1,math.ceil(#filtered/8));ui.page=math.max(1,math.min(ui.page,pages))
    self:SetText(ui.frame.title,self.displayName.." · "..self:T("Settlement"))
    self:SetSectionTitle(ui.context,self:T(previous and "Previous game" or C.state=="DONE" and "Closed game" or "Current game"))
    local result=previous and self:Settings().previousSettlement.result or not previous and C.result
    self:SetText(ui.result,not writable and self:T("The host keeps the settlement ledger.") or result or (#entries==0 and self:T("No settlement entries yet.") or self:T("Paid marks are saved locally.")))
    self:SetText(ui.note,self:T("Local bookkeeping; no automatic gold transfer."));self:SetSectionTitle(ui.payments,self:T("Payments"))
    self:SetText(ui.summary,self:T("%d unpaid payments; %s",unpaid,self:Money(total)))
    self:SetText(ui.filter.label,self:T("Unpaid only"));ui.filter:SetChecked(ui.unpaid)
    for i,row in ipairs(ui.rows) do local e=filtered[(ui.page-1)*8+i]
        if e then
            self:SetText(row.labels[1],e.from);self:SetText(row.labels[2],e.to);self:SetText(row.labels[3],self:Money(e.amount))
            row.check.entryId=e.id;row.check:SetChecked(e.paid);enabled(row.check,writable)
            local col=E.media.backdropcolor;row.bg:SetTexture(col[1],col[2],col[3],i%2==0 and .7 or .15);row:Show()
        else row.check.entryId=nil;row:Hide() end
    end
    for i,key in ipairs({"Pays","Receives","Amount","Paid"}) do self:SetText(ui.headers[i],self:T(key)) end
    ui.previous:SetText(self:T("Previous"));ui.next:SetText(self:T("Next page"));enabled(ui.previous,ui.page>1);enabled(ui.next,ui.page<pages)
    self:SetText(ui.pageLabel,ui.page.." / "..pages);enabled(ui.announce,writable and unpaid>0)
    ui.announce:SetText(self:T("Announce unpaid"));ui.game:SetText(self:T("Game window"));self:SetText(ui.footer,self:T("Local bookkeeping; no automatic gold transfer."))
    self:LayoutSettlement()
end
function M:LayoutSettlement()
    local ui=self.settlementUi;if not ui.frame then return end
    local scale=self:Settings().scale;local width=math.min(700,math.max(360,UIParent:GetWidth()/scale-24));local height=math.min(560,math.max(400,UIParent:GetHeight()/scale-24));local w=width-20
    ui.frame:SetScale(scale);ui.frame:SetSize(width,height)
    position(ui.context,ui.frame,10,56,w,74);position(ui.result,ui.context,10,13,w-20,24);position(ui.note,ui.context,10,42,w-20,24)
    position(ui.payments,ui.frame,10,148,w,height-230);position(ui.summary,ui.payments,10,14,w-210,26)
    position(ui.filter,ui.payments,w-190,14,24,24);ui.filter.label:SetWidth(155)
    local usable=w-40;local widths={.29,.29,.25,.17};local x=10
    for i,header in ipairs(ui.headers) do local cw=usable*widths[i];position(header,ui.payments,x,46,cw-10,24);if i==3 then header:SetJustifyH("RIGHT") end;x=x+cw end
    local rowH=math.max(24,self:FontSize()+11);local scrollH=math.max(64,height-342)
    position(ui.scroll,ui.payments,8,72,w-36,scrollH);ui.content:SetWidth(w-36);ui.content:SetHeight(rowH*8)
    for i,row in ipairs(ui.rows) do
        position(row,ui.content,0,(i-1)*rowH,w-38,rowH);local xx=2
        for col,label in ipairs(row.labels) do local cw=usable*widths[col];position(label,row,xx,0,cw-10,rowH);if col==3 then label:SetJustifyH("RIGHT") end;xx=xx+cw end
        position(row.check,row,xx+3,0,24,24)
    end
    local pager=height-230-34;position(ui.previous,ui.payments,10,pager,90,26);position(ui.next,ui.payments,w-100,pager,90,26);position(ui.pageLabel,ui.payments,w/2-40,pager,80,26)
    position(ui.announce,ui.frame,10,height-68,180,28);position(ui.game,ui.frame,200,height-68,120,28);position(ui.footer,ui.frame,10,height-30,w,24)
    self:ApplyPosition("settlement")
end
function M:AnnounceUnpaid()
    local entries,writable=self:GetLedger();if not writable then return end
    local n,total=0,0;for _,e in ipairs(entries) do if not e.paid then n=n+1;total=total+e.amount end end
    if n==0 then self:Print(self:T("All payments are marked paid.")) else self:SafeChat("[DeathRoll] "..self:T("%d unpaid payments; %s",n,self:Money(total))) end
end
function M:ShowGame() self:EnsureGame();self:Settings().visible=true;self.ui.frame:Show();self:Draw();self:RaiseWindow(self.ui.frame) end
function M:ToggleGame() if self.ui.frame and self.ui.frame:IsShown() then self.ui.frame:Hide() else self:ShowGame() end end
function M.frame:ShowUI() M:ShowGame() end
function M.frame:Toggle() M:ToggleGame() end
function M:ShowSettlement() self:EnsureSettlement();self.settlementUi.frame:Show();self:DrawSettlement();self:ArrangeWindows();self:RaiseWindow(self.settlementUi.frame) end
function M:Draw() self:DrawGame();self:DrawSettlement();self:DrawTimer();self:ArrangeWindows() end
function M:LayoutWindows()
    if self.ui.frame then self:LayoutGame() end;if self.settlementUi.frame then self:LayoutSettlement() end
    self:DrawTimer();self:ArrangeWindows();self:RelayoutDialog()
end
function M:ParticipantMenu(name,anchor)
    if not self:IsHost() or not self:IsPlaying() or not C.participants[name] then return end
    local menu=self.ui.menu
    if not menu then
        menu=self:Window("DeathRollMatePlayerMenu",self:T("Player"),240,164);self.ui.menu=menu;menu:SetFrameStrata("FULLSCREEN_DIALOG");menu:SetFrameLevel(190)
        menu.buttons={}
        for i,action in ipairs({"next","out","remove"}) do
            local b=self:Button(menu,"",216,function() local target=menu.player;menu:Hide();if action=="next" then M:Admin(action,target) else M:Confirm("player",function() M:Admin(action,target) end) end end)
            position(b,menu,12,36+(i-1)*36,216,28);menu.buttons[i]=b
        end
    end
    menu.player=name;self:SetText(menu.title,name)
    for i,key in ipairs({"Set next player","Eliminate player","Remove player"}) do menu.buttons[i]:SetText(self:T(key)) end
    menu:ClearAllPoints();menu:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-2);menu:Show();self:RaiseWindow(menu)
end
function M:CloseDialog(kind)
    local d=self.dialog;if d and d.kind==kind then d.frame:Hide();d.kind=nil end
end
function M:EnsureDialog()
    if self.dialog then return self.dialog end
    local f=self:Window("DeathRollMateDialog",self.displayName,480,400);f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetFrameLevel(220);f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    local d={frame=f,rows={}};self.dialog=d
    d.intro=self:Label(f,"",456,"body");d.intro:SetJustifyV("TOP")
    d.details=self:Section(f,"")
    for i=1,8 do d.rows[i]={key=self:Label(d.details,"",150,"muted",-1),value=self:Label(d.details,"",280,"body",-1)} end
    d.note=self:Label(f,"",456,"muted",-1);d.note:SetJustifyV("TOP")
    d.adopt=self:Check(f,self:T("This legacy save belongs to this character."),function() M:UpdateRestoreButton() end)
    d.buttons={}
    for i=1,3 do d.buttons[i]=self:Button(f,"",120,function() local fn=d.callbacks and d.callbacks[i];if fn then fn() end end,i==1) end
    d.status=self:Label(f,"",456,"muted",-1);d.status:SetJustifyV("TOP")
    return d
end
function M:LayoutDialog(intro,title,rows,note,buttons,adopt)
    local d=self:EnsureDialog();local f=d.frame;local width=math.min(480,UIParent:GetWidth()-24);local inner=width-24;local rowH=math.max(26,self:FontSize()+12)
    d.layout={intro=intro,title=title,rows=rows,note=note,buttons=buttons,adopt=adopt}
    f:SetWidth(width);self:SetText(d.intro,intro or "");d.intro:SetWidth(inner);d.intro:SetHeight(0)
    local introH=intro and math.max(24,d.intro:GetStringHeight()+6) or 0
    position(d.intro,f,12,46,inner,introH);shown(d.intro,intro~=nil)
    local y=46+introH+(intro and 14 or 0)
    self:SetSectionTitle(d.details,title or "");local detailH=#rows>0 and #rows*rowH+24 or 0;position(d.details,f,12,y,inner,detailH);shown(d.details,#rows>0)
    for i,r in ipairs(d.rows) do local item=rows[i]
        shown(r.key,item~=nil);shown(r.value,item~=nil)
        if item then self:SetText(r.key,item[1]);self:SetText(r.value,item[2]);position(r.key,d.details,10,12+(i-1)*rowH,inner*.36,rowH);position(r.value,d.details,inner*.38,12+(i-1)*rowH,inner*.59,rowH) end
    end
    y=y+detailH+14;self:SetText(d.note,note or "");d.note:SetWidth(inner);d.note:SetHeight(0)
    local noteH=note and math.max(26,d.note:GetStringHeight()+6) or 0
    position(d.note,f,12,y,inner,noteH);shown(d.note,note~=nil);y=y+noteH+(note and 12 or 0)
    d.adopt:SetChecked(false);shown(d.adopt,adopt==true)
    if adopt then position(d.adopt,f,12,y,24,24);d.adopt.label:SetWidth(inner-30);self:SetText(d.adopt.label,self:T("This legacy save belongs to this character."));y=y+34 end
    local active={};d.callbacks={}
    for i,b in ipairs(d.buttons) do
        local item=buttons[i];shown(b,item~=nil)
        if item then b:SetText(item[1]);enabled(b,item[3]~=false);d.callbacks[i]=item[2];active[#active+1]=b end
    end
    local bh=actions(f,active,width,y);y=y+bh+10
    self:SetText(d.status,"");position(d.status,f,12,y,inner,30)
    f:SetHeight(math.min(UIParent:GetHeight()-24,y+36));f:Show();self:RaiseWindow(f)
end
function M:RelayoutDialog()
    local d=self.dialog;if not d or not d.layout or not d.frame:IsShown() then return end
    local spec=d.layout;local status=d.status:GetText();local adopted=d.adopt:GetChecked();local states={}
    for i,button in ipairs(d.buttons) do states[i]=button:IsEnabled() end
    self:LayoutDialog(spec.intro,spec.title,spec.rows,spec.note,spec.buttons,spec.adopt)
    d.adopt:SetChecked(adopted);self:SetText(d.status,status)
    for i,button in ipairs(d.buttons) do enabled(button,states[i]) end
end
function M:UpdateRestoreButton()
    local d=self.dialog;if d and d.kind=="restore" then local _,_,mine,canAdopt=self:RestoreInfo();enabled(d.buttons[1],not self:IsPlaying() and (mine or canAdopt and d.adopt:GetChecked())) end
end
function M:Popup(kind,data)
    local d=self:EnsureDialog();d.kind=kind;d.data=data
    if kind=="invite" or kind=="resume" then
        self:SetText(d.frame.title,self:T(kind=="invite" and "Invitation" or "Saved game"))
        self:LayoutDialog(kind=="invite" and self:T("%s invites you to Death Roll.",data.host) or self:T("Host resumed this game. Accept fresh host state?"),self:T("Invited game"),{
            {self:T("Game mode"),self:ModeName(data.gameMode).." · "..self:T(data.oneMeans=="WIN" and "Minimum wins" or "Minimum loses")},
            {self:T("Roll range"),"/roll "..data.minRoll.."-"..data.expectedMax},{self:T("Bet per player"),self:Money(data.betCopper).." · "..self:BetModeName(data.betMode)},
            {self:T("Turn timeout"),data.timeoutSeconds.." s"},{self:T("State"),self:T(data.state=="ARMED" and "Waiting for first roll" or "Game active")}},
            self:T(kind=="invite" and "Accepting sends a request. Wait for the host's approval." or "Reconnect and wait for fresh host state."),{
                {self:T(kind=="invite" and "Accept and request entry" or "Accept resume"),function()
                    local ok=kind=="invite" and M:AcceptOffer(data) or kind=="resume" and M:AcceptResume(data)
                    M:SetText(d.status,M:T(ok and "Join request sent. Waiting for host approval." or "This request is no longer valid."));enabled(d.buttons[1],false)
                end},
                {self:T("Decline"),function() if kind=="invite" and C.pendingOffer==data and not C.requestedHost then C.pendingOffer=nil end;if kind=="resume" then C.pendingResume=nil end;d.frame:Hide() end},
            })
    elseif kind=="approval" then
        self:SetText(d.frame.title,self:T("Join request"))
        self:LayoutDialog(self:T("%s wants to join your game.",data.requester),self:T("Current game"),{
            {self:T("State"),self:T(C.state=="ARMED" and "Waiting for first roll" or "Game active")},{self:T("Participants"),#C.order.." / 50"},{self:T("Bet per player"),self:Money(self:Bet())}},
            self:T("Joining does not start or restart the countdown."),{{self:T("Allow entry"),function() local ok=M:AcceptJoin(data);if ok then d.frame:Hide() else M:SetText(d.status,M:T("This request is no longer valid."));enabled(d.buttons[1],false) end end},{self:T("Decline"),function() M:DenyJoin(data);d.frame:Hide() end}})
    elseif kind=="restore" then
        local s,err,mine,canAdopt=self:RestoreInfo();self:SetText(d.frame.title,self:T("Saved game"))
        local recovering=s and (s.state=="ARMED" or s.state=="ACTIVE")
        local owner=s and s.owner;local character=owner and (owner.character.." · "..(owner.realm or "")) or self:T("Owner not verified")
        local rows=s and {{self:T("Character"),character},{self:T("Role"),self:T(s.remoteHost and "Participant" or "Host")},
            {self:T("State"),self:T(s.state=="ACTIVE" and "Game active" or s.state=="ARMED" and "Waiting for first roll" or "Game finished.").." · "..#s.participantOrder},
            {self:T("Roll range"),"/roll "..s.settings.minRoll.."-"..(s.currentMax or s.settings.startRoll)},{self:T("Payments"),#s.settlement}} or {{self:T("State"),err or self:T("No saved session is available.")}}
        self:LayoutDialog(nil,self:T("Recoverable game"),rows,s and self:T(not recovering and "Restore the closed game and its local paid marks." or s.remoteHost and "Reconnect and wait for fresh host state." or "Continue with a fresh full turn timeout; participants receive a new resume request.") or nil,{
            {self:T(s and not recovering and "Restore closed game" or s and s.remoteHost and "Reconnect" or "Continue game"),function()
                if canAdopt and d.adopt:GetChecked() then M:AdoptLegacySnapshot() end
                if M:RestoreSession() then d.frame:Hide();M:ShowGame() end
            end,s and mine and not self:IsPlaying()},
            {self:T("Later"),function() d.frame:Hide() end},
            {self:T("Discard save"),function() M:DiscardSession(false) end,not self:IsPlaying() and self:Settings().lastSession~=nil},
        },canAdopt)
        if self:IsPlaying() then self:SetText(d.status,self:T("Finish or cancel the current game first."))
        elseif s and not mine then self:SetText(d.status,err or self:T("This save belongs to another character.")) end
    end
end
function M:ShowRestore() self:Popup("restore") end
function M:Confirm(kind,callback)
    local d=self:EnsureDialog();d.kind="confirm"
    local title,note
    if kind=="cancel" then title=self:T(self:IsRemote() and "Leave this game?" or "Cancel this game?");note=self:T(self:IsRemote() and "The host's game continues." or "The host game stops and participants are notified. Paid marks are retained.")
    elseif kind=="newLedger" then title=self:T("Replace the current ledger?");note=self:T("There are unpaid entries. The previous ledger is retained locally; only one previous ledger is kept.")
    elseif kind=="discard" then title=self:T("Discard this saved game?");note=self:T("Only this saved session is discarded. Other settings are retained.")
    else title=self:T("Confirm player action?");note=self:T("The selected player's current state is checked again.") end
    self:SetText(d.frame.title,title)
    self:LayoutDialog(note,self:T("Confirm"),{},nil,{{self:T("Confirm"),function() d.frame:Hide();callback() end},{self:T("Cancel"),function() d.frame:Hide();if kind=="discard" then M:ShowRestore() end end}})
    return false
end
