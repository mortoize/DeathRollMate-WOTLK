from runtime import native,call,SOURCE
import json

def run():
    vm,m=native()
    from pathlib import Path
    widgets=Path(r'E:\world of warcraft 3.3.5a hd\Interface\AddOns\ElvUI_OptionsUI\Libraries\Ace3\AceGUI-3.0\widgets')
    for name in ('AceGUIWidget-Label.lua','AceGUIContainer-InlineGroup.lua'):
        vm.execute((widgets/name).read_text('utf-8-sig'),name='@ElvUI/'+name)
    checks=vm.execute(r'''
local M=ElvUI[1].DeathRollMate;local E=ElvUI[1];local n=0
local function check(v,label)assert(v,label);n=n+1 end
local function fire(f,event,...)local fn=f:GetScript(event);if fn then return fn(f,...)end end
local function color(f,r,g,b,a)local x,y,z,w=f:GetBackdropBorderColor();return math.abs(x-r)<.00001 and math.abs(y-g)<.00001 and math.abs(z-b)<.00001 and (not a or math.abs(w-a)<.00001)end
local function blue(f)return color(f,118/255,184/255,231/255,1)end
M:Settings().language='huHU';MortoizeLocale_DeathRollMate='huHU';M:ShowGame()
local ui=M.ui;local f=ui.frame
check(f:GetWidth()==560,'approved game width')
check(color(f,215/255,181/255,109/255,1),'gold runtime window')
for _,section in ipairs({ui.current,ui.controls,ui.participantSection,ui.historySection})do check(color(section,215/255,181/255,109/255,1)and section.title,'gold named section')end
check(#ui.participantRows==50 and #ui.historyRows==50,'bounded reusable list rows')
check(f.mover and M.positions.game and E.CreatedMovers.DeathRollMate_gameMover,'native game mover')
check(E.texts[ui.expected]and ui.expected.nativeFont[1]=='Profile A','profile font is registered with native FontTemplate')
local widgets=#FRAMES;for i=1,100 do M:ToggleGame()end
check(#FRAMES==widgets,'100 toggles reuse widgets')
M:NewGame();M:AddParticipant('Alice','Accepted');M:HandleRoll('Host',800,1,1000)
check(ui.expected:GetText()=='/roll 1-800','accepted range is rendered from actual state')
check(ui.inviteButton:IsEnabled()and not ui.rollButton:IsEnabled(),'host controls and out-of-turn button state')
M:ShowSettlement();check(#M.settlementUi.rows==8,'eight payment widgets only')
check(M.settlementUi.result:GetText():find('Még nincs',1,true),'empty settlement remains usable')
M:EnsureCountdown();check(M.countdown.frame.mover and M.countdown.frame:GetWidth()==290,'native countdown mover and approved width')
M:ShowRestore();check(not M.dialog.buttons[1]:IsEnabled(),'active-game restore is disabled')
M.dialog.frame:Hide();M:CancelGame(false);check(M.dialog.kind=='confirm'and M:IsPlaying(),'UI cancel is confirmation-only')
fire(M.dialog.buttons[2],'OnClick');check(M:IsPlaying(),'canceling confirmation retains active game')
M:CancelGame(true);M:NewGame();M:AddParticipant('Alice','Accepted');M:Settings().betGold=25;M.C.rules.betGold=25;M:HandleRoll('Alice',1,1,1000)
M:ShowSettlement();local paid=M.settlementUi.checks[1];local id=paid.entryId
paid:SetChecked(true);fire(paid,'OnClick');check(M.C.settlement[1].paid and M:Settings().lastSession.settlement[1].paid,'paid mark writes correct entry and snapshot')
check(id==M.C.settlement[1].id,'stable payment identity')
local before=M.C.state;fire(f.close,'OnClick');check(M.C.state==before and not f:IsShown(),'window close only hides')
M:ShowGame();M:MoveWindow('game');check(f.mover:IsShown(),'targeted mover opens')
check(ElvUIMoverNudgeWindow~=nil,'cold mover builds native nudge UI')
M:BeginDrag('game');check(M.positions.game.dragging,'header uses actual native drag handler');M:EndDrag('game');check(not M.positions.game.dragging,'native drag stop paired')
M:ApplyPositions();local point,relative,anchor,x,y=f.mover:GetPoint();check(M:Settings().point==point and M:Settings().relativePoint==anchor,'native drag persists compatibility coordinates')
local gui=LibStub('AceGUI-3.0');local host=CreateFrame('Frame',nil,UIParent);host:SetSize(600,400);host:SetPoint('TOPLEFT',UIParent,'TOPLEFT',10,-10);host:SetFrameLevel(180);host:SetFrameStrata('FULLSCREEN_DIALOG')
local single=gui:Create(M:InputControl());single:SetParent({content=host});single:SetLabel('Query');single:SetWidth(280);single.frame:SetPoint('TOPLEFT',host,'TOPLEFT',0,-20);single.frame:Show()
local edit=single.editbox;edit.backdrop:SetBackdropBorderColor(.11,.22,.33,.4);edit:SetFocus()
check(edit:HasFocus()and blue(edit.backdrop)and edit.blinkSpeed==.5,'own EC input has native focus, caret and blue border')
check(not edit.backdrop:IsMouseEnabled()and edit.backdrop:GetFrameLevel()<edit:GetFrameLevel(),'input backdrop cannot intercept pointer')
local submitted=0;single:SetCallback('OnEnterPressed',function()submitted=submitted+1 end);fire(edit,'OnEnterPressed')
check(submitted==1,'native Enter callback preserved')
edit.backdrop:SetBackdropBorderColor(.17,.28,.39,.6);check(blue(edit.backdrop),'active border survives native restyle')
edit:ClearFocus();check(color(edit.backdrop,.17,.28,.39,.6),'blur restores latest full RGBA')
edit:SetFocus();single:SetDisabled(true);check(not edit:HasFocus()and not blue(edit.backdrop),'disabled field clears caret and border')
single:SetDisabled(false);edit:SetFocus();gui:Release(single);check(not edit:HasFocus()and not blue(edit.backdrop),'pool release resets focus')
local reused=gui:Create(M:InputControl());check(reused==single,'dedicated native pool reuses editor')
local standard=gui:Create('EditBox');check(not standard.editbox.deathRollMateInputStyled,'other addon standard pool remains untouched')
local range=gui:Create(M:InputControl('range'));range:SetParent({content=host});range:SetWidth(280);range.frame:SetPoint('TOPLEFT',host,'TOPLEFT',0,-160);range.frame:Show();range:SetSliderValues(0,300,1);range:SetValue(10)
local re=range.editbox;re:SetFocus();check(re:HasFocus()and blue(re.backdrop or re),'range number editor receives blue focus')
range:SetDisabled(true);check(not re:HasFocus()and not blue(re.backdrop or re),'disabled range resets focus')
range:SetDisabled(false);re:SetFocus();host:Hide();check(not re:HasFocus()and not blue(re.backdrop or re),'container hide clears range input')
host:Show();local surface=CreateFrame('Frame',nil,UIParent);surface:SetBackdropBorderColor(.12,.23,.34,.45)
local one,two={},{};M:AcquireSection(one,surface);M:AcquireSection(two,surface);M:ReleaseSection(one)
check(color(surface,215/255,181/255,109/255,1),'overlapping own section leases retain gold')
M:ReleaseSection(two);check(color(surface,.12,.23,.34,.45),'last lease restores original RGBA')
M:AcquireSection(one,surface);surface:SetBackdropBorderColor(.18,.29,.40,.51)
check(color(surface,215/255,181/255,109/255,1),'active section remains gold through profile recolor')
M:ReleaseSection(one);check(color(surface,.18,.29,.40,.51),'section release restores latest profile RGBA')
local inline=gui:Create('InlineGroup');inline:SetTitle('Rules');inline.frame:Show()
local border=inline.content:GetParent();border:SetBackdropBorderColor(.13,.24,.35,.46)
local marker=gui:Create(M:SectionControl());inline:AddChild(marker)
check(color(border,215/255,181/255,109/255,1),'actual native InlineGroup receives own gold section')
gui:Release(marker);check(color(border,.13,.24,.35,.46),'actual pooled InlineGroup restores full RGBA')
local b=M.Launcher.button;check(b:GetWidth()==32 and b:GetHeight()==32 and not b.texCoord,'full 32px launcher has no crop')
local angle=M:Settings().minimapAngle;local dock=CreateFrame('Frame',nil,UIParent);dock:SetSize(200,40);dock:SetPoint('CENTER');dock:Hide()
MortoizeCarboniteRevisited={MinimapDock={enabled=true,items={[b]={}}}};b:SetParent(dock);b:SetPoint('LEFT',dock,'LEFT',7,0)
local ownUpdate=function()end;b:SetScript('OnUpdate',ownUpdate);M:UpdateLauncher();fire(b,'OnDragStart')
check(b:GetScript('OnUpdate')==ownUpdate and not M.Launcher.dragging,'dock updater and position ownership preserved')
check(not dock:IsShown(),'launcher does not open a closed dock')
fire(b,'OnDragStop');MortoizeCarboniteRevisited.MinimapDock.items[b]=nil;b:SetParent(Minimap);M:UpdateLauncher()
check(M:Settings().minimapAngle==angle and not M.Launcher:Docked(),'undock restores saved angle')
local clicks=0;local toggle=M.ToggleGame;M.ToggleGame=function()clicks=clicks+1 end
fire(b,'OnDragStart');fire(b,'OnDragStop');fire(b,'OnClick','LeftButton');check(clicks==0,'drag-click suppression')
CLOCK=CLOCK+1;fire(b,'OnClick','LeftButton');check(clicks==1,'left launcher action works after drag suppression');M.ToggleGame=toggle
E.db.general.font='Profile B';E.db.general.fontSize=16;M:Restyle();check(ui.expected.nativeFont[1]=='Profile B'and ui.expected.nativeFont[2]>=23,'profile font changes propagate')
local w,h=UIParent:GetWidth(),UIParent:GetHeight();UIParent:SetSize(1280,720);M:Settings().scale=1.5;M:LayoutWindows()
check(f:GetHeight()*f:GetScale()<=720,'short screen clamps game window')
check(ui.body:GetHeight()>ui.bodyScroll:GetHeight() and DeathRollMateBodyScrollFrameScrollBar:IsShown(),'short screen has accessible scroll content')
check(ui.current:GetBottom()>ui.controls:GetTop()and ui.controls:GetBottom()>ui.participantSection:GetTop()and ui.participantSection:GetBottom()>ui.historySection:GetTop(),'sections retain order without overlap')
local row=ui.participantRows[1];check(row.labels[3]:GetRight()+5<row.labels[4]:GetLeft(),'numeric and status columns keep a gutter')
UIParent:SetSize(w,h);M:Settings().scale=1;M:LayoutWindows()
return n
''',name='@DeathRollMate/native-ui-tests')
    print(json.dumps({'native_ui_checks':checks},indent=2))
    return vm,m,checks

if __name__=='__main__':run()
