class_name Actor
extends Node3D
## 3D 공간에 세운 2D 캐릭터. 법선 맵(_n.png) 덕분에 조명을 받으면 볼록해 보이고, 모양대로 그림자가 진다.

const METERS_PER_PIXEL := 1.0 / 192.0
const SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, alpha_to_coverage;
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float fade = 1.0;
void fragment() {
	vec4 c = texture(picture, UV);
	float grain = fract(sin(dot(floor(UV * 90.0), vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = mix(c.rgb, tint.rgb, flash);
	EMISSION = mix(c.rgb * 0.12, tint.rgb * 0.9, flash);
	ALPHA = grain < fade ? c.a : 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(picture, 0));
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = 0.6;
	SPECULAR = 0.25;
}
"
static var _shader: Shader

var pixel_height := 0.0  # 화면 설계 크기(1920x1080) 기준 키
var material := ShaderMaterial.new()
var body := Node3D.new()
var contact: MeshInstance3D


func _init(art: String) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var picture: Texture2D = load("res://assets/actors/%s.png" % art)
	material.shader = _shader
	material.set_shader_parameter("picture", picture)
	material.set_shader_parameter("bumps", load("res://assets/actors/%s_n.png" % art))
	pixel_height = picture.get_height() / 2.0
	var quad := QuadMesh.new()
	quad.size = picture.get_size() / 2.0 * METERS_PER_PIXEL
	quad.center_offset = Vector3(0, quad.size.y / 2.0 - 0.05, 0)
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.material_override = material
	body.add_child(mesh)
	add_child(body)
	# 발밑에 옅은 그림자를 깔아 바닥에 붙어 보이게 한다.
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(0.06, 0.09, 0.14, 0.6))
	soft.gradient.set_color(1, Color(0.06, 0.09, 0.14, 0.0))
	var stain := StandardMaterial3D.new()
	stain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stain.albedo_texture = soft
	var plane := PlaneMesh.new()
	plane.size = Vector2(quad.size.x * 0.95, 0.75)
	contact = MeshInstance3D.new()
	contact.mesh = plane
	contact.material_override = stain
	contact.position.y = 0.012
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)


func set_fade(amount: float) -> void:
	material.set_shader_parameter("fade", amount)
	contact.transparency = 1.0 - amount
