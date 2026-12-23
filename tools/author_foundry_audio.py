"""W20-16 (AV-FO3): original deterministic foley for Foundry's 36 items, built from
tools/author_foley.py (no external recordings), and their activation styles, as
tools/author_spectral_audio.py does for Spectral's. Sets each item's activation and
sound slots and its effects_audio flag; regeneration preserves catalogue bytes outside
those fields. Foundry's palette: hammer and anvil for the heavy items, dull powder
thuds for the blasts, steam (breath) for the pressure items, brittle cracks and small
rivet taps for the pin modifications.
"""
from pathlib import Path
import hashlib, json, math, struct, subprocess, sys, wave
ROOT = Path(__file__).resolve().parents[1]
INK = 'Color(1.0, 0.76, 0.44, 1)'
# id, material, fundamental Hz, duration seconds, (onset, gain, speed) layers, style duration
RECIPES = [
    # DC-FO1, the unlock spine
    ('ball.counterweight', 'metal', 130, .6, [(0,1,1),(.12,.5,.8)], 1.0),              # a slab of iron slides and seats
    ('pin.tempered', 'metal', 1040, .45, [(0,1,1),(.04,.4,1.5)], .9),                  # good steel, struck true
    ('pin.detonator', 'crack', 900, .35, [(0,.8,1),(.08,1,1)], .9),                    # a plunger, then the spark
    ('pin.boiler', 'swish', 220, .6, [(0,.8,1),(.08,.8,1.4)], 1.0),                    # pressure let go
    ('charm.molten_core', 'metal', 98, .75, [(0,1,1),(.1,.6,1.5),(.2,.4,2)], 1.0),     # a low, glowing hum
    ('ball.splitter', 'crack', 420, .45, [(0,1,1),(.07,.8,1.3)], .95),                 # one block, two pieces
    ('pin.crucible', 'glass', 300, .6, [(0,.9,1),(.12,.6,1.3),(.24,.4,1.6)], 1.0),     # a pour, filling as it rises
    # DC-FO2, the opening pool
    ('ball.spark', 'crack', 1500, .4, [(0,1,1),(.05,.6,1.4),(.1,.4,1.8)], .9),         # sparks thrown wide
    ('ball.wrecking', 'metal', 170, .6, [(0,1,1),(.03,.8,.6)], 1.0),                   # iron into the pins
    ('ball_mod.lead_core', 'rubber', 95, .45, [(0,1,1),(.05,.7,.8)], .9),              # a dead, dense weight
    ('ball_mod.hot_iron', 'swish', 760, .45, [(0,.8,1),(.05,.8,1.5)], .95),            # iron hissing as it heats
    ('ball_mod.flux_coat', 'cloth', 520, .45, [(0,1,1),(.1,.5,1.3)], .9),              # a coat that slides
    ('ball_mod.shrapnel_coat', 'crack', 680, .5, [(0,1,1),(.06,.9,.8),(.13,.7,1.3)], .95), # plates let fly
    ('pin_mod.lead_weight', 'metal', 210, .4, [(0,1,1)], .85),                         # a weight set down
    ('pin_mod.rivet', 'metal', 640, .45, [(0,1,1),(.11,.9,1)], .95),                   # two taps on a rivet
    ('pin_mod.hairline_crack', 'crack', 2100, .35, [(0,1,1)], .9),                     # one fine line runs
    ('pin_mod.heat_sink', 'metal', 1480, .4, [(0,.7,1),(.05,.6,.9),(.1,.5,.8)], .9),   # fins ticking as they cool
    ('charm.blast_radius', 'wood', 90, .6, [(0,1,1),(.09,.6,.8)], 1.0),                # a thud, and the ground after it
    ('charm.dead_weight', 'wood', 125, .5, [(0,1,1),(.16,.5,1)], .95),                 # a beam tips and stops
    ('charm.clean_hit', 'wood', 780, .4, [(0,1,1)], .85),                              # one clean knock
    ('charm.safety_valve', 'swish', 540, .65, [(0,1,1),(.05,.6,1.6)], 1.0),            # the valve lifts
    # DC-FO3, the rest of the initial items
    ('consumable.powder_keg', 'wood', 72, .7, [(0,1,1),(.05,.8,.7),(.14,.5,1.2)], 1.0), # the keg goes
    ('consumable.quench', 'swish', 960, .7, [(0,1,1),(.12,.7,.8)], 1.0),               # hot steel into water
    ('consumable.hard_hat', 'rubber', 260, .4, [(0,1,1),(.12,.9,1.05)], .9),           # a hat knocked on, twice
    ('consumable.blowdown', 'swish', 330, .75, [(0,1,1),(.03,.8,1.2),(.25,.5,.8)], 1.0), # the whole line vents
    ('shop_upgrade.smelter', 'glass', 175, .75, [(0,.8,1),(.2,.8,1.33),(.4,.6,1.78)], 1.2), # melted down and poured out
    ('shop_upgrade.pattern_shop', 'wood', 340, .55, [(0,1,1),(.2,1,1)], 1.2),          # a pattern pressed, then its copy
    # DC-FO4, the mastery items
    ('ball.cannonball', 'metal', 82, .7, [(0,1,1),(.02,.8,.5)], 1.0),                  # the heaviest thing in the works
    ('pin.fuse', 'crack', 1150, .4, [(0,.6,1),(.04,.7,1.1),(.12,1,.7)], .9),           # a fuse spits and catches
    ('charm.momentum', 'metal', 260, .6, [(0,.6,1),(.1,.8,1.12),(.2,1,1.26)], .95),    # a flywheel coming up
    ('charm.heavy_duty', 'metal', 150, .5, [(0,1,1),(.13,.8,1)], .95),                 # two blows of the sledge
    ('charm.chain_reaction', 'crack', 520, .6, [(0,.8,1),(.1,.9,.9),(.2,1,.75)], 1.0), # one sets off the next
    ('charm.powder_room', 'wood', 110, .55, [(0,1,1),(.12,.8,1.1),(.24,.6,1.2)], .95), # kegs rolled in, one by one
    ('charm.redline', 'metal', 1320, .55, [(0,.8,1),(.08,.9,1.19),(.16,1,1.41)], .95), # a needle into the red
    ('charm.pressure_cooker', 'metal', 900, .5, [(0,.7,1),(.06,.6,1),(.12,.7,1),(.18,.8,1)], .95), # the lid rattles
    ('charm.overtime_shift', 'metal', 520, .55, [(0,1,1),(.18,1,1)], .95),             # the shift bell, again
]
manifest = []
(ROOT/'assets/items/foundry').mkdir(parents=True, exist_ok=True)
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
    style = ROOT/'assets/items/foundry'/f'activation.{item_id}.tres'
    style.write_text('[gd_resource type="Resource" load_steps=2 format=3]\n'
        '[ext_resource type="Script" path="res://src/presentation/ability_style.gd" id="1"]\n'
        '[resource]\nscript = ExtResource("1")\n'
        f'item_id = "{item_id}"\nshape = "foundry"\nink = {INK}\nduration = {style_duration}\npriority = 3\n')
    item = next(i for i in data['items'] if i['id']==item_id)
    item['assets']['activation']='res://'+str(style.relative_to(ROOT))
    item['assets']['sound']='res://'+str(path.relative_to(ROOT))
    start=text.index('      "id": "'+item_id+'"'); start=text.index('      "assets": {', start)
    end=text.index('\n      }', start)+len('\n      }')
    text=text[:start]+'      "assets": '+json.dumps(item['assets'],indent=2).replace('\n','\n      ')+text[end:]
    flag=text.index('"effects_audio": ', start)
    text=text[:flag]+'"effects_audio": true'+text[text.index(',', flag):]
(ROOT/'content/catalogue.json').write_text(text)
(ROOT/'assets/audio/foundry_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Authored Foundry\'s 36 item sounds and styles; see the manifest for measured levels.')
