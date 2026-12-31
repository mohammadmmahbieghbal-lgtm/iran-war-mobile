extends Node3D

const SECTORS := [
	Vector3(-55, 1, 42), Vector3(0, 1, 48), Vector3(55, 1, 42),
	Vector3(-55, 1, -5), Vector3(55, 1, -5)
]
const SECTOR_NAMES := ["SECTOR A", "SECTOR B", "SECTOR C", "SECTOR D", "SECTOR E"]

var vehicle: Node3D
var camera: Camera3D
var driving := false
var operating := false
var speed := 0.0
var throttle := 0.0
var steering := 0.0
var selected_sector := 0
var ui: CanvasLayer
var status_label: Label
var _surface_detail: Texture2D
var camera_shake := 0.0
var camera_time := 0.0
var selection_menu: PanelContainer
var vehicle_choice: OptionButton
var payload_choice: OptionButton
var drive_controls: HBoxContainer
var operator_panel: PanelContainer
var tactical_map_panel: PanelContainer
var tactical_map_status: Label

func _ready() -> void:
	_build_world()
	_build_vehicle()
	_build_camera()
	_build_ui()
	_set_status("LAUNCHER SYSTEM")
	_update_seat_ui()

func _process(delta: float) -> void:
	if driving:
		speed = move_toward(speed, throttle * 11.0, 7.0 * delta)
		vehicle.rotate_y(-steering * 1.15 * delta * clamp(abs(speed) / 3.0, 0.0, 1.0))
		vehicle.global_position += -vehicle.global_basis.z * speed * delta
	else:
		speed = move_toward(speed, 0.0, 12.0 * delta)
	if is_instance_valid(camera) and is_instance_valid(vehicle):
		camera_time += delta
		var vehicle_transform := vehicle.global_transform
		var offset := Vector3(0, 1.72, -3.05) if driving else (Vector3(0, 5.2, 7.5) if operating else Vector3(0, 7.2, 12.5))
		var desired := vehicle_transform * offset
		var sway := Vector3(sin(camera_time * 1.7) * 0.035, sin(camera_time * 2.4) * 0.025, 0.0) * clampf(absf(speed) / 8.0, 0.0, 1.0)
		var shake := Vector3.ZERO
		if camera_shake > 0.001:
			shake = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * camera_shake
			camera_shake = move_toward(camera_shake, 0.0, delta * 1.8)
		camera.global_position = camera.global_position.lerp(desired + sway + shake, delta * (8.0 if driving else 4.5))
		var look_target := vehicle_transform * (Vector3(0, 1.72, -22.0) if driving else Vector3(0, 1.5, -5.0 if operating else -3.0))
		camera.look_at(look_target + Vector3(0, sin(camera_time * 0.8) * 0.035, 0))
		var target_fov := (76.0 if driving else 62.0) + clampf(absf(speed) * 0.45, 0.0, 6.0)
		camera.fov = lerpf(camera.fov, target_fov, delta * 2.5)
	if driving:
		_set_status("DRIVER  |  %d KM/H" % roundi(abs(speed) * 3.6))

func _build_world() -> void:
	_build_procedural_terrain()
	_build_desert_props()
	_build_hangar()
	_build_world_details()
	_build_tree_scatter()
	_build_environment_details()
	_build_water_surface()
	_build_cloud_layer()
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(180, 1, 180)
	floor_shape.shape = box
	floor_shape.position.y = -0.55
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	for i in range(8):
		var p := Vector3(float(i % 4) * 38.0 - 57.0, 4.0, float(i / 4) * 72.0 - 36.0)
		_add_box("Building_%d" % i, p, Vector3(12, 8, 14), Color(0.48, 0.46, 0.39))
		_add_box("Roof_%d" % i, p + Vector3(0, 4.15, 0), Vector3(12.5, 0.3, 14.5), Color(0.34, 0.32, 0.27))
	for side in [-1.0, 1.0]:
		_add_box("Boundary_Z", Vector3(0, 5, side * 90), Vector3(180, 10, 2), Color(0.43, 0.39, 0.31))
		_add_box("Boundary_X", Vector3(side * 90, 5, 0), Vector3(2, 10, 180), Color(0.24, 0.28, 0.27))
	_add_box("Spawn_Pad", Vector3(0, 0.05,  -62), Vector3(24, 0.15, 18), Color(0.36, 0.34, 0.28))
	var sun := DirectionalLight3D.new()
	sun.name = "LateAfternoonSun"
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := PhysicalSkyMaterial.new()
	sky_material.energy_multiplier = 0.85
	sky_material.ground_color = Color(0.24, 0.25, 0.22)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.75
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_strength = 0.65
	env.glow_bloom = 0.08
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.84)
	env.fog_density = 0.0008
	env.fog_sky_affect = 0.8
	world.environment = env
	add_child(world)


func _build_world_details() -> void:
	var glass := Color(0.10, 0.17, 0.18)
	var trim := Color(0.27, 0.29, 0.27)
	var door := Color(0.22, 0.25, 0.23)
	for i in range(8):
		var p := Vector3(float(i % 4) * 38.0 - 57.0, 4.0, float(i / 4) * 72.0 - 36.0)
		for side in [-1.0, 1.0]:
			_add_box("Facade_Window", p + Vector3(side * 6.08, 1.0, -2.8), Vector3(0.08, 1.7, 2.5), glass)
			_add_box("Window_Frame", p + Vector3(side * 6.14, 1.0, -2.8), Vector3(0.06, 1.9, 2.7), trim)
		_add_box("Building_Entrance", p + Vector3(0, -1.45, -7.08), Vector3(2.4, 3.0, 0.12), door)
		_add_box("Roof_Edge", p + Vector3(0, 4.35, 0), Vector3(12.8, 0.16, 14.8), trim)
	for side in [-1.0, 1.0]:
		for z in range(-72, 73, 18):
			_add_box("Perimeter_Marker", Vector3(side * 84.0, 0.8, float(z)), Vector3(0.45, 1.6, 0.45), Color(0.72, 0.53, 0.25))
	for z in range(-48, 25, 24):
		_add_box("Apron_Light", Vector3(-17.0, 1.8, float(z)), Vector3(0.18, 3.6, 0.18), trim)
		_add_box("Apron_Light", Vector3(17.0, 1.8, float(z)), Vector3(0.18, 3.6, 0.18), trim)
		_add_box("Apron_Lamp", Vector3(-17.0, 3.65, float(z)), Vector3(0.65, 0.18, 0.65), Color(0.82, 0.76, 0.57))
		_add_box("Apron_Lamp", Vector3(17.0, 3.65, float(z)), Vector3(0.65, 0.18, 0.65), Color(0.82, 0.76, 0.57))

func _build_procedural_terrain() -> void:
	var broad := FastNoiseLite.new()
	broad.seed = 731
	broad.frequency = 0.018
	broad.fractal_octaves = 4
	var detail := FastNoiseLite.new()
	detail.seed = 1947
	detail.frequency = 0.055
	detail.fractal_octaves = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 72
	var extent := 90.0
	for z in range(steps):
		for x in range(steps):
			var x0 := -extent + float(x) * (extent * 2.0 / steps)
			var x1 := -extent + float(x + 1) * (extent * 2.0 / steps)
			var z0 := -extent + float(z) * (extent * 2.0 / steps)
			var z1 := -extent + float(z + 1) * (extent * 2.0 / steps)
			var p0 := Vector3(x0, _terrain_height(x0, z0, broad, detail), z0)
			var p1 := Vector3(x1, _terrain_height(x1, z0, broad, detail), z0)
			var p2 := Vector3(x0, _terrain_height(x0, z1, broad, detail), z1)
			var p3 := Vector3(x1, _terrain_height(x1, z1, broad, detail), z1)
			for point in [p0, p2, p1, p1, p2, p3]:
				var slope := 1.0 - Vector3.UP.dot(_terrain_normal(point.x, point.z, broad, detail))
				var sand_variation := clampf((broad.get_noise_2d(point.x * 0.7, point.z * 0.7) + 1.0) * 0.5, 0.0, 1.0)
				var ground_color := Color(0.57, 0.48, 0.34).lerp(Color(0.72, 0.61, 0.43), sand_variation * 0.55)
				if slope > 0.22:
					ground_color = ground_color.lerp(Color(0.48, 0.41, 0.32), clampf(slope * 1.8, 0.0, 0.65))
				st.set_color(ground_color)
				st.add_vertex(point)
	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = st.commit()
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.roughness = 1.0
	terrain.material_override = terrain_mat
	add_child(terrain)

func _terrain_height(x: float, z: float, broad: FastNoiseLite, detail: FastNoiseLite) -> float:
	var broad_dune := broad.get_noise_2d(x, z) * 1.1
	var fine_sand := detail.get_noise_2d(x, z) * 0.22
	return broad_dune + fine_sand

func _smooth_range(edge0: float, edge1: float, value: float) -> float:
	var t := clampf((value - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _terrain_normal(x: float, z: float, broad: FastNoiseLite, detail: FastNoiseLite) -> Vector3:
	var e := 0.8
	var dx := _terrain_height(x + e, z, broad, detail) - _terrain_height(x - e, z, broad, detail)
	var dz := _terrain_height(x, z + e, broad, detail) - _terrain_height(x, z - e, broad, detail)
	return Vector3(-dx, e * 2.0, -dz).normalized()

 
func _build_desert_props() -> void:
	var concrete := Color(0.42, 0.43, 0.41)
	_add_box("Launcher_Test_Apron", Vector3(0, 0.04, -58), Vector3(34, 0.18, 28), concrete)
	_add_box("Service_Road", Vector3(0, 0.025, -18), Vector3(9, 0.05, 78), Color(0.28, 0.28, 0.25))
	for z in range(-48, 20, 14):
		_add_box("Road_Dash", Vector3(0, 0.06, float(z)), Vector3(0.18, 0.025, 5.0), Color(0.78, 0.72, 0.57))
	var rng := RandomNumberGenerator.new()
	rng.seed = 45021
	for i in range(38):
		var x := rng.randf_range(-82.0, 82.0)
		var z := rng.randf_range(-82.0, 82.0)
		if absf(x) < 23.0 and z < -43.0:
			continue
		var size := rng.randf_range(1.2, 4.2)
		var rock_color := Color(0.43, 0.37, 0.29).lerp(Color(0.61, 0.51, 0.38), rng.randf())
		_add_box("Desert_Rock", Vector3(x, size * 0.34, z), Vector3(size * 1.8, size * 0.75, size * 1.35), rock_color)
	for i in range(4):
		var x := -30.0 + float(i) * 20.0
		_add_box("Service_Hangar", Vector3(x, 3.0, 32.0), Vector3(13, 6, 10), Color(0.48, 0.48, 0.44))
		_add_box("Hangar_Door", Vector3(x, 2.0, 26.85), Vector3(7, 4, 0.12), Color(0.19, 0.22, 0.22))

func _build_tree_scatter() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 2026
	noise.frequency = 0.035
	var broad := _tree_broad_noise()
	var detail := _tree_detail_noise()
	var tree := CylinderMesh.new()
	tree.bottom_radius = 1.05
	tree.top_radius = 0.08
	tree.height = 4.8
	var tree_mat := StandardMaterial3D.new()
	tree_mat.albedo_color = Color(0.16, 0.23, 0.16)
	tree_mat.roughness = 1.0
	tree.material = tree_mat
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 1.0
	canopy_mesh.height = 2.0
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = Color(0.12, 0.22, 0.13)
	canopy_mat.roughness = 1.0
	canopy_mesh.material = canopy_mat
	var canopy_multi := MultiMesh.new()
	canopy_multi.transform_format = MultiMesh.TRANSFORM_3D
	canopy_multi.use_colors = true
	canopy_multi.mesh = canopy_mesh
	var canopy_transforms: Array[Transform3D] = []
	var canopy_colors: Array[Color] = []
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = tree
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 88421
	for i in range(520):
		var x := rng.randf_range(-84.0, 84.0)
		var z := rng.randf_range(-84.0, 84.0)
		var distance := Vector2(x, z).length()
		if distance < 51.0 or distance > 87.0:
			continue
		if absf(x) < 17.0 and z < -48.0:
			continue
		if noise.get_noise_2d(x, z) < -0.25:
			continue
		var h := _terrain_height(x, z, broad, detail)
		var scale := rng.randf_range(0.65, 1.35)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale, scale, scale))
		transforms.append(Transform3D(basis, Vector3(x, h + 2.2 * scale, z)))
		colors.append(Color(0.75 + rng.randf() * 0.3, 0.82 + rng.randf() * 0.2, 0.72 + rng.randf() * 0.25))
		var crown_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(1.65 * scale, 1.9 * scale, 1.65 * scale))
		canopy_transforms.append(Transform3D(crown_basis, Vector3(x, h + 4.1 * scale, z)))
		canopy_colors.append(Color(0.72 + rng.randf() * 0.35, 0.78 + rng.randf() * 0.3, 0.68 + rng.randf() * 0.3))
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
		multi.set_instance_color(i, colors[i])
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = multi
	add_child(trees)
	canopy_multi.instance_count = canopy_transforms.size()
	for i in range(canopy_transforms.size()):
		canopy_multi.set_instance_transform(i, canopy_transforms[i])
		canopy_multi.set_instance_color(i, canopy_colors[i])
	var canopy_instances := MultiMeshInstance3D.new()
	canopy_instances.multimesh = canopy_multi
	add_child(canopy_instances)

func _build_environment_details() -> void:
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.12, 0.14, 0.14)
	road_mat.roughness = 0.96
	_add_box("Main_Road", Vector3(0, 0.025, -15), Vector3(8.5, 0.05, 94), road_mat.albedo_color)
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.78, 0.72, 0.52)
	line_mat.roughness = 0.9
	for z in range(-58, 30, 12):
		_add_box("Road_Marking", Vector3(0, 0.06, float(z)), Vector3(0.16, 0.025, 4.5), line_mat.albedo_color)
	var window_mat := StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.12, 0.19, 0.21)
	window_mat.metallic = 0.18
	window_mat.roughness = 0.28
	for i in range(8):
		var p := Vector3(float(i % 4) * 38.0 - 57.0, 4.0, float(i / 4) * 72.0 - 36.0)
		for side in [-1.0, 1.0]:
			_add_box("Building_Window", p + Vector3(side * 6.06, 0.8, 0), Vector3(0.08, 1.5, 2.4), window_mat.albedo_color)
			_add_box("Building_Window", p + Vector3(side * 6.06, -1.1, 0), Vector3(0.08, 1.3, 2.4), window_mat.albedo_color)
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 1.5
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.28, 0.29, 0.27)
	rock_mat.roughness = 1.0
	rock_mesh.material = rock_mat
	var rock_multi := MultiMesh.new()
	rock_multi.transform_format = MultiMesh.TRANSFORM_3D
	rock_multi.mesh = rock_mesh
	var rock_transforms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7319
	var broad := _tree_broad_noise()
	var detail := _tree_detail_noise()
	for i in range(150):
		var x := rng.randf_range(-83.0, 83.0)
		var z := rng.randf_range(-83.0, 83.0)
		if Vector2(x, z).length() < 48.0:
			continue
		var scale := rng.randf_range(0.35, 1.25)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale * 1.4, scale, scale))
		rock_transforms.append(Transform3D(basis, Vector3(x, _terrain_height(x, z, broad, detail) + scale * 0.45, z)))
	rock_multi.instance_count = rock_transforms.size()
	for i in range(rock_transforms.size()):
		rock_multi.set_instance_transform(i, rock_transforms[i])
	var rocks := MultiMeshInstance3D.new()
	rocks.multimesh = rock_multi
	add_child(rocks)

func _tree_broad_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 731
	n.frequency = 0.018
	n.fractal_octaves = 4
	return n

func _tree_detail_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 1947
	n.frequency = 0.055
	n.fractal_octaves = 3
	return n

func _build_water_surface() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(34.0, 25.0)
	plane.subdivide_width = 32
	plane.subdivide_depth = 24
	water.mesh = plane
	water.position = Vector3(-24.0, 0.16, 20.0)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform vec4 deep_color : source_color = vec4(0.025, 0.13, 0.17, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.12, 0.34, 0.37, 1.0);
uniform float wave_height = 0.11;
uniform float wave_speed = 0.7;
void vertex() {
	float wave_a = sin(VERTEX.x * 0.42 + TIME * wave_speed);
	float wave_b = cos(VERTEX.z * 0.58 - TIME * wave_speed * 0.8);
	VERTEX.y += (wave_a + wave_b) * wave_height * 0.5;
}
void fragment() {
	float ripple = sin(UV.x * 95.0 + TIME * 1.3) * cos(UV.y * 78.0 - TIME);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, 0.35 + ripple * 0.06 + fresnel * 0.3);
	METALLIC = 0.28;
	ROUGHNESS = 0.19 + abs(ripple) * 0.08;
	SPECULAR = 0.8;
	ALPHA = 0.88;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	water.material_override = material
	add_child(water)

func _build_cloud_layer() -> void:
	var cloud_noise := FastNoiseLite.new()
	cloud_noise.seed = 99173
	cloud_noise.frequency = 0.018
	cloud_noise.fractal_octaves = 4
	var cloud_image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var n := cloud_noise.get_noise_2d(float(x), float(y))
			var density := clampf((n - 0.02) * 2.2, 0.0, 1.0)
			cloud_image.set_pixel(x, y, Color(1.0, 1.0, 1.0, density))
	var cloud_texture := ImageTexture.create_from_image(cloud_image)
	var cloud_material := ShaderMaterial.new()
	cloud_material.shader = Shader.new()
	cloud_material.shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform sampler2D cloud_noise : source_color, repeat_enable, filter_linear;
uniform vec4 cloud_tint : source_color = vec4(0.83, 0.87, 0.90, 1.0);
uniform float cloud_opacity = 0.62;
uniform float cloud_scale = 2.8;
uniform float wind_speed = 0.006;
void fragment() {
	vec2 uv = UV * cloud_scale + vec2(TIME * wind_speed, TIME * wind_speed * 0.31);
	float n = texture(cloud_noise, uv).r;
	float detail = texture(cloud_noise, uv * 2.3 + vec2(0.17, 0.41)).r;
	float d = smoothstep(0.38, 0.72, n * 0.78 + detail * 0.22);
	ALBEDO = cloud_tint.rgb;
	ALPHA = d * cloud_opacity;
}
"""
	cloud_material.set_shader_parameter("cloud_noise", cloud_texture)
	var cloud_mesh := PlaneMesh.new()
	cloud_mesh.size = Vector2(260.0, 260.0)
	var clouds := MeshInstance3D.new()
	clouds.name = "ProceduralCloudDeck"
	clouds.mesh = cloud_mesh
	clouds.material_override = cloud_material
	clouds.position = Vector3(0, 38, 0)
	clouds.rotation_degrees.x = -90.0
	add_child(clouds)

func _build_vehicle() -> void:
	vehicle = Node3D.new()
	vehicle.name = "LauncherTransport"
	vehicle.position = Vector3(0, 0.8, -62)
	add_child(vehicle)
	var olive := Color(0.27, 0.32, 0.25)
	var dark_olive := Color(0.16, 0.21, 0.17)
	var rubber := Color(0.055, 0.065, 0.06)
	_add_vehicle_box("Armored_Chassis", Vector3(0, 0.15, 0), Vector3(5.1, 1.15, 8.8), dark_olive)
	_add_vehicle_box("Front_Bumper", Vector3(0, -0.05, -4.55), Vector3(5.35, 0.42, 0.38), rubber)
	_add_vehicle_box("Front_Grille", Vector3(0, 0.55, -4.47), Vector3(1.65, 0.72, 0.12), rubber)
	_add_vehicle_box("Cabin_Lower", Vector3(0, 1.0, -2.55), Vector3(3.65, 1.25, 2.7), olive)
	_add_vehicle_box("Cabin_Roof", Vector3(0, 2.05, -2.55), Vector3(3.8, 0.22, 2.85), dark_olive)
	_add_vehicle_box("Front_Windshield", Vector3(0, 1.67, -3.92), Vector3(3.18, 0.88, 0.08), Color(0.10, 0.17, 0.19))
	_add_vehicle_box("Dashboard", Vector3(0, 1.12, -3.42), Vector3(3.1, 0.28, 0.72), dark_olive)
	_add_vehicle_box("Instrument_Panel", Vector3(0, 1.31, -3.48), Vector3(1.25, 0.12, 0.18), Color(0.055, 0.075, 0.07))
	for side in [-1.0, 1.0]:
		_add_vehicle_box("Cabin_Window", Vector3(side * 1.84, 1.65, -2.75), Vector3(0.07, 0.72, 1.05), Color(0.12, 0.19, 0.2))
		_add_vehicle_box("Side_Armor", Vector3(side * 2.48, 0.45, 0.1), Vector3(0.18, 0.65, 5.5), olive)
	for i in range(6):
		var wheel := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.67
		cylinder.bottom_radius = 0.67
		cylinder.height = 0.48
		wheel.mesh = cylinder
		wheel.material_override = _mat(rubber)
		wheel.position = Vector3(-2.58 if i % 2 == 0 else 2.58, -0.32, -3.15 + float(i / 2) * 1.55)
		wheel.rotation_degrees.z = 90
		vehicle.add_child(wheel)
		var hub := MeshInstance3D.new()
		var hub_mesh := CylinderMesh.new()
		hub_mesh.top_radius = 0.25
		hub_mesh.bottom_radius = 0.25
		hub_mesh.height = 0.5
		hub.mesh = hub_mesh
		hub.material_override = _mat(Color(0.35, 0.37, 0.32))
		hub.position = wheel.position
		hub.rotation_degrees.z = 90
		vehicle.add_child(hub)
	_add_vehicle_box("Launcher_Base", Vector3(0, 1.35, 1.8), Vector3(3.35, 0.65, 4.6), dark_olive)
	_add_vehicle_box("Launcher_Shield", Vector3(0, 2.05, 1.8), Vector3(3.0, 0.35, 3.9), olive)
	for row in range(2):
		for col in range(3):
			var tube := MeshInstance3D.new()
			var tube_mesh := CylinderMesh.new()
			tube_mesh.top_radius = 0.43
			tube_mesh.bottom_radius = 0.43
			tube_mesh.height = 3.0
			tube.mesh = tube_mesh
			tube.material_override = _mat(Color(0.12, 0.15, 0.13))
			tube.position = Vector3(-0.92 + float(col) * 0.92, 2.55 + float(row) * 0.9, 1.65 + float(row) * 0.12)
			tube.rotation_degrees.x = 90
			vehicle.add_child(tube)
	_add_vehicle_box("Rear_Lights", Vector3(0, 0.62, 4.48), Vector3(2.4, 0.25, 0.12), Color(0.55, 0.12, 0.08))
	_build_vehicle_visual_upgrade()

func _build_vehicle_visual_upgrade() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055, 0.12, 0.15, 0.82)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.28
	glass.roughness = 0.18
	glass.clearcoat_enabled = true
	glass.clearcoat = 0.8
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.19, 0.23, 0.19)
	metal.metallic = 0.62
	metal.roughness = 0.38
	var rubber := _mat(Color(0.035, 0.042, 0.04))
	for side in [-1.0, 1.0]:
		_add_vehicle_box("Armored_Side_Sill", Vector3(side * 2.52, -0.02, 0.0), Vector3(0.22, 0.38, 6.6), Color(0.12, 0.16, 0.13))
		_add_vehicle_box("Cabin_Side_Glass", Vector3(side * 1.89, 1.68, -2.72), Vector3(0.035, 0.58, 0.88), Color(0.055, 0.12, 0.15))
		_add_vehicle_box("Mirror_Arm", Vector3(side * 2.12, 1.48, -3.25), Vector3(0.42, 0.08, 0.08), Color(0.10, 0.12, 0.10))
		_add_vehicle_box("Side_Mirror", Vector3(side * 2.32, 1.52, -3.25), Vector3(0.16, 0.28, 0.24), Color(0.08, 0.11, 0.11))
		_add_vehicle_box("Wheel_Arch_Front", Vector3(side * 2.58, 0.02, -3.12), Vector3(0.18, 1.55, 1.75), Color(0.13, 0.17, 0.14))
		_add_vehicle_box("Wheel_Arch_Middle", Vector3(side * 2.58, 0.02, 0.0), Vector3(0.18, 1.55, 1.75), Color(0.13, 0.17, 0.14))
		_add_vehicle_box("Wheel_Arch_Rear", Vector3(side * 2.58, 0.02, 3.12), Vector3(0.18, 1.55, 1.75), Color(0.13, 0.17, 0.14))
	_add_vehicle_box("Front_Headlight_Left", Vector3(-1.78, 0.62, -4.48), Vector3(0.52, 0.34, 0.12), Color(0.88, 0.78, 0.52))
	_add_vehicle_box("Front_Headlight_Right", Vector3(1.78, 0.62, -4.48), Vector3(0.52, 0.34, 0.12), Color(0.88, 0.78, 0.52))
	_add_vehicle_box("Front_Grille_Trim", Vector3(0, 0.58, -4.56), Vector3(1.9, 0.08, 0.08), Color(0.32, 0.36, 0.31))
	_add_vehicle_box("Roof_Equipment", Vector3(0, 2.22, -2.55), Vector3(1.15, 0.12, 0.42), Color(0.10, 0.14, 0.12))
	_add_vehicle_box("Rear_Storage_Left", Vector3(-1.72, 1.15, 4.32), Vector3(0.78, 0.92, 0.42), Color(0.18, 0.22, 0.18))
	_add_vehicle_box("Rear_Storage_Right", Vector3(1.72, 1.15, 4.32), Vector3(0.78, 0.92, 0.42), Color(0.18, 0.22, 0.18))
	_add_vehicle_box("Front_Bumper_Guard", Vector3(0, 0.28, -4.78), Vector3(2.7, 0.12, 0.12), Color(0.24, 0.28, 0.24))
	_add_vehicle_box("Cabin_Door_Handle_Left", Vector3(-1.91, 1.02, -2.15), Vector3(0.06, 0.08, 0.32), Color(0.62, 0.62, 0.53))
	_add_vehicle_box("Cabin_Door_Handle_Right", Vector3(1.91, 1.02, -2.15), Vector3(0.06, 0.08, 0.32), Color(0.62, 0.62, 0.53))

func _build_hangar() -> void:
	var hangar_center := Vector3(0, 0, -78)
	var wall := Color(0.43, 0.45, 0.41)
	var trim := Color(0.20, 0.25, 0.23)
	_add_box("Hangar_Left_Wall", hangar_center + Vector3(-15, 5, 0), Vector3(0.8, 10, 30), wall)
	_add_box("Hangar_Right_Wall", hangar_center + Vector3(15, 5, 0), Vector3(0.8, 10, 30), wall)
	_add_box("Hangar_Back_Wall", hangar_center + Vector3(0, 5, 15), Vector3(30, 10, 0.8), wall)
	_add_box("Hangar_Roof", hangar_center + Vector3(0, 10, 0), Vector3(31, 0.7, 31), trim)
	_add_box("Hangar_Floor", hangar_center + Vector3(0, 0.08, 0), Vector3(29, 0.16, 29), Color(0.31, 0.33, 0.31))
	for side in [-1.0, 1.0]:
		_add_box("Hangar_Beam", hangar_center + Vector3(side * 13.8, 5, -10), Vector3(0.6, 10, 0.6), trim)
	_add_box("Hangar_Sign", hangar_center + Vector3(0, 8.2, -14.45), Vector3(9, 1.2, 0.25), Color(0.12, 0.19, 0.17))

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 62
	camera.position = Vector3(0, 7.2, -49.5)
	add_child(camera)
	camera.look_at(vehicle.global_position)

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var cinematic_overlay := ColorRect.new()
	cinematic_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cinematic_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette := Shader.new()
	vignette.code = """
shader_type canvas_item;
void fragment() {
	vec2 centered = UV - vec2(0.5);
	float edge = smoothstep(0.28, 0.78, length(centered));
	float vignette = 1.0 - edge * 0.24;
	COLOR = vec4(vec3(0.0), 1.0 - vignette);
}
"""
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = vignette
	cinematic_overlay.material = vignette_material
	ui.add_child(cinematic_overlay)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -322
	panel.offset_top = 18
	panel.offset_right = -18
	panel.offset_bottom = 270
	panel.add_theme_stylebox_override("panel", _hud_panel_style())
	ui.add_child(panel)
	var layout := VBoxContainer.new()
	panel.add_child(layout)
	status_label = Label.new()
	status_label.text = "LAUNCHER SYSTEM"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 19)
	status_label.add_theme_color_override("font_color", Color(0.72, 0.94, 0.83))
	status_label.custom_minimum_size.y = 48
	layout.add_child(status_label)
	_add_button(layout, "DRIVER SEAT", _enter_driver)
	_add_button(layout, "OPERATOR SEAT", _enter_operator)
	_add_button(layout, "EXIT SEAT", _exit_seat)
	drive_controls = HBoxContainer.new()
	drive_controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	drive_controls.offset_left = 18
	drive_controls.offset_top = -142
	drive_controls.offset_right = 470
	drive_controls.offset_bottom = -18
	drive_controls.add_theme_constant_override("separation", 10)
	ui.add_child(drive_controls)
	_add_button(drive_controls, "REV", func(): _set_drive(-1, 0))
	_add_button(drive_controls, "FWD", func(): _set_drive(1, 0))
	_add_button(drive_controls, "LEFT", func(): _set_drive(0, -1))
	_add_button(drive_controls, "RIGHT", func(): _set_drive(0, 1))
	_add_button(drive_controls, "STOP", func(): _set_drive(0, 0))
	operator_panel = PanelContainer.new()
	operator_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	operator_panel.offset_left = -322
	operator_panel.offset_top = 18
	operator_panel.offset_right = -18
	operator_panel.offset_bottom = 520
	operator_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	ui.add_child(operator_panel)
	var operator_layout := VBoxContainer.new()
	operator_panel.add_child(operator_layout)
	var operator_title := Label.new()
	operator_title.text = "OPERATOR CONSOLE"
	operator_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	operator_title.add_theme_font_size_override("font_size", 20)
	operator_title.add_theme_color_override("font_color", Color(0.78, 0.96, 0.84))
	operator_layout.add_child(operator_title)
	var target_hint := Label.new()
	target_hint.text = "SELECT MAP SECTOR"
	target_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	operator_layout.add_child(target_hint)
	for i in range(SECTOR_NAMES.size()):
		var index := i
		_add_button(operator_layout, SECTOR_NAMES[i], func(): _select_sector(index))
	_add_button(operator_layout, "OPEN TACTICAL MAP", _toggle_tactical_map)
	_add_button(operator_layout, "CONFIRM ACTION", _launch)
	operator_panel.visible = false
	_build_tactical_map()
	drive_controls.visible = false
	_build_selection_menu()



func _build_tactical_map() -> void:
	tactical_map_panel = PanelContainer.new()
	tactical_map_panel.name = "TacticalMap"
	tactical_map_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tactical_map_panel.offset_left = -350
	tactical_map_panel.offset_top = -275
	tactical_map_panel.offset_right = 350
	tactical_map_panel.offset_bottom = 275
	tactical_map_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	ui.add_child(tactical_map_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	tactical_map_panel.add_child(layout)
	var heading := Label.new()
	heading.text = "TACTICAL OVERVIEW  |  SECTOR GRID"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)
	var map_area := GridContainer.new()
	map_area.columns = 3
	map_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_area.add_theme_constant_override("h_separation", 12)
	map_area.add_theme_constant_override("v_separation", 12)
	layout.add_child(map_area)
	var empty_top := ColorRect.new()
	empty_top.color = Color(0.12, 0.19, 0.16)
	map_area.add_child(empty_top)
	_add_map_sector(map_area, 1)
	var empty_top_right := ColorRect.new()
	empty_top_right.color = Color(0.12, 0.19, 0.16)
	map_area.add_child(empty_top_right)
	_add_map_sector(map_area, 0)
	_add_map_sector(map_area, 3)
	_add_map_sector(map_area, 2)
	var empty_bottom := ColorRect.new()
	empty_bottom.color = Color(0.12, 0.19, 0.16)
	map_area.add_child(empty_bottom)
	_add_map_sector(map_area, 4)
	tactical_map_status = Label.new()
	tactical_map_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tactical_map_status.text = "SELECTED: " + SECTOR_NAMES[selected_sector]
	layout.add_child(tactical_map_status)
	_add_button(layout, "CLOSE MAP", _toggle_tactical_map)
	tactical_map_panel.visible = false

func _add_map_sector(parent: GridContainer, index: int) -> void:
	var button := Button.new()
	button.text = SECTOR_NAMES[index] + "\n" + ("CURRENT TARGET" if index == selected_sector else "SELECT SECTOR")
	button.custom_minimum_size = Vector2(170, 105)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", _hud_button_style(Color(0.18, 0.29, 0.23, 1.0)))
	button.pressed.connect(func(): _select_sector(index))
	parent.add_child(button)

func _toggle_tactical_map() -> void:
	if is_instance_valid(tactical_map_panel):
		tactical_map_panel.visible = not tactical_map_panel.visible
		if tactical_map_panel.visible:
			_update_tactical_map()
			_set_status("TACTICAL MAP")

func _update_tactical_map() -> void:
	if is_instance_valid(tactical_map_status):
		tactical_map_status.text = "SELECTED: " + SECTOR_NAMES[selected_sector]

func _build_selection_menu() -> void:
	selection_menu = PanelContainer.new()
	selection_menu.name = "VehicleSelectionMenu"
	selection_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	selection_menu.offset_left = -325
	selection_menu.offset_top = -210
	selection_menu.offset_right = 325
	selection_menu.offset_bottom = 210
	selection_menu.add_theme_stylebox_override("panel", _hud_panel_style())
	ui.add_child(selection_menu)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	selection_menu.add_child(content)
	var title := Label.new()
	title.text = "MOBILE LAUNCHER DEPOT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.78, 0.96, 0.84))
	content.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "SELECT VEHICLE AND LOADOUT"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	content.add_child(subtitle)
	var vehicle_label := Label.new()
	vehicle_label.text = "VEHICLE"
	content.add_child(vehicle_label)
	vehicle_choice = OptionButton.new()
	vehicle_choice.add_item("6x6 ARMORED LAUNCHER")
	vehicle_choice.add_item("COMMAND SUPPORT TRUCK")
	vehicle_choice.custom_minimum_size.y = 48
	content.add_child(vehicle_choice)
	var payload_label := Label.new()
	payload_label.text = "LOADOUT"
	content.add_child(payload_label)
	payload_choice = OptionButton.new()
	payload_choice.add_item("STANDARD – 6 TUBES")
	payload_choice.add_item("HEAVY – 4 TUBES")
	payload_choice.add_item("RECON – EMPTY RACK")
	payload_choice.custom_minimum_size.y = 48
	content.add_child(payload_choice)
	var deploy := Button.new()
	deploy.text = "DEPLOY TO TEST RANGE"
	deploy.custom_minimum_size.y = 58
	deploy.add_theme_font_size_override("font_size", 19)
	deploy.pressed.connect(_deploy_selected_loadout)
	content.add_child(deploy)

func _deploy_selected_loadout() -> void:
	selection_menu.visible = false
	var vehicle_name := vehicle_choice.get_item_text(vehicle_choice.selected)
	var loadout_name := payload_choice.get_item_text(payload_choice.selected)
	_set_status("READY  |  " + vehicle_name)
	if payload_choice.selected == 1:
		_set_status("READY  |  HEAVY LOADOUT")
	elif payload_choice.selected == 2:
		_set_status("READY  |  RECON CONFIG")

func _add_button(parent: Control, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(88, 56)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(0.88, 0.95, 0.91))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_stylebox_override("normal", _hud_button_style(Color(0.08, 0.15, 0.16, 0.94)))
	button.add_theme_stylebox_override("hover", _hud_button_style(Color(0.12, 0.27, 0.24, 0.98)))
	button.add_theme_stylebox_override("pressed", _hud_button_style(Color(0.20, 0.38, 0.29, 1.0)))
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)

func _hud_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.055, 0.06, 0.91)
	style.border_color = Color(0.24, 0.52, 0.42, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _hud_button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.22, 0.46, 0.39, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 8
	style.content_margin_right = 8
	return style

func _set_status(value: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = value

func _enter_driver() -> void:
	driving = true
	operating = false
	_set_status("DRIVER STATION")
	_update_seat_ui()

func _enter_operator() -> void:
	driving = false
	operating = true
	throttle = 0
	steering = 0
	_set_status("FIRE CONTROL")
	_update_seat_ui()

func _exit_seat() -> void:
	driving = false
	operating = false
	throttle = 0
	steering = 0
	_set_status("LAUNCHER SYSTEM")
	_update_seat_ui()


func _update_seat_ui() -> void:
	if is_instance_valid(drive_controls):
		drive_controls.visible = driving
	if is_instance_valid(operator_panel):
		operator_panel.visible = operating
	if is_instance_valid(tactical_map_panel) and not operating:
		tactical_map_panel.visible = false

func _set_drive(t: float, s: float) -> void:
	if driving:
		throttle = t
		steering = s

func _select_sector(index: int) -> void:
	selected_sector = clampi(index, 0, SECTORS.size() - 1)
	_set_status("TARGET: " + SECTOR_NAMES[selected_sector])
	_update_tactical_map()

func _launch() -> void:
	if not operating:
		_set_status("ENTER OPERATOR SEAT")
		return
	var missile := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.64
	missile.mesh = mesh
	missile.material_override = _mat(Color(0.25, 0.28, 0.24))
	missile.global_position = vehicle.global_position + -vehicle.global_basis.z * 3 + Vector3.UP * 3
	add_child(missile)
	var target_position: Vector3 = SECTORS[selected_sector]
	var target_name: String = SECTOR_NAMES[selected_sector]
	var tween := create_tween()
	tween.tween_property(missile, "global_position", target_position, 2.2)
	tween.tween_callback(func(): _impact(target_position))
	tween.tween_callback(missile.queue_free)
	_set_status("LAUNCHING " + target_name)

func _impact(at: Vector3) -> void:
	camera_shake = 0.42
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.42, 0.12)
	flash.light_energy = 4.5
	flash.omni_range = 13.0
	flash.position = at
	add_child(flash)
	var light_tween := create_tween()
	light_tween.tween_property(flash, "light_energy", 0.0, 0.65)
	light_tween.tween_callback(flash.queue_free)
	_spawn_burst(at, 34, Color(1.0, 0.34, 0.06), Color(0.18, 0.16, 0.14), 7.0, 1.1, Vector3(0, 2.2, 0), 2.8)
	_spawn_burst(at, 48, Color(1.0, 0.88, 0.48), Color(0.8, 0.24, 0.04), 12.0, 0.48, Vector3(0, 1.0, 0), 0.7)
	_spawn_burst(at, 26, Color(0.20, 0.20, 0.19), Color(0.055, 0.06, 0.06), 3.0, 3.2, Vector3(0, 3.0, 0), 4.5)
	_add_impact_ring(at, Color(1.0, 0.48, 0.16), 0.45, 8.0, 0.55)
	_add_impact_ring(at + Vector3(0, 0.08, 0), Color(0.82, 0.72, 0.48), 0.25, 5.2, 0.8)
	var scorch := MeshInstance3D.new()
	var scorch_mesh := CylinderMesh.new()
	scorch_mesh.top_radius = 2.8
	scorch_mesh.bottom_radius = 3.4
	scorch_mesh.height = 0.035
	scorch.mesh = scorch_mesh
	var scorch_material := StandardMaterial3D.new()
	scorch_material.albedo_color = Color(0.12, 0.105, 0.085, 0.82)
	scorch_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	scorch_material.roughness = 1.0
	scorch.material_override = scorch_material
	scorch.position = at + Vector3(0, 0.025, 0)
	add_child(scorch)

func _add_impact_ring(at: Vector3, tint: Color, initial_scale: float, final_scale: float, duration: float) -> void:
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.82
	ring_mesh.outer_radius = 1.0
	ring.mesh = ring_mesh
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.albedo_color = tint
	ring_material.emission_enabled = true
	ring_material.emission = tint
	ring_material.emission_energy_multiplier = 1.4
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_material
	ring.position = at + Vector3(0, 0.12, 0)
	ring.rotation_degrees.x = 90.0
	ring.scale = Vector3.ONE * initial_scale
	add_child(ring)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * final_scale, duration)
	tween.tween_property(ring_material, "albedo_color:a", 0.0, duration)
	tween.tween_callback(ring.queue_free).set_delay(duration)


func _spawn_burst(at: Vector3, amount: int, start_color: Color, end_color: Color, velocity: float, life: float, gravity: Vector3, size: float) -> void:
	var particles := GPUParticles3D.new()
	particles.position = at
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.emitting = true
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0, 1, 0)
	process.spread = 180.0
	process.initial_velocity_min = velocity * 0.55
	process.initial_velocity_max = velocity
	process.gravity = gravity
	process.scale_min = size * 0.45
	process.scale_max = size
	var gradient := Gradient.new()
	gradient.set_color(0, start_color)
	gradient.add_point(0.28, start_color.lerp(end_color, 0.45))
	gradient.set_color(1, end_color)
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	particles.process_material = process
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	var draw_material := StandardMaterial3D.new()
	draw_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw_material.vertex_color_use_as_albedo = true
	draw_material.albedo_color = Color.WHITE
	draw_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sphere.material = draw_material
	particles.draw_pass_1 = sphere
	add_child(particles)
	get_tree().create_timer(life + 0.5).timeout.connect(particles.queue_free)

func _add_box(object_name: String, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(color)
	mesh_instance.position = at
	add_child(mesh_instance)

func _add_vehicle_box(object_name: String, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(color)
	mesh_instance.position = at
	vehicle.add_child(mesh_instance)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.84
	material.metallic = 0.08
	material.detail_enabled = true
	material.detail_albedo = _get_surface_detail()
	material.detail_uv1_scale = Vector3(5.0, 5.0, 1.0)
	material.roughness_texture = _get_surface_detail()
	return material

func _get_surface_detail() -> Texture2D:
	if _surface_detail != null:
		return _surface_detail
	var noise := FastNoiseLite.new()
	noise.seed = 61423
	noise.frequency = 0.09
	noise.fractal_octaves = 4
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var value := clampf(0.72 + noise.get_noise_2d(float(x), float(y)) * 0.25, 0.0, 1.0)
			image.set_pixel(x, y, Color(value, value, value, 1.0))
	_surface_detail = ImageTexture.create_from_image(image)
	return _surface_detail
