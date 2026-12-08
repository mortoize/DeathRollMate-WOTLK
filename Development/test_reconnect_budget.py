"""Real 3.3.5a protocol bodies with paced two-client delivery."""
import math,sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent/'Implementation20261129'))
from runtime import domain,call,plain
from domain_tests import Network

def host(players=2,history=0):
 v,m=domain();call(m,'NewGame')
 m.C.gameId='fixture';m.C.epoch=7;m.C.revision=3
 v.execute("function date()return '12:34:56'end")
 for i in range(1,players):call(m,'AddParticipant','P'+str(i),'Accepted')
 for i in range(history):call(m,'History','Host',900-i,1,1000,'note '+str(i),'roll')
 return v,m

def advance(v,m,delta=.25):
 v.globals().NOW+=delta;before=len(v.globals().SENT);call(m,'PumpSync')
 return [v.globals().SENT[i][2]for i in range(before+1,len(v.globals().SENT)+1)]
def flush(v,m):
 rows=[]
 for _ in range(10000):
  if not len(m.syncOrder):return rows
  rows+=advance(v,m)
 raise AssertionError('bulk stream did not finish')

class ReconnectBudgetTests(unittest.TestCase):
 def test_roster_history_partitions_keep_order_and_exact_content(self):
  for players in [2,10,50]:
   for history in [0,1,50]:
    with self.subTest(players=players,history=history):
     v,m=host(players,history);before=len(v.globals().SENT);call(m,'SyncRoster','P1')
     self.assertEqual(len(v.globals().SENT),before)
     rows=flush(v,m);self.assertEqual(len(rows),players+history+2)
     tail='|3|7|3|1|0|0'
     expected=['JOINED|fixture|Host|Host'+tail+'|0||0']
     expected+=['JOINED|fixture|P'+str(i)+'|Accepted'+tail+'|0||0'for i in range(1,players)]
     expected+=['HTOTAL|fixture|'+str(history)+tail]
     expected+=['HENTRY|fixture|'+str(i+1)+'|Host|'+str(900-i)+'|1|1000|roll|12:34:56|note '+str(i)+tail for i in range(history)]
     expected+=['TURN|fixture|ARMED|1000||0'+tail]
     self.assertEqual(rows,expected)
 def test_ten_identical_acks_coalesce_and_packet_byte_windows_never_catch_up(self):
  v,m=host(50,50);before=len(v.globals().SENT)
  for _ in range(10):call(m,'Receive','DRMATE','RESUMEACK|'+m.C.gameId+'|'+str(m.C.epoch)+'|P1','WHISPER','P1')
  self.assertEqual(len(v.globals().SENT),before);self.assertEqual(len(m.syncOrder),1)
  rows=[]
  while len(m.syncOrder):
   batch=advance(v,m,120 if not rows else .25);self.assertLessEqual(len(batch),2)
   self.assertLessEqual(sum(len(x.encode('utf-8'))+len(m.PREFIX)+40 for x in batch),320)
   same=len(v.globals().SENT);call(m,'PumpSync');self.assertEqual(len(v.globals().SENT),same)
   rows+=batch
  self.assertEqual(len(rows),102)
 def test_turn_remaining_is_computed_at_send_without_extending_deadline(self):
  v,m=host(10,50);m.C.state='ACTIVE';m.C.nextPlayer='P1';m.C.deadline=v.globals().NOW+10
  deadline=m.C.deadline;call(m,'QueueSync','P1');rows=flush(v,m)
  tail=rows[-1].split('|')
  self.assertEqual(int(tail[-1]),max(0,math.ceil((deadline-v.globals().NOW)*1000)))
  self.assertLess(int(tail[-1]),10000);self.assertEqual(m.C.deadline,deadline)
  call(m,'QueueSync','P1');v.globals().NOW+=120;rows=flush(v,m)
  self.assertEqual(rows[-1].split('|')[-1],'0');self.assertEqual(m.C.deadline,deadline)
 def test_changed_revision_restarts_current_snapshot_and_drops_removed_target(self):
  v,m=host(10,1);call(m,'QueueSync','P1');advance(v,m)
  call(m,'AddParticipant','NewPeer','Accepted');m.C.participants.P2.eliminated=True
  m.C.participants.P2.status='Eliminated';call(m,'Touch');rows=flush(v,m)
  self.assertTrue(any(x.startswith('JOINED|'+m.C.gameId+'|NewPeer|')for x in rows))
  self.assertTrue(any(x.startswith('OUT|'+m.C.gameId+'|P2|')for x in rows))
  self.assertTrue(all('|3|'+str(m.C.epoch)+'|'+str(m.C.revision)+'|'in x for x in rows))
  call(m,'QueueSync','P1');m.C.participants.P1=None;self.assertEqual(advance(v,m),[])
  self.assertEqual(len(m.syncOrder),0)
 def test_cancel_epoch_host_and_comm_changes_invalidate_pending_streams(self):
  for change in ['cancel','epoch','host','comm']:
   with self.subTest(change=change):
    v,m=host(10,50);call(m,'QueueSync','P1');advance(v,m)
    if change=='cancel':call(m,'CancelGame',True)
    elif change=='epoch':m.C.epoch+=1
    elif change=='host':m.C.remoteHost='Other';m.C.hostName=None
    else:call(m,'Settings').commEnabled=False
    self.assertEqual(advance(v,m),[]);self.assertEqual(len(m.syncOrder),0)
 def test_two_clients_restore_exact_elimination_history_and_counts(self):
  net=Network('Host','Alice','Bob');hv,h=net.clients['Host'];call(h,'SetMode','ELIMINATION')
  net.join();net.join(follower='Bob');call(h,'HandleRoll','Host',1,1,1000);net.pump()
  from runtime import domain
  v,m=domain('Host',{'lastSession':plain(call(h,'Settings').lastSession)})
  net.clients['Host']=(v,m);net.cursor['Host']=0;call(m,'RestoreSession');net.pump()
  _,a=net.clients['Alice'];call(a,'AcceptResume',a.C.pendingResume);net.pump()
  self.assertTrue(a.C.participants.Host.eliminated)
  self.assertEqual(plain(a.C.history),plain(m.C.history));self.assertEqual(a.C.participants.Host.rolls,1)
  self.assertEqual(a.C.currentMax,m.C.currentMax);self.assertFalse(a.C.recovering)
 def test_unauthorized_requests_are_denied_and_all_accepted_targets_share_one_budget(self):
  v,m=host(50,1)
  self.assertFalse(call(m,'QueueSync','Host'));self.assertFalse(call(m,'QueueSync','Unknown'))
  m.C.participants.P1.accepted=False;self.assertFalse(call(m,'QueueSync','P1'))
  m.C.participants.P1.accepted=True
  for i in range(1,50):self.assertTrue(call(m,'QueueSync','P'+str(i)))
  self.assertEqual(len(m.syncOrder),49)
  counts={}
  while len(m.syncOrder):
   start=len(v.globals().SENT);batch=advance(v,m)
   self.assertLessEqual(len(batch),2);self.assertLessEqual(m.syncLastBytes,320)
   for i in range(start+1,len(v.globals().SENT)+1):
    target=v.globals().SENT[i][4];counts[target]=counts.get(target,0)+1
  self.assertEqual(counts,{'P'+str(i):53 for i in range(1,50)})
if __name__=='__main__':unittest.main()
