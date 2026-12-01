extends Node3D
## E22-L03 (from Neon's): Salvage's painted room (E22-L03-ART) and its sign.
## Cosmetic background and native lettering only. Attach at the lane world origin.
## No collision, simulation, save, score or League state; see manifest/handoff.
const LeagueSign=preload("res://assets/leagues/league_sign.gd")
@export var asset_id: String
@export var backdrop: AtlasTexture
@export var signage: Resource
func _ready() -> void:
 set_meta("asset_id",asset_id)
 var shader:=Shader.new()
 shader.code="shader_type spatial; render_mode unshaded; uniform sampler2D art:source_color,filter_nearest; uniform vec4 region; void fragment(){ALBEDO=texture(art,region.xy+UV*region.zw).rgb;}"
 var material:=ShaderMaterial.new();material.shader=shader
 material.set_shader_parameter("art",backdrop.atlas)
 var extent:=Vector2(backdrop.atlas.get_size())
 material.set_shader_parameter("region",Vector4(backdrop.region.position.x/extent.x,backdrop.region.position.y/extent.y,backdrop.region.size.x/extent.x,backdrop.region.size.y/extent.y))
 var wall:=MeshInstance3D.new();wall.name="SalvageBackdrop";var quad:=QuadMesh.new();quad.size=Vector2(9,6)
 wall.mesh=quad;wall.material_override=material;wall.position=Vector3(0,3,-21);add_child(wall)
 # UI-54: the Division sign in the League's own style (assets/leagues/league_sign.gd).
 LeagueSign.build(self,"salvage",signage,"LeagueTitle")
