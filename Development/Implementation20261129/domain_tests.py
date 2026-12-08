from runtime import domain,call,plain,to_lua
import json

checks=[]
def check(name,value,detail=None):
    checks.append({'test':name,'passed':bool(value),'detail':detail})
    assert value,(name,detail)

class Network:
    def __init__(self,*names,factory=domain):
        self.clients={n:factory(n) for n in names};self.cursor={n:0 for n in names};self.group=set()
    def pump(self):
        for _ in range(1000):
            progress=False
            for sender,(vm,m) in self.clients.items():
                sent=vm.globals().SENT
                while self.cursor[sender]<len(sent):
                    self.cursor[sender]+=1;packet=sent[self.cursor[sender]]
                    if packet[1]!='DRMATE':continue
                    targets=[packet[4]] if packet[3]=='WHISPER' else [n for n in self.group if n!=sender]
                    for target in targets:
                        if target in self.clients:
                            call(self.clients[target][1],'Receive',packet[1],packet[2],packet[3],sender);progress=True
            waiting=False
            for vm,m in self.clients.values():
                if m.syncOrder is not None and len(m.syncOrder):
                    waiting=True
                    clock='CLOCK' if vm.globals().CLOCK is not None else 'NOW'
                    vm.globals()[clock]=vm.globals().GetTime()+.25;call(m,'PumpSync')
            if not progress and not waiting:return
        raise AssertionError('Transport response loop')
    def join(self,host='Host',follower='Alice'):
        vm,m=self.clients[host]
        vm.execute('TARGET_NAME="'+follower+'";function UnitName(u)if u=="player"then return "'+host+'"end;if u=="target"then return TARGET_NAME end end')
        call(m,'SetSetting','inviteScope','TARGET');call(m,'SetSetting','requireJoinRequest',False)
        call(m,'Invite');self.pump();call(self.clients[follower][1],'AcceptOffer');self.pump()
        return self.clients[host],self.clients[follower]

def packets(vm,kind):
    return [vm.globals().SENT[i][2] for i in range(1,len(vm.globals().SENT)+1) if vm.globals().SENT[i][1]=='DRMATE' and vm.globals().SENT[i][2].startswith(kind+'|')]

def run():
    checks.clear()
    vm,m=domain();check('Idle has no timer',m.frame.scripts.OnUpdate is None)
    check('New maximum is retained',call(m,'NewGame',False,5000) and m.C.currentMax==5000)
    check('First roll has no deadline',m.C.deadline is None)
    for args in [('Alice',2.5,1,5000),('Alice',6000,1,5000),('Alice',2000,1,4999),('Alice',-1,1,5000)]:call(m,'HandleRoll',*args)
    check('Invalid roll/range does not change maximum',m.C.currentMax==5000)
    call(m,'HandleRoll','Alice',2300,1,5000);check('First valid roll starts turn deadline',m.C.currentMax==2300 and m.C.deadline==110)
    call(m,'HandleRoll','Alice',1000,1,2300);check('Existing roller respects turn order',m.C.currentMax==2300)
    call(m,'HandleRoll','Bob',1200,1,2300);check('New valid roller can enter open registration',m.C.currentMax==1200 and m.C.participants.Bob is not None)
    call(m,'ToggleRegistration');n=len(m.C.order);call(m,'HandleRoll','Newcomer',600,1,1200)
    check('Locked registration rejects new roller',len(m.C.order)==n and m.C.currentMax==1200)
    check('Active new game is rejected',call(m,'NewGame') is False)
    for cmd in ['mode classic','joinreq off','requirejoin off','invite raid','invite scope raid','scope raid','timeout 0','comm off','bet 3g']:
        before=plain(m.Rules(m));vm.globals().CMD(cmd);check('Active rule guard: '+cmd,plain(call(m,'Rules'))==before)
    check('Next requires real active player',call(m,'Admin','next','Nobody') is False)
    check('Malformed money cannot exceed comm limit',call(m,'SetSetting','betGold',100001) is False)

    for mode in ['REVERSE','CLASSIC','ELIMINATION','FREE']:
        v,a=domain();call(a,'SetMode',mode);call(a,'SetSetting','betGold',1);call(a,'NewGame');call(a,'AddParticipant','Alice','Accepted');call(a,'AddParticipant','Bob','Accepted')
        call(a,'HandleRoll','Host',1,1,1000)
        check(mode+' minimum result',a.C.state==('ACTIVE' if mode=='ELIMINATION' else 'DONE'))
        check(mode+' settlement amount',len(a.C.settlement)==2 and all(a.C.settlement[i].amount==10000 for i in [1,2]))
        if mode=='ELIMINATION':
            check('Elimination restarts initial maximum',a.C.currentMax==1000 and a.C.round==2)
            call(a,'HandleRoll',a.C.nextPlayer,1,1,1000)
            check('Elimination accumulates obligations',a.C.state=='DONE' and len(a.C.settlement)==3)
            check('Minimum elimination has no fake TIMEOUT',all(a.C.history[i].roll!='TIMEOUT' for i in range(1,len(a.C.history)+1)))
        if mode=='FREE':check('Free never starts timer',a.C.deadline is None)
    for mode in ['REVERSE','CLASSIC','ELIMINATION']:
        v,a=domain();call(a,'SetMode',mode);call(a,'NewGame');call(a,'AddParticipant','Alice','Accepted');call(a,'AddParticipant','Bob','Accepted');call(a,'HandleRoll','Host',700,1,1000);call(a,'Timeout')
        check(mode+' timeout policy',a.C.state==('ACTIVE' if mode=='ELIMINATION' else 'DONE'))
        if mode=='ELIMINATION':check('Elimination timeout resets range',a.C.currentMax==1000 and a.C.round==2)

    net=Network('Host','Alice');(hv,h),(cv,c)=net.join()
    check('Two-client invitation accepted',c.C.remoteHost=='Host' and c.C.state=='ARMED')
    check('Join does not start a clock',h.C.deadline is None and c.C.deadline is None)
    call(h,'HandleRoll','Host',800,1,1000);net.pump();old_roll=packets(hv,'ROLL')[-1];old_turn=packets(hv,'TURN')[-1]
    check('Whisper turn is synchronized',c.C.currentMax==800 and c.C.nextPlayer=='Alice')
    call(h,'HandleRoll','Alice',400,1,800);net.pump();call(c,'Receive','DRMATE',old_roll,'WHISPER','Host')
    check('Nonconsecutive old ROLL cannot rewind',c.C.currentMax==400 and len(c.C.history)==2)
    call(h,'HandleRoll','Host',1,1,400);net.pump()
    check('Final roll and counts match both clients',c.C.state=='DONE' and c.C.currentMax==1 and c.C.participants.Host.last==1 and len(c.C.history)==len(h.C.history)==3)
    check('RESULT immediately snapshots DONE',call(c,'Settings').lastSession.state=='DONE')
    call(c,'Receive','DRMATE',old_turn,'WHISPER','Host');check('Late TURN cannot reopen terminal state',c.C.state=='DONE' and c.C.deadline is None)

    reverse=Network('Host','Alice');(hv,h),(cv,c)=reverse.join();call(h,'HandleRoll','Host',800,1,1000);reverse.pump();call(h,'HandleRoll','Alice',400,1,800);reverse.pump()
    before=len(hv.globals().SENT);call(h,'HandleRoll','Host',1,1,400)
    final=[hv.globals().SENT[i][2] for i in range(before+1,len(hv.globals().SENT)+1) if hv.globals().SENT[i][1]=='DRMATE']
    for msg in sorted(final,key=lambda x:0 if x.startswith('RESULT|') else 1):call(c,'Receive','DRMATE',msg,'WHISPER','Host')
    check('RESULT-before-final-ROLL is lossless',c.C.state=='DONE' and c.C.currentMax==1 and len(c.C.history)==3)
    for msg in final:call(c,'Receive','DRMATE',msg,'WHISPER','Host')
    check('Duplicate terminal events are idempotent',len(c.C.history)==3)

    expiry=Network('Host','Alice');(hv,h),(cv,c)=expiry.join();call(h,'HandleRoll','Host',800,1,1000);expiry.pump();turn=packets(hv,'TURN')[-1]
    cv.globals().NOW=111;call(c,'Tick',1);check('Follower expiry waits for host',c.C.state=='ACTIVE' and c.C.deadline is None and c.C.expiredTurn is not None)
    call(c,'Receive','DRMATE',turn,'WHISPER','Host');check('Duplicate expired TURN does not rearm',c.C.deadline is None)
    before=c.C.currentMax;call(c,'Receive','DRMATE',turn,'WHISPER','Mallory');check('Wrong host is ignored',c.C.currentMax==before)
    call(c,'Receive','DRMATE',turn.replace(c.C.gameId,'wrong'),'WHISPER','Host');check('Wrong game is ignored',c.C.currentMax==before)
    call(c,'Receive','DRMATE',turn.replace('|800|','|800.5|'),'WHISPER','Host');check('Fractional TURN is ignored',c.C.currentMax==800)

    v,a=domain();offer='OFFER|g1|Alice|1000|1|WIN|10|10000|TARGET|ARMED|1000||0|REVERSE|POT'
    call(a,'Receive','DRMATE',offer,'WHISPER','Mallory');check('Spoofed offer rejected',a.C.pendingOffer is None)
    call(a,'Receive','DRMATE',offer,'WHISPER','Alice');check('Offer does not change settings or host',call(a,'Settings').betGold==0 and a.C.state=='IDLE' and a.C.remoteHost is None)
    call(a,'AcceptOffer');call(a,'Receive','DRMATE','JOINACK|g1|Host|OK','WHISPER','Mallory');check('Spoofed ACK rejected',a.C.remoteHost is None)
    call(a,'Receive','DRMATE','JOINACK|g1|Host|OK','WHISPER','Alice');check('Legacy v2 join remains usable',a.C.remoteHost=='Alice' and call(a,'Settings').betGold==1)
    call(a,'Receive','DRMATE','TURN|g1|ACTIVE|800|Host|1','WHISPER','Alice');call(a,'Receive','DRMATE','ROLL|g1|Alice|700|1|800|700|Host|ACTIVE|1','WHISPER','Alice')
    check('Legacy host can advance a valid turn',a.C.currentMax==700)

    v,a=domain();call(a,'NewGame');id=a.C.gameId;call(a,'Receive','DRMATE','JOINREQ|'+id+'|Alice','WHISPER','Alice');request=a.C.pendingRequests.Alice
    call(a,'HandleRoll','Host',1,1,1000);check('Late popup acceptance is rejected',call(a,'AcceptJoin',request) is False and a.C.participants.Alice is None)
    v,a=domain();call(a,'NewGame');call(a,'Receive','DRMATE','JOINREQ|'+a.C.gameId+'|Alice','WHISPER','Alice');request=a.C.pendingRequests.Alice;v.globals().NOW=140
    check('Expired join request cannot be accepted',call(a,'AcceptJoin',request) is False and a.C.participants.Alice is None)

    mixed=Network('Host','Alice');(hv,h),(cv,c)=mixed.join();hv.execute('function GetNumPartyMembers()return 1 end;local old=UnitName;function UnitName(u)if u=="party1"then return "OtherPartyMember"else return old(u)end end')
    mixed.group={'Host'};call(h,'HandleRoll','Host',800,1,1000);mixed.pump()
    check('Grouped host sends whisper to external accepted peer',c.C.currentMax==800 and any(hv.globals().SENT[i][3]=='WHISPER' and hv.globals().SENT[i][4]=='Alice' and hv.globals().SENT[i][2].startswith('ROLL|') for i in range(1,len(hv.globals().SENT)+1)))

    v,a=domain();call(a,'SetSetting','betGold',2);call(a,'NewGame');call(a,'HandleRoll','Alice',1,1,1000);entry=a.C.settlement[1];call(a,'SetPaid',entry.id,True);snapshot=plain(call(a,'Settings').lastSession)
    call(a,'SetSetting','language','huHU');call(a,'SetSetting','minimapAngle',45);check('DONE restore succeeds',call(a,'RestoreSession'))
    check('Paid and rule snapshot survive restore',a.C.settlement[1].paid and call(a,'Rules').betGold==2)
    check('Restore preserves current appearance/language',call(a,'Settings').language=='huHU' and call(a,'Settings').minimapAngle==45)
    foreign_v,foreign=domain('Alt',{'lastSession':snapshot});check('Foreign character cannot restore',call(foreign,'RestoreSession') is False)
    check('Foreign save survives idle logout',call(foreign,'SaveSession') is None and call(foreign,'Settings').lastSession is not None)
    v,a=domain();call(a,'NewGame');call(a,'HandleRoll','Alice',800,1,1000);active=plain(call(a,'Settings').lastSession);current=a.C.currentMax
    check('Restore cannot overwrite an active game',call(a,'RestoreSession') is False and a.C.currentMax==current)
    restored_v,restored=domain('Host',{'lastSession':active});check('Active host restore has no nil StartTimeout',call(restored,'RestoreSession') and restored.C.state=='ACTIVE' and restored.C.deadline==110)
    check('Host resume advances the epoch',restored.C.epoch>active['epoch'])
    bad=active.copy();bad['participantOrder']=['P'+str(i) for i in range(80)];bad['participants']={n:{'name':n} for n in bad['participantOrder']}
    bv,bm=domain('Host',{'lastSession':bad});check('Oversized/inconsistent snapshot is rejected without data loss',call(bm,'RestoreSession') is False and len(call(bm,'Settings').lastSession.participantOrder)==80 and len(bm.C.order)==0)
    legacy=active.copy();legacy.pop('owner');legacy.pop('schema');lv,lm=domain('Host',{'lastSession':legacy})
    check('Legacy ownership requires explicit adoption',call(lm,'RestoreSession') is False and call(lm,'AdoptLegacySnapshot') is True and call(lm,'RestoreSession') is True)
    check('Legacy original is retained',call(lm,'Settings').legacyLastSession is not None and call(lm,'Settings').legacyLastSession.owner is None)
    mv,mm=domain('Host',{'joinScope':'RAID'});check('Legacy invite-scope migration runs before defaults',call(mm,'Settings').inviteScope=='RAID')

    v,a=domain();call(a,'SetMode','ELIMINATION');call(a,'NewGame');call(a,'AddParticipant','Alice','Accepted');call(a,'AddParticipant','Bob','Accepted');call(a,'HandleRoll','Host',800,1,1000)
    call(a,'Admin','out','Alice');call(a,'Admin','out','Bob');check('Admin elimination finishes with a sole survivor',a.C.state=='DONE' and a.C.deadline is None)
    v,a=domain();call(a,'SetSetting','betSilver',99);check('Money upper bound includes all coins',call(a,'SetSetting','betGold',100000) is False and call(a,'Settings').betGold==0)
    v,a=domain('Host',{'betGold':100000,'betSilver':99,'betCopper':99});check('Legacy excess money is normalized and backed up',call(a,'Settings').betSilver==0 and call(a,'Settings').legacyBetBefore210.silver==99)
    v,a=domain();call(a,'NewGame')
    for i in range(100):call(a,'AddParticipant','Player'+str(i),'Accepted')
    check('Participant bound is 50',len(a.C.order)==50)
    for i in range(200):call(a,'Receive','DRMATE','VERSION|-|2','WHISPER','Peer'+str(i))
    check('Version peer bound is 50',a.C.peerCount==50)
    for i in range(200):call(a,'Audit','test');call(a,'History','Host',50,1,100,None,'roll')
    check('History and audit remain bounded',len(a.C.history)==50 and len(a.C.audit)==120)
    v,a=domain();call(a,'Receive','DRMATE','HELLO|-|2','WHISPER','Alice');n=len(v.globals().SENT)
    for _ in range(20):call(a,'Receive','DRMATE','HELLO|-|2','WHISPER','Alice')
    check('HELLO response is rate limited',n==1 and len(v.globals().SENT)==n)
    call(a,'SetSetting','reportChannel','SAY');call(a,'SafeChat','ő'*200);text=v.globals().SENT[len(v.globals().SENT)][2]
    check('UTF-8 chat stays within 255 bytes',len(text.encode('utf-8'))<=255 and text.endswith('...'))
    check('Tiny payload budgets stay bounded',len(call(a,'Truncate','abcdef',1))==1)
    check('Localized roll parser and realm normalization',tuple(call(a,'ParseRoll','Alice-Icecrown rolls 432 (1-1000)'))==('Alice',432,1,1000))
    check('Other realm is retained',tuple(call(a,'ParseRoll','Alice-Other rolls 432 (1-1000)'))[0]=='Alice-Other')
    v,a=domain();call(a,'NewGame');first=a.C.gameId;call(a,'CancelGame',True);call(a,'NewGame');check('Same-clock new games have unique IDs',a.C.gameId!=first)
    call(a,'CancelGame',False);check('Cancel requires explicit confirmation',a.C.state=='ARMED' and v.globals().PENDING_CONFIRM is not None)
    v.globals().PENDING_CONFIRM();check('Confirmed cancel stops the game',a.C.state=='IDLE' and a.frame.scripts.OnUpdate is None)
    for mode in ['REVERSE','CLASSIC','ELIMINATION','FREE']:
        for betmode in ['POT','WINNER_TAKES','LOSER_PAYS']:
            v,a=domain();call(a,'SetMode',mode);call(a,'SetSetting','betMode',betmode);call(a,'SetSetting','betGold',1);call(a,'NewGame');call(a,'AddParticipant','Alice','Accepted');call(a,'AddParticipant','Bob','Accepted');call(a,'HandleRoll','Host',1,1,1000)
            winner=mode in ['REVERSE','FREE'];entries=[a.C.settlement[i] for i in range(1,len(a.C.settlement)+1)]
            check(mode+'/'+betmode+' retains original transfer formula',len(entries)==2 and all((e.to=='Host' if winner else e['from']=='Host') and e.amount==10000 for e in entries))
    print(json.dumps({'passed':sum(c['passed'] for c in checks),'checks':checks},ensure_ascii=False,indent=2))
    return checks

if __name__=='__main__':run()
