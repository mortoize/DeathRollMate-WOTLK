"""Current Lua 5.1 clients. Domain mocks and native-body UI fixtures are separate."""
from pathlib import Path
import sys

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[1]
SOURCE=ROOT/'Source'/'DeathRollMate'
sys.path.insert(0,str(ROOT/'Development'/'python_deps'))
from lupa.lua51 import LuaRuntime
old={'__file__':str(ROOT/'Development'/'test_deathroll.py'),'__name__':'frozen_fixture'}
exec((HERE/'test_deathroll_2.0.0-beta1.py').read_text(encoding='utf-8').split('results=[]')[0],old)

def load(lua,names=None):
    if names is None:
        names=[n.strip() for n in (SOURCE/'DeathRollMate.toc').read_text(encoding='utf-8').splitlines() if n.strip().endswith('.lua')]
    for name in names:
        lua.execute((SOURCE/name).read_text(encoding='utf-8-sig'),name='@DeathRollMate/'+name)
    return lua.globals().ElvUI[1].DeathRollMate

def domain(player='Host', saved=None):
    vm=LuaRuntime(unpack_returned_tuples=True)
    vm.execute(old['MOCK'].replace('then return "Host" end','then return "'+player+'" end'))
    if saved is not None: vm.globals().DeathRollMateDB=to_lua(vm,saved)
    m=load(vm,['DeathRollMate.lua','Locale.lua','Storage.lua','Communication.lua','Game.lua','Commands.lua'])
    vm.execute('''local M=ElvUI[1].DeathRollMate
      function M:UpdateLauncher()end;function M:Refresh()end;function M:ShowRestore() POPUPS.restore={data=M:Settings().lastSession}end
      function M:Popup(kind,data) POPUPS[kind]={data=data}end
      function M:Confirm(kind,fn) PENDING_CONFIRM=fn;return false end
      function M:ShowGame()end;function M:ToggleGame()end;function M:ShowSettlement()end
      function M:OpenOptions(...) OPTION_PATH={...}end
      function M:ShowHelp(chapter) M:OpenOptions('help',chapter)end
      function M:ApplyPositions()end
      M:Initialize()
      function SEND(msg,sender)M:Receive('DRMATE',msg,'WHISPER',sender)end
      function CMD(msg)M:Command(msg)end
    ''')
    return vm,m

def to_lua(vm,value):
    if isinstance(value,dict):return vm.table_from({k:to_lua(vm,v) for k,v in value.items()})
    if isinstance(value,list):return vm.table_from([to_lua(vm,v) for v in value])
    return value

def plain(value):
    if hasattr(value,'items'):
        d=dict(value.items())
        if d and set(d)==set(range(1,len(d)+1)):return [plain(d[i]) for i in range(1,len(d)+1)]
        return {str(k):plain(v) for k,v in d.items()}
    if isinstance(value,tuple):return [plain(x) for x in value]
    return value

def call(module,name,*args):return module[name](module,*args)

def native(player='Host'):
    auctions=ROOT.parent/'Mortoizes_Auctions'/'Development'
    sys.path.insert(0,str(auctions))
    import test_workspace as movers
    import test_input_focus as inputs
    vm=movers.client();vm=inputs.client(vm)
    vm.execute(r'''local E=ElvUI[1];E.initialized=true;E.media.backdropfadecolor={.07,.08,.09,.8}
      E.media.textcolor={.90,.90,.90};E.db.general.fontSize=13;E.db.general.fontStyle='OUTLINE'
      function E:UpdateMedia()end;function E:UpdateFontTemplates()end;function E:UpdateAll()end
      StaticPopupDialogs={};UISpecialFrames={};SlashCmdList={};SENT={};POPUPS={};MESSAGES={}
      function E:Print(t)MESSAGES[#MESSAGES+1]=t end
      function UnitName(unit)if unit=='player'then return TEST_PLAYER end;if unit=='target'then return 'Alice'end end
      function UnitGUID(unit)return unit=='player'and 'Player-'..TEST_PLAYER or nil end
      function GetRealmName()return 'Icecrown'end
      function GetNumPartyMembers()return PARTY_COUNT or 0 end;function GetNumRaidMembers()return RAID_COUNT or 0 end
      function UnitExists(u)return u=='player'or u=='target'end;function UnitIsPlayer()return true end
      function SendAddonMessage(p,m,d,t)SENT[#SENT+1]={p,m,d,t}end
      function SendChatMessage(m,d)SENT[#SENT+1]={'CHAT',m,d}end
      function RandomRoll(a,b)RANDOM_REQUEST={a,b}end
      function RegisterAddonMessagePrefix()end
      function IsAddOnLoaded(n)return n=='ElvUI'end
      RANDOM_ROLL_RESULT='%s rolls %d (%d-%d)'
      GameFontHighlightSmall={GetFont=function()return 'Profile A',12,''end};GameFontHighlight=GameFontHighlightSmall
      local F=MOCK_FRAME
      -- An unanchored Blizzard region has no point; never fabricate CENTER/0/0.
      function F:GetPoint(i)local p=self.points and self.points[i or 1];if p then return unpack(p)end end
      function F:IsEnabled()return not self.disabled end
      function F:SetOrientation(v)self.orientation=v end
      function F:GetOrientation()return self.orientation or 'VERTICAL'end
      local nativeText=F.SetText
      function F:SetText(t)nativeText(self,t);if self.kind=='Button'and self.fontString then nativeText(self.fontString,t)end end
      local function pixels(self,t)
        t=tostring(t or ''):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','')
        local _,count=t:gsub('[^\128-\191]','');local size=self.nativeFont and self.nativeFont[2]or 13
        return count*size*.53
      end
      function F:GetStringWidth()return pixels(self,self:GetText())end
      function F:GetStringHeight()
        local lines=0;for line in (self:GetText()..'\n'):gmatch('(.-)\n')do lines=lines+math.max(1,math.ceil(pixels(self,line)/math.max(1,self:GetWidth())))end
        return lines*((self.nativeFont and self.nativeFont[2]or 13)+3)
      end
      local width,height=F.GetWidth,F.GetHeight
      function F:GetWidth()if self.kind=='FontString'and not self.width then return self:GetStringWidth()end;return width(self)end
      function F:GetHeight()if self.kind=='FontString'and not self.height then return self:GetStringHeight()end;return height(self)end
      function F:SetInside(anchor,x,y,anchor2)
        anchor=anchor or self.parent;x=x or 1;y=y or 1;self:ClearAllPoints();self:SetPoint('TOPLEFT',anchor,'TOPLEFT',x,-y);self:SetPoint('BOTTOMRIGHT',anchor2 or anchor,'BOTTOMRIGHT',-x,y)
      end
      function F:SetOutside(anchor,x,y,anchor2)self:SetInside(anchor,-(x or 1),-(y or 1),anchor2)end
      function F:SetScrollChild(child)self.child=child;child:SetParent(self);child:ClearAllPoints();child:SetPoint('TOPLEFT',self,'TOPLEFT',0,0)end
      function F:SetStatusBarColor(...)self.statusColor={...}end
      function F:SetStatusBarTexture(texture)self.statusTexture=texture end
      function F:SetMinMaxValues(a,b)self.sliderMin=a;self.sliderMax=b end
      function F:SetPushedTexture(texture)self.pushedTexture=self.pushedTexture or self:CreateTexture();self.pushedTexture:SetTexture(texture)end
      function F:GetPushedTexture()self.pushedTexture=self.pushedTexture or self:CreateTexture();return self.pushedTexture end
      function F:SetHighlightTexture(texture)if type(texture)=='table'then self.highlightTexture=texture else self.highlightTexture=self.highlightTexture or self:CreateTexture();self.highlightTexture:SetTexture(texture)end end
      function F:RegisterForClicks(...)self.clicks={...}end
      function F:RegisterForDrag(...)self.drags={...}end
      function F:SetBlendMode(mode)self.blendMode=mode end
      function F:SetTexture(...)self.texture={...}end
      function F:GetTexture()return self.texture and self.texture[1]end
      function F:SetFontString(font)self.fontString=font end
      function F:ClearAllPoints()self.points={};self.point=nil end
      function F:SetChecked(v)self.checked=v and true or false end
      function F:GetChecked()return self.checked end
      function F:GetNumRegions()return select('#',self:GetRegions())end
      function F:SetCheckedTexture(t)self.checkedTexture=self.checkedTexture or self:CreateTexture();self.checkedTexture:SetTexture(t)end
      function F:GetCheckedTexture()return self.checkedTexture end
      function F:SetDisabledCheckedTexture(t)self.disabledCheckedTexture=self.disabledCheckedTexture or self:CreateTexture();self.disabledCheckedTexture:SetTexture(t)end
      function F:GetDisabledCheckedTexture()return self.disabledCheckedTexture end
      function F:SetDisabledTexture(t)self.disabledTexture=self.disabledTexture or self:CreateTexture();self.disabledTexture:SetTexture(t)end
      function F:GetDisabledTexture()return self.disabledTexture end
      function F:GetNormalTexture()self.normalTexture=self.normalTexture or self:CreateTexture();return self.normalTexture end
      function F:GetHighlightTexture()return self.highlightTexture end
      function F:SetVertexColor(...)self.vertexColor={...}end
      function F:SetDesaturated()end
      function F:SetRotation()end
      function F:SetToplevel()end
      function F:SetDrawLayer(...)self.drawLayer={...}end
      local S=E:GetModule('Skins');function S:GetName()return 'Skins'end;function S:RegisterEvent()end
      E.Media=E.Media or {};E.Media.Textures=E.Media.Textures or {};E.Media.Textures.Melli='Melli'
      E.Media.Textures.Close='native-close'
      local create=CreateFrame
      function CreateFrame(kind,name,parent,template)
        local f=create(kind,name,parent,template)
        if template=='UIPanelCloseButton'then f:SetSize(32,32)end
        if template=='UIPanelScrollFrameTemplate'then
          local bar=_G[name..'ScrollBar']
          for _,suffix in ipairs({'ScrollUpButton','ScrollDownButton'})do local b=create('Button',bar:GetName()..suffix,bar);b:SetSize(16,16);b:SetPoint('TOPLEFT',bar,'TOPLEFT');end
        end
        return f
      end
    ''')
    vm.globals().TEST_PLAYER=player
    math_source=movers.CORE/'Math.lua'
    vm.eval('function(s)assert(loadstring(s,"@ElvUI/Core/Math.lua"))("ElvUI",{ElvUI[1],NativeLocale,{},{},{}})end')(math_source.read_text('utf-8-sig'))
    skins=inputs.SKINS.read_text(encoding='utf-8-sig')
    vm.eval('function(s)assert(loadstring(s,"@ElvUI/Skins/Skins.lua"))("ElvUI",{ElvUI[1],NativeLocale,{},{},{}})end')(skins)
    previous_load=vm.globals().LoadAddOn
    def load_documentation(name):
        path=SOURCE.parent/str(name)/'GuideData.lua'
        if path.is_file():vm.execute(path.read_text('utf-8-sig'));return True
        return previous_load(name) if previous_load else (False,'MISSING')
    vm.globals().LoadAddOn=load_documentation
    m=load(vm)
    call(m,'Initialize')
    vm.execute('function SEND(msg,sender)ElvUI[1].DeathRollMate:Receive("DRMATE",msg,"WHISPER",sender)end;function CMD(msg)ElvUI[1].DeathRollMate:Command(msg)end')
    return vm,m

if __name__=='__main__':
    vm,m=native();call(m,'ShowGame');call(m,'ShowSettlement');call(m,'ShowRestore');print('Native UI booted')
