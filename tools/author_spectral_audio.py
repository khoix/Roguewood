"""W19-10 (AV-SP3): original deterministic foley for Spectral's 30 items, built from
tools/author_foley.py (no external recordings), and their activation styles, as
tools/author_royal_audio.py does for Royal's. Sets each item's activation and sound
slots and its effects_audio flag; regeneration preserves catalogue bytes outside
those fields. Spectral's palette: cold glass bells and their echoes for the repeats,
breath and veils (swish, cloth) for the phasing, and a candle's soft wood for the
vigil Charms.
"""
from pathlib import Path
import hashlib, json, math, struct, subprocess, sys, wave
ROOT = Path(__file__).resolve().parents[1]
INK = 'Color(0.80, 0.90, 1.0, 1)'
# id, material, fundamental Hz, duration seconds, (onset, gain, speed) layers, style duration
RECIPES = [
    # DC-SP1, the unlock spine
    ('ball.revenant', 'glass', 440, .6, [(0,1,1),(.15,.6,1),(.3,.4,1)], 1.0),          # a bell that answers itself twice
    ('pin.frost', 'glass', 1560, .4, [(0,1,1),(.05,.5,1.33)], .9),                     # ice ticking on glass
    ('pin.phantom', 'swish', 520, .5, [(0,1,1),(.1,.5,.8)], .9),                       # a breath through the rack
    ('charm.requiem', 'glass', 330, .7, [(0,1,1),(.25,.8,.75)], 1.0),                  # a low knell, first and last
    ('ball.spectre', 'glass', 620, .55, [(0,.8,1),(.08,.7,1.2),(.16,.6,1.5)], 1.0),    # a rising triple of cold chimes
    ('pin.bell', 'metal', 880, .5, [(0,1,1),(.12,.6,1)], .9),                          # a hand bell rung, then again
    # DC-SP2, the opening pool
    ('ball.wraith', 'glass', 700, .5, [(0,1,1),(.2,.5,.84)], .95),                     # the last note, falling back
    ('ball_mod.phase_coat', 'cloth', 900, .4, [(0,1,1),(.06,.5,1.3)], .85),            # a veil drawn over the ball
    ('charm.haunting', 'swish', 400, .55, [(0,.7,1),(.12,.9,1.12)], .95),              # a moan that swells
    ('charm.reflection', 'glass', 1180, .45, [(0,1,1),(.07,.9,1)], .9),                # a note and its mirror
    ('charm.last_rites', 'glass', 262, .7, [(0,1,1),(.18,.7,1.5)], 1.0),               # a bell for the last pin
    ('charm.second_sight', 'glass', 990, .45, [(0,.8,1),(.1,1,1.26)], .9),             # a glance, then a clearer note
    ('charm.vigil', 'wood', 300, .45, [(0,1,1),(.2,.6,1)], .9),                        # a candle set down, its echo
    # DC-SP3, the rest of the initial items
    ('consumable.ghost_step', 'swish', 640, .4, [(0,1,1)], .85),                       # a step through
    ('consumable.echo_call', 'glass', 820, .5, [(0,1,1),(.14,.7,1),(.28,.45,1)], .95), # a call and its echoes
    ('consumable.changeling', 'cloth', 700, .45, [(0,1,1),(.18,1,1.2)], 1.0),          # two cards trade places
    ('consumable.still_air', 'cloth', 360, .6, [(0,1,1)], 1.0),                        # the air goes quiet
    # DC-SP4, the mastery items
    ('pin.echo', 'glass', 1320, .4, [(0,1,1),(.1,.6,1)], .9),                          # the pin before, again
    ('charm.choir', 'glass', 523, .7, [(0,.7,1),(.05,.7,1.26),(.1,.7,1.5),(.15,.9,2)], 1.0),  # voices join in
    ('charm.bell_tower', 'metal', 1250, .5, [(0,1,1),(.12,.8,1.12),(.24,.6,1.26)], .95),     # the tower's coins
    ('ball_mod.second_echo', 'glass', 760, .55, [(0,1,1),(.14,.8,1),(.28,.8,1)], .95), # the echo, twice
    ('charm.vow_of_silence', 'cloth', 300, .55, [(0,1,1),(.2,.5,.8)], 1.0),            # a hush, sealed
    ('charm.stillness', 'glass', 1760, .6, [(0,.8,1)], 1.0),                           # one pure, level note
    ('ball.ghost', 'swish', 480, .55, [(0,1,1),(.12,.5,1.2)], .95),                    # a ball made of breath
    ('charm.ember', 'wood', 900, .45, [(0,.7,1),(.06,.8,1.2),(.12,.9,1.4)], .9),       # embers crackle
    ('charm.wick', 'wood', 640, .5, [(0,1,1),(.15,.7,1.26)], .95),                     # a wick catches
    # W19-9a, Spectral's own ideas (in place of the Seance Table and the Echo Stall)
    ('consumable.apparition', 'swish', 300, .7, [(0,.8,1),(.1,.6,1.5),(.2,.4,2)], 1.0),       # a breath that rises and thins
    ('charm.ouija_ball', 'wood', 420, .6, [(0,1,1),(.18,.7,.89),(.36,.5,.75)], 1.0),         # a planchette sliding, falling away
    ('shop_upgrade.clairvoyance', 'glass', 1400, .6, [(0,.6,1),(.12,.8,1.5)], 1.0),          # a glimpse: a far, clear chime
    ('shop_upgrade.wake_the_dead', 'wood', 180, .7, [(0,1,1),(.25,.8,1),(.5,1,1.5)], 1.0),   # two knocks below, and an answer
]
manifest = []
(ROOT/'assets/items/spectral').mkdir(parents=True, exist_ok=True)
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
    style = ROOT/'assets/items/spectral'/f'activation.{item_id}.tres'
    style.write_text('[gd_resource type="Resource" load_steps=2 format=3]\n'
        '[ext_resource type="Script" path="res://src/presentation/ability_style.gd" id="1"]\n'
        '[resource]\nscript = ExtResource("1")\n'
        f'item_id = "{item_id}"\nshape = "spectral"\nink = {INK}\nduration = {style_duration}\npriority = 3\n')
    item = next(i for i in data['items'] if i['id']==item_id)
    item['assets']['activation']='res://'+str(style.relative_to(ROOT))
    item['assets']['sound']='res://'+str(path.relative_to(ROOT))
    start=text.index('      "id": "'+item_id+'"'); start=text.index('      "assets": {', start)
    end=text.index('\n      }', start)+len('\n      }')
    text=text[:start]+'      "assets": '+json.dumps(item['assets'],indent=2).replace('\n','\n      ')+text[end:]
    flag=text.index('"effects_audio": ', start)
    text=text[:flag]+'"effects_audio": true'+text[text.index(',', flag):]
(ROOT/'content/catalogue.json').write_text(text)
(ROOT/'assets/audio/spectral_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Authored Spectral\'s 30 item sounds and styles; see the manifest for measured levels.')
