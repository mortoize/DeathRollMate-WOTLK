"""Reviewed Hungarian authoring inputs; never a runtime/user-text filter."""
from __future__ import annotations
import json,re
from pathlib import Path

PROTECTED_LABELS={s.casefold() for s in (
 'Strength','Agility','Stamina','Intellect','Spirit','Haste','Haste rating',
 'Armor Penetration','Attack power','Spell power','Hit','Hit rating','Expertise',
 'Critical strike rating','Defense','Defense skill','Defense rating','Dodge','Parry',
 'Block','Block value','Resilience','Mana / 5 sec','Spellbook','Officer Note','Guild Note',
 'Item','Class','Spec','Spell','Talent','Glyph','Quest','Loot','Cooldown','Buff','Debuff',
 'Party','Raid','Dungeon','Premade','Build','Enchant','Tank','Healer','DPS','Melee','Ranged',
 'Alchemy','Blacksmithing','Enchanting','Engineering','Tailoring','Leatherworking',
 'Inscription','Jewelcrafting','First Aid','Fishing','Cooking','Skinning','Herbalism','Mining',
 'Warrior','Druid','Hunter','Paladin','Shaman','Rogue','Mage','Warlock','Priest','Death Knight')}
FOREIGN_CONTAMINATION=('Donyecki Népköztársaság','átlagos kimenőteljesítmény','vtsz.','Passecolombia')

def load_policy(root:Path):
    policy=json.loads((root/'docs/hungarian-review.json').read_text(encoding='utf-8'))
    if policy.get('schema')!=1 or not policy.get('reviewed_messages'):
        raise ValueError('Missing Hungarian review policy')
    return policy

def validate_catalog(catalog,root:Path):
    policy=load_policy(root)
    messages=catalog['messages'];sources=catalog['sourceIndex']
    for literal in policy.get('excluded_source_literals',{}):
        if literal in sources:raise ValueError('Data/native alias became translation input: '+literal)
    for key,expected in policy['reviewed_messages'].items():
        actual=messages.get(key,{})
        for code in ('enUS','huHU'):
            if actual.get(code)!=expected[code]:
                raise ValueError('Hungarian reviewed source/value changed without review: '+key+'/'+code)
        if key not in catalog.get('reviewed_hungarian',[]):
            raise ValueError('Missing reviewed route precedence: '+key)
        for literal in expected.get('verbatim_tokens',[]):
            if literal not in actual['huHU']:
                raise ValueError('Changed technical token: '+key)
    for key,value in messages.items():
        en,hu=value['enUS'],value['huHU']
        if en.strip().casefold()in PROTECTED_LABELS and hu.strip().casefold()!=en.strip().casefold():
            raise ValueError('Translated identifying game label: '+key)
        for fragment in FOREIGN_CONTAMINATION:
            if fragment.casefold()in hu.casefold() and fragment.casefold()not in en.casefold():
                raise ValueError('Unrelated authored Hungarian content: '+key)
    return policy
