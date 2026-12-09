-- Strict surface: unknown widget methods fail instead of being silently mocked.
-- Existing warning tests explicitly exercise the own-only preference. New default/migration tests clear it.
MortoizesRaidCooldownsDB={callView="self"}
now=100;epoch=1794474000;leaderIndex=1;raidCount=3;wire={};alerts=0
UIParent={};SlashCmdList={};UISpecialFrames={};BOOKTYPE_SPELL="spell"
function GetTime() return now end
function time() return epoch end
function GetNumRaidMembers() return raidCount end
local units={player={"A","Alpha","PALADIN"},raid1={"A","Alpha","PALADIN"},raid2={"B","Beta","PALADIN"},raid3={"T","Tank","WARRIOR"}}
function UnitGUID(u) return units[u] and units[u][1] end
function UnitName(u) return units[u] and units[u][2] end
function UnitClass(u) return "Class",units[u] and units[u][3] end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function GetRaidRosterInfo(i) return "name",i==leaderIndex and 2 or 0 end
function GetInstanceInfo() return "ICC","raid",4 end
mockLoadedAddons={}
function LoadAddOn(addon)
    if mockLoadedAddons[addon] then return true end
    local file=loadfile("Source/"..addon.."/Encounters.lua")
    if not file then return nil,"MISSING" end
    file()
    mockLoadedAddons[addon]=true
    return true
end
function InCombatLockdown() return false end
function GetSpellInfo(id) return "Spell"..id end
function GetSpellName(i) return ({"Spell64205","Spell10278","Spell6940"})[i] end
function GetSpellCooldown() return 0,0,1 end
function GetNumTalents(tab) return tab==1 and 3 or 0 end
function GetTalentInfo(tab,i) return ({"Spell53530","Spell20175","Spell47508"})[i],nil,1,1,2 end
function UnitDebuff() return nil end
function SendAddonMessage(prefix,msg,channel) wire[#wire+1]={prefix,msg,channel} end
function PlaySound() alerts=alerts+1 end
DEFAULT_CHAT_FRAME={AddMessage=function() end}
local methods={}
for _,k in ipairs({"SetClampedToScreen","SetNormalFontObject","SetHighlightTexture","SetAlpha","SetScale","SetTexture","SetAllPoints","SetHeight","SetSize","SetWidth","SetHeight","SetPoint","ClearAllPoints","SetBackdrop","SetBackdropColor","SetFrameStrata","SetMovable","EnableMouse","RegisterForDrag","StartMoving","StopMovingOrSizing","SetJustifyH","SetJustifyV","SetFontObject","SetAutoFocus","SetMaxLetters","ClearFocus","SetMultiLine","SetScrollChild","SetFont"}) do methods[k]=function() end end
function methods:SetDesaturated(v) self.desaturated=v end
function methods:SetVertexColor(...)self.vertex={...}end
function methods:SetFrameLevel(n)self.frameLevel=n end
function methods:GetFrameLevel()return self.frameLevel or 0 end
function methods:SetHitRectInsets(...)self.hitInsets={...}end
function methods:SetAllPoints(frame)self.allPoints=frame end
function methods:SetTexCoord(...) self.texCoord={...} end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:GetScript(k) return self.scripts[k] end
function methods:HookScript(k,v) local original=self.scripts[k];self.scripts[k]=function(...) if original then original(...) end;v(...) end end
function methods:GetName() return self.frameName end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width or 0 end
function methods:GetHeight() return self.height or 0 end
function methods:SetAttribute(k,v) self.attributes=self.attributes or {};self.attributes[k]=v end
function methods:GetAttribute(k) return self.attributes and self.attributes[k] end
function methods:RegisterForClicks(...) self.clicks={...} end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:UnregisterEvent(e) self.events[e]=nil end
function methods:UnregisterAllEvents() self.events={} end
function methods:GetPoint() return "CENTER",UIParent,"CENTER",0,0 end
function methods:SetText(v) self.text=tostring(v) end
function methods:SetTextColor(r,g,b,a) self.textColor={r,g,b,a} end
function methods:GetText() return self.text or "" end
function methods:GetStringHeight() return 400 end
function methods:CreateTexture() return CreateFrame("Texture") end
function methods:CreateFontString() return CreateFrame("FontString") end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown~=false end
function methods:Enable() self.enabled=true end
function methods:Disable() self.enabled=false end
createdFrames={}
function CreateFrame(kind,name,parent,template)
 createdFrames[#createdFrames+1]={kind=kind,name=name,parent=parent}
 local f=setmetatable({scripts={},events={},kind=kind,template=template,frameName=name},{__index=methods});if name then _G[name]=f end;return f
end
DBM={callbacks={}}
DBM.Options={CountdownVoice="ConfiguredVoice"}
nativeWarnings={};nativeTimers={};nativeMoves={}
function DBM:NewMod(id)
 local mod={Options={},id=id}
 function mod:NewSpecialWarning(format,enabled,option,version,sound)
  return {Show=function(_,text) nativeWarnings[#nativeWarnings+1]={text=text,sound=sound};if sound>0 and not DBM.Options.DontPlaySpecialWarningSound then alerts=alerts+1 end end}
 end
 function mod:NewTimer(duration,label,icon,enabled,option,color,inline,keep,countdown,countMax)
  assert(option and countdown==1 and countMax==3,"native countdown requires timer option")
  mod.Options[option]=enabled;mod.Options[option.."CVoice"]=countdown
  local t={option=option,stops=0,starts=0}
  function t:Start(seconds,text)
   self.starts=self.starts+1;self.seconds=seconds;self.text=text;self.active=true
   self.voice=not DBM.Options.DontPlayCountdowns and mod.Options[option.."CVoice"] or 0
   return self
  end
  function t:Stop() self.stops=self.stops+1;self.active=false end
  nativeTimers[#nativeTimers+1]=t;return t
 end
 return mod
end
function DBM:MoveWarning() nativeMoves.warning=true end
function DBM:MoveSpecialWarning() nativeMoves.special=true end
DBT={ShowMovableBar=function() nativeMoves.bars=true end}
function DBM:RegisterCallback(event,fn) self.callbacks[event]=self.callbacks[event] or {};table.insert(self.callbacks[event],fn) end
function fire(event,...) for _,fn in ipairs(DBM.callbacks[event] or {}) do fn(event,...) end end
STANDARD_TEXT_FONT="Fonts\\FRIZQT__.TTF"
ElvUI={{Options={args={}},InspectData={GetCharacter=function(_,guid) return {guid=guid,pointsText="0/54/17",stamp=epoch,activeGroup=1},"U" end}}}
ElvUI[1].GetModule=function() return nil end

ElvUI[1].ToggleOptionsUI=function(_,path) openedOptions=path end
