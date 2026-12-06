from domain_tests import Network,packets
from runtime import domain,call,plain

def run():
    checks=[]
    def check(label,v):
        assert v,label
        checks.append({'test':label,'passed':True})
    net=Network('Host','Alice');(hv,h),(av,a)=net.join()
    call(h,'HandleRoll','Host',800,1,1000);net.pump()
    saved=plain(call(h,'Settings').lastSession)
    nv,nh=domain('Host',{'lastSession':saved});net.clients['Host']=(nv,nh);net.cursor['Host']=0
    call(nh,'RestoreSession');net.pump()
    check('Host restore requests explicit follower consent',a.C.pendingResume is not None and a.C.epoch==saved['epoch'])
    call(a,'AcceptResume',a.C.pendingResume);net.pump()
    check('Resume handshake converges range, epoch and roster',a.C.epoch==nh.C.epoch and a.C.currentMax==800 and len(a.C.order)==len(nh.C.order) and not a.C.recovering)
    check('Resume restores actual next player with a fresh deadline',a.C.nextPlayer==nh.C.nextPlayer=='Alice' and a.C.deadline is not None)
    check('Resume restores authoritative player roll counts and history',a.C.participants.Host.rolls==nh.C.participants.Host.rolls==1 and plain(a.C.history)==plain(nh.C.history))
    snapshot=plain(call(a,'Settings').lastSession)
    check('Follower persists protocol and role',snapshot['protocol']==3 and snapshot['role']=='FOLLOWER')
    av2,a2=domain('Alice',{'lastSession':snapshot});net.clients['Alice']=(av2,a2);net.cursor['Alice']=0
    call(a2,'RestoreSession');net.pump()
    check('Follower reconnects automatically only after own explicit restore',a2.C.epoch==nh.C.epoch and not a2.C.recovering and a2.C.nextPlayer=='Alice')
    before=a2.C.currentMax;call(a2,'Receive','DRMATE','TURN|'+a2.C.gameId+'|ACTIVE|10|Host|0','WHISPER','Host')
    check('Restored protocol3 rejects metadata-less downgrade',a2.C.currentMax==before)
    # An in-group follower receives one group state update, never a duplicate whisper.
    nv.execute('function GetNumPartyMembers()return 1 end;local old=UnitName;function UnitName(u)if u=="party1"then return "Alice"else return old(u)end end')
    net.group={'Host','Alice'};start=len(nv.globals().SENT)
    call(nh,'HandleRoll','Alice',600,1,800);net.pump()
    sent=nv.globals().SENT
    rolls=[sent[i] for i in range(start+1,len(sent)+1) if sent[i][1]=='DRMATE' and sent[i][2].startswith('ROLL|')]
    check('Group cache sends exactly one group roll packet',len(rolls)==1 and rolls[0][3]=='PARTY' and a2.C.currentMax==600)
    # Lazy expiration has no idle OnUpdate, yet a missed ACK cannot strand the next invitation.
    v,m=domain();offer='OFFER|g1|Alice|1000|1|WIN|10|0|TARGET|ARMED|1000||0|REVERSE|POT'
    call(m,'Receive','DRMATE',offer,'WHISPER','Alice');call(m,'AcceptOffer');v.globals().NOW=200
    call(m,'Receive','DRMATE',offer.replace('g1','g2'),'WHISPER','Alice')
    check('Expired missed ACK permits a fresh invitation',m.C.requestedHost is None and m.C.pendingOffer.gameId=='g2')
    v,m=domain();call(m,'NewGame');gid=m.C.gameId
    for i in range(80):call(m,'Receive','DRMATE','JOINREQ|'+gid+'|P'+str(i),'WHISPER','P'+str(i))
    check('Pending join requests are bounded at 50',len(list(m.C.pendingRequests.items()))==50)
    # Group membership is cached until a roster/count event.
    v,m=domain();v.execute('READS=0;function GetNumPartyMembers()return 4 end;function UnitName(u)READS=READS+1;if u=="player"then return "Host"end;return "P"..u end')
    call(m,'RebuildGroups');reads=v.globals().READS
    for _ in range(100):call(m,'InParty','Pparty1')
    check('Cached membership avoids per-packet roster scans',v.globals().READS==reads)
    v,m=domain();v.execute('''function GetNumRaidMembers()return 3 end
local names={'Host','Alice','Bob'};function GetRaidRosterInfo(i)return names[i],0,i==3 and 2 or 1 end''')
    check('Raid subgroup scope admits same subgroup only',call(m,'InParty','Alice') and not call(m,'InParty','Bob'))
    check('Raid scope admits all raid members but not outsiders',call(m,'InRaid','Bob') and not call(m,'InRaid','Carol'))
    call(m,'NewGame');call(m,'AddParticipant','Alice','Accepted');call(m,'AddParticipant','Bob','Accepted');call(m,'AddParticipant','Carol','Accepted');start=len(v.globals().SENT);call(m,'SendTurn')
    sent=[v.globals().SENT[i] for i in range(start+1,len(v.globals().SENT)+1)]
    check('Raid sends one broadcast and one external whisper',len(sent)==2 and sent[0][3]=='RAID' and sent[1][3]=='WHISPER' and sent[1][4]=='Carol')
    net=Network('Host','Alice','Bob');hv,h=net.clients['Host'];call(h,'SetMode','ELIMINATION');net.join();net.join(follower='Bob')
    call(h,'HandleRoll','Host',1,1,1000);net.pump();saved=plain(call(h,'Settings').lastSession)
    nv,nh=domain('Host',{'lastSession':saved});net.clients['Host']=(nv,nh);net.cursor['Host']=0;call(nh,'RestoreSession');net.pump()
    av,a=net.clients['Alice'];call(a,'AcceptResume',a.C.pendingResume);net.pump()
    check('Elimination resume preserves out status and exact history shape',a.C.participants.Host.eliminated and a.C.participants.Host.rolls==1 and plain(a.C.history)==plain(nh.C.history))
    print({'network_checks':len(checks)})
    return checks

if __name__=='__main__':run()
