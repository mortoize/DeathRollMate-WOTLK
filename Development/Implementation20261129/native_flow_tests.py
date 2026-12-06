from runtime import native,call,plain
from domain_tests import Network

def run():
    n=Network('Host','Alice',factory=native);hv,h=n.clients['Host'];av,a=n.clients['Alice'];checks=0
    def check(label,v):
        nonlocal checks
        assert v,label
        checks+=1
    def click(v,button):v.eval('function(b)b:GetScript("OnClick")(b,"LeftButton")end')(button)
    call(h,'SetSetting','inviteScope','TARGET');call(h,'Invite');n.pump()
    check('Native invitation displays and preserves preferences',a.dialog.kind=='invite' and a.C.remoteHost is None and a.C.deadline is None)
    click(av,a.dialog.buttons[1]);n.pump()
    check('Native host approval popup displays after request',h.dialog.kind=='approval' and a.C.remoteHost is None)
    check('Accept button stays disabled while waiting',not a.dialog.buttons[1].IsEnabled(a.dialog.buttons[1]))
    click(hv,h.dialog.buttons[1]);n.pump()
    check('Actual popup callbacks complete join and close dialogs',a.C.remoteHost=='Host' and not a.dialog.frame.IsShown(a.dialog.frame) and not h.dialog.frame.IsShown(h.dialog.frame))
    call(h,'ShowGame');call(a,'ShowGame')
    hv.eval('function(f)f:GetScript("OnEvent")(f,"CHAT_MSG_SYSTEM","Host rolls 800 (1-1000)")end')(h.frame);n.pump()
    check('Real CHAT_MSG_SYSTEM event drives both native UIs',h.ui.expected.GetText(h.ui.expected)=='/roll 1-800' and a.ui.expected.GetText(a.ui.expected)=='/roll 1-800')
    check('Host/follower turn button distinction',not h.ui.rollButton.IsEnabled(h.ui.rollButton) and a.ui.rollButton.IsEnabled(a.ui.rollButton))
    click(av,a.ui.rollButton);check('Native roll button invokes actual RandomRoll API',list(av.globals().RANDOM_REQUEST.values())==[1,800])
    av.globals().CLOCK=21;call(a,'Tick',1)
    check('Expired follower native UI waits for host',a.C.expiredTurn is not None and a.C.state=='ACTIVE' and a.ui.next.GetText(a.ui.next)=='Waiting for host confirmation.')
    click(hv,h.ui.sessionButton);check('Native session action opens confirmation without changing game',h.dialog.kind=='confirm' and h.C.state=='ACTIVE')
    click(hv,h.dialog.buttons[1]);n.pump()
    check('Confirmed host cancellation reaches follower UI',h.C.state==a.C.state=='IDLE' and a.frame.GetScript(a.frame,'OnUpdate') is None)
    print({'native_flow_checks':checks})
    return checks

if __name__=='__main__':run()
