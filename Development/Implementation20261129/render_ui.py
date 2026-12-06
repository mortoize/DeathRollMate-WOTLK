"""Project the actual Lua frame tree. This is not a screenshot from the WoW renderer."""
from runtime import native,call,plain,HERE
import json

def capture(vm,root):
    return plain(vm.eval(r'''function(root)
local ids={};for i,f in ipairs(FRAMES)do ids[f]=i end
local out={root=ids[root],screen={UIParent:GetWidth(),UIParent:GetHeight()},frames={}}
for i,f in ipairs(FRAMES)do
 local points={};for _,p in ipairs(f.points or {})do points[#points+1]={p[1],ids[p[2]],p[3],p[4],p[5]}end
 out.frames[i]={id=i,parent=ids[f.parent],name=f.name,kind=f.kind,visible=f:IsVisible(),width=f:GetWidth(),height=f:GetHeight(),scale=f:GetScale(),level=f:GetFrameLevel(),points=points,
 text=type(f:GetText())=='string'and f:GetText()or '',font=f.nativeFont,color=f.textColor,border=f.nativeBackdrop and f.borderColor,fill=f.nativeBackdrop and f.color,texture=type(f.texture)=='table'and type(f.texture[1])~='table'and f.texture or nil,checked=f.checked,disabled=f.disabled,align=f.justifyH,scroll=type(f.scroll)=='number'and f.scroll or nil,status=f.statusColor,value=f.value}
end
return out
end''')(root))

def run():
    vm,m=native('Mortoize');call(m,'SetSetting','language','huHU');call(m,'SetSetting','betGold',25);call(m,'SetMode','ELIMINATION');call(m,'ShowGame');call(m,'NewGame')
    for name in ('Nymera','Kaelis','Veyra','Thoren','Lysandra'):call(m,'AddParticipant',name,'Accepted')
    call(m,'HandleRoll','Mortoize',800,1,1000);call(m,'HandleRoll','Nymera',600,1,800);call(m,'HandleRoll','Kaelis',432,1,600)
    call(m,'SaveSession');call(m,'Refresh')
    scenes={'GAME_HOST':capture(vm,m.ui.frame)}
    for _ in range(5):call(m,'HandleRoll',m.C.nextPlayer,1,1,m.C.currentMax)
    for i in range(1,6):call(m,'SetPaid',m.C.settlement[i].id,True)
    call(m,'ShowSettlement');scenes['SETTLEMENT']=capture(vm,m.settlementUi.frame)
    call(m,'ShowRestore');scenes['RESTORE']=capture(vm,m.dialog.frame)
    vm.globals().UIParent.SetSize(vm.globals().UIParent,1280,720);call(m,'SetSetting','scale',1.5);call(m,'ShowGame');scenes['SMALL_SCREEN']=capture(vm,m.ui.frame)
    (HERE/'UI_FRAMES.json').write_text(json.dumps(scenes,ensure_ascii=False),encoding='utf8')
    print('Exported four actual Lua frame trees')

if __name__=='__main__':run()
