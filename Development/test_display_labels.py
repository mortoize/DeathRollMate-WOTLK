"""Behavioral regression for readable locale menus and immutable addon names."""
import unittest
from test_localization import runtime

LOCALES=['enUS','huHU','deDE','frFR','esES','esMX','ruRU','koKR','zhCN','zhTW']

def client(code):
 v=runtime(code);g=v.globals()
 if g.L is None:g.L=g.A.Locale
 return v

class DisplayLabelTests(unittest.TestCase):
 def test_language_names_follow_ui_language_and_keep_recoverable_locale_codes(self):
  v=client('huHU');labels=v.eval('L:Values()')
  expected={'enUS':'Angol (enUS)','ruRU':'Orosz (ruRU)','koKR':'Koreai (koKR)',
   'zhCN':'Kínai (egyszerűsített, zhCN)','zhTW':'Kínai (hagyományos, zhTW)'}
  for code,value in expected.items():self.assertEqual(labels[code],value)
  self.assertEqual(sorted(labels.keys()),sorted(['auto']+LOCALES))
  self.assertTrue(all(not any(0x3400<=ord(c)<=0x9fff or 0xac00<=ord(c)<=0xd7af for c in value)for _,value in labels.items()))
  self.assertIn('huHU',labels['auto'])
  for code in LOCALES:
   v=client(code);labels=v.eval('L:Values()')
   for target in LOCALES:self.assertIn(target,labels[target])
   self.assertEqual(v.eval('GetLocale()'),code)
   self.assertEqual(v.eval('L:Selection()'),'auto')
  v=client('enUS');self.assertEqual(v.eval('L:Values().koKR'),'Korean (koKR)')
  self.assertEqual(v.eval('L:Values().zhCN'),'Chinese (Simplified, zhCN)')
 def test_addon_titles_stay_exact_in_every_locale_without_freezing_instructions(self):
  titles=["Mortoize's Auctions","Mortoize's Raid Helper","Mortoize's Raid Helper | ","Mortoize's Stability Monitor",'Raid Fails','Carbonite Revisited',
   "|cff76b8e7Mortoize's|r |cffd7b56dRaid|r |cff76b8e7Cooldowns|r v",
   "|cff76b8e7Mortoize's|r |cffd7b56dGearLens|r · v"]
  for code in LOCALES:
   v=client(code);v.globals().code=code
   for title in titles:
    with self.subTest(locale=code,title=title):
     v.globals().title=title
     v.execute('L.catalogs.enUS.BRAND_REGRESSION=title;L.catalogs[code].BRAND_REGRESSION="Wrong translated addon name"')
     # Keep English authoritative even when EN is also the selected table.
     if code=='enUS':v.execute('L.catalogs.enUS.BRAND_REGRESSION=title')
     self.assertEqual(v.eval('L:TextID("BRAND_REGRESSION")'),title)
     self.assertEqual(v.eval('L:Text(title,"Lefordított addonnév")'),title)
  v=client('frFR');v.execute('L.catalogs.enUS.FUNCTIONAL_REGRESSION="Open Auctions";L.catalogs.frFR.FUNCTIONAL_REGRESSION="Ouvrir Auctions"')
  self.assertEqual(v.eval('L:TextID("FUNCTIONAL_REGRESSION")'),'Ouvrir Auctions')

if __name__=='__main__':unittest.main()
