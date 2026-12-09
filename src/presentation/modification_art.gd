extends Node
## Read-only host badges/overlays and pre-bank attachment snapshots. RunInventory
## remains the sole owner of attachment state, card identity, physics and saves.
const Assets=preload("res://src/presentation/item_assets.gd")
const Overlay=preload("res://assets/items/d04/overlay.gd")
var lab:Control
var snapshots:Dictionary={}
func _ready() -> void:name="ModificationArt"
func _process(_delta:float) -> void:
 if lab.run==null or lab.lane==null:return
 if lab.state in ["aim","holding","rolling"]:
  snapshots[lab.frame_number]={"pin_mods":lab.run.loadout().get("pin_mods",{}).duplicate(),"roll_mods":lab.frame_mods.duplicate(),"tactics":lab.frame_tactics.duplicate(true),"loadout":lab.run.loadout().duplicate(true)}
  if snapshots.size()>8:snapshots.erase(snapshots.keys()[0])
 for uid in lab.card_hand.buttons:
  _badge(lab.card_hand.buttons[uid],lab.run.card_mod(uid),24)
 if lab.inspector.visible:
  _badge(lab.inspector.art,lab.run.card_mod(lab.inspector.selected_uid),48)
 if lab.state=="shop":
  # Owner's play notes (2026-12-06): the rack's pins and their badges show on the
  # Payout & Rack slip only (the row under Inventory repeated them).
  for owned in lab.run.entries():
   var button:Button=lab.shop_panel.sell_button(owned.ref)
   if button!=null and Assets.has_art(owned.entry.mod,"icon"):
    # UI-12: a Sell tile already shows the host's art at its own size. PERF-8: the
    # host's icon is set once per host, not every frame.
    if not button.has_meta("art_tile") and button.get_meta("host_icon","")!=owned.entry.item_id:
     button.set_meta("host_icon",owned.entry.item_id)
     button.icon=Assets.slot(owned.entry.item_id,"icon")
     button.add_theme_constant_override("icon_max_width",28)
    _badge(button,owned.entry.mod,24 if not button.has_meta("art_tile") else int(button.custom_minimum_size.x*0.24))
 for position in lab.lane.pins:
  var entry:Dictionary=lab.run.rack.get(position,{})
  dress(lab.lane.pins[position],entry.get("mod",""),entry.get("item_id",""))
  var overlay=lab.lane.pins[position].get_node_or_null("ModificationOverlay")
  if overlay!=null and overlay.item_id=="pin_mod.lantern":
   overlay.set_lit(lab.lane.tracker==null or position not in lab.lane.tracker.sequence)
 var mod:String=lab.frame_mods.get(lab.roll_index,"") if lab.state in ["rolling","result","scoring","frame_done"] else lab.run.card_mod(lab.armed_ball)
 var host:String=lab.lane.launch.get("ball_id","ball.house") if lab.state in ["rolling","result","scoring","frame_done"] else lab.armed_ball_id()
 dress(lab.lane.ball,mod,host)
 dress(lab.lane.aim_ball,mod,host)
static func dress(body,mod:String,host:String) -> void:
 if not is_instance_valid(body):return
 var current=body.get_node_or_null("ModificationOverlay")
 if current!=null and current.item_id==mod and current.host_id==host:return
 if current!=null:body.remove_child(current);current.queue_free()
 if not Assets.has_art(mod,"icon"):return
 var resource=Assets.slot(mod,"in_play")
 var overlay=resource.instantiate() if resource is PackedScene else Overlay.new()
 # PERF-9 (the owner's log, 2026-12-09: 4,444 draws with Ballast on the ball): the
 # overlay names itself in _ready, which waits for the tree. The aim ball is out of
 # the tree while the ball rolls, so the lookup above missed the overlay it had just
 # added and added another every frame (39 on one desktop roll). Named first, it is found.
 overlay.name="ModificationOverlay"
 overlay.item_id=mod;overlay.host_id=host;body.add_child(overlay)
static func _badge(parent:Control,id:String,extent:int) -> void:
 var node:=parent.get_node_or_null("ModificationBadge") as TextureRect
 if not Assets.has_art(id,"icon"):
  if node!=null:node.hide()
  return
 if node==null:
  node=TextureRect.new();node.name="ModificationBadge";node.mouse_filter=Control.MOUSE_FILTER_IGNORE
  node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;parent.add_child(node)
 # PERF-8 (called every frame for each card in hand): the art is set when the badge's
 # modification changes. Set every frame, it put the full-size art back over Low
 # texture detail's copy and, once that art had been let go, loaded its sheet again.
 if node.get_meta("item_id","")!=id or node.texture==null:
  node.texture=Assets.slot(id,"icon") as Texture2D;node.set_meta("item_id",id)
 node.show()
 node.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 node.offset_left=-extent-4;node.offset_right=-4;node.offset_top=4;node.offset_bottom=extent+4
