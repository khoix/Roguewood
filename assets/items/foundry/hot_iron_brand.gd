extends Node3D
## W20-15 (AV-FO2): Hot Iron on its ball. The iron's mark, a bowling ball with three
## holes, still glowing where it was pressed: one above the grip, in the bowler's view, and
## one behind, between the ball's roll spots, so they stream past as it rolls. Dressing only: a thin shell over the ball, static, with no collider,
## and nothing of the heat it counts (the score's own cue shows that).
var item_id := ""
var host_id := ""
const CODE := """shader_type spatial;
render_mode unshaded;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec3 n = normalize(floor(local / 0.0022) * 0.0022);
	vec3 front = vec3(0.0, 0.731, 0.682);
	vec3 rear = vec3(0.0, -0.866, -0.5);
	vec3 at = dot(n, front) > dot(n, rear) ? front : rear;
	float away = acos(clamp(dot(n, at), -1.0, 1.0));
	if (away > 0.40) discard;
	vec2 face = vec2(n.x, dot(n, vec3(0.0, at.z, -at.y))); // the brand's own right and up
	vec3 color = vec3(1.0, 0.90, 0.48);
	if (away > 0.20) color = vec3(1.0, 0.66, 0.16);
	if (away > 0.28) color = vec3(1.0, 0.38, 0.06);
	if (away > 0.35) color = vec3(0.45, 0.10, 0.05);
	if (length(face - vec2(-0.07, 0.11)) < 0.05 || length(face - vec2(0.07, 0.11)) < 0.05 || length(face) < 0.05) color = vec3(0.50, 0.10, 0.05);
	ALBEDO = color;
}
"""
func _ready() -> void:
	name = "ModificationOverlay"
	var radius: float = preload("res://src/simulation/lane_spec.gd").BALL_RADIUS + 0.0012
	var shell := SphereMesh.new()
	shell.radius = radius
	shell.height = radius * 2.0
	var shader := Shader.new()
	shader.code = CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	var brand := MeshInstance3D.new()
	brand.name = "Brand"
	brand.mesh = shell
	brand.material_override = material
	brand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(brand)
