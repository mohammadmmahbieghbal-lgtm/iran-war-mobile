class_name BallisticWarfareFinal
extends Node3D

signal phase_changed(new_phase: String)
signal comms_updated(latency_sec: float, signal_quality: float)
signal missile_launched(target_pos: Vector3, ammo_left: int)
signal blast_visualized(world_pos: Vector3, radius: float)

@export_group("Environment")
@export var wind_vector := Vector3(1.8, 0.0, -0.9)
@export var speed_of_sound: float = 343.0
@export var comms_latency_sec: float = 0.25
@export_group("Gameplay")
@export var boost_duration: float = 2.6
@export var boost_accel: float = 52.0
@export var max_missile_speed: float = 210.0
@export var cluster_split_altitude: float = 95.0
@export var enable_enemy_sam: bool = true
@export var interceptor_speed: float = 245.0
@export var intercept_kill_radius: float = 14.0
@export var sam_cooldown: float = 2.3

enum Phase { MOVE, DEPLOY, READY, FIRING, RELOCATE }
enum Warhead { HE, CLUSTER }
enum CamMode { DRIVER, OPERATOR, MISSILE }

const PRESETS := [
	{"name":"TACTICAL-FAST","ammo":6,"move":20.0,"deploy":1.1,"cluster":5,"spread":36.0},
	{"name":"HEAVY-CLUSTER","ammo":8,"move":13.0,"deploy":1.8,"cluster":9,"spread":56.0},
	{"name":"STRIKE-SALVO","ammo":10,"move":16.0,"deploy":1.4,"cluster":7,"spread":44.0}
]

var preset_index := 0
var max_ammo := 6
var ammo_count := 6
var salvo_count := 2
var fuel_percent := 100.0
var move_speed := 20.0
var deploy_duration := 1.1
var active_cluster_count := 5
var active_cluster_spread := 36.0
var phase: Phase = Phase.MOVE
var warhead: Warhead = Warhead.CLUSTER
var cam_mode: CamMode = CamMode.DRIVER
var has_lock := true
var locked_target := Vector3(0,0,-320)
var score := 0
var intercepted_count := 0
var hit_marker_timer := 0.0
var signal_quality := 1.0
var _phase_timer := 0.0
var _camera_shake := 0.0
var _drive_input := Vector2.ZERO
var _command_queue: Array[Dictionary] = []
var _buildings: Array[Dictionary] = []
var _sam_sites: Array[Dictionary] = []
var _active_missiles: Array[Dictionary] = []
var _interceptors: Array[Dictionary] = []
var _active_blasts: Array[Dictionary] = []
var _shockwaves: Array[Dictionary] = []
var _debris: Array[Dictionary] = []
var _pending_acoustics: Array[Dictionary] = []

var _camera: Camera3D
var _sun: DirectionalLight3D
var _launcher_root: Node3D
var _launcher_pod: Node3D
var _stabilizer_legs: Array[MeshInstance3D] = []
var _target_marker: MeshInstance3D
var _target_ring: MeshInstance3D
var _synth_player: AudioStreamPlayer
var _hud_layer: CanvasLayer
var _status_label: Label
var _telemetry_label: Label
var _eta_label: Label
var _hit_marker: Label
var _cam_btn: Button
var _deploy_btn: Button
var _warhead_btn: Button
var _salvo_btn: Button
var _fire_btn: Button
var _hangar_btn: Button
var _rearm_btn: Button
var _thermal_overlay: ColorRect
var _crosshair: Control
var _radar_canvas: Control

var _mat_smoke: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_flash: StandardMaterial3D
var _mat_sam_tracer: StandardMaterial3D
var _mat_shockwave: StandardMaterial3D
var _mat_debris: StandardMaterial3D
var _mesh_sphere: SphereMesh
var _mesh_box: BoxMesh
var _mesh_torus: TorusMesh

func _ready() -> void:
	randomize()
	_apply_preset(0, false)
	_create_shared_assets()
	_setup_environment()
	_setup_terrain_and_destructible_bases()
	_setup_sam_batteries()
	_setup_launcher()
	_setup_target_marker()
	_setup_camera_and_synth_audio()
	_setup_mobile_hud()
	_emit_state_signals()
	_update_ui()

func _process(delta: float) -> void:
	_drain_commands()
	_handle_keyboard_input()
	_update_launcher_movement(delta)
	_update_phase(delta)
	_update_comms()
	_update_sam_batteries(delta)
	_update_missiles(delta)
	_update_interceptors(delta)
	_update_blasts(delta)
	_update_shockwaves(delta)
	_update_debris(delta)
	_update_acoustics()
	_update_camera(delta)
	_update_target_visuals(delta)
	_update_ui()
	if _radar_canvas != null:
		_radar_canvas.queue_redraw()

func queue_command(cmd: String, payload: Dictionary = {}) -> void:
	_command_queue.append({"due":Time.get_ticks_msec()/1000.0 + maxf(0.0,comms_latency_sec),"cmd":cmd,"payload":payload})

func get_telemetry() -> Dictionary:
	return {"phase":Phase.keys()[phase],"warhead":Warhead.keys()[warhead],"camera_mode":CamMode.keys()[cam_mode],"preset":str(PRESETS[preset_index]["name"]),"ammo":ammo_count,"max_ammo":max_ammo,"fuel":snappedf(fuel_percent,0.1),"score":score,"intercepted":intercepted_count,"signal_quality":snappedf(signal_quality,0.01),"locked_target":locked_target,"active_missiles":_active_missiles.size(),"alive_buildings":_count_alive_buildings(),"alive_sam":_count_alive_sam()}

func _drain_commands() -> void:
	var now := Time.get_ticks_msec()/1000.0
	var keep: Array[Dictionary] = []
	for item in _command_queue:
		if float(item.due) <= now:
			_execute_command(str(item.cmd),item.get("payload",{}))
		else:
			keep.append(item)
	_command_queue = keep

func _execute_command(cmd: String, payload: Dictionary) -> void:
	match cmd:
		"deploy":
			if phase == Phase.MOVE:
				_set_phase(Phase.DEPLOY)
				_phase_timer = deploy_duration
		"pack_up":
			if phase == Phase.READY:
				_set_phase(Phase.RELOCATE)
				_phase_timer = deploy_duration * 0.8
		"spot_target","select_target":
			var p: Vector3 = payload.get("pos",locked_target)
			locked_target = Vector3(p.x,0,p.z)
			has_lock = true
		"fire","launch":
			_fire_salvo()
		"set_warhead":
			warhead = Warhead.CLUSTER if str(payload.get("type","CLUSTER")).to_upper() == "CLUSTER" else Warhead.HE
		"rearm":
			_rearm_and_rebuild()

func _set_phase(p: Phase) -> void:
	if phase == p: return
	phase = p
	phase_changed.emit(Phase.keys()[phase])

func _emit_state_signals() -> void:
	phase_changed.emit(Phase.keys()[phase])
	comms_updated.emit(comms_latency_sec,signal_quality)

func _update_comms() -> void:
	if is_instance_valid(_launcher_root):
		var d := _launcher_root.global_position.distance_to(locked_target)
		signal_quality = clampf(1.0-d/1600.0,0.15,1.0)
	comms_updated.emit(comms_latency_sec,signal_quality)

func _apply_preset(idx: int, reset_ammo: bool = true) -> void:
	preset_index = posmod(idx,PRESETS.size())
	var p: Dictionary = PRESETS[preset_index]
	max_ammo = int(p.ammo)
	move_speed = float(p.move)
	deploy_duration = float(p.deploy)
	active_cluster_count = int(p.cluster)
	active_cluster_spread = float(p.spread)
	if reset_ammo:
		ammo_count = max_ammo
		fuel_percent = 100.0
	if is_instance_valid(_hangar_btn):
		_hangar_btn.text = "HANGAR: " + str(p.name)

func _cycle_hangar_preset() -> void:
	_apply_preset(preset_index+1,true)
	_play_synth_tone(520.0,0.08,0.15)

func _create_shared_assets() -> void:
	_mesh_sphere = SphereMesh.new()
	_mesh_sphere.radius = 1.0
	_mesh_sphere.height = 2.0
	_mesh_box = BoxMesh.new()
	_mesh_torus = TorusMesh.new()
	_mesh_torus.inner_radius = 1.8
	_mesh_torus.outer_radius = 2.5
	_mat_smoke = _make_material(Color(0.72,0.69,0.65,0.78),false,0.0,true)
	_mat_flame = _make_material(Color(1.0,0.45,0.05),true,4.4)
	_mat_flash = _make_material(Color(1.0,0.65,0.15),true,6.8)
	_mat_sam_tracer = _make_material(Color(1.0,0.15,0.15),true,5.2)
	_mat_shockwave = _make_material(Color(1.0,0.55,0.2,0.65),true,2.5,true)
	_mat_debris = _make_material(Color(0.28,0.27,0.25),false,0.0)

func _make_material(c: Color, glow: bool, energy: float, alpha: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.15,0.30,0.53)
	sm.sky_horizon_color = Color(0.79,0.71,0.59)
	sm.ground_horizon_color = Color(0.66,0.56,0.42)
	sm.ground_bottom_color = Color(0.35,0.28,0.20)
	sky.sky_material = sm
	env.sky = sky
	env.fog_enabled = true
	env.fog_light_color = Color(0.79,0.70,0.56)
	env.fog_density = 0.0011
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.48
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-40,32,0)
	_sun.light_color = Color(1.0,0.94,0.82)
	_sun.light_energy = 1.7
	_sun.shadow_enabled = true
	add_child(_sun)

func _setup_terrain_and_destructible_bases() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2600,2600)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.58,0.49,0.36)
	ground.material_override = gm
	add_child(ground)
	var road := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(14,0.08,1400)
	road.mesh = rm
	road.position = Vector3(0,0.04,-320)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.25,0.24,0.23)
	road.material_override = rmat
	add_child(road)
	var centers := [Vector3(0,0,-320),Vector3(-135,0,-420),Vector3(145,0,-390)]
	for center in centers:
		for j in range(4):
			var sz := Vector3(randf_range(12,22),randf_range(8,18),randf_range(12,22))
			var pos: Vector3 = center+Vector3(randf_range(-28,28),0,randf_range(-28,28))
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = sz
			b.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.45,0.46,0.43)
			b.material_override = mat
			b.position = pos+Vector3(0,sz.y*0.5,0)
			add_child(b)
			_buildings.append({"node":b,"pos":pos,"size":sz,"hp":100.0,"alive":true})

func _setup_sam_batteries() -> void:
	for pos in [Vector3(-65,0,-290),Vector3(75,0,-340),Vector3(15,0,-460)]:
		var node := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.6
		cm.bottom_radius = 3.8
		cm.height = 3.2
		node.mesh = cm
		node.material_override = _make_material(Color(0.24,0.28,0.30),false,0)
		node.position = pos+Vector3(0,1.6,0)
		add_child(node)
		_sam_sites.append({"pos":pos+Vector3(0,3.2,0),"cd":randf_range(0.4,1.4),"alive":true,"node":node})

func _setup_launcher() -> void:
	_launcher_root = Node3D.new()
	add_child(_launcher_root)
	var body := _make_material(Color(0.32,0.35,0.26),false,0)
	var dark := _make_material(Color(0.14,0.15,0.15),false,0)
	_add_box(_launcher_root,Vector3(3.4,1.3,9.2),Vector3(0,1.35,0),body)
	for z in [-3.4,-1.2,1.4,3.4]:
		for x in [-1.85,1.85]:
			var w := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.78
			wm.bottom_radius = 0.78
			wm.height = 0.55
			w.mesh = wm
			w.rotation_degrees = Vector3(0,0,90)
			w.position = Vector3(x,0.78,z)
			w.material_override = dark
			_launcher_root.add_child(w)
	for p in [Vector3(-1.95,0.7,-0.3),Vector3(1.95,0.7,-0.3),Vector3(-1.95,0.7,4.1),Vector3(1.95,0.7,4.1)]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.35,1.1,0.35)
		leg.mesh = lm
		leg.position = p
		leg.material_override = dark
		_launcher_root.add_child(leg)
		_stabilizer_legs.append(leg)
	_launcher_pod = Node3D.new()
	_launcher_pod.position = Vector3(0,2.1,3.6)
	_launcher_root.add_child(_launcher_pod)
	_add_box(_launcher_pod,Vector3(2.4,1.6,6.2),Vector3(0,0.8,-2.6),body)

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	n.mesh = m
	n.position = pos
	n.material_override = mat
	parent.add_child(n)
	return n

func _setup_target_marker() -> void:
	_target_marker = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.5
	c.bottom_radius = 0.2
	c.height = 20.0
	_target_marker.mesh = c
	_target_marker.material_override = _mat_flash
	add_child(_target_marker)
	_target_ring = MeshInstance3D.new()
	_target_ring.mesh = _mesh_torus
	_target_ring.material_override = _mat_shockwave
	_target_ring.rotation_degrees.x = 90
	add_child(_target_ring)

func _setup_camera_and_synth_audio() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	add_child(_camera)
	_synth_player = AudioStreamPlayer.new()
	add_child(_synth_player)
	_update_camera(0)

func _setup_mobile_hud() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer.add_child(root)
	_status_label = _make_label(root,"SYSTEM ONLINE",Vector2(18,14),20)
	_telemetry_label = _make_label(root,"",Vector2(18,44),15)
	_eta_label = _make_label(root,"",Vector2(18,100),15)
	_hit_marker = _make_label(root,"",Vector2(0,0),26)
	_hit_marker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_cam_btn = _make_button(root,"CAMERA",Vector2(18,-58),Vector2(125,42),Vector2(0,1))
	_cam_btn.pressed.connect(_cycle_camera)
	_deploy_btn = _make_button(root,"DEPLOY",Vector2(154,-58),Vector2(125,42),Vector2(0,1))
	_deploy_btn.pressed.connect(func(): queue_command("deploy"))
	_warhead_btn = _make_button(root,"WARHEAD: CLUSTER",Vector2(-290,-58),Vector2(150,42),Vector2(1,1))
	_warhead_btn.pressed.connect(_cycle_warhead)
	_salvo_btn = _make_button(root,"SALVO x2",Vector2(-130,-58),Vector2(112,42),Vector2(1,1))
	_salvo_btn.pressed.connect(_cycle_salvo)
	_fire_btn = _make_button(root,"LAUNCH",Vector2(-130,-110),Vector2(112,44),Vector2(1,1))
	_fire_btn.pressed.connect(func(): queue_command("fire"))
	_hangar_btn = _make_button(root,"HANGAR",Vector2(18,66),Vector2(140,38),Vector2(0,0))
	_hangar_btn.pressed.connect(_cycle_hangar_preset)
	_rearm_btn = _make_button(root,"REARM",Vector2(168,66),Vector2(110,38),Vector2(0,0))
	_rearm_btn.pressed.connect(func(): queue_command("rearm"))
	_thermal_overlay = ColorRect.new()
	_thermal_overlay.color = Color(0.9,0.15,0.05,0.06)
	_thermal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_thermal_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_thermal_overlay)
	_thermal_overlay.visible = false

func _make_label(parent: Control, value: String, pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.text = value
	l.position = pos
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",Color(0.85,0.95,0.88))
	parent.add_child(l)
	return l

func _make_button(parent: Control, value: String, pos: Vector2, sz: Vector2, anchor: Vector2) -> Button:
	var b := Button.new()
	b.text = value
	b.position = pos
	b.size = sz
	b.anchor_left = anchor.x
	b.anchor_right = anchor.x
	b.anchor_top = anchor.y
	b.anchor_bottom = anchor.y
	parent.add_child(b)
	return b

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey): return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo: return
	match key_event.keycode:
		KEY_SPACE: queue_command("deploy")
		KEY_ENTER, KEY_KP_ENTER: queue_command("fire")
		KEY_C: _cycle_camera()
		KEY_T: _cycle_warhead()

func _handle_keyboard_input() -> void:
	_drive_input = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): _drive_input.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): _drive_input.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): _drive_input.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): _drive_input.x += 1

func _update_launcher_movement(delta: float) -> void:
	if not is_instance_valid(_launcher_root): return
	if phase != Phase.MOVE and phase != Phase.RELOCATE: return
	if fuel_percent <= 0: return
	var v := Vector3(_drive_input.x,0,_drive_input.y)
	if v.length() > 1: v = v.normalized()
	_launcher_root.position += Vector3(v.x,0,v.z)*move_speed*delta
	fuel_percent = maxf(0,fuel_percent-v.length()*delta*0.45)
	if v.length() > 0.01:
		_launcher_root.rotation.y = lerp_angle(_launcher_root.rotation.y,atan2(-v.x,-v.z),delta*4.0)

func _update_phase(delta: float) -> void:
	if _phase_timer <= 0: return
	_phase_timer -= delta
	if _phase_timer > 0: return
	match phase:
		Phase.DEPLOY:
			for leg in _stabilizer_legs: leg.position.y = 0.25
			_set_phase(Phase.READY)
		Phase.RELOCATE:
			for leg in _stabilizer_legs: leg.position.y = 0.7
			_set_phase(Phase.MOVE)
		Phase.FIRING:
			_set_phase(Phase.READY)

func _fire_salvo() -> void:
	if phase != Phase.READY or ammo_count <= 0 or not has_lock: return
	var count := mini(salvo_count,ammo_count)
	for i in range(count):
		var start := _launcher_root.global_position+Vector3(0,4.2,0)
		var offset := Vector3(randf_range(-3,3),0,randf_range(-3,3))
		var target := locked_target+offset
		_active_missiles.append({"pos":start,"target":target,"vel":Vector3.ZERO,"age":0.0,"trail":0.0})
	ammo_count -= count
	missile_launched.emit(locked_target,ammo_count)
	_set_phase(Phase.FIRING)
	_phase_timer = 1.0
	_camera_shake = 0.5
	_play_synth_tone(90.0,0.35,0.3)

func _update_missiles(delta: float) -> void:
	for i in range(_active_missiles.size()-1,-1,-1):
		var m: Dictionary = _active_missiles[i]
		m.age = float(m.age)+delta
		var pos: Vector3 = m.pos
		var target: Vector3 = m.target
		var direction := (target-pos).normalized()
		var speed := minf(max_missile_speed,float(m.age)*boost_accel+35.0)
		var velocity := direction*speed+wind_vector*0.08
		pos += velocity*delta
		m.pos = pos
		_active_missiles[i] = m
		if pos.distance_to(target) < 8.0 or float(m.age) > 12.0:
			_create_blast(pos,22.0 if warhead == Warhead.HE else 16.0)
			_active_missiles.remove_at(i)

func _update_sam_batteries(delta: float) -> void:
	if not enable_enemy_sam: return
	for site in _sam_sites:
		if not site.alive: continue
		site.cd = float(site.cd)-delta
		if float(site.cd) <= 0 and not _active_missiles.is_empty():
			var m: Dictionary = _active_missiles[0]
			_interceptors.append({"pos":site.pos,"target":m.pos,"age":0.0})
			site.cd = sam_cooldown

func _update_interceptors(delta: float) -> void:
	for i in range(_interceptors.size()-1,-1,-1):
		var it: Dictionary = _interceptors[i]
		it.age = float(it.age)+delta
		var p: Vector3 = it.pos
		var target: Vector3 = it.target
		p = p.move_toward(target,interceptor_speed*delta)
		it.pos = p
		_interceptors[i] = it
		if p.distance_to(target) <= intercept_kill_radius or float(it.age) > 5.0:
			_interceptors.remove_at(i)
			intercepted_count += 1

func _create_blast(pos: Vector3, radius: float) -> void:
	_active_blasts.append({"pos":pos,"radius":radius,"time":0.0})
	_shockwaves.append({"pos":pos,"scale":0.2,"time":0.0})
	blast_visualized.emit(pos,radius)
	_camera_shake = 0.8
	hit_marker_timer = 1.0
	for b in _buildings:
		if not b.alive: continue
		var node: Node3D = b.node
		if node.global_position.distance_to(pos) <= radius+float(b.size.length())*0.25:
			b.hp = float(b.hp)-60.0
			if float(b.hp) <= 0:
				b.alive = false
				node.visible = false
				score += 100
			else:
				score += 25
	_play_synth_tone(55.0,0.5,0.45)

func _update_blasts(delta: float) -> void:
	for i in range(_active_blasts.size()-1,-1,-1):
		var b: Dictionary = _active_blasts[i]
		b.time = float(b.time)+delta
		if float(b.time) > 0.8: _active_blasts.remove_at(i)

func _update_shockwaves(delta: float) -> void:
	for i in range(_shockwaves.size()-1,-1,-1):
		var s: Dictionary = _shockwaves[i]
		s.time = float(s.time)+delta
		s.scale = float(s.scale)+delta*8.0
		if float(s.time) > 1.0: _shockwaves.remove_at(i)

func _update_debris(delta: float) -> void:
	for i in range(_debris.size()-1,-1,-1):
		var d: Dictionary = _debris[i]
		d.time = float(d.time)+delta
		if float(d.time) > 3.0: _debris.remove_at(i)

func _update_acoustics() -> void:
	pass

func _update_camera(delta: float) -> void:
	if not is_instance_valid(_camera) or not is_instance_valid(_launcher_root): return
	var desired: Vector3
	match cam_mode:
		CamMode.DRIVER:
			desired = _launcher_root.global_position+Vector3(0,5,12)
		CamMode.OPERATOR:
			desired = _launcher_root.global_position+Vector3(0,10,18)
		CamMode.MISSILE:
			if not _active_missiles.is_empty():
				desired = _active_missiles[0].pos+Vector3(0,5,12)
			else:
				desired = _launcher_root.global_position+Vector3(0,6,12)
	_camera.global_position = _camera.global_position.lerp(desired,clampf(delta*5.0,0,1))
	var look := locked_target
	if cam_mode == CamMode.DRIVER: look = _launcher_root.global_position+Vector3(0,1,-20)
	_camera.look_at(look,Vector3.UP)
	if _camera_shake > 0:
		_camera.position += Vector3(randf_range(-_camera_shake,_camera_shake),randf_range(-_camera_shake,_camera_shake),0)
		_camera_shake = move_toward(_camera_shake,0,delta*1.8)

func _update_target_visuals(delta: float) -> void:
	if is_instance_valid(_target_marker):
		_target_marker.global_position = locked_target+Vector3(0,10,0)
		_target_marker.visible = has_lock
	if is_instance_valid(_target_ring):
		_target_ring.global_position = locked_target+Vector3(0,0.15,0)
		_target_ring.rotate_y(delta*0.5)
	if hit_marker_timer > 0:
		hit_marker_timer -= delta
		_hit_marker.text = "IMPACT"
	else:
		_hit_marker.text = ""

func _update_ui() -> void:
	if not is_instance_valid(_status_label): return
	_status_label.text = "SYSTEM  //  " + Phase.keys()[phase]
	_telemetry_label.text = "AMMO %d/%d   FUEL %.0f%%   SCORE %d" % [ammo_count,max_ammo,fuel_percent,score]
	_eta_label.text = "LINK %.0f%%   TARGET %d m   SAM %d" % [signal_quality*100.0,int(_launcher_root.global_position.distance_to(locked_target)),_count_alive_sam()]
	_deploy_btn.text = "PACK UP" if phase == Phase.READY else "DEPLOY"
	_fire_btn.disabled = phase != Phase.READY or ammo_count <= 0

func _cycle_camera() -> void:
	cam_mode = (cam_mode+1)%3
	_play_synth_tone(420.0,0.06,0.12)

func _cycle_warhead() -> void:
	warhead = Warhead.HE if warhead == Warhead.CLUSTER else Warhead.CLUSTER
	_warhead_btn.text = "WARHEAD: " + Warhead.keys()[warhead]

func _cycle_salvo() -> void:
	salvo_count = 1 if salvo_count >= 3 else salvo_count+1
	_salvo_btn.text = "SALVO x%d" % salvo_count

func _rearm_and_rebuild() -> void:
	ammo_count = max_ammo
	fuel_percent = 100.0
	for b in _buildings:
		b.hp = 100.0
		b.alive = true
		(b.node as Node3D).visible = true
	for s in _sam_sites:
		s.alive = true
		(s.node as Node3D).visible = true
	score = 0
	intercepted_count = 0
	_set_phase(Phase.MOVE)

func _count_alive_buildings() -> int:
	var n := 0
	for b in _buildings:
		if b.alive: n += 1
	return n

func _count_alive_sam() -> int:
	var n := 0
	for s in _sam_sites:
		if s.alive: n += 1
	return n

func _play_synth_tone(frequency: float, duration: float, volume: float) -> void:
	# Audio placeholder: keeps gameplay independent of external audio assets.
	pass
