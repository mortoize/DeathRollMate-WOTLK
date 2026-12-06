from runtime import domain,native,call,plain
from time import perf_counter

def run(include_native=False):
    checks=[];measurements=[]
    def check(label,v):
        assert v,label
        checks.append({'test':label,'passed':True})
    for size in (1,10,50):
        v,m=domain();call(m,'SetMode','ELIMINATION');call(m,'SetSetting','betGold',25);call(m,'NewGame')
        for i in range(1,size):call(m,'AddParticipant','Player'+str(i),'Accepted')
        before=perf_counter()
        while call(m,'IsPlaying'):call(m,'HandleRoll',m.C.nextPlayer or 'Host',1,1,m.C.currentMax)
        elapsed=(perf_counter()-before)*1000
        check(str(size)+' player elimination ledger is exact',len(m.C.settlement)==size*(size-1)//2)
        check(str(size)+' player terminal timer is stopped',m.frame.scripts.OnUpdate is None)
        saved=plain(call(m,'Settings').lastSession);v2,m2=domain('Host',{'lastSession':saved});call(m2,'RestoreSession')
        check(str(size)+' player maximum ledger restores losslessly',len(m2.C.settlement)==len(m.C.settlement))
        measurements.append({'players':size,'ledger_entries':len(m.C.settlement),'complete_elimination_ms':round(elapsed,3)})
    v,m=domain();v.execute('TIMER_DRAWS=0;FULL_DRAWS=0;local M=ElvUI[1].DeathRollMate;function M:DrawTimer()TIMER_DRAWS=TIMER_DRAWS+1 end;function M:Refresh()FULL_DRAWS=FULL_DRAWS+1 end')
    call(m,'NewGame');call(m,'HandleRoll','Alice',800,1,1000);before=v.globals().FULL_DRAWS
    for i in range(1,181):v.globals().NOW=100+i/60;call(m,'Tick',1/60)
    check('Active countdown does not redraw full lists',v.globals().FULL_DRAWS==before)
    check('Active countdown is throttled to at most 10Hz',v.globals().TIMER_DRAWS<=32)
    if include_native:
        v,m=native();call(m,'ShowGame');call(m,'NewGame');call(m,'HandleRoll','Alice',800,1,1000)
        result=v.execute('''local M=ElvUI[1].DeathRollMate;local count=#FRAMES;collectgarbage('collect');local kb=collectgarbage('count');for i=1,1000 do CLOCK=10+i*.001;M:Tick(.001)end;collectgarbage('collect');return #FRAMES-count,collectgarbage('count')-kb''')
        check('1000 native timer ticks allocate no frames',result[0]==0)
        check('Native steady countdown retains less than 16 KiB',result[1]<16)
        measurements.append({'native_timer_1000_ticks_frame_growth':result[0],'lua_retained_kib':round(result[1],3)})
    print({'performance_checks':len(checks),'mock_measurements':measurements})
    return checks,measurements

if __name__=='__main__':run(True)
