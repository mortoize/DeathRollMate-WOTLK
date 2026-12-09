local E=ElvUI[1]
local M=E.DeathRollMate
M.uiColors={gold={215/255,181/255,109/255,1},blue={118/255,184/255,231/255,1},body={.9,.9,.9,1},muted={.72,.74,.77,1},danger={.94,.60,.57,1}}
local fonts=setmetatable({},{__mode="k"})
local windows=setmetatable({},{__mode="k"})
local sections=setmetatable({},{__mode="k"})
local windowOrder={}
local function familyLevel(root,frame,level)
    frame:SetFrameLevel(level)
    if not frame.deathRollWindowMouseHook then
        frame.deathRollWindowMouseHook=true
        frame:HookScript("OnMouseDown",function() M:RaiseWindow(root) end)
    end
    for _,child in ipairs({frame:GetChildren()}) do
        familyLevel(root,child,child==frame.backdrop and math.max(0,level-1) or level+1)
    end
end
function M:RaiseWindow(frame)
    if not windows[frame] then return end
    if frame.deathRollWindowKind=="dialog" then familyLevel(frame,frame,300);return end
    if frame.deathRollWindowKind=="menu" then familyLevel(frame,frame,220);return end
    if windowOrder[#windowOrder]==frame then return end
    for i=#windowOrder,1,-1 do if windowOrder[i]==frame then table.remove(windowOrder,i) end end
    windowOrder[#windowOrder+1]=frame
    -- Keep the complete family above the previous window, including its scroll children.
    -- Three runtime windows fit below the native ElvUI nudge panel at level 100.
    for i,window in ipairs(windowOrder) do familyLevel(window,window,i*20) end
end
function M:FontSize() return math.max(13,tonumber(E.db and E.db.general and E.db.general.fontSize) or 13) end
function M:StyleFont(label,offset,role)
    role=role or "body";offset=offset or 0;fonts[label]={offset=offset,role=role}
    local size=math.max(12,self:FontSize()+offset)
    label:FontTemplate(nil,size)
    local color=role=="body" and E.media and E.media.textcolor or self.uiColors[role]
    label:SetTextColor(unpack(color or self.uiColors.body))
end
function M:SetText(label,value)
    value=tostring(value or "")
    if label.deathRollText~=value then label.deathRollText=value;label:SetText(value) end
end
function M:Label(parent,text,width,role,offset)
    local f=parent:CreateFontString(nil,"OVERLAY");f:SetJustifyH("LEFT");f:SetJustifyV("MIDDLE")
    f:SetWidth(width or 100);self:StyleFont(f,offset or 0,role);self:SetText(f,text);return f
end
function M:StyleFrame(frame,window)
    frame:SetTemplate("Default")
    if window then frame:SetBackdropBorderColor(unpack(self.uiColors.gold));windows[frame]=true end
end
function M:Button(parent,text,width,fn,primary)
    local b=CreateFrame("Button",nil,parent);b:SetSize(width or 100,28)
    local font=b:CreateFontString(nil,"OVERLAY");font:SetPoint("CENTER");font:SetJustifyH("CENTER");b:SetFontString(font)
    local skin=E:GetModule("Skins");skin:HandleButton(b)
    self:StyleFont(font,-1,primary and "blue" or "body");b:SetText(text or "")
    local L=_G["DeathRollMate_DocumentationLocale"];if L then L:FitButton(b,font)end
    b:SetScript("OnClick",function(self,button) if fn then fn(self,button) end end)
    return b
end
function M:Check(parent,text,fn)
    local b=CreateFrame("CheckButton",nil,parent);b:SetSize(24,24)
    E:GetModule("Skins"):HandleCheckBox(b)
    local label=self:Label(b,text,220,"body",-1);label:SetPoint("LEFT",b,"RIGHT",3,0);b.label=label
    b:SetScript("OnClick",function(self) if fn then fn(not not self:GetChecked(),self) end end)
    return b
end
function M:Section(parent,title)
    local f=CreateFrame("Frame",nil,parent);self:StyleFrame(f);f:SetBackdropBorderColor(unpack(self.uiColors.gold));f:EnableMouse(false)
    local label=self:Label(f,title,400,"gold",-1);label:SetPoint("TOPLEFT",f,"TOPLEFT",10,6);f.title=label
    sections[f]=true;return f
end
function M:SetSectionTitle(section,title)
    self:SetText(section.title,title)
    local width=section.title:GetStringWidth()+12
    section.title:SetWidth(width)
    if not section.titleBG then
        local bg=section:CreateTexture(nil,"ARTWORK");bg:SetPoint("TOPLEFT",section.title,"TOPLEFT",-5,1);bg:SetPoint("BOTTOMRIGHT",section.title,"BOTTOMRIGHT",5,-1)
        section.titleBG=bg;section.title:SetDrawLayer("OVERLAY",1)
    end
    local color=E.media and E.media.backdropcolor or {.1,.1,.1}
    section.titleBG:SetTexture(color[1],color[2],color[3],1)
end
function M:StyleScroll(scroll)
    local bar=scroll.ScrollBar or _G[(scroll:GetName() or "").."ScrollBar"]
    if bar then E:GetModule("Skins"):HandleScrollBar(bar) end
end
function M:StyleEditBox(edit)
    E:GetModule("Skins"):HandleEditBox(edit);self:StyleFont(edit,-1)
end
function M:Window(name,title,width,height)
    local f=CreateFrame("Frame",name,UIParent);f:SetSize(width,height);f:SetFrameStrata("DIALOG");f:EnableMouse(true);f:SetClampedToScreen(true)
    self:StyleFrame(f,true)
    f.deathRollWindowKind=name=="DeathRollMateDialog" and "dialog" or name=="DeathRollMatePlayerMenu" and "menu" or "window"
    f.title=self:Label(f,title,width-48,"gold");f.title:SetPoint("TOPLEFT",10,-8);f.title:SetHeight(22)
    f.close=CreateFrame("Button",nil,f,"UIPanelCloseButton");E:GetModule("Skins"):HandleCloseButton(f.close);f.close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-3,-3)
    f.close:SetScript("OnClick",function() f:Hide() end)
    f:HookScript("OnShow",function() M:RaiseWindow(f) end)
    f:HookScript("OnHide",function() if M.ArrangeWindows then M:ArrangeWindows() end end)
    f:Hide();if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]=name end
    return f
end
function M:Restyle()
    for label,record in pairs(fonts) do self:StyleFont(label,record.offset,record.role) end
    for f in pairs(windows) do f:SetBackdropBorderColor(unpack(self.uiColors.gold)) end
    for f in pairs(sections) do f:SetBackdropBorderColor(unpack(self.uiColors.gold));if f.title then self:SetSectionTitle(f,f.title.deathRollText or "") end end
    if self.RefreshSectionColors then self:RefreshSectionColors() end
    if self.LayoutWindows then self:LayoutWindows() end
end
function M:InitStyle()
    if self.styleInitialized then return end;self.styleInitialized=true
    if self.InitMoverInputFocus then self:InitMoverInputFocus() end
    if hooksecurefunc then
        for _,method in ipairs({"UpdateMedia","UpdateFontTemplates","UpdateAll"}) do
            if type(E[method])=="function" then hooksecurefunc(E,method,function() if M.initialized and not M.restyleBusy then M.restyleBusy=true;M:Restyle();M:ApplyPositions();M.restyleBusy=nil end end) end
        end
    end
end
-- Gold decoration leases are confined to this addon's native InlineGroups.
local leases=setmetatable({},{__mode="k"});local owners=setmetatable({},{__mode="k"});local watched=setmetatable({},{__mode="k"})
local function paintGold(surface,lease)
    lease.painting=true;surface:SetBackdropBorderColor(unpack(M.uiColors.gold));lease.painting=nil
end
function M:RefreshSectionColors() for surface,lease in pairs(leases) do paintGold(surface,lease) end end
function M:ReleaseSection(owner)
    local surface=owners[owner];if not surface then return end;owners[owner]=nil
    local lease=leases[surface];lease.count=lease.count-1
    if lease.count==0 then leases[surface]=nil;surface:SetBackdropBorderColor(unpack(lease.color)) end
end
function M:AcquireSection(owner,surface)
    if not surface or not surface.GetBackdropBorderColor then return end
    if owners[owner]~=surface then
        self:ReleaseSection(owner);local lease=leases[surface]
        if not lease then lease={count=0,color={surface:GetBackdropBorderColor()}};leases[surface]=lease end
        lease.count=lease.count+1;owners[owner]=surface
    end
    if not watched[surface] and hooksecurefunc then
        watched[surface]=true;hooksecurefunc(surface,"SetBackdropBorderColor",function(f,r,g,b,a)
            local lease=leases[f];if lease and not lease.painting then lease.color={r,g,b,a or 1};paintGold(f,lease) end
        end)
    end
    paintGold(surface,leases[surface])
end
function M:SectionControl()
    local gui=E.Libs and E.Libs.AceGUI or LibStub("AceGUI-3.0",true);if not gui then return end
    local kind="DeathRollMateSection"
    if not gui:GetWidgetVersion(kind) then
        gui:RegisterWidgetType(kind,function()
            local w=gui:Create("Label");w.type=kind;local release=w.OnRelease
            w.frame:EnableMouse(false)
            w.frame:HookScript("OnShow",function() local parent=w.parent;M:AcquireSection(w,parent and parent.content and parent.content:GetParent()) end)
            w.frame:HookScript("OnHide",function() M:ReleaseSection(w) end)
            w.OnRelease=function(self) M:ReleaseSection(self);if release then release(self) end end
            return w
        end,1)
    end
    return kind
end
