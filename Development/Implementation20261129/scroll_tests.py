from runtime import native,call
from pathlib import Path

FRAME_XML=Path('D:/WotLK/Addons/Development/ElvUI_CarboniteRevisited/Development/reference-social-335/UIPanelTemplates.lua')
def run():
    v,m=native();v.execute(FRAME_XML.read_text('utf-8-sig'),name='@FrameXML335/UIPanelTemplates.lua')
    v.execute('''floor=math.floor;STRICT_SCROLL=true;local F=MOCK_FRAME
function F:GetValue()return self.value or 0 end
function F:GetVerticalScrollRange()return math.max(0,self.child:GetHeight()-self:GetHeight())end
''')
    call(m,'ShowGame');call(m,'ShowSettlement');v.globals().UIParent.SetSize(v.globals().UIParent,1280,720);call(m,'SetSetting','scale',1.5)
    checks=v.execute('''local M=ElvUI[1].DeathRollMate;local n=0
for _,f in ipairs({M.ui.bodyScroll,M.ui.participantScroll,M.ui.historyScroll,M.settlementUi.scroll})do
 local bar=_G[f:GetName()..'ScrollBar'];_G[bar:GetName()..'ThumbTexture']=bar:GetThumbTexture()
 ScrollFrame_OnLoad(f);n=n+1
 bar:SetScript('OnValueChanged',function(_,value)f:SetVerticalScroll(value)end)
 f.child:SetHeight(f:GetHeight()+500);ScrollFrame_OnScrollRangeChanged(f,0,500)
 ScrollFrameTemplate_OnMouseWheel(f,-1);assert(f:GetVerticalScroll()>0,'native wheel must move actual scroll child');n=n+1
 ScrollFrame_OnScrollRangeChanged(f,0,0);assert(f:GetVerticalScroll()==0 and not bar:IsShown(),'range shrink resets and hides bar');n=n+1
end
return n''',name='@DeathRollMate/scroll-tests')
    print({'native_scroll_checks':checks})
    return checks

if __name__=='__main__':run()
