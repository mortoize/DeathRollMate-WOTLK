local function __m(value) local L=_G["DeathRollMate_DocumentationLocale"];return L and L:Source(value)or value end
local M=ElvUI[1].DeathRollMate
local L={texture="Interface\\AddOns\\DeathRollMate\\Media\\DiceMinimap.tga"}
M.Launcher=L
local function combat() return InCombatLockdown and InCombatLockdown() end
function L:Docked()
    local b=self.button;if not b then return false end
    local dock=MortoizeCarboniteRevisited and MortoizeCarboniteRevisited.MinimapDock
    if dock and dock.enabled and dock.items and dock.items[b] then return true end
    local parent=b:GetParent();return parent and parent~=Minimap and parent~=UIParent or false
end
function L:Position()
    if not self.button or combat() or self:Docked() then return end
    local a=math.rad(M:Settings().minimapAngle);local radius=math.max(Minimap:GetWidth(),Minimap:GetHeight())/2+8
    self.button:ClearAllPoints();self.button:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*radius,math.sin(a)*radius);self.positioned=true
end
function L:StopDrag()
    local b=self.button;if not b then return end
    if self.gesture then self.suppressUntil=GetTime()+.15 end
    self.gesture=nil;self.dragging=nil
    if b:GetScript("OnUpdate")==self.dragUpdate then b:SetScript("OnUpdate",nil) end
end
function L:Drag()
    if combat() or self:Docked() then self:StopDrag();return end
    local cx,cy=Minimap:GetCenter();local scale=Minimap:GetEffectiveScale()
    if not cx or not cy or not scale or scale<=0 then return end
    local x,y=GetCursorPosition();local dx,dy=x/scale-cx,y/scale-cy
    if dx==0 and dy==0 then return end
    local a
    if math.atan2 then a=math.deg(math.atan2(dy,dx))
    elseif dx==0 then a=dy>0 and 90 or -90
    else a=math.deg(math.atan(dy/dx));if dx<0 then a=a+180 end end
    M:Settings().minimapAngle=a%360;self:Position()
end
function L:Click(key)
    if self.gesture or GetTime()<(self.suppressUntil or 0) then return end
    if key=="LeftButton" then M:ToggleGame() elseif key=="RightButton" then M:OpenOptions() elseif key=="MiddleButton" then M:ShowSettlement() end
end
function L:Tooltip()
    GameTooltip:SetOwner(self.button,"ANCHOR_LEFT");GameTooltip:SetText(__m("|cff76b8e7Mortoize's|r |cffd7b56dDeathRoll Mate|r · v")..(M.version or ""),215/255,181/255,109/255)
    for _,key in ipairs({"Left click: game window","Right click: ElvUI options","Middle click: settlement"}) do GameTooltip:AddLine(M:T(key),.85,.85,.85) end
    GameTooltip:AddLine(M:T(self:Docked() and "Position is managed by the button dock." or "Drag: position around the minimap"),118/255,184/255,231/255);GameTooltip:Show()
end
function L:Ensure()
    if self.button or not Minimap then return end
    local b=CreateFrame("Button","DeathRollMateMinimapButton",Minimap);self.button=b;M.ui.minimapButton=b
    b:SetSize(32,32);b:SetFrameStrata("MEDIUM");b:SetFrameLevel(Minimap:GetFrameLevel()+8);b:EnableMouse(true)
    b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetAllPoints();b.icon:SetTexture(self.texture)
    b:SetNormalTexture(self.texture);b:SetPushedTexture(self.texture);b:SetHighlightTexture(self.texture,"ADD")
    b:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp");b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick",function(_,key) L:Click(key) end);b:SetScript("OnEnter",function() L:Tooltip() end);b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    self.dragUpdate=function() L:Drag() end
    b:SetScript("OnDragStart",function() L.gesture=true;if combat() or L:Docked() then return end;L.dragging=true;b:SetScript("OnUpdate",L.dragUpdate) end)
    b:SetScript("OnDragStop",function() L:StopDrag() end);b:HookScript("OnHide",function() L:StopDrag();GameTooltip:Hide() end)
    if hooksecurefunc then hooksecurefunc(b,"SetParent",function()
        if L:Docked() then L.wasDocked=true;L:StopDrag() else L:Position() end
    end) end
end
function M:UpdateLauncher()
    L:Ensure();if not L.button then return end
    local docked=L:Docked()
    if docked then L:StopDrag() elseif L.wasDocked or not L.positioned then L:Position() end
    L.wasDocked=docked
    if self:Settings().minimapEnabled then L.button:Show() else L.button:Hide() end
end
