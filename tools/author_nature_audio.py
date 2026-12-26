"""W21-18 (AV-NA3): original deterministic foley for Nature's 31 items, built from
tools/author_foley.py (no external recordings), and their activation styles, as
tools/author_foundry_audio.py does for Foundry's. Sets each item's activation and sound
slots and its effects_audio flag; regeneration preserves catalogue bytes outside those
fields. Nature's palette: wood and rubber knocks for what falls and grows, cloth and paper
for moss, vines and leaves, wings (buzz) for bees, breath for smoke, glass for honey, luck and frost.
"""
from pathlib import Path
import hashlib, json, math, struct, subprocess, sys, wave
ROOT = Path(__file__).resolve().parents[1]
INK = 'Color(0.71, 0.91, 0.47, 1)'
# id, material, fundamental Hz, duration seconds, (onset, gain, speed) layers, style duration
RECIPES = [
    # DC-NA1, the unlock spine
    ('ball.hive', 'buzz', 236, .7, [(0,.7,1),(.09,.8,1.12),(.18,.7,.94)], 1.0),       # the swarm goes out
    ('ball.heartwood', 'wood', 148, .6, [(0,1,1),(.13,.5,1.5)], 1.0),                  # a knock on old, dense oak
    ('pin.goose', 'rubber', 392, .35, [(0,1,1),(.1,.9,.86)], .9),                      # two honks, more or less
    ('pin.mushroom', 'rubber', 620, .3, [(0,1,1.25)], .9),                             # a soft pop out of the ground
    ('charm.winter_store', 'wood', 430, .6, [(0,.8,1),(.09,.7,1.1),(.17,.8,.95),(.27,.6,1.05)], 1.0), # acorns poured from a jar
    ('charm.wildwood', 'crack', 360, .6, [(0,.7,.8),(.12,.9,1),(.26,.5,1.3)], 1.0),    # wood split by a root
    # DC-NA2, the opening pool
    ('ball.acorn', 'wood', 690, .35, [(0,1,1),(.12,.45,1.05)], .9),                    # an acorn dropped, and its bounce
    ('ball.homing', 'cloth', 640, .6, [(0,.9,1.4),(.11,.9,1.4),(.22,.9,1.4),(.33,.7,1.4)], 1.0), # wing beats
    ('pin.honeycomb', 'glass', 210, .5, [(0,.8,1),(.08,.5,1.26)], .95),                # a warm, thick chime
    ('pin.orchard', 'wood', 270, .4, [(0,1,1),(.08,.5,1.6)], .9),                      # an apple down in the grass
    ('pin.clover', 'glass', 880, .5, [(0,.7,1),(.08,.8,1.26),(.16,.9,1.5)], .95),      # three notes up: luck
    ('ball_mod.moss_wrap', 'cloth', 210, .55, [(0,1,.8),(.12,.6,.7)], .95),            # moss over thorns
    ('ball_mod.beeswax', 'swish', 420, .45, [(0,.8,.8),(.1,.6,1.2)], .95),             # wax giving way
    ('ball_mod.harvest_edge', 'metal', 780, .5, [(0,.9,1),(.05,.4,1.5)], .95),         # a scythe rung once
    ('pin_mod.graft', 'cloth', 760, .4, [(0,.8,1.3),(.14,1,1)], .9),                   # twine drawn tight
    ('pin_mod.honey_jar', 'glass', 540, .45, [(0,1,1),(.1,.4,.75)], .9),               # a spoon on a jar
    ('pin_mod.ivy', 'paper', 420, .45, [(0,.8,1),(.1,.8,1.2),(.2,.6,1.4)], .9),        # leaves, climbing
    ('charm.almanac', 'paper', 260, .5, [(0,1,1),(.17,.7,.8)], .95),                   # a page turned
    ('charm.busy_bees', 'buzz', 290, .55, [(0,.7,1),(.06,.7,1.2),(.12,.7,1.05)], .95), # a few bees at the door
    ('charm.food_chain', 'rubber', 180, .55, [(0,.6,1.5),(.11,.8,1.2),(.24,1,.85)], .95), # three gulps, each bigger
    ('charm.second_crop', 'rubber', 500, .5, [(0,.7,1),(.1,.8,1.2),(.2,.9,1.45)], .95), # shoots, one after another
    ('charm.late_bloomer', 'glass', 392, .75, [(0,.5,1),(.12,.6,1.25),(.24,.8,1.5),(.36,.9,2)], 1.0), # it opens at last
    # DC-NA3, the cards and the shop
    ('consumable.smoker', 'swish', 130, .75, [(0,1,.9),(.3,.7,.8)], 1.0),              # two puffs of the bellows
    ('consumable.leap_year', 'paper', 330, .6, [(0,1,1),(.1,.9,1.15),(.2,.9,1.3),(.3,.8,1.45)], 1.0), # pages riffled past
    ('consumable.replant', 'cloth', 150, .55, [(0,1,.8),(.2,.8,1),(.33,.5,1.2)], 1.0), # a trowel in the earth
    ('consumable.tanglevine', 'cloth', 540, .5, [(0,.8,1),(.08,.8,.85),(.2,1,.7)], 1.0), # a vine pulled taut
    ('shop_upgrade.greenhouse', 'glass', 1240, .65, [(0,.6,1),(.09,.5,.84),(.2,.6,1.12)], 1.2), # panes touched
    # DC-NA4, the mastery items
    ('pin.cicada', 'crack', 2600, .6, [(0,.8,1),(.05,.8,1),(.1,.9,1),(.15,1,1),(.2,.9,1),(.25,.8,1)], .95), # its song
    ('pin_mod.evergreen', 'glass', 1560, .45, [(0,.6,1),(.1,.5,1.19)], .9),            # frost that doesn't settle
    ('charm.queen_bee', 'buzz', 152, .8, [(0,.9,1),(.1,.9,1.5),(.2,.7,1)], 1.0),      # one deep hum
    ('charm.compost', 'cloth', 95, .6, [(0,1,.8),(.16,.6,1)], .95),                    # a forkful turned
]
manifest = []
(ROOT/'assets/items/nature').mkdir(parents=True, exist_ok=True)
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
    style = ROOT/'assets/items/nature'/f'activation.{item_id}.tres'
    style.write_text('[gd_resource type="Resource" load_steps=2 format=3]\n'
        '[ext_resource type="Script" path="res://src/presentation/ability_style.gd" id="1"]\n'
        '[resource]\nscript = ExtResource("1")\n'
        f'item_id = "{item_id}"\nshape = "nature"\nink = {INK}\nduration = {style_duration}\npriority = 3\n')
    item = next(i for i in data['items'] if i['id']==item_id)
    item['assets']['activation']='res://'+str(style.relative_to(ROOT))
    item['assets']['sound']='res://'+str(path.relative_to(ROOT))
    start=text.index('      "id": "'+item_id+'"'); start=text.index('      "assets": {', start)
    end=text.index('\n      }', start)+len('\n      }')
    text=text[:start]+'      "assets": '+json.dumps(item['assets'],indent=2).replace('\n','\n      ')+text[end:]
    flag=text.index('"effects_audio": ', start)
    text=text[:flag]+'"effects_audio": true'+text[text.index(',', flag):]
(ROOT/'content/catalogue.json').write_text(text)
(ROOT/'assets/audio/nature_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Authored Nature\'s 31 item sounds and styles; see the manifest for measured levels.')
