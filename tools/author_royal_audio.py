"""W18-8 (AV-R4): original deterministic foley for Royal's 27 items, built from
tools/author_foley.py (no external recordings), and their activation styles.
Sets each item's activation and sound slots and its effects_audio flag; regeneration
preserves catalogue bytes outside those fields. Royal's palette: brass fanfares,
bright glass bells for the crown's jewels, paper for the decrees and warrants, wood
for the pins that serve, and coin for the purse.
"""
from pathlib import Path
import hashlib, json, math, struct, subprocess, sys, wave
ROOT = Path(__file__).resolve().parents[1]
INK = 'Color(0.96, 0.80, 0.40, 1)'
# id, material, fundamental Hz, duration seconds, (onset, gain, speed) layers, style duration
RECIPES = [
    # DC-R1, the unlock spine
    ('pin.page', 'wood', 520, .3, [(0,1,1),(.07,.6,1.5)], .85),                       # a page's quick step, echoed
    ('pin.throne', 'metal', 330, .55, [(0,1,1),(.1,.8,1.26),(.2,.7,1.5)], 1.0),         # a seated brass triad
    ('consumable.heralds_call', 'metal', 660, .5, [(0,1,1),(.08,.9,1.5),(.16,1,2)], 1.0),  # a herald's three-note call
    ('ball.regent', 'metal', 392, .55, [(0,1,1),(.06,.7,1.26),(.12,.6,1.5),(.24,.8,2)], 1.0),  # a regal flourish
    ('pin_mod.sash', 'cloth', 900, .35, [(0,1,1),(.05,.5,1.2)], .85),                   # a sash drawn across
    ('charm.bookends', 'wood', 410, .4, [(0,1,1),(.2,1,1)], .9),                        # two even knocks, one at each end
    # DC-R2, the opening pool
    ('pin.marble', 'glass', 700, .4, [(0,1,1),(.04,.4,.75)], .85),                      # a cool stone click
    ('pin.coffer', 'metal', 1500, .35, [(0,.7,1),(.04,.9,1.1),(.09,1,.95)], .85),        # coins settle in the coffer
    ('ball.scepter', 'metal', 494, .45, [(0,1,1),(.09,.7,1.5)], .9),                    # a struck rod
    ('charm.precedence', 'metal', 784, .35, [(0,1,1),(.06,.8,1.33)], .85),              # first in line: a rising pair
    ('charm.heirloom', 'glass', 980, .55, [(0,1,1),(.12,.6,.84)], .95),                 # an old locket's bell, falling
    ('charm.coronation', 'metal', 523, .65, [(0,1,1),(.1,.9,1.26),(.2,.9,1.5),(.32,1,2)], 1.0),  # the crowning chord
    ('pin_mod.spearhead', 'metal', 1250, .3, [(0,1,1),(.03,.5,1.4)], .85),              # a spear's bright point
    # DC-R3, the rest of the initial items
    ('charm.rear_guard', 'wood', 260, .45, [(0,1,1),(.08,.8,1),(.16,.8,1),(.24,1,1.2)], .95),   # four march steps
    ('charm.sentries', 'wood', 300, .4, [(0,1,1),(.16,1,1.12)], .9),                    # two posts answer
    ('charm.rank_and_file', 'wood', 350, .5, [(0,.7,1),(.06,.8,1.12),(.12,.9,1.26),(.18,1,1.5)], .95),  # rows fall in
    ('consumable.second_audience', 'paper', 700, .45, [(0,1,1),(.18,.8,1.1)], 1.0),     # a second petition unrolled
    ('consumable.royal_decree', 'paper', 600, .5, [(0,1,1),(.2,.9,1)], 1.0),            # unrolled and sealed
    ('shop_upgrade.royal_warrant', 'paper', 820, .45, [(0,1,1),(.12,.7,1.33)], 1.0),    # a warrant presented
    ('shop_upgrade.treasury', 'metal', 1350, .5, [(0,.6,1),(.05,.7,1.06),(.1,.8,.94),(.15,1,1.12)], 1.0),  # the treasury's coins
    # DC-R4, the mastery items
    ('ball.orb', 'glass', 880, .5, [(0,1,1),(.07,.7,1.5)], .95),                        # a ringing orb
    ('charm.chamberlain', 'metal', 1100, .4, [(0,1,1),(.1,.8,.75)], .9),                # a key turns in a lock
    ('charm.single_combat', 'metal', 1700, .35, [(0,1,1),(.04,1,1.06)], .9),            # two blades meet
    ('charm.grace', 'glass', 1320, .55, [(0,.8,1),(.1,.7,1.2),(.2,.6,1.5)], .95),       # a gentle descending grace
    ('pin.signet', 'glass', 1047, .45, [(0,1,1),(.06,.6,1.26)], .9),                    # a ring pressed in wax
    ('charm.regalia', 'glass', 1175, .6, [(0,.8,1),(.06,.8,1.26),(.12,.8,1.5),(.18,1,2)], 1.0),  # the jewels, one by one
    ('charm.royal_mint', 'metal', 1600, .45, [(0,1,1),(.07,.8,1.06),(.14,.9,.94)], .95),  # coins struck at the mint
]
manifest = []
text = (ROOT/'content/catalogue.json').read_text()
data = json.loads(text)
for item_id, material, pitch, duration, layers, style_duration in RECIPES:
    name = 'sound.' + item_id
    subprocess.run([sys.executable, str(ROOT/'tools/author_foley.py'), name, material, str(pitch), str(duration)], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
    path = ROOT/'assets/audio'/f'{name}.wav'
    with wave.open(str(path), 'rb') as w:
        rate = w.getframerate()
        base = struct.unpack('<'+'h'*w.getnframes(), w.readframes(w.getnframes()))
    mixed = [0.0]*len(base)
    for onset, gain, speed in layers:
        start = round(onset*rate)
        for i in range(start, len(mixed)):
            at = int((i-start)*speed)
            if at < len(base): mixed[i] += base[at]*gain
    for i in range(len(mixed)):
        mixed[i] *= min(1.0, i/(rate*.003), (len(mixed)-1-i)/(rate*.012))
    peak = max(abs(v) for v in mixed)
    pcm = [round(v/max(1,peak)*.46*32767) for v in mixed]
    with wave.open(str(path), 'wb') as w:
        w.setparams((1,2,rate,0,'NONE','not compressed'))
        w.writeframes(struct.pack('<'+'h'*len(pcm), *pcm))
    manifest.append({'id':item_id, 'material':material, 'pitch_hz':pitch, 'duration':len(pcm)/rate, 'layers':layers,
        'peak_dbfs':round(20*math.log10(max(abs(v) for v in pcm)/32767),3),
        'rms_dbfs':round(20*math.log10(math.sqrt(sum(v*v for v in pcm)/len(pcm))/32767),3),
        'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
    style = ROOT/'assets/items/royal'/f'activation.{item_id}.tres'
    style.write_text('[gd_resource type="Resource" load_steps=2 format=3]\n'
        '[ext_resource type="Script" path="res://src/presentation/ability_style.gd" id="1"]\n'
        '[resource]\nscript = ExtResource("1")\n'
        f'item_id = "{item_id}"\nshape = "royal"\nink = {INK}\nduration = {style_duration}\npriority = 3\n')
    item = next(i for i in data['items'] if i['id']==item_id)
    item['assets']['activation']='res://'+str(style.relative_to(ROOT))
    item['assets']['sound']='res://'+str(path.relative_to(ROOT))
    start=text.index('      "id": "'+item_id+'"'); start=text.index('      "assets": {', start)
    end=text.index('\n      }', start)+len('\n      }')
    text=text[:start]+'      "assets": '+json.dumps(item['assets'],indent=2).replace('\n','\n      ')+text[end:]
    flag=text.index('"effects_audio": ', start)
    text=text[:flag]+'"effects_audio": true'+text[text.index(',', flag):]
(ROOT/'content/catalogue.json').write_text(text)
(ROOT/'assets/audio/royal_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Authored Royal\'s 27 item sounds and styles; see the manifest for measured levels.')
