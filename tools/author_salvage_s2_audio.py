"""Original deterministic Salvage AV-S2 material foley; no external recordings.
Regeneration preserves catalogue bytes outside these six sound slots.
"""
from pathlib import Path
import hashlib, json, math, struct, subprocess, sys, wave
ROOT = Path(__file__).resolve().parents[1]
# id, material, fundamental Hz, duration seconds, (onset, gain, speed) layers
RECIPES = [
    ('ball.gold', 'metal', 1450, .28, [(0, 1, 1), (.085, .52, 1.19)]),
    ('pin.iron', 'metal', 285, .34, [(0, 1, 1), (.035, .27, 2.41)]),
    ('ball_mod.ballast', 'wood', 105, .32, [(0, 1, 1), (.075, .58, .83)]),
    ('ball_mod.true_rail', 'swish', 840, .30, [(0, 1, 1)]),
    ('pin_mod.spread', 'metal', 640, .34, [(0, .85, 1), (.10, .8, 1.12)]),
    ('pin_mod.strongbox', 'wood', 220, .38, [(0, .52, 2.4), (.075, 1, .78)]),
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
(ROOT/'assets/audio/salvage_s2_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Authored six Salvage sounds; peaks -6.745 dBFS, durations 0.28–0.38 s.')
