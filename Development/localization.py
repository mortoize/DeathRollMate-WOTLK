"""Deterministic offline documentation/catalog compiler for Lua 5.1."""
from __future__ import annotations
import argparse,json,re
from lazy_localization import split_runtime
from hungarian_review import validate_catalog
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
LOCALES=['enUS','huHU','deDE','frFR','esES','esMX','ruRU','koKR','zhCN','zhTW']
FORMAT=re.compile(r'(?<![0-9])%(?:\d+\$)?[-+#0]*\d*(?:\.\d+)?[cdeEfgGiouxXqs%]')
def quote(s):return '"'+s.replace('\\','\\\\').replace('"','\\"').replace('\r','\\r').replace('\n','\\n').replace('\t','\\t')+'"'
def render(s):
 s=re.sub(r'\[([^\]]+)\]\(([^)]+)\)',r'\1 (\2)',s)
 s=re.sub(r'(?m)^#{1,6} (.+)$',r'|cffd7b56d\1|r',s)
 return s.replace('**','').replace('`','')
def read_chapter(path):
 s=path.read_text('utf-8-sig').strip();title,sep,body=s.partition('\n')
 if not title.startswith('# ')or not sep or not body.strip():raise ValueError('Missing chapter content: '+str(path))
 return title[2:],body.strip()
def compile_files(root=ROOT):
 catalog=json.loads((root/'docs/messages.json').read_text('utf-8'));index=json.loads((root/'docs/guide-index.json').read_text('utf-8'))
 if catalog['locales']!=LOCALES or index['locales']!=LOCALES:raise ValueError('Unsupported locale inventory')
 validate_catalog(catalog,root)
 addon=catalog['addon'];prefix='local L=_G['+quote(addon+'_DocumentationLocale')+']'
 lines=['-- Generated from docs/messages.json; run Development/localization.py.',prefix]
 lines.append('L.reviewedHungarian={'+','.join('['+quote(key)+']=true' for key in catalog.get('reviewed_hungarian',[]))+'}')
 english={};sources={}
 for code in LOCALES:
  lines.append('L.catalogs['+quote(code)+']={')
  for key,values in sorted(catalog['messages'].items()):
   if not re.fullmatch('[A-Z][A-Z0-9_]*',key):raise ValueError('Invalid message ID: '+key)
   value=values.get(code)
   if not isinstance(value,str)or not value:raise ValueError('Missing translation: '+code+'/'+key)
   if FORMAT.findall(value)!=FORMAT.findall(values['enUS']):raise ValueError('Changed format placeholders: '+code+'/'+key)
   if re.search('[\u2190-\u21ff\u27f0-\u27ff\u2900-\u297f]',value):raise ValueError('Runtime arrow: '+key)
   if code=='enUS':english[value]=key
   lines.append(' ['+quote(key)+']='+quote(value)+',')
  lines.append('}')
 for source,key in catalog['sourceIndex'].items():
  if key not in catalog['messages']:raise ValueError('Unknown source key: '+key)
  sources[source]=key
 for name,values in [('englishIndex',english),('sourceIndex',sources)]:
  lines.append('L.'+name+'={')
  for source,key in sorted(values.items()):lines.append(' ['+quote(source)+']='+quote(key)+',')
  lines.append('}')
 ids=[p['id']for p in index['chapters']]
 if len(ids)!=len(set(ids))or any(not re.fullmatch('[a-z][a-z0-9_-]*',id)for id in ids):raise ValueError('Invalid or duplicate chapter IDs')
 guide=['-- Generated from docs/*/*.md; run Development/localization.py.',prefix,'L.guide={order={'+','.join(quote(id)for id in ids)+'},locales={}}']
 for code in LOCALES:
  guide.append('L.guide.locales['+quote(code)+']={')
  for id in ids:
   title,body=read_chapter(root/'docs'/code/(id+'.md'))
   if re.search('[\u2190-\u21ff\u27f0-\u27ff\u2900-\u297f]',title+body):raise ValueError('Runtime arrow: '+code+'/'+id)
   guide.append(' ['+quote(id)+']={title='+quote(title)+',text='+quote(render(body))+'},')
  guide.append('}')
 result={'MortoizeMessages.lua':'\n'.join(lines)+'\n','MortoizeGuide.lua':'\n'.join(guide)+'\n'}
 calendar=root/'docs/calendar.json'
 if calendar.exists():
  data=json.loads(calendar.read_text('utf-8'));extra=['-- Generated from docs/calendar.json.','local A=_G['+quote(data['target'])+'];if not A then return end']
  for field,count in [('monthNames',12),('weekdayNames',7)]:
   extra.append('A.'+field+'={')
   for code in LOCALES:
    values=data[field][code]
    if len(values)!=count or not all(isinstance(s,str)and s for s in values):raise ValueError('Incomplete calendar locale: '+code+'/'+field)
    extra.append('['+quote(code)+']={'+','.join(quote(s)for s in values)+'},')
   extra.append('}')
  result['MortoizeCalendarLocale.lua']='\n'.join(extra)+'\n'
 return split_runtime(result, addon, root)
def main():
 parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args()
 config=json.loads((ROOT/'release-manifest.json').read_text('utf-8-sig'));source=(ROOT/config['files'][config['main_toc']]).parent
 for name,text in compile_files().items():
  path=source/name
  if args.check:
   if not path.exists()or path.read_text('utf-8')!=text:raise ValueError('Stale generated file: '+name)
  else:
   path.parent.mkdir(parents=True,exist_ok=True);path.write_text(text,'utf-8',newline='\n')
 print('Localization generated files are current'if args.check else'Localization generated files updated')
if __name__=='__main__':main()
