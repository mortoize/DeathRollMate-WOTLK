local function __m(value) local L=_G["DeathRollMate_DocumentationLocale"];return L and L:Source(value)or value end
local E=ElvUI[1]
local M=E.DeathRollMate
local C=M.C
function M:Command(message)
    message=tostring(message or ""):match("^%s*(.-)%s*$")
    local command,rest=message:match("^(%S+)%s*(.-)$");command=(command or ""):lower();rest=rest or ""
    if command=="" or command=="show" or command=="toggle" then self:ToggleGame();return end
    if command=="config" or command=="settings" or command=="options" then self:OpenOptions();return end
    if command=="help" then self:ShowHelp();return end
    if command=="new" then
        local start=rest~="" and self:Int(rest,self:Settings().minRoll+1,1000000) or nil
        if rest~="" and not start then self:Warn(self:T("Invalid value; the previous setting is retained."));return end
        self:ShowGame();self:NewGame(false,start);return
    end
    if command=="roll" then self:ShowGame();self:RollNow();return end
    if command=="invite" and rest=="" then self:ShowGame();self:Invite();return end
    if command=="join" then
        self:ShowGame()
        if C.pendingOffer then self:AcceptOffer()
        elseif self:IsHost() then self:Warn(self:T("The host manages participants and rules."))
        elseif self:IsRemote() then self:Send("RESYNC|"..C.gameId.."|"..self:OwnName(),C.remoteHost) end
        return
    end
    if command=="reset" then self:CancelGame(false);return end
    if command=="announce" then self:Announce();return end
    if command=="lock" then self:ToggleRegistration();return end
    if command=="settlement" or command=="pay" then self:ShowSettlement();return end
    if command=="restore" then self:ShowRestore();return end
    if command=="discard" then self:DiscardSession(false);return end
    if command=="version" or command=="versions" then self:CheckVersions();for name,version in pairs(C.peers) do self:Print(name..": "..version) end;return end
    if command=="audit" then for i=math.max(1,#C.audit-9),#C.audit do self:Print(C.audit[i]) end;return end
    if command=="add" or command=="remove" or command=="out" or command=="next" or command=="correct" then
        if not self:Admin(command,rest) then self:Warn(self:T("Invalid value; the previous setting is retained.")) end;return
    end
    if command=="mode" then if not self:SetMode(rest:upper()) then self:Warn(self:T("Finish or cancel the current game first.")) end;return end
    local key,value
    if command=="scope" then key,value="inviteScope",rest:upper()
    elseif command=="invite" then key,value="inviteScope",rest:gsub("^[Ss][Cc][Oo][Pp][Ee]%s+",""):upper()
    elseif command=="watch" then key,value="watchScope",rest:upper();if value=="ALL" or value=="VISIBLE" then value="SAY" end
    elseif command=="report" then key,value="reportChannel",rest:upper();if value=="ME" then value="SELF" end
    elseif command=="requirejoin" or command=="joinreq" then key,value="requireJoinRequest",rest:lower()=="on"
    elseif command=="comm" then key,value="commEnabled",rest:lower()=="on"
    elseif command=="betmode" then
        key,value="betMode",rest:upper();if value=="WINNER" then value="WINNER_TAKES" elseif value=="LOSER" then value="LOSER_PAYS" end
    elseif command=="minimap" then key,value="minimapEnabled",rest:lower()~="off"
    elseif command=="countdown" then
        if rest:lower()=="reset" then local d=self:Settings();for _,k in ipairs({"countdownPoint","countdownRelativePoint","countdownX","countdownY"}) do d[k]=self.defaults[k] end;self:Changed();return end
        key,value="showCountdown",rest:lower()=="on"
    elseif command=="timeout" then
        if self:IsPlaying() then self:Warn(self:T("Finish or cancel the current game first."));return end
        local n=self:Int(rest,0,300)
        if n then self:SetSetting("timeoutSeconds",n);self:SetSetting("timeoutEnabled",n>0);return end
        if rest=="on" or rest=="off" then key,value="timeoutEnabled",rest=="on" end
    elseif command=="bet" then
        if self:IsPlaying() then self:Warn(self:T("Finish or cancel the current game first."));return end
        local gold,silver,copper=rest:match("^(%d+)%s+(%d+)%s+(%d+)$")
        if not gold then
            gold=rest:match("(%d+)%s*[gG]");silver=rest:match("(%d+)%s*[sS]");copper=rest:match("(%d+)%s*[cC]")
            if not gold and not silver and not copper then gold=rest:match("^(%d+)$") end
        end
        local g,s,c=self:Int(gold or 0,0,100000),self:Int(silver or 0,0,99),self:Int(copper or 0,0,99)
        if (not gold and not silver and not copper) or not g or not s or not c or g*10000+s*100+c>self.MAX_MONEY then self:Warn(self:T("Invalid value; the previous setting is retained."));return end
        local d=self:Settings();d.betGold=g;d.betSilver=s;d.betCopper=c;self:Changed();return
    elseif command=="test" then
        -- Explicit legacy diagnostics operate on the real local session, never a second game engine.
        if self:IsRemote() then return end
        local n=rest:match("^players%s+(%d+)$")
        if n then
            if not self:IsPlaying() and not self:NewGame(false) then return end
            for i=1,math.min(10,tonumber(n)) do self:AddParticipant("Test"..i,"Test") end
            self:Touch();self:SaveSession();self:Refresh();return
        end
        local player,roll,maximum=rest:match("^roll%s+(%S+)%s+(%d+)%s+(%d+)$")
        if player then if not self:IsPlaying() and not self:NewGame(false) then return end;self:HandleRoll(player,tonumber(roll),self:Rules().minRoll,tonumber(maximum));return end
        player=rest:match("^timeout%s+(%S+)$")
        if player and self:IsHost() and self:IsPlaying() and C.participants[self:Name(player)] then C.timeoutTarget=self:Name(player);self:Timeout() end
        return
    end
    if key then if not self:SetSetting(key,value) then self:Warn(self:T("Invalid value; the previous setting is retained.")) end;return end
    self:Print(__m("/dr, /dr config, /dr help, /dr new 1000, /dr roll, /dr invite, /dr join, /dr settlement, /dr restore"))
end
SLASH_DEATHROLLMATE1="/dr"
SLASH_DEATHROLLMATE2="/deathroll"
SlashCmdList.DEATHROLLMATE=function(message) M:Command(message) end
function M:Initialize()
    if self.initialized then return end
    self.initialized=true;self:NormalizeSettings()
    if RegisterAddonMessagePrefix then RegisterAddonMessagePrefix(self.PREFIX) end
    if self.InitStyle then self:InitStyle() end
    self:UpdateLauncher()
    if self:Settings().visible then self:ShowGame() end
    self.frame:SetScript("OnEvent",function(_,event,...)
        if event=="CHAT_MSG_SYSTEM" then
            if M:IsPlaying() and not M:IsRemote() then local name,r,lo,hi=M:ParseRoll((...));if name then M:HandleRoll(name,r,lo,hi) end end
        elseif event=="CHAT_MSG_ADDON" then M:Receive(...)
        elseif event=="PLAYER_LOGOUT" then M:SaveSession()
        elseif event=="PLAYER_REGEN_ENABLED" then
            M:ApplyPositions()
            if M.pendingOptions then local path=M.pendingOptions;M.pendingOptions=nil;M:OpenOptions(unpack(path)) end
            if M.pendingMover then local key=M.pendingMover;M.pendingMover=nil;M:MoveWindow(key) end
        elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then if M.LayoutWindows then M:LayoutWindows() end
        else if M.RebuildGroups then M:RebuildGroups() end;if event=="PLAYER_ENTERING_WORLD" then M:ApplyPositions() end;M:Refresh() end
    end)
    for _,event in ipairs({"CHAT_MSG_SYSTEM","CHAT_MSG_ADDON","PLAYER_LOGOUT","PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","PLAYER_REGEN_ENABLED","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED","PLAYER_ENTERING_WORLD"}) do self.frame:RegisterEvent(event) end
    if type(self:Settings().lastSession)=="table" then self:ShowRestore() end
end
