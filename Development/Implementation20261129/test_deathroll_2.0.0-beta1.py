from pathlib import Path
import sys,json,zipfile,time
BASE=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(BASE/'Development'/'python_deps'))
from lupa.lua51 import LuaRuntime
SRC=BASE/'Source'/'DeathRollMate'
MOCK=r'''
NOW=100; FRAMECOUNT=0; TEXTUPDATES=0; MESSAGES={}; SENT={}; POPUPS={}; SlashCmdList={};StaticPopupDialogs={};UISpecialFrames={}
RANDOM_ROLL_RESULT="%s rolls %d (%d-%d)"
local noop=function() end
local methods={}
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:GetScript(k) return self.scripts[k] end
function methods:RegisterEvent(k) self.events[k]=true end
function methods:SetPoint(...) self.point={...} end
function methods:GetPoint() return "CENTER",UIParent,"CENTER",0,0 end
function methods:SetText(t) self.text=t;TEXTUPDATES=TEXTUPDATES+1 end
function methods:GetText() return self.text or "" end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetWidth(v) self.width=v end
function methods:GetWidth() return self.width or 140 end
function methods:SetHeight(v) self.height=v end
function methods:GetHeight() return self.height or 140 end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown and (not self.parent or self.parent:IsShown()) end
function methods:SetFontString(f) self.fontString=f end
function methods:GetFontString() return self.fontString end
function methods:GetFont() return "font",12,"" end
function methods:GetFrameLevel() return 1 end
function methods:GetStringHeight() return #(self.text or "")/75*15 end
function methods:GetCenter() return 100,100 end
function methods:GetEffectiveScale() return 1 end
function methods:HasFocus() return false end
local names={"SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetTemplate","SetTextColor","SetFont","SetJustifyH","SetJustifyV","SetMovable","EnableMouse","RegisterForDrag","RegisterForClicks","SetClampedToScreen","SetScale","SetFrameStrata","SetFrameLevel","SetTexCoord","SetTexture","SetBlendMode","SetHighlightTexture","SetScrollChild","ClearAllPoints","SetStatusBarTexture","SetStatusBarColor","SetMinMaxValues","SetValue","StartMoving","StopMovingOrSizing","SetOwner","AddLine","SetAutoFocus","SetNumeric","SetMaxLetters","ClearFocus"}
names[#names+1]="SetTextInsets"
for _,n in ipairs(names) do methods[n]=noop end
local function object(kind,name,parent)
    FRAMECOUNT=FRAMECOUNT+1
    local o=setmetatable({kind=kind,name=name,parent=parent,shown=true,scripts={},events={}}, {__index=function(t,k) local m=methods[k];if not m and k:match("^%u") then error("Unmocked widget method "..tostring(k)) end;return m end})
    if name then _G[name]=o end
    return o
end
function methods:CreateFontString(...) return object("FontString",nil,self) end
function methods:CreateTexture(...) return object("Texture",nil,self) end
CreateFrame=object
UIParent=object("Frame","UIParent");Minimap=object("Frame","Minimap",UIParent)
GameTooltip=object("GameTooltip","GameTooltip",UIParent)
DEFAULT_CHAT_FRAME={AddMessage=function(_,v) table.insert(MESSAGES,v) end}
function GetTime() return NOW end
function time() return 1000+math.floor(NOW) end
function date() return "12:00:00" end
function UnitName(unit) if unit=="player" then return "Host" end;if unit=="target" then return "Alice" end end
function UnitIsPlayer() return true end
function UnitExists(unit) return unit=="player" or unit=="target" end
function UnitIsUnit(a,b) return a==b end
function GetRealmName() return "Icecrown" end
function GetNumRaidMembers() return 0 end
function GetNumPartyMembers() return 0 end
function GetRaidRosterInfo() end
function IsInInstance() return false end
function IsAddOnLoaded(n) return n=="ElvUI" end
function GetCursorPosition() return 110,110 end
function CheckInteractDistance() return true end
function UnitInRange() return true end
function InCombatLockdown() return false end
function RegisterAddonMessagePrefix() end
function SendAddonMessage(p,m,d,t) table.insert(SENT,{p,m,d,t}) end
function SendChatMessage(m,d) table.insert(SENT,{"CHAT",m,d}) end
function RandomRoll(a,b) LAST_RANDOM={a,b} end
function PlaySound() end
function StaticPopup_Show(k,a,b,data) POPUPS[k]={data=data} end
function UpdateAddOnMemoryUsage() end
function GetAddOnMemoryUsage() return 42 end
local skins={HandleButton=noop,HandleCloseButton=noop,HandleCheckBox=noop}
E={Options={args={}},media={normFont="font",normTex="tex"},Libs={AceConfigRegistry={NotifyChange=noop},AceConfigDialog={SelectGroup=noop}},modules={}}
function E:NewModule(n) local m={};self.modules[n]=m;return m end
function E:GetModule(n) if n=="Skins" then return skins end;return self.modules[n] end
function E:RegisterModule(n,fn) self.moduleInit=fn end
function E:MortoizeOpenOptions(key) self.optionKey=key end
function E:Print(s) table.insert(MESSAGES,s) end
ElvUI={E}
LibStub=function(n) if n=="LibElvUIPlugin-1.0" then return {RegisterPlugin=function(_,n,fn) PLUGIN=n;PLUGIN_CALLBACK=fn end} end end
function SEND(m,s) DeathRollMate.scripts.OnEvent(DeathRollMate,"CHAT_MSG_ADDON","DRMATE",m,"WHISPER",s) end
function CMD(m) SlashCmdList.DEATHROLLMATE(m) end
'''
HOOK=r'''
return {db=DB,roll=HandleRoll,parse=ParseRollMessage,receive=HandleAddonMessage,new=NewGame,reset=ResetAll,
    add=AddParticipant,save=SaveSessionSnapshot,restore=RestoreSessionSnapshot,refresh=RefreshUI,
    state=function() return state,currentMax,nextPlayer,timeoutDeadline,resultText end,
    parts=participants,order=participantOrder,history=history,audit=auditLog,settlement=settlementEntries,ui=ui,
    settlementUi=settlementUi,showSettlement=ShowSettlementPanel,chat=SafeSendChat,
    host=function() return hostName,remoteHost,gameId end,timeout=HandleTimeoutExpired}
'''
def runtime(baseline=False,player='Host'):
    lua=LuaRuntime(unpack_returned_tuples=True);lua.execute(MOCK.replace('then return "Host" end','then return "'+player+'" end'))
    if baseline:
        with zipfile.ZipFile(BASE/'Package'/'DeathRollMate-1.6.3.zip') as z: code=z.read('DeathRollMate/DeathRollMate.lua').decode('utf-8-sig')
    else: code=(SRC/'DeathRollMate.lua').read_text(encoding='utf-8')
    hook=lua.execute(code+HOOK)
    if baseline: lua.execute('DeathRollMate.scripts.OnEvent(DeathRollMate,"ADDON_LOADED","DeathRollMate")')
    else:
        lua.execute((SRC/'ElvUI.lua').read_text(encoding='utf-8'))
        lua.execute('E.moduleInit();PLUGIN_CALLBACK()')
    return lua,hook
results=[]
def test(name,fn):
    try: fn();results.append({'test':name,'status':'passed'})
    except Exception as e: results.append({'test':name,'status':'failed','error':str(e)})
def eq(a,b): assert a==b,(a,b)
def isolated(fn):
    def run(): l,h=runtime();fn(l,h)
    return run

test('ElvUI plugin registration, native options and saved-variable compatibility',isolated(lambda l,h:(eq(l.globals().PLUGIN,'DeathRollMate'),eq(l.eval('E.Options.args.deathRollMate.type'),'group'),eq(h.db().startRoll,1000),eq(l.eval('DeathRollMate.scripts.OnUpdate == nil'),True))))
test('Native configuration opens without creating the game/config frame',isolated(lambda l,h:(l.globals().CMD('config'),eq(l.globals().E.optionKey,'deathRollMate'),eq(h.ui.frame,None),eq(h.ui.configFrame,None))))
test('New 5000 command retains explicit maximum, first roll starts timer',isolated(lambda l,h:(l.globals().CMD('new 5000'),eq(h.db().startRoll,5000),eq(h.state()[0],'ARMED'),eq(h.state()[3],None),h.roll('Host',2300,1,5000),eq(h.state()[1],2300),eq(h.state()[0],'ACTIVE'),eq(h.state()[3],110))))
test('Invalid range and invalid numeric roll leave maximum unchanged',isolated(lambda l,h:(h.new(),h.roll('Alice',500,1,999),eq(h.state()[1],1000),h.roll('Alice',2000,1,1000),eq(h.state()[1],1000),h.roll('Alice',2.5,1,1000),eq(h.state()[1],1000))))
test('Reverse minimum settles winner and stops timer',isolated(lambda l,h:(h.new(),h.roll('Alice',1,1,1000),eq(h.state()[0],'DONE'),eq(h.state()[3],None))))
def classic(l,h):
    l.globals().E.DeathRollMate.SetMode(l.globals().E.DeathRollMate,'CLASSIC');h.new();h.roll('Alice',1,1,1000)
    eq(h.state()[0],'DONE');eq(h.parts.Alice.eliminated,True)
test('Classic minimum loses',isolated(classic))
def elimination(l,h):
    l.globals().E.DeathRollMate.SetMode(l.globals().E.DeathRollMate,'ELIMINATION');h.db().betGold=1;h.new();h.add('Alice','Accepted');h.add('Bob','Accepted')
    h.roll('Alice',1,1,1000);eq(h.state()[0],'ACTIVE');eq(h.state()[1],1000);eq(h.parts.Alice.eliminated,True);eq(len(h.settlement),2)
    nxt=h.state()[2];h.roll(nxt,1,1,1000);eq(h.state()[0],'DONE');eq(len(h.settlement),3)
test('Elimination continues and accumulates settlement until one remains',isolated(elimination))
def turns(l,h):
    h.new();h.roll('Alice',800,1,1000);eq(h.state()[2],'Host');h.roll('Alice',600,1,800);eq(h.state()[1],800);h.roll('Host',600,1,800);eq(h.state()[1],600)
test('Turn order applies while late joining is open',isolated(turns))
OFFER='OFFER|g1|Alice|1000|1|WIN|10|10000|TARGET|ARMED|1000||0|REVERSE|POT'
def join(l,h):
    l.globals().SEND(OFFER,'Alice');l.globals().CMD('join');l.globals().SEND('JOINACK|g1|Host|OK','Alice')
test('Offer does not mutate rules or host before acceptance',isolated(lambda l,h:(l.globals().SEND(OFFER,'Alice'),eq(h.db().betGold,0),eq(h.state()[0],'IDLE'),eq(h.host(),(None,None,None)))))
test('Offer cannot hijack a local armed game',isolated(lambda l,h:(h.new(),l.globals().SEND(OFFER,'Alice'),eq(h.host()[0],'Host'),eq(h.state()[0],'ARMED'))))
test('START cannot start an unaccepted remote session',isolated(lambda l,h:(l.globals().SEND('START|g1|Alice|500|1|WIN|10|10000|PARTY','Alice'),eq(h.state()[0],'IDLE'),eq(h.db().startRoll,1000))))
test('Spoofed offer host identity rejected',isolated(lambda l,h:(l.globals().SEND(OFFER,'Mallory'),eq(l.eval('POPUPS.DEATHROLLMATE_JOIN == nil'),True))))
def remote(l,h):
    join(l,h);eq(h.host()[1],'Alice');eq(h.db().betGold,1);eq(h.state()[3],None)
    l.globals().SEND('TURN|g1|ACTIVE|800|Host|1','Mallory');eq(h.state()[0],'ARMED')
    l.globals().SEND('TURN|wrong|ACTIVE|800|Host|1','Alice');eq(h.state()[0],'ARMED')
    l.globals().SEND('TURN|g1|ACTIVE|800|Host|1','Alice');eq(h.state()[1],800);eq(h.state()[3],110)
    l.globals().NOW=105;l.globals().SEND('TURN|g1|ACTIVE|800|Host|1','Alice');eq(h.state()[3],110)
    l.globals().NOW=111;l.execute('DeathRollMate.scripts.OnUpdate(DeathRollMate,1)');eq(h.state()[0],'ACTIVE');eq(h.state()[3],None)
test('Accepted host/session validation, duplicate TURN and follower timeout',isolated(remote))
def forged_ack(l,h):
    l.globals().SEND(OFFER,'Alice');l.globals().CMD('join');l.globals().SEND('JOINACK|g1|Host|OK','Mallory');eq(h.host()[1],None)
test('Spoofed JOINACK cannot accept invitation',isolated(forged_ack))
def duplicate(l,h):
    join(l,h);msg='ROLL|g1|Alice|500|1|1000|500|Host|ACTIVE|1';l.globals().SEND(msg,'Alice');l.globals().SEND(msg,'Alice');eq(len(h.history),1)
test('Duplicate remote ROLL counted once',isolated(duplicate))
def snapshot(l,h):
    h.db().betGold=2;h.new();h.roll('Alice',1,1,1000);eq(len(h.settlement),1);h.settlement[1].paid=True;h.save();h.db().betGold=3;h.restore();eq(h.db().betGold,2);eq(h.settlement[1].paid,True)
test('Session restores rule settings, settlement and paid flags',isolated(snapshot))
def pooled(l,h):
    l.globals().CMD('show');l.globals().CMD('help');n=l.globals().FRAMECOUNT
    for _ in range(30): l.globals().CMD('toggle');l.globals().CMD('help');l.globals().CMD('config')
    eq(l.globals().FRAMECOUNT,n);eq(h.ui.configFrame,None)
test('Repeated game/help/options navigation allocates no additional widgets',isolated(pooled))
def bounds(l,h):
    h.new()
    for i in range(100): h.add('Player'+str(i),'Accepted')
    eq(len(h.order),50)
    for i in range(200): h.roll('Host',500,1,999)
    assert len(h.history)<=50 and len(h.audit)<=120
    for i in range(200): l.globals().SEND('VERSION|-|2','Peer'+str(i))
    eq(l.globals().E.DeathRollMate.Stats(l.globals().E.DeathRollMate).peers,50)
test('Participant, log and peer data are bounded',isolated(bounds))
def timer_draw(l,h):
    l.globals().CMD('show');h.new();h.roll('Host',500,1,1000);n=l.globals().TEXTUPDATES
    l.execute('for i=1,10 do NOW=NOW+0.1;DeathRollMate.scripts.OnUpdate(DeathRollMate,0.1) end')
    updates=l.globals().TEXTUPDATES-n;assert updates<=50,updates
test('Timer tick avoids full participant/history redraw',isolated(timer_draw))
test('Localized roll parser and same-realm name normalization',isolated(lambda l,h:(eq(h.parse('Alice rolls 432 (1-1000)'),('Alice',432,1,1000)),eq(h.parse('Alice-Icecrown rolls 432 (1-1000)')[0],'Alice'),eq(h.parse('Alice-Other rolls 432 (1-1000)')[0],'Alice-Other'))))
def icon():
    from PIL import Image
    with Image.open(SRC/'Media'/'DiceMinimap.tga') as im: eq(im.size,(64,64));eq(im.mode,'RGBA')
test('64x64 uncompressed RGBA TGA icon is readable',icon)

def chat(l,h):
    h.db().reportChannel='SAY';l.globals().CMD('announce')
    eq(l.globals().SENT[len(l.globals().SENT)][1],'CHAT')
test('Announce sends an actual chat message',isolated(chat))
# Explicit same-clock comparison, independent of wall-clock sleeps.
def game_ids(l,h):
    h.new();first=h.host()[2];h.new();assert h.host()[2]!=first
test('Repeated new games at identical GetTime have distinct IDs',isolated(game_ids))
def pending_offer(l,h):
    l.globals().SEND(OFFER,'Alice');l.globals().CMD('join')
    l.globals().SEND(OFFER.replace('Alice','Bob').replace('g1','g2'),'Bob')
    l.globals().SEND('JOINACK|g1|Host|OK','Alice');eq(h.host()[1],'Alice')
test('Pending join cannot be redirected by a second host offer',isolated(pending_offer))
def pagination(l,h):
    h.db().betGold=1;h.new()
    for i in range(25): h.add('P'+str(i),'Accepted')
    h.roll('Host',1,1,1000);eq(len(h.settlement),25)
    eq(len(h.settlementUi.checks),8)
    # Page controls are found by their visible labels, not frame creation order.
    # In the test-only chunk set the page through its lexical upvalue.
    setpage=l.eval('function(f) for i=1,100 do local n=debug.getupvalue(f,i); if not n then break end;if n=="settlementPage" then debug.setupvalue(f,i,2);return end end end')
    refresh=l.eval('function(f) for i=1,100 do local n,v=debug.getupvalue(f,i);if not n then break end;if n=="RefreshSettlementPanel" then return v end end end')(h.showSettlement)
    setpage(refresh);refresh()
    eq(h.settlementUi.pageLabel.text,'2 / 4')
    check=h.settlementUi.checks[1];check.SetChecked(check,True);check.scripts.OnClick(check)
    eq(h.settlement[9].paid,True);eq(h.settlement[1].paid,False)
    h.restore();eq(len(h.settlement),25);eq(h.settlement[9].paid,True)
test('Settlement pages address correct payment and restore beyond first page',isolated(pagination))
def latejoin(l,h):
    h.new();h.roll('Alice',800,1,1000);h.roll('Bob',600,1,800);eq(h.parts.Bob.name,'Bob');eq(h.state()[1],600)
test('A new matching roller can enter while registration is open',isolated(latejoin))
def freeze(l,h):
    h.new();l.globals().CMD('mode classic');eq(h.db().gameMode,'REVERSE')
test('Slash commands cannot change preset mid-session',isolated(freeze))
def pair_play():
    host,hh=runtime();client,ch=runtime(player='Alice');hh.db().inviteScope='TARGET';hh.db().requireJoinRequest=False
    hi=ci=0
    def pump():
        nonlocal hi,ci
        for _ in range(5):
            hs=host.globals().SENT
            while hi<len(hs):
                hi+=1;m=hs[hi]
                if m[1]=='DRMATE' and m[4]=='Alice': client.globals().SEND(m[2],'Host')
            cs=client.globals().SENT
            while ci<len(cs):
                ci+=1;m=cs[ci]
                if m[1]=='DRMATE' and m[4]=='Host': host.globals().SEND(m[2],'Alice')
    host.globals().CMD('invite');pump();client.globals().CMD('join');pump()
    eq(ch.host()[1],'Host');eq(ch.state()[0],'ARMED')
    hh.roll('Host',800,1,1000);pump();eq(ch.state()[1],800);eq(ch.state()[2],'Alice')
    hh.roll('Alice',400,1,800);pump();eq(ch.state()[1],400);eq(ch.state()[2],'Host')
    hh.roll('Host',1,1,400);pump();eq(ch.state()[0],'DONE')
test('Two independent clients: target invite, join, whisper turns and final result',pair_play)
test('Host CANCEL releases follower session and timer',isolated(lambda l,h:(join(l,h),l.globals().SEND('CANCEL|g1','Alice'),eq(h.state()[0],'IDLE'),eq(h.host(),(None,None,None)))))
def utf8chat(l,h):
    h.db().reportChannel='SAY';h.chat('ő'*200)
    m=l.globals().SENT[len(l.globals().SENT)][2];assert len(m.encode('utf-8'))<=255;assert m.endswith('...')
test('Chat payload obeys byte limit without splitting UTF-8',isolated(utf8chat))
def free(l,h):
    offer=OFFER.replace('|10|10000|','|0|10000|').replace('|REVERSE|','|FREE|')
    l.globals().SEND(offer,'Alice');l.globals().CMD('join');l.globals().SEND('JOINACK|g1|Host|OK','Alice')
    l.globals().SEND('TURN|g1|ACTIVE|800|Host|1','Alice');eq(h.db().timeoutEnabled,False);eq(h.state()[3],None)
test('Remote Free game retains disabled timeout',isolated(free))
def hello(l,h):
    l.globals().SEND('HELLO|-|2','Alice');n=len(l.globals().SENT)
    for _ in range(20): l.globals().SEND('HELLO|-|2','Alice')
    eq(len(l.globals().SENT),n)
test('Version request replies are rate limited per sender',isolated(hello))

memory={}
for baseline in (True,False):
    try:
        l,h=runtime(baseline);l.eval('collectgarbage')('collect');idle=l.eval('collectgarbage')('count')
        l.globals().CMD('show');l.eval('collectgarbage')('collect');warm=l.eval('collectgarbage')('count');widgets=l.globals().FRAMECOUNT
        for _ in range(100): l.globals().CMD('toggle')
        l.eval('collectgarbage')('collect');after=l.eval('collectgarbage')('count')
        h.new();h.roll('Host',500,1,1000);updates=l.globals().TEXTUPDATES
        for _ in range(10): l.execute('NOW=NOW+0.1;DeathRollMate.scripts.OnUpdate(DeathRollMate,0.1)')
        memory['1.6.3' if baseline else '2.0.0-beta1']={'idle_lua_kib':round(idle,2),'warm_ui_lua_kib':round(warm,2),'after_100_toggles_lua_kib':round(after,2),'retained_growth_kib':round(after-warm,2),'warm_widget_objects':widgets,'timer_text_updates_per_second':l.globals().TEXTUPDATES-updates}
    except Exception as e: memory['baseline' if baseline else 'new']={'error':str(e)}
report={'runtime':'Lupa Lua 5.1','scope':'Mocked WoW/ElvUI APIs; no live renderer, networking or client memory attribution','results':results,'memory':memory}
(BASE/'Development'/'TEST_RESULTS.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps({'passed':sum(r['status']=='passed' for r in results),'failed':[r for r in results if r['status']=='failed'],'memory':memory},ensure_ascii=False,indent=2))
sys.exit(1 if any(r['status']=='failed' for r in results) else 0)
