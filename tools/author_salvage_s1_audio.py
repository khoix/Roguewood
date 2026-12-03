"""Original deterministic Salvage material foley; no external recordings.
Regeneration preserves catalogue bytes outside these six sound slots.
"""
from pathlib import Path
import hashlib, json, math, struct, subprocess, sys, wave
ROOT = Path(__file__).resolve().parents[1]
# id, material, fundamental Hz, duration seconds, (onset, gain, speed) layers
RECIPES = [
    ('pin.chain', 'metal', 420, .38, [(0, 1, 1), (.065, .63, 1.12), (.14, .36, .91)]),
    ('pin.polished', 'metal', 1180, .30, [(0, 1, 1)]),
    ('pin_mod.copper_coating', 'metal', 760, .30, [(0, 1, 1), (.075, .52, 1.18)]),
    ('ball.rebuilt', 'wood', 185, .36, [(0, 1, 1), (.09, .4, 1.7)]),
    ('ball_mod.title_weld', 'metal', 540, .42, [(0, .8, 1), (.075, .7, 1.25), (.15, .55, 1.5)]),
    ('charm.carbon_copy', 'paper', 680, .32, [(0, 1, 1), (.115, .72, 1.02)]),
]
manifest = []
text = (ROOT/'content/catalogue.json').read_text()
data = json.loads(text)
for item_id, material, pitch, duration, layers in RECIPES:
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
    item = next(i for i in data['items'] if i['id']==item_id)
    item['assets']['sound']='res://'+str(path.relative_to(ROOT))
    start=text.index('      "id": "'+item_id+'"'); start=text.index('      "assets": {', start)
    end=text.index('\n      }', start)+len('\n      }')
    text=text[:start]+'      "assets": '+json.dumps(item['assets'],indent=2).replace('\n','\n      ')+text[end:]
(ROOT/'content/catalogue.json').write_text(text)
(ROOT/'assets/audio/salvage_s1_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Authored six Salvage sounds; peaks -6.745 dBFS, durations 0.30–0.42 s.')
