extends Node3D

const SKY := Color("#101b2b")
const PANEL := Color("#17283a")
const ACCENT := Color("#e0a83b")
const MUTED := Color("#9eb0c2")

var mode := "hangar"
var selected_vehicle := 0
var vehicle_names := ["ARMORED JEEP", "HEAVY TANK", "SCOUT HELI"]
var vehicle_nodes: Array[Node3D] = []
var player: CharacterBody3D
var camera: Camera3D
var hud: CanvasLayer
var status_label: Label
var map_panel: Control
var joystick_vector := Vector2.ZERO
var move_speed := 5.0
var yaw := 0.0
var pitch := -0.12

func _ready() -> void:
	_build_world()
	_build_ui()
	_show_hangar()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#263b55")
	sky_material.sky_horizon_color = Color("#d39a69")
	sky_material.ground_bottom_color = Color("#252b30")
	sky_material.ground_horizon_color = Color("#77685b")
	sky_material.sun_angle_max = 18.0
	sky_material.sun_curve = 0.12
	sky.sky_material = sky_material
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#9ba9b8")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.7
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-12, -32, 0)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 85.0
	sun.shadow_blur = 2.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	ground.mesh = plane
	ground.position.y = -0.12
	ground.material_override = _procedural_surface(false)
	add_child(ground)
	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(12, 120)
	road.mesh = road_mesh
	road.position = Vector3(0, -0.055, -35)
	road.material_override = _procedural_surface(true)
	add_child(road)
	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.6
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(180, 1, 180)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	for i in range(18):
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(randf_range(2.0, 7.0), randf_range(1.0, 3.0), randf_range(2.0, 7.0))
		block.mesh = box
		block.position = Vector3(randf_range(-45,45), box.size.y * 0.5, randf_range(-45,45))
		block.material_override = _rock_material([Color("#4c514b"),Color("#5d5b4e"),Color("#77705b")][i % 3])
		add_child(block)
	_build_hangar()

func _build_hangar() -> void:
	var hangar := Node3D.new()
	hangar.name = "VehicleHangar"
	add_child(hangar)
	for x in [-11.0, 11.0]:
		var wall := _box(Vector3(1, 7, 30), Vector3(x, 3.5, -7), Color("#394553"))
		hangar.add_child(wall)
	var roof := _box(Vector3(23, 0.7, 30), Vector3(0, 7, -7), Color("#263544"))
	hangar.add_child(roof)
	for i in range(6):
		var lamp := _box(Vector3(2.4,0.12,0.25), Vector3(-7.5 + i*3,6.55,-5), Color("#e4c77c"))
		hangar.add_child(lamp)
	for i in range(3):
		var v := _make_vehicle(i)
		v.position = Vector3((i-1)*6.5, 0, -9)
		hangar.add_child(v)
		vehicle_nodes.append(v)

func _make_vehicle(kind: int) -> Node3D:
	var root := Node3D.new()
	var body_color: Color = [Color("#66735b"),Color("#59616a"),Color("#596b70")][kind]
	var body: MeshInstance3D
	if kind == 0:
		body = _make_blue_sedan_body()
	else:
		body = _box(Vector3(3.4,1.1,5.1), Vector3(0,1.0,0), body_color)
	root.add_child(body)
	if kind == 0:
		for x in [-1.7,1.7]:
			for z in [-1.6,1.6]:
				var wheel := _cylinder(0.48,0.35,Vector3(x,0.55,z),Color("#20252a"))
				wheel.rotation.z = PI/2
				root.add_child(wheel)
	elif kind == 1:
		root.add_child(_box(Vector3(2.4,0.75,2.5), Vector3(0,1.8,0.2), Color("#4d594e")))
		root.add_child(_box(Vector3(0.22,0.22,3.8), Vector3(0,2.0,-2.7), Color("#343c3a")))
		for x in [-1.85,1.85]:
			var track := _box(Vector3(0.48,0.7,5.4),Vector3(x,0.65,0),Color("#292f30"))
			root.add_child(track)
	else:
		root.add_child(_box(Vector3(1.2,0.7,1.5),Vector3(0,1.8,0),Color("#374b50")))
		var mast := _box(Vector3(0.12,0.12,8.0),Vector3(0,2.35,0),Color("#303b3d"))
		mast.rotation.y = PI/2
		root.add_child(mast)
		root.add_child(_box(Vector3(0.12,0.12,4.0),Vector3(0,2.35,0),Color("#303b3d")))
	return root

func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.86
	if color == Color("#1765a8"):
		mat.metallic = 0.48
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.85
		mat.clearcoat_roughness = 0.12
	m.material_override = mat
	return m

func _cylinder(radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	m.mesh = mesh
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	return m

func _build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	var top := _panel(root, Vector2(18,16), Vector2(390,64))
	var title := _label(top,"IRAN WAR  /  MOBILE COMBAT",20,ACCENT)
	title.position = Vector2(16,7)
	var subtitle := _label(top,"TACTICAL OPERATIONS  •  BETA",10,MUTED)
	subtitle.position = Vector2(18,37)
	status_label = _label(root,"HANGAR  //  SELECT YOUR VEHICLE",15,Color.WHITE)
	status_label.position = Vector2(22,92)
	var bottom := _panel(root,Vector2(18,-116),Vector2(390,98))
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position = Vector2(18,-116)
	bottom.size = Vector2(390,98)
	for i in range(3):
		var b := _button(bottom,vehicle_names[i],Vector2(10+i*126,10),Vector2(116,42))
		b.pressed.connect(_select_vehicle.bind(i))
	var deploy := _button(bottom,"DEPLOY  ▶",Vector2(10,57),Vector2(116,32),true)
	deploy.pressed.connect(_deploy)
	var map := _button(bottom,"TACTICAL MAP",Vector2(136,57),Vector2(116,32))
	map.pressed.connect(_toggle_map)
	var back := _button(bottom,"HANGAR",Vector2(262,57),Vector2(116,32))
	back.pressed.connect(_show_hangar)
	map_panel = _panel(root,Vector2(-270,88),Vector2(250,250))
	map_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_panel.position = Vector2(-270,88)
	map_panel.visible = false
	var map_title := _label(map_panel,"TACTICAL MAP",15,ACCENT)
	map_title.position = Vector2(14,10)
	var map_area := Control.new()
	map_area.position = Vector2(12,42)
	map_area.size = Vector2(226,190)
	map_panel.add_child(map_area)
	var map_bg := ColorRect.new()
	map_bg.color = Color("#273c3c")
	map_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_area.add_child(map_bg)
	for i in range(12):
		var dot := ColorRect.new()
		dot.color = Color("#e0a83b") if i%3==0 else Color("#8fa9b0")
		dot.size = Vector2(7,7)
		dot.position = Vector2(15+(i*37)%200,12+(i*53)%165)
		map_area.add_child(dot)
	var map_note := _label(map_panel,"ALLY  •  OBJECTIVE  •  VEHICLE",9,MUTED)
	map_note.position = Vector2(12,224)

func _panel(parent: Control, pos: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#e817283a")
	sb.border_color = Color("#536779")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel",sb)
	parent.add_child(p)
	return p

func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func _button(parent: Control, value: String, pos: Vector2, size: Vector2, primary := false) -> Button:
	var b := Button.new()
	b.text = value
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size",11)
	var normal := StyleBoxFlat.new()
	normal.bg_color = ACCENT if primary else Color("#30465a")
	normal.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal",normal)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("#f0bd54")
	hover.set_corner_radius_all(6)
	b.add_theme_stylebox_override("hover",hover)
	parent.add_child(b)
	return b

func _select_vehicle(index: int) -> void:
	selected_vehicle = index
	status_label.text = "SELECTED  //  " + vehicle_names[index]
	for i in range(vehicle_nodes.size()):
		vehicle_nodes[i].visible = true
		vehicle_nodes[i].scale = Vector3.ONE * (1.12 if i == index else 0.88)

func _show_hangar() -> void:
	mode = "hangar"
	if is_instance_valid(player):
		player.queue_free()
		player = null
	if is_instance_valid(camera):
		camera.queue_free()
		camera = null
	for i in range(vehicle_nodes.size()):
		vehicle_nodes[i].visible = true
		vehicle_nodes[i].scale = Vector3.ONE * (1.12 if i == selected_vehicle else 0.88)
	status_label.text = "HANGAR  //  SELECT YOUR VEHICLE"
	map_panel.visible = false
	var cam := Camera3D.new()
	cam.position = Vector3(0,9,12)
	cam.look_at(Vector3(0,1,-7))
	add_child(cam)
	camera = cam
	camera.current = true

func _deploy() -> void:
	mode = "combat"
	for v in vehicle_nodes:
		v.visible = false
	var p := CharacterBody3D.new()
	p.position = Vector3(0,1,4)
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	shape.radius = 0.38
	capsule.shape = shape
	p.add_child(capsule)
	var visual := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.height = 1.8
	mesh.radius = 0.38
	visual.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#65765d")
	visual.material_override = mat
	p.add_child(visual)
	add_child(p)
	player = p
	var cam := Camera3D.new()
	cam.position = Vector3(0,2.5,5)
	cam.current = true
	p.add_child(cam)
	camera = cam
	status_label.text = "LIVE OPERATION  //  " + vehicle_names[selected_vehicle]
	map_panel.visible = false
	var root_ui := hud.get_child(0) as Control
	var pad := _panel(root_ui,Vector2(18,-150),Vector2(150,132))
	pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pad.position = Vector2(18,-150)
	var up := _button(pad,"▲",Vector2(52,5),Vector2(44,36))
	var left := _button(pad,"◀",Vector2(5,48),Vector2(44,36))
	var down := _button(pad,"▼",Vector2(52,48),Vector2(44,36))
	var right := _button(pad,"▶",Vector2(99,48),Vector2(44,36))
	up.pressed.connect(_move_step.bind(Vector2(0,-1)))
	down.pressed.connect(_move_step.bind(Vector2(0,1)))
	left.pressed.connect(_move_step.bind(Vector2(-1,0)))
	right.pressed.connect(_move_step.bind(Vector2(1,0)))
	var fire := _button(root_ui,"FIRE",Vector2(-105,-145),Vector2(88,58),true)
	fire.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fire.pressed.connect(_fire)
	var jump := _button(root_ui,"JUMP",Vector2(-205,-90),Vector2(78,42))
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.pressed.connect(_jump)

func _move_step(v: Vector2) -> void:
	if is_instance_valid(player):
		var direction := player.global_transform.basis * Vector3(v.x,0,v.y)
		player.global_position += direction.normalized() * 0.8

func _toggle_map() -> void:
	map_panel.visible = not map_panel.visible

func _fire() -> void:
	if mode != "combat": return
	status_label.text = "WEAPON FIRED  //  TRAINING MODE"

func _jump() -> void:
	if is_instance_valid(player) and player.is_on_floor():
		player.velocity.y = 5.5

func _process(delta: float) -> void:
	if mode == "hangar":
		for i in range(vehicle_nodes.size()):
			vehicle_nodes[i].rotation.y = sin(Time.get_ticks_msec()*0.00025+i)*0.035
	elif mode == "combat" and is_instance_valid(player):
		var dir := Vector3.ZERO
		if Input.is_key_pressed(KEY_W): dir.z -= 1
		if Input.is_key_pressed(KEY_S): dir.z += 1
		if Input.is_key_pressed(KEY_A): dir.x -= 1
		if Input.is_key_pressed(KEY_D): dir.x += 1
		dir = dir.normalized()
		player.velocity.x = dir.x * move_speed
		player.velocity.z = dir.z * move_speed
		player.velocity.y -= 18.0 * delta
		player.move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if mode != "combat": return
	if event is InputEventScreenDrag:
		player.rotate_y(-event.relative.x*0.004)
		if is_instance_valid(camera):
			camera.rotate_x(-event.relative.y*0.003)
			camera.rotation.x = clamp(camera.rotation.x,-0.8,0.5)

func _procedural_surface(asphalt: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 180.0;
	float broad = noise2(p * 0.075);
	float fine = noise2(p * 1.7);
	float grain = noise2(p * 7.5);
	float n = broad * 0.48 + fine * 0.34 + grain * 0.18;
	""" + ("""
	vec3 base = vec3(0.105, 0.112, 0.115);
	float wet_mask = smoothstep(0.42, 0.78, noise2(p * 0.11 + vec2(8.3, 2.7)));
	ALBEDO = base * (0.62 + n * 0.66) * mix(1.0, 0.82, wet_mask);
	ROUGHNESS = mix(0.94, 0.19, wet_mask) + grain * 0.035;
	""" if asphalt else """
	vec3 base = vec3(0.31, 0.285, 0.225);
	ALBEDO = base * (0.70 + n * 0.58);
	ROUGHNESS = 1.0;
	""") + """
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _rock_material(base_color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 rock_color : source_color = vec4(0.3, 0.3, 0.3, 1.0);
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float rock_height(vec2 p) {
	float n = noise2(p * 5.0) * 0.55 + noise2(p * 17.0) * 0.3 + noise2(p * 43.0) * 0.15;
	vec2 cell = fract(p * 2.2) - 0.5;
	float crack = smoothstep(0.035, 0.0, abs(cell.x + 0.16 * sin(cell.y * 19.0))) *
		smoothstep(0.035, 0.0, abs(cell.y + 0.12 * sin(cell.x * 17.0)));
	return n - crack * 0.22;
}
void fragment() {
	vec2 p = UV * 9.0;
	float h = rock_height(p);
	float hx = rock_height(p + vec2(0.012, 0.0)) - h;
	float hy = rock_height(p + vec2(0.0, 0.012)) - h;
	NORMAL_MAP = normalize(vec3(-hx * 5.5, -hy * 5.5, 1.0));
	float grit = noise2(p * 31.0);
	ALBEDO = rock_color.rgb * (0.72 + h * 0.45 + grit * 0.12);
	ROUGHNESS = 0.96;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("rock_color", base_color)
	return material



func _make_blue_sedan_body() -> MeshInstance3D:
	var root := Node3D.new()
	root.add_child(_box(Vector3(2.25, 0.72, 4.55), Vector3(0, 1.05, 0), Color("#1765a8")))
	root.add_child(_box(Vector3(1.82, 0.82, 2.05), Vector3(0, 1.78, 0.12), Color("#15558c")))
	root.add_child(_box(Vector3(2.12, 0.16, 1.05), Vector3(0, 1.48, -1.62), Color("#1d70b8")))
	root.add_child(_box(Vector3(2.1, 0.18, 0.82), Vector3(0, 1.47, 1.72), Color("#155d9c")))
	root.add_child(_box(Vector3(2.28, 0.16, 0.18), Vector3(0, 0.82, -2.34), Color("#aab5bd")))
	root.add_child(_box(Vector3(2.28, 0.16, 0.18), Vector3(0, 0.82, 2.34), Color("#aab5bd")))
	for x in [-0.78, 0.78]:
		root.add_child(_box(Vector3(0.42, 0.18, 0.08), Vector3(x, 1.35, -2.3), Color("#f4e8bd")))
	var carrier := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.01, 0.01, 0.01)
	carrier.mesh = mesh
	carrier.add_child(root)
	return carrier

