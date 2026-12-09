"""Split generated help bodies into one optional LoD root; no shared runtime."""
from pathlib import Path
import json
import re

PAGE = re.compile(r'^\s*\["([a-z0-9_-]+)"\]=\{title=("(?:\\.|[^"\\])*"),text=("(?:\\.|[^"\\])*")\},$')


def split_runtime(result, addon, root):
    result = dict(result)
    private = 'Messages.lua' in result
    messages = 'Messages.lua' if private else 'MortoizeMessages.lua'
    guide = 'Guide.lua' if private else 'MortoizeGuide.lua'
    text = result[messages]
    text = re.sub(r'L.catalogs\[("[^"]+")\]=\{', r'factories[\1]=function()return {', text)
    lines = text.splitlines()
    active = False
    for i, line in enumerate(lines):
        if line.startswith('factories['):
            active = True
        elif active and line == '}':
            lines[i] = '} end'
            active = False
    at = next(i for i, line in enumerate(lines) if line.startswith('factories['))
    lines[at:at] = [
        'local factories={}',
        'setmetatable(L.catalogs,{__index=function(t,code)',
        ' local build=factories[code];if not build then return end',
        ' local value=build();factories[code]=nil;rawset(t,code,value);return value',
        'end})',
    ]
    result[messages] = '\n'.join(lines) + '\n'

    pages = {}
    code = None
    order = []
    for line in result[guide].splitlines():
        match = re.match(r'(?:L.guide|A.Guide).locales\["([^"]+)"\]=\{', line)
        if match:
            code = match[1]
            pages[code] = []
        match = PAGE.match(line)
        if match:
            chapter, title, body = match.groups()
            pages[code].append((chapter, title, body))
            if code == 'enUS':
                order.append(chapter)
    assert pages and order, 'No generated guide chapters'
    package = addon + '_Documentation'
    prefix = 'local L=_G[' + json.dumps(addon + '_DocumentationLocale') + ']'
    stub = ['-- Generated help index. Body strings are in the optional documentation addon.']
    if private:
        stub += ['local _,A=...', 'local L=A.Locale', '_G[' + json.dumps(addon + '_DocumentationLocale') + ']=L']
    else:
        stub.append(prefix)
    stub += ['L.guide={order={' + ','.join(json.dumps(i) for i in order) + '},locales={}}',
             'L.guideDataAddon=' + json.dumps(package), 'L.guideState="not-ready"']
    if private:
        stub.append('A.Guide=L.guide')
    stub += ['''function L:EnsureGuide()
 if self.guideDataReady then self.guideState="ready";return true end
 if self.guideState=="loading"or self.guideState=="error"then return false end
 if InCombatLockdown and InCombatLockdown()then return false end
 self.guideState="loading"
 local ok,reason
 if LoadAddOn then
  local success,value,err=pcall(LoadAddOn,self.guideDataAddon)
  ok=success and value;reason=success and err or value
 end
 if ok and self.guideDataReady then self.guideState="ready";self.guideError=nil;return true end
 self.guideState="error";self.guideError=tostring(reason or"MISSING");return false
end
local function page(code,id,title)
 return setmetatable({title=title},{__index=function(t,key)
  if key~="text"then return end
  if not L:EnsureGuide()then
   return (L.TextID and L:TextID("HELP")or"Help")..": "..L.guideDataAddon.." ("..tostring(L.guideError or"combat")..")"
  end
  local selected=L.guideBodies[code]or{}
  local value=selected[id]or(L.guideBodies.enUS or{})[id]or""
  rawset(t,"text",value);return value
 end})
end''']
    data = ['-- Generated complete help bodies; only LoadAddOn parses this file.', prefix,
            'local factories={}']
    for code, chapters in pages.items():
        stub.append('L.guide.locales[' + json.dumps(code) + ']={')
        data.append('factories[' + json.dumps(code) + ']=function()return {')
        for chapter, title, body in chapters:
            stub.append(' [' + json.dumps(chapter) + ']=page(' + json.dumps(code) + ',' + json.dumps(chapter) + ',' + title + '),')
            data.append(' [' + json.dumps(chapter) + ']=' + body + ',')
        stub.append('}')
        data.append('}end')
    data += ['''L.guideBodies=setmetatable({},{__index=function(t,code)
 local build=factories[code];if not build then return end
 local value=build();factories[code]=nil;rawset(t,code,value);return value
end})
L.guideDataReady=true''']
    manifest = Path(root) / 'release-manifest.json'
    version = json.loads(manifest.read_text('utf-8-sig'))['version'] if manifest.exists() else '1'
    owner = 'DataStore' if addon == 'DataStore-WOTLK' else addon
    result[guide] = '\n'.join(stub) + '\n'
    result['../' + package + '/GuideData.lua'] = '\n'.join(data) + '\n'
    config = json.loads(manifest.read_text('utf-8-sig')) if manifest.exists() else None
    main_toc = root / config['files'][config['main_toc']] if config else None
    display_title = next(line[10:] for line in main_toc.read_text('utf-8-sig').splitlines() if line.startswith('## Title: ')) if main_toc else addon
    result['../' + package + '/' + package + '.toc'] = (
        '## Interface: 30300\n## Title: ' + display_title + ' - Documentation\n## Version: ' + version +
        '\n## Dependencies: ' + owner + '\n## LoadOnDemand: 1\nGuideData.lua\n')
    return result
