"""AV-S1 identity checkpoint: intact source, atlas views, no completion flags."""
from pathlib import Path
import json
ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'assets/items/salvage'
IDS = ['pin.chain', 'pin.polished', 'pin_mod.copper_coating', 'ball.rebuilt', 'ball_mod.title_weld', 'charm.carbon_copy']
catalogue_path = ROOT / 'content/catalogue.json'
text = catalogue_path.read_text()
data = json.loads(text)
for index, item_id in enumerate(IDS):
    item = next(i for i in data['items'] if i['id'] == item_id)
    x, y = (index % 3) * 512, (index // 3) * 512
    for slot in ['icon', 'card']:
        path = DEST / f'{slot}.{item_id}.tres'
        path.write_text(f'''[gd_resource type="AtlasTexture" load_steps=2 format=3]
[ext_resource type="Texture2D" path="res://assets/items/salvage/source.AV-S1.png" id="1"]
[resource]
atlas = ExtResource("1")
region = Rect2({x}, {y}, 512, 512)
filter_clip = true
''')
        item['assets'][slot] = 'res://' + str(path.relative_to(ROOT))
    path = DEST / f'rarity_treatment.{item_id}.tres'
    path.write_text('''[gd_resource type="StyleBoxFlat" format=3]
[resource]
bg_color = Color(0.055, 0.075, 0.085, 1)
border_width_left = 2
border_width_top = 2
border_width_right = 2
border_width_bottom = 2
border_color = Color(0.72, 0.42, 0.19, 1)
corner_radius_top_left = 8
corner_radius_top_right = 8
corner_radius_bottom_left = 8
corner_radius_bottom_right = 8
content_margin_left = 12.0
content_margin_right = 12.0
content_margin_top = 12.0
content_margin_bottom = 12.0
''')
    item['assets']['rarity_treatment'] = 'res://' + str(path.relative_to(ROOT))
# Replace only these asset objects, preserving every other byte of the catalogue.
for item_id in IDS:
    item = next(i for i in data['items'] if i['id'] == item_id)
    start = text.index('      "id": "' + item_id + '"')
    start = text.index('      "assets": {', start)
    end = text.index('\n      }', start) + len('\n      }')
    replacement = '      "assets": ' + json.dumps(item['assets'], indent=2).replace('\n', '\n      ')
    text = text[:start] + replacement + text[end:]
catalogue_path.write_text(text)
