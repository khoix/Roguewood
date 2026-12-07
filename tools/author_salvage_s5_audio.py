"""W17-2 (AV-S5): original deterministic foley for the eight Salvage mastery items, built
from tools/author_foley.py (no external recordings), and their activation styles.
Sets each item's activation and sound slots and its effects_audio flag; regeneration
preserves catalogue bytes outside those fields.
"""
from pathlib import Path
import hashlib, json, math, struct, subprocess, sys, wave
ROOT = Path(__file__).resolve().parents[1]
INK = 'Color(0.91, 0.64, 0.37, 1)'
# id, material, fundamental Hz, duration seconds, (onset, gain, speed) layers, style duration
RECIPES = [
    ('pin.alloy', 'metal', 880, .35, [(0,1,1),(.06,.6,1.26)], .85),          # two metals clink
    ('pin_mod.shared', 'metal', 1180, .32, [(0,1,1),(.05,.55,.89),(.1,.35,1.12)], .85),  # a linked chime
    ('consumable.rebuild', 'wood', 300, .45, [(0,1,1),(.09,.8,1.1),(.18,.7,1.2)], .95),  # hammered back together
    ('charm.mixed_bag', 'metal', 640, .4, [(0,1,1),(.04,.7,1.33),(.08,.5,.75)], .95),    # an odd handful
    ('charm.full_kit', 'metal', 520, .55, [(0,1,1),(.1,.8,1.25),(.2,.7,1.5)], 1.0),      # a rising, complete triad
    ('charm.mended', 'metal', 420, .5, [(0,1,1),(.12,.8,.84)], .95),                     # a vice clamps
    ('charm.rust_proof', 'glass', 1600, .5, [(0,1,1),(.07,.45,1.5)], 1.0),              # a clean, bright ring
    ('charm.scrap_pile', 'metal', 1900, .4, [(0,.7,1),(.05,.8,.9),(.1,1,.8),(.16,.6,1.1)], .95),  # scrap clatters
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
    style = ROOT/'assets/items/salvage'/f'activation.{item_id}.tres'
    style.write_text('[gd_resource type="Resource" load_steps=2 format=3]\n'
        '[ext_resource type="Script" path="res://src/presentation/ability_style.gd" id="1"]\n'
        '[resource]\nscript = ExtResource("1")\n'
        f'item_id = "{item_id}"\nshape = "salvage_mastery"\nink = {INK}\nduration = {style_duration}\npriority = 3\n')
    item = next(i for i in data['items'] if i['id']==item_id)
    item['assets']['activation']='res://'+str(style.relative_to(ROOT))
    item['assets']['sound']='res://'+str(path.relative_to(ROOT))
    start=text.index('      "id": "'+item_id+'"'); start=text.index('      "assets": {', start)
    end=text.index('\n      }', start)+len('\n      }')
    text=text[:start]+'      "assets": '+json.dumps(item['assets'],indent=2).replace('\n','\n      ')+text[end:]
    flag=text.index('"effects_audio": ', start)
    text=text[:flag]+'"effects_audio": true'+text[text.index(',', flag):]
(ROOT/'content/catalogue.json').write_text(text)
(ROOT/'assets/audio/salvage_s5_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Authored the eight mastery items\' foley and styles; see the manifest for measured levels.')
