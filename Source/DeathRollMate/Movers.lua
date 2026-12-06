local E=ElvUI[1]
local M=E.DeathRollMate
M.positions={}
local prefixes={game="",countdown="countdown",settlement="settlement"}
local labels={game="Game window",countdown="Separate countdown",settlement="Settlement"}
local function combat() return InCombatLockdown and InCombatLockdown() end
local function keys(key)
    local p=prefixes[key]
    return p=="" and "point" or p.."Point",p=="" and "relativePoint" or p.."RelativePoint",p=="" and "x" or p.."X",p=="" and "y" or p.."Y"
end
function M:SavePosition(key)
    local r=self.positions[key];local mover=r and r.frame.mover;if not mover then return end
    local point,relative,anchor,x,y=mover:GetPoint()
    if relative~=UIParent and relative~=E.UIParent then return end
    local a,b,c,d=keys(key);local db=self:Settings()
    db[a]=point;db[b]=anchor;db[c]=x or 0;db[d]=y or 0
end
function M:RegisterPosition(key,frame)
    local r=self.positions[key]
    if not r then r={frame=frame,key=key,name="DeathRollMate_"..key.."Mover"};self.positions[key]=r end
    if not frame.mover then
        -- ElvUI 6.09 reads the parent's real GetPoint immediately in CreateMover.
        -- The unprotected window also needs its anchor while registration is deferred.
        local a,b,c,d=keys(key);local db=self:Settings()
        frame:ClearAllPoints();frame:SetPoint(db[a],UIParent,db[b],db[c],db[d])
    end
    if not frame.mover and E.initialized and not combat() then
        local category="DEATHROLLMATE_"..key:upper()
        if E.ConfigModeLayouts and E.ConfigModeLocalizedStrings then
            local found;for _,v in ipairs(E.ConfigModeLayouts) do if v==category then found=true end end
            if not found then E.ConfigModeLayouts[#E.ConfigModeLayouts+1]=category end
            E.ConfigModeLocalizedStrings[category]="DeathRoll Mate · "..self:T(labels[key])
        end
        frame.dirtyWidth=frame:GetWidth()*frame:GetScale();frame.dirtyHeight=frame:GetHeight()*frame:GetScale()
        E:CreateMover(frame,r.name,"DeathRoll Mate · "..self:T(labels[key]),true,nil,function() M:SavePosition(key) end,"ALL,GENERAL,DEATHROLLMATE,"..category,nil,"deathRollMate,appearance")
        if frame.mover then
            frame.mover:HookScript("OnShow",function(f) f:SetFrameStrata("FULLSCREEN") end)
            frame.mover:HookScript("OnHide",function(f) f:SetFrameStrata("DIALOG");M:RefreshMoverInputFocus();if key=="countdown" then M.countdown.preview=nil;M:DrawTimer() end end)
        end
    end
    return r
end
function M:ApplyPosition(key)
    local r=self.positions[key];if not r or combat() then return end
    self:RegisterPosition(key,r.frame)
    if r.pendingStop then self:EndDrag(key) end
    local frame=r.frame;local target=frame.mover or frame
    local a,b,c,d=keys(key);local db=self:Settings()
    target:ClearAllPoints();target:SetPoint(db[a],UIParent,db[b],db[c],db[d])
    if frame.mover then
        frame.mover:SetSize(frame:GetWidth()*frame:GetScale(),frame:GetHeight()*frame:GetScale())
        frame:ClearAllPoints();frame:SetPoint(db[a],frame.mover,db[a],0,0)
        if E.db then E.db.movers=E.db.movers or {};E.db.movers[r.name]=table.concat({db[a],"UIParent",db[b],math.floor(db[c]+.5),math.floor(db[d]+.5)},",") end
    end
end
function M:ApplyPositions()
    for key in pairs(self.positions) do self:ApplyPosition(key) end
    if self.ArrangeWindows then self:ArrangeWindows() end
end
function M:WindowRect(frame)
    local x,y=frame:GetLeft(),frame:GetTop()
    if not x or not y then return end
    local scale=frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return {left=x*scale,top=y*scale,width=frame:GetWidth()*scale,height=frame:GetHeight()*scale}
end
local function overlaps(a,b)
    return a.left<b.left+b.width+12 and a.left+a.width+12>b.left and a.top-a.height<b.top+12 and a.top+12>b.top-b.height
end
function M:PlaceWindow(key,rect)
    local frame=self.positions[key].frame;local target=frame.mover or frame
    local scale=target:GetEffectiveScale()/UIParent:GetEffectiveScale()
    target:ClearAllPoints();target:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",rect.left/scale,rect.top/scale)
    if frame.mover then frame:ClearAllPoints();frame:SetPoint("TOPLEFT",target,"TOPLEFT",0,0) end
end
function M:ArrangeWindows()
    if self.arrangingWindows or combat() then return end
    for _,r in pairs(self.positions) do if r.dragging or r.frame.mover and r.frame.mover:IsShown() then return end end
    self.arrangingWindows=true
    local width,height=UIParent:GetWidth(),UIParent:GetHeight();local placed={}
    local function fits(rect)
        if rect.left<12 or rect.top>height-12 or rect.left+rect.width>width-12 or rect.top-rect.height<12 then return false end
        for _,other in ipairs(placed) do if overlaps(rect,other) then return false end end
        return true
    end
    for _,key in ipairs({"game","settlement","countdown"}) do
        local r=self.positions[key]
        if r and r.frame:IsShown() then
            -- Preferences remain authoritative. Collision avoidance never writes SavedVariables.
            self:ApplyPosition(key);local rect=self:WindowRect(r.frame)
            if rect then
                local desired=rect
                if not fits(rect) then
                    local candidates={}
                    for _,other in ipairs(placed) do
                        local top=math.min(height-12,other.top-32)
                        candidates[#candidates+1]={left=other.left+other.width+12,top=top,width=rect.width,height=rect.height}
                        candidates[#candidates+1]={left=other.left-rect.width-12,top=top,width=rect.width,height=rect.height}
                        candidates[#candidates+1]={left=other.left,top=other.top+12+rect.height,width=rect.width,height=rect.height}
                        candidates[#candidates+1]={left=other.left,top=other.top-other.height-12,width=rect.width,height=rect.height}
                    end
                    for _,candidate in ipairs(candidates) do if fits(candidate) then desired=candidate;break end end
                    if desired==rect then
                        desired={left=math.max(12,math.min(width-12-rect.width,rect.left)),top=math.max(rect.height+12,math.min(height-12,rect.top)),width=rect.width,height=rect.height}
                    end
                    self:PlaceWindow(key,desired)
                end
                placed[#placed+1]=desired
            end
        end
    end
    self.arrangingWindows=nil
end
function M:BeginDrag(key)
    if combat() or self:Settings().lockFrame then return end
    local r=self.positions[key];if not r then return end;self:RegisterPosition(key,r.frame)
    local mover=r.frame.mover;if not mover then return end
    if not ElvUIMoverNudgeWindow and E.CreateMoverPopup then E:CreateMoverPopup() end
    if not ElvUIMoverNudgeWindow then return end
    if E.AssignFrameToNudge then E.AssignFrameToNudge(mover) end
    if self.RaiseWindow then self:RaiseWindow(r.frame) end
    local fn=mover:GetScript("OnDragStart");if fn then fn(mover);r.dragging=true end
end
function M:EndDrag(key)
    local r=self.positions[key];if not r or not r.dragging then return end
    if combat() then r.pendingStop=true;return end
    local fn=r.frame.mover:GetScript("OnDragStop");if fn then fn(r.frame.mover) end
    r.dragging=nil;r.pendingStop=nil;self:SavePosition(key)
    self:ArrangeWindows()
end
function M:BindDrag(key,frame)
    self:RegisterPosition(key,frame);self:ApplyPosition(key)
    local header=CreateFrame("Frame",nil,frame);header:SetPoint("TOPLEFT",frame,"TOPLEFT",0,0);header:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-32,0);header:SetHeight(32)
    header:EnableMouse(true);header:RegisterForDrag("LeftButton")
    header:SetScript("OnMouseDown",function() M:RaiseWindow(frame) end)
    header:SetScript("OnDragStart",function() M:BeginDrag(key) end);header:SetScript("OnDragStop",function() M:EndDrag(key) end)
    frame:HookScript("OnHide",function() M:EndDrag(key);if frame.mover then frame.mover:Hide() end end)
    frame.dragHeader=header
end
function M:MoveWindow(key)
    if combat() then self.pendingMover=key;self:Print(self:T("Leave combat to edit positions."));return end
    if key=="game" then self:ShowGame() elseif key=="settlement" then self:ShowSettlement() elseif key=="countdown" then self:EnsureCountdown();self.countdown.preview=true;self.countdown.frame:Show() end
    local r=self.positions[key];if not r then return end;self:RegisterPosition(key,r.frame)
    if not r.frame.mover then return end
    if not ElvUIMoverNudgeWindow and E.CreateMoverPopup then E:CreateMoverPopup() end
    if E.ToggleMoveMode then E:ToggleMoveMode("DEATHROLLMATE_"..key:upper()) else r.frame.mover:Show() end
end
