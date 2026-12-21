extends "res://scripts/mundo_base.gd"
# Terreno da ilha, mar, vegetação, ambiente (céu/luz) e criação do jogador.
# Ordem de herança: mundo_base -> mundo_terreno -> mundo_combate -> mundo_protagonista -> mundo_interface -> mundo_historia -> mundo_vindemia -> mundo

# ---------------------------------------------------------------- terreno

func _iniciar_ruido() -> void:
	ruido_a = FastNoiseLite.new()
	ruido_a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido_a.frequency = 0.008
	ruido_a.fractal_octaves = 4
	ruido_a.seed = SEMENTE
	ruido_b = FastNoiseLite.new()
	ruido_b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido_b.frequency = 0.0045
	ruido_b.fractal_octaves = 3
	ruido_b.seed = SEMENTE + 99


# altura do terreno em (x, z): praia suave na costa e relevo no interior
func _altura(x: float, z: float) -> float:
	if MAPA_V2 and mapa != null:
		return mapa.altura(x, z)
	if USAR_CHAO_GLB:
		return 0.0          # o seu chão é plano
	var d := Vector2(x, z).length() / R_ILHA
	var rampa := clampf((d - 0.80) / 0.20, 0.0, 1.0)
	var costa := 1.2 - rampa * 4.2                     # +1.2 m na areia, -3 m no fundo do mar
	var t := clampf((0.80 - d) / 0.35, 0.0, 1.0)
	var interior := t * t * (3.0 - 2.0 * t)
	var a := ruido_a.get_noise_2d(x, z) * 0.5 + 0.5
	var b := ruido_b.get_noise_2d(x, z) * 0.5 + 0.5
	var terra := (pow(a, 1.5) * 0.7 + pow(b, 2.2) * 0.8) * ALTURA_MAX
	if MUNDO_REGIOES:
		terra *= _por_setor(SETOR_RELEVO, x, z)
		return _relevo_regioes(x, z, costa + terra * interior)
	return costa + terra * interior


# interpola um valor por setor (N, NE, L, SE, S, SO, O, NO) de forma suave pelo ângulo
func _por_setor(tabela: Array, x: float, z: float) -> float:
	var ang := atan2(x, -z)                      # 0 = norte, cresce para o leste
	if ang < 0.0:
		ang += TAU
	var pos := ang / (TAU / 8.0)
	var i0: int = int(floorf(pos)) % 8
	var f: float = pos - floorf(pos)
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(float(tabela[i0]), float(tabela[(i0 + 1) % 8]), f)


# colina da cutscene, planície da cidade e rio
func _relevo_regioes(x: float, z: float, h: float) -> float:
	var dd := Vector2(x, z).length() / R_ILHA
	var mont := _por_setor(SETOR_MONTANHA, x, z) * smoothstep(0.35, 0.60, dd) * (1.0 - smoothstep(0.80, 0.95, dd))
	var cume := ruido_a.get_noise_2d(x * 1.7 + 40.0, z * 1.7) * 0.5 + 0.5
	h += mont * (10.0 + cume * 36.0)
	var dc := Vector2(x, z).distance_to(COLINA_ALVO)
	var wc := 1.0 - smoothstep(10.0, 28.0, dc)
	h = lerpf(h, 11.0, wc)
	var dv := Vector2(x, z).distance_to(CENTRO_CIDADE)
	var wv := 1.0 - smoothstep(38.0, 62.0, dv)
	h = lerpf(h, 3.4, wv)
	var rio_x := 22.0 + 7.0 * sin(z * 0.045)
	var wr := (1.0 - smoothstep(4.0, 11.0, absf(x - rio_x))) * smoothstep(-95.0, -60.0, z)
	if h > -0.9:
		h = lerpf(h, -0.9, wr)
	return h


# o protagonista acorda na praia do sul da ilha
func _achar_praia() -> Vector3:
	if MAPA_V2 and mapa != null:
		return Vector3(MAPA_ACORDAR.x, _altura(MAPA_ACORDAR.x, MAPA_ACORDAR.y) + 0.2, MAPA_ACORDAR.y)
	if USAR_CHAO_GLB:
		return Vector3(0.0, 0.0, R_ILHA * 0.85)    # faixa de areia ao sul do chão
	if MUNDO_REGIOES:
		# Oeste: o protagonista acorda na floresta costeira, perto da água
		var x := -R_ILHA * 1.05
		while x < 0.0:
			if _altura(x, 18.0) > 0.9:
				break
			x += 0.5
		x += 12.0
		return Vector3(x, _altura(x, 18.0), 18.0)
	var z := R_ILHA * 1.05
	while z > 0.0:
		if _altura(0.0, z) > 0.9:
			break
		z -= 0.5
	return Vector3(0.0, _altura(0.0, z), z)


func _cor_regiao(p: Vector2, rnd: float) -> Color:
	var ang := atan2(p.x, -p.y)
	if ang < 0.0:
		ang += TAU
	var pos := ang / (TAU / 8.0)
	var i0: int = int(floorf(pos)) % 8
	var f: float = pos - floorf(pos)
	f = f * f * (3.0 - 2.0 * f)
	var c: Color = SETOR_COR[i0].lerp(SETOR_COR[(i0 + 1) % 8], f)
	var dom := i0 if f < 0.5 else (i0 + 1) % 8
	if dom == 2 and int(floor(p.x / 4.0)) % 2 == 0:       # vinhedos: fileiras mais escuras
		c = c.darkened(0.18)
	elif dom == 4 and rnd > 0.9:                           # campos de flores: pintinhas coloridas
		var flores := [Color(0.95, 0.55, 0.70), Color(0.98, 0.88, 0.35), Color(0.95, 0.95, 0.95), Color(0.65, 0.55, 0.90)]
		c = flores[int(rnd * 40.0) % 4]
	var dv := p.distance_to(CENTRO_CIDADE)                  # chão da cidade: verde claro, mais "pisado"
	c = c.lerp(Color(0.52, 0.60, 0.38), 1.0 - smoothstep(30.0, 55.0, dv))
	return c


func _cor_terreno(h: float, ny: float, rnd: float, p := Vector2.ZERO) -> Color:
	var c: Color
	if h < -1.2:
		c = Color(0.16, 0.38, 0.46)
	elif h < 0.5:
		c = Color(0.80, 0.74, 0.55)
	elif h < 2.0:
		c = Color(0.89, 0.82, 0.60)
	elif ny < 0.72 or h > 34.0:
		c = Color(0.46, 0.44, 0.44)
	elif h > 22.0:
		c = Color(0.42, 0.50, 0.32)
	elif MUNDO_REGIOES:
		c = _cor_regiao(p, rnd)
		if h > 12.0 and absf(atan2(p.x, -p.y)) < 0.7:      # topo das montanhas do norte: rocha
			c = Color(0.46, 0.44, 0.44)
	else:
		c = Color(0.30, 0.56, 0.27)
	var k := 0.9 + rnd * 0.2
	return Color(c.r * k, c.g * k, c.b * k)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, rnd: float) -> void:
	var n := (c - a).cross(b - a).normalized()
	var cor := _cor_terreno((a.y + b.y + c.y) / 3.0, n.y, rnd, Vector2((a.x + b.x + c.x) / 3.0, (a.z + b.z + c.z) / 3.0))
	for p in [a, b, c]:
		st.set_color(cor)
		st.set_normal(n)
		st.add_vertex(p)


func _montar_terreno() -> void:
	var lado := N * CELULA
	var ini := -lado * 0.5
	var w := N + 1
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	for j in w:
		for i in w:
			hs[j * w + i] = _altura(ini + i * CELULA, ini + j * CELULA)

	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in N:
		for i in N:
			var x0 := ini + i * CELULA
			var z0 := ini + j * CELULA
			var p00 := Vector3(x0, hs[j * w + i], z0)
			var p10 := Vector3(x0 + CELULA, hs[j * w + i + 1], z0)
			var p01 := Vector3(x0, hs[(j + 1) * w + i], z0 + CELULA)
			var p11 := Vector3(x0 + CELULA, hs[(j + 1) * w + i + 1], z0 + CELULA)
			_tri(st, p00, p10, p01, rng.randf())
			_tri(st, p10, p11, p01, rng.randf())
	var malha := st.commit()

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	malha.surface_set_material(0, mat)

	var corpo := StaticBody3D.new()
	add_child(corpo)
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	corpo.add_child(mi)
	var col := CollisionShape3D.new()
	col.shape = malha.create_trimesh_shape()
	corpo.add_child(col)


# carrega o seu chão (.glb) e cria a colisão para o jogador andar nele
func _montar_chao_glb() -> void:
	var cena = load(CHAO_GLB)
	if cena == null:
		push_error("Não achei " + CHAO_GLB + " (coloque o arquivo em res://modelos/)")
		return
	var raiz: Node3D = cena.instantiate()
	add_child(raiz)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		n.create_trimesh_collision()


func _montar_mar() -> void:
	mat_mar = StandardMaterial3D.new()
	mat_mar.albedo_color = Color(0.10, 0.48, 0.62, 0.70)
	mat_mar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_mar.roughness = 0.08
	mat_mar.metallic = 0.15
	var rr := FastNoiseLite.new()
	rr.frequency = 0.02
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.noise = rr
	mat_mar.normal_enabled = true
	mat_mar.normal_texture = nt
	mat_mar.normal_scale = 0.6
	mat_mar.uv1_scale = Vector3(220, 220, 1)

	var mar := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(6000, 6000)
	mar.mesh = pl
	mar.material_override = mat_mar
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if USAR_CHAO_GLB:
		mar.position.y = -0.4     # o mar fica logo abaixo do seu chão
	add_child(mar)

	# fundo profundo (além da borda do terreno)
	var fundo := MeshInstance3D.new()
	var pf := PlaneMesh.new()
	pf.size = Vector2(6000, 6000)
	fundo.mesh = pf
	var mf := StandardMaterial3D.new()
	mf.albedo_color = Color(0.04, 0.16, 0.26)
	mf.roughness = 1.0
	fundo.material_override = mf
	fundo.position.y = -3.2
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fundo)


func _montar_ilhas_distantes() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.40, 0.38)
	mat.roughness = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE + 3
	for i in 14:
		var a := rng.randf() * TAU
		var d := rng.randf_range(650.0, 1300.0)
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = rng.randf_range(60.0, 160.0)
		c.height = rng.randf_range(50.0, 160.0)
		c.radial_segments = 7
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = mat
		m.position = Vector3(cos(a) * d, c.height * 0.4 - 3.0, sin(a) * d)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


# ---------------------------------------------------------------- vegetação

func _multimesh(malha: Mesh, mat: Material, trs: Array[Transform3D]) -> void:
	if trs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = trs.size()
	for i in trs.size():
		mm.set_instance_transform(i, trs[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	add_child(inst)


func _plantar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE + 5
	var t_tronco: Array[Transform3D] = []
	var t_palma: Array[Transform3D] = []
	var t_copa: Array[Transform3D] = []
	var t_pinho: Array[Transform3D] = []
	var t_pedra: Array[Transform3D] = []

	var feitas := 0
	var tentativas := 0
	while feitas < (480 if MUNDO_REGIOES else 380) and tentativas < (9000 if MUNDO_REGIOES else 5000):
		tentativas += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * R_ILHA * 0.92
		var x := cos(a) * r
		var z := sin(a) * r
		var h := _altura(x, z)
		if h < 0.9:
			continue
		if MUNDO_REGIOES:
			var dens := _por_setor(SETOR_ARVORES, x, z)
			if Vector2(x, z).distance_to(CENTRO_CIDADE) < 60.0:
				dens = 0.0
			if rng.randf() > dens:
				continue
		if Vector2(x, z).distance_to(Vector2(spawn.x, spawn.z)) < 10.0 or _perto_de_marcos(x, z, 8.0):
			continue
		var inc := absf(_altura(x + 1.5, z) - h) + absf(_altura(x, z + 1.5) - h)
		if inc > 3.2:
			continue
		var pos := Vector3(x, h, z)
		feitas += 1

		if h < (2.3 if MUNDO_REGIOES else 3.5):
			# palmeira
			var ht := rng.randf_range(4.5, 7.5)
			var lean := deg_to_rad(rng.randf_range(2.0, 9.0))
			var al := rng.randf() * TAU
			var b := Basis(Vector3(cos(al), 0.0, sin(al)), lean)
			t_tronco.append(Transform3D(b * Basis.from_scale(Vector3(1.0, ht, 1.0)),
				pos + b * Vector3(0.0, ht * 0.5, 0.0)))
			var topo := pos + b * Vector3(0.0, ht, 0.0)
			for k in 6:
				var th := k * TAU / 6.0 + rng.randf_range(-0.2, 0.2)
				var rot := b * Basis(Vector3.UP, th) * Basis(Vector3.BACK, deg_to_rad(-24.0 + rng.randf_range(-6.0, 6.0)))
				t_palma.append(Transform3D(rot, topo + rot * Vector3(1.15, 0.0, 0.0)))
		elif h < 20.0:
			# árvore de copa redonda
			var ht2 := rng.randf_range(2.4, 4.0)
			t_tronco.append(Transform3D(Basis.from_scale(Vector3(1.3, ht2, 1.3)), pos + Vector3(0.0, ht2 * 0.5, 0.0)))
			var s := rng.randf_range(1.8, 2.8)
			t_copa.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * 0.85, s)),
				pos + Vector3(0.0, ht2 + s * 0.5, 0.0)))
		elif h < 30.0:
			# pinheiro
			var hp := rng.randf_range(5.0, 9.0)
			t_tronco.append(Transform3D(Basis.from_scale(Vector3(1.0, 1.5, 1.0)), pos + Vector3(0.0, 0.75, 0.0)))
			t_pinho.append(Transform3D(Basis.from_scale(Vector3(hp * 0.28, hp, hp * 0.28)),
				pos + Vector3(0.0, 1.0 + hp * 0.5, 0.0)))
		else:
			feitas -= 1

	# pedras
	for i in 70:
		var a2 := rng.randf() * TAU
		var r2 := sqrt(rng.randf()) * R_ILHA * 0.95
		var x2 := cos(a2) * r2
		var z2 := sin(a2) * r2
		var h2 := _altura(x2, z2)
		if h2 < 0.4 or Vector2(x2, z2).distance_to(Vector2(spawn.x, spawn.z)) < 8.0 or _perto_de_marcos(x2, z2, 8.0):
			continue
		var e := rng.randf_range(0.6, 2.2)
		t_pedra.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(e, e * rng.randf_range(0.4, 0.9), e)),
			Vector3(x2, h2 - 0.1, z2)))

	var mat_tronco := StandardMaterial3D.new()
	mat_tronco.albedo_color = Color(0.40, 0.28, 0.18)
	mat_tronco.roughness = 1.0
	var mat_folha := StandardMaterial3D.new()
	mat_folha.albedo_color = Color(0.20, 0.55, 0.25)
	mat_folha.roughness = 1.0
	mat_folha.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_copa := StandardMaterial3D.new()
	mat_copa.albedo_color = Color(0.18, 0.46, 0.20)
	mat_copa.roughness = 1.0
	var mat_pinho := StandardMaterial3D.new()
	mat_pinho.albedo_color = Color(0.10, 0.32, 0.20)
	mat_pinho.roughness = 1.0
	var mat_pedra := StandardMaterial3D.new()
	mat_pedra.albedo_color = Color(0.48, 0.47, 0.50)
	mat_pedra.roughness = 1.0

	var m_tronco := CylinderMesh.new()
	m_tronco.top_radius = 0.13
	m_tronco.bottom_radius = 0.2
	m_tronco.height = 1.0
	m_tronco.radial_segments = 6
	var m_folha := BoxMesh.new()
	m_folha.size = Vector3(2.3, 0.04, 0.55)
	var m_copa := SphereMesh.new()
	m_copa.radius = 1.0
	m_copa.height = 2.0
	m_copa.radial_segments = 7
	m_copa.rings = 4
	var m_pinho := CylinderMesh.new()
	m_pinho.top_radius = 0.0
	m_pinho.bottom_radius = 1.0
	m_pinho.height = 1.0
	m_pinho.radial_segments = 7
	var m_pedra := SphereMesh.new()
	m_pedra.radius = 1.0
	m_pedra.height = 2.0
	m_pedra.radial_segments = 6
	m_pedra.rings = 3

	_multimesh(m_tronco, mat_tronco, t_tronco)
	_multimesh(m_folha, mat_folha, t_palma)
	_multimesh(m_copa, mat_copa, t_copa)
	_multimesh(m_pinho, mat_pinho, t_pinho)
	_multimesh(m_pedra, mat_pedra, t_pedra)


# ---------------------------------------------------------------- ambiente e jogador

func _montar_ambiente() -> void:
	var sky := Sky.new()
	if ResourceLoader.exists(PANORAMA_DIA):
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = load(PANORAMA_DIA)
		sky.sky_material = pm
	else:
		var p := ProceduralSkyMaterial.new()
		p.sky_top_color = Color(0.22, 0.42, 0.78)
		p.sky_horizon_color = Color(0.95, 0.74, 0.58)
		p.sky_curve = 0.18
		p.ground_horizon_color = Color(0.95, 0.74, 0.58)
		p.ground_bottom_color = Color(0.25, 0.30, 0.40)
		sky.sky_material = p

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.76, 0.68)
	env.fog_density = 0.0009 if MAPA_V2 else 0.0016
	env.fog_sky_affect = 0.4
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-17.0, -32.0, 0.0)
	sol.light_color = Color(1.0, 0.84, 0.66)
	sol.light_energy = 1.4
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 140.0
	add_child(sol)

	camera = Camera3D.new()
	camera.far = 3000.0
	camera.fov = 65.0
	add_child(camera)


func _criar_jogador(p: Vector3) -> void:
	jogador = CharacterBody3D.new()
	jogador.collision_layer = 2
	jogador.collision_mask = 1
	jogador.floor_max_angle = deg_to_rad(52.0)
	jogador.floor_snap_length = 0.45
	jogador.position = p
	add_child(jogador)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0, 0.9, 0)
	jogador.add_child(col)

	visual = Node3D.new()
	jogador.add_child(visual)
	humano = HumanoScript.new()
	humano.tipo = tipo
	visual.add_child(humano)

	# câmera de terceira pessoa (SpringArm evita atravessar o chão)
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	spring = SpringArm3D.new()
	spring.spring_length = DIST_CAMERA
	spring.margin = 0.3
	spring.collision_mask = 1
	var esf := SphereShape3D.new()
	esf.radius = 0.3
	spring.shape = esf
	cam_pivot.add_child(spring)


func _restaurar_posicao() -> void:
	var p = Global.dados.get("pos", null)
	if CARREGAR_NO_PILAR and Global.pilar_ativado(str(Global.dados.get("spawn_id", ""))):
		respawnar()
	elif p is Array and p.size() == 3:
		var v := Vector3(float(p[0]), float(p[1]), float(p[2]))
		if Vector2(v.x, v.z).length() < R_ILHA * 1.02:
			jogador.global_position = v + Vector3(0.0, 0.5, 0.0)
	visual.rotation_degrees.y = rad_to_deg(yaw_inicial) + 180.0


func _iniciar_autosave() -> void:
	var t := Timer.new()
	t.wait_time = 15.0
	t.autostart = true
	t.timeout.connect(_autosalvar)
	add_child(t)


func _autosalvar() -> void:
	if modo != Modo.JOGO:
		return
	var p := jogador.global_position
	Global.dados["pos"] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	Global.salvar()


func _tocar_loop(lista: Array, volume: float) -> void:
	var p := AudioStreamPlayer.new()
	add_child(p)
	for caminho in lista:
		if ResourceLoader.exists(caminho):
			p.stream = load(caminho)
			break
	if p.stream == null:
		return
	p.finished.connect(p.play)
	p.volume_db = -60.0
	p.play()
	create_tween().tween_property(p, "volume_db", volume, 3.0)


# ---------------------------------------------------------------- pilares e sombras

# usado pela vegetação: não plantar em cima do pilar nem das sombras
func _perto_de_marcos(x: float, z: float, raio: float) -> bool:
	var p := Vector2(x, z)
	if MAPA_V2 and mapa != null:
		for lista in [MAPA_TRILHA, MAPA_TRILHA_TOPO, MAPA_TRILHA_MATA]:        # o caminho de terra fica sem árvores
			for i in range(lista.size() - 1):
				if _dist_seg(p, lista[i], lista[i + 1]) < 4.5:
					return true
		if _dist_seg(p, MAPA_ACORDAR, MAPA_PILAR) < 7.0:      # a linha de visão da praia até o Pilar fica livre
			return true
		var ant := MAPA_CHEFE
		for q in MAPA_ESTRADA:
			if _dist_seg(p, ant, q) < 4.5:
				return true
			ant = q
		if _dist_seg(p, ant, MAPA_COLINA) < 4.5:
			return true
	for zl in zonas_livres:
		if p.distance_to(Vector2(zl.x, zl.y)) < zl.z:
			return true
	for q in estrada:
		if p.distance_to(Vector2(q.x, q.z)) < 5.0:
			return true
	if p.distance_to(Vector2(cidade_pos.x, cidade_pos.z)) < 24.0:     # área da cidade sem árvores
		return true
	return p.distance_to(Vector2(pilar_pos.x, pilar_pos.z)) < raio \
		or p.distance_to(Vector2(sombras_pos.x, sombras_pos.z)) < raio + 2.0 \
		or p.distance_to(Vector2(chefe_pos.x, chefe_pos.z)) < raio + 4.0


# volta ao último pilar ativado (ou à praia, se nenhum). Também serve para derrota.
func respawnar() -> void:
	jogador.global_position = Global.posicao_spawn(spawn) + Vector3(0.0, 1.0, 0.0)
	jogador.velocity = Vector3.ZERO



# ================================================================ MAPA REAL (v2)
# Tudo aqui só roda com MAPA_V2 = true. A ilha antiga continua intacta acima.

const MAPA_ACORDAR := Vector2(-1790.0, 452.0)     # onde o protagonista acorda: uma pequena ilha perto da costa
const MAPA_PRAIA := Vector2(-1706.0, 452.0)       # a praia compacta, do outro lado da água rasa
const MAPA_PILAR := Vector2(-1652.0, 446.0)       # Pilar da Deusa: na primeira subida, logo depois da praia
const MAPA_TOPO := Vector2(-1614.0, 420.0)        # mirante logo acima do Pilar (panorama)
const MAPA_SOMBRAS := Vector2(-1626.0, 520.0)     # emboscada dos monstros menores: no trecho curto de mata, depois do Pilar
const MAPA_CHEFE := Vector2(-1596.0, 556.0)       # clareira no fim do trecho de mata: o mini-chefe surge aqui
const MAPA_FLORESTA := Vector2(-1650.0, 607.0)    # centro da floresta costeira (logo depois da areia)
const MAPA_TRILHA := [                            # caminho de terra: da praia até o Pilar, subindo em curva suave
	Vector2(-1698.0, 456.0), Vector2(-1680.0, 468.0), Vector2(-1662.0, 462.0), Vector2(-1652.0, 446.0),
]
const MAPA_TRILHA_MATA := [                       # ramal curto de terra que sai do Pilar e entra na floresta costeira
	Vector2(-1652.0, 446.0), Vector2(-1644.0, 484.0), Vector2(-1626.0, 520.0), Vector2(-1596.0, 556.0),
]
const MAPA_TRILHA_TOPO := [                       # do Pilar até o mirante
	Vector2(-1652.0, 446.0), Vector2(-1640.0, 430.0), Vector2(-1626.0, 434.0), Vector2(-1614.0, 420.0),
]
# paredões naturais: fecham a área inicial (o mar fecha o lado oeste); sobra só a saída da estrada, a leste
const MURO_NORTE := [
	Vector2(-1830.0, 398.0), Vector2(-1700.0, 398.0), Vector2(-1612.0, 336.0), Vector2(-1420.0, 326.0),
	Vector2(-1420.0, 520.0), Vector2(-1330.0, 540.0),
]
const MURO_SUL := [
	Vector2(-1830.0, 515.0), Vector2(-1730.0, 515.0), Vector2(-1700.0, 560.0), Vector2(-1690.0, 628.0),
	Vector2(-1560.0, 636.0), Vector2(-1420.0, 628.0), Vector2(-1330.0, 640.0),
]
const MAPA_COLINA := Vector2(-944.0, 500.0)       # colina da Apresentação de Fecúndia
const MAPA_CIDADE := Vector2(100.0, 150.0)        # centro de Vindemia (planície do Centro)
const MAPA_PONTE_Z := 120.0                       # a ponte atravessa o rio principal nesta linha
const MAPA_ESTRADA := [                           # caminhada até a colina (só terra, inclinação máx. ~8 graus)
	Vector2(-1530.0, 566.0), Vector2(-1470.0, 578.0), Vector2(-1410.0, 592.0), Vector2(-1350.0, 604.0), Vector2(-1290.0, 626.0),
	Vector2(-1240.0, 636.0), Vector2(-1160.0, 556.0), Vector2(-1080.0, 476.0), Vector2(-1010.0, 488.0),
]
const DENS_REGIAO := [0.12, 0.02, 0.10, 0.90, 0.08, 0.14, 0.75, 0.15, 0.08]    # árvores por região (N, NE, L, SE, S, SO, O, CO, C)

var zonas_livres: Array[Vector3] = []             # (x, z, raio): sem árvores
var ultimo_seguro := Vector3.ZERO
var seguro_prox := 0.0
var ponte_corpo: StaticBody3D = null


func _carregar_mapa_v2() -> void:
	mapa = MapaV2.new()
	if not mapa.carregar(MAPA_DADOS):
		mapa = null
		push_error("MAPA_V2 ligado, mas os dados do mapa não foram achados. Coloque fecundia_dados.bin em res://modelos/.")
		return
	_ajustar_terreno_inicial()
	R_ILHA = 2000.0
	COLINA_ALVO = MAPA_COLINA
	CENTRO_CIDADE = MAPA_CIDADE
	zonas_livres = [
		Vector3(MAPA_ACORDAR.x, MAPA_ACORDAR.y, 14.0), Vector3(MAPA_PILAR.x, MAPA_PILAR.y, 24.0),
		Vector3(MAPA_SOMBRAS.x, MAPA_SOMBRAS.y, 7.0), Vector3(MAPA_CHEFE.x, MAPA_CHEFE.y, 24.0),
			Vector3(MAPA_TOPO.x, MAPA_TOPO.y, 30.0),
		Vector3(MAPA_COLINA.x, MAPA_COLINA.y, 26.0), Vector3(-276.0, MAPA_PONTE_Z, 70.0),
		Vector3(MAPA_CIDADE.x, MAPA_CIDADE.y, 150.0),
	]


# Relevo da área inicial: enseada baixa com praia compacta, caminho em curvas até o terraço do Pilar,
# arena plana e paredões de penhasco nas laterais. Mexe só aqui; o resto do mapa fica como está.
func _ajustar_terreno_inicial() -> void:
	var h_cume := mapa.altura(MAPA_TOPO.x, MAPA_TOPO.y)
	var h_praia := 2.2
	var h_pilar := 9.5
	mapa.aplainar(MAPA_PILAR.x, MAPA_PILAR.y, 8.0, 20.0, h_pilar)
	mapa.aplainar(MAPA_PRAIA.x, MAPA_PRAIA.y, 14.0, 36.0, h_praia)
	# ilhota onde ele acorda e faixa de água rasa (uns 45 cm) até a praia: dá para atravessar andando
	mapa.aplainar(MAPA_ACORDAR.x, MAPA_ACORDAR.y, 11.0, 22.0, 0.8)
	mapa.trilha([Vector2(MAPA_ACORDAR.x + 22.0, MAPA_ACORDAR.y), Vector2(-1742.0, MAPA_ACORDAR.y)], [-0.45, -0.45], 10.0, 22.0)
	# caminho: sobe de forma contínua da praia ao Pilar (altura proporcional ao comprimento andado)
	var comp := 0.0
	var alt: Array = [h_praia]
	for i in range(MAPA_TRILHA.size() - 1):
		comp += MAPA_TRILHA[i].distance_to(MAPA_TRILHA[i + 1])
		alt.append(comp)
	for i in range(alt.size()):
		alt[i] = lerpf(h_praia, h_pilar, alt[i] / comp) if i > 0 else h_praia
	mapa.trilha(MAPA_TRILHA, alt, 4.0, 16.0)
	var comp2 := 0.0
	var alt2: Array = [h_pilar]
	for i in range(MAPA_TRILHA_TOPO.size() - 1):
		comp2 += MAPA_TRILHA_TOPO[i].distance_to(MAPA_TRILHA_TOPO[i + 1])
		alt2.append(comp2)
	for i in range(1, alt2.size()):
		alt2[i] = lerpf(h_pilar, h_cume, alt2[i] / comp2)
	mapa.trilha(MAPA_TRILHA_TOPO, alt2, 4.0, 14.0)
	# ramal da mata: sai do caminho do Pilar e desce suave até a clareira do mini-chefe (inclinação máx. ~8 graus)
	var m0: Vector2 = MAPA_TRILHA_MATA[0]
	var h_m0 := mapa.altura(m0.x, m0.y)
	var comp3 := 0.0
	for i in range(MAPA_TRILHA_MATA.size() - 1):
		comp3 += MAPA_TRILHA_MATA[i].distance_to(MAPA_TRILHA_MATA[i + 1])
	var h_m1 := clampf(mapa.altura(MAPA_CHEFE.x, MAPA_CHEFE.y), h_m0 - 0.12 * comp3, h_m0 + 0.12 * comp3)
	var alt3: Array = [h_m0]
	var c3 := 0.0
	for i in range(1, MAPA_TRILHA_MATA.size()):
		c3 += MAPA_TRILHA_MATA[i - 1].distance_to(MAPA_TRILHA_MATA[i])
		alt3.append(lerpf(h_m0, h_m1, c3 / comp3))
	mapa.trilha(MAPA_TRILHA_MATA, alt3, 4.0, 12.0)
	mapa.aplainar(MAPA_CHEFE.x, MAPA_CHEFE.y, 16.0, 34.0, h_m1)      # clareira onde o mini-chefe surge
	# paredões (penhascos) nas laterais: o jogador só segue pelo caminho
	mapa.muralha(MURO_NORTE, false, 15.0, 26.0, 70.0)
	mapa.muralha(MURO_SUL, true, 15.0, 26.0, 70.0)
	mapa.reagua(-1960.0, -1000.0, 250.0, 760.0)


func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# perto do ramal de terra que entra na mata (de 4 a 38 m de cada lado)
func _na_mata(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	for i in range(MAPA_TRILHA_MATA.size() - 1):
		if _dist_seg(p, MAPA_TRILHA_MATA[i], MAPA_TRILHA_MATA[i + 1]) < 38.0:
			return true
	if p.distance_to(MAPA_PILAR) < 60.0 and p.x > MAPA_PILAR.x + 8.0:      # a mata começa logo atrás do Pilar
		return true
	return p.distance_to(MAPA_CHEFE) < 40.0


func _p3(v: Vector2) -> Vector3:
	return Vector3(v.x, _altura(v.x, v.y), v.y)


# carrega o .glb: relevo (com colisão), rios, lagos e mar
func _montar_mapa_v2() -> void:
	var cena = load(MAPA_GLB)
	if cena == null:
		push_error("Não achei " + MAPA_GLB + " (coloque o arquivo em res://modelos/)")
		return
	var raiz: Node3D = cena.instantiate()
	raiz.name = "MapaFecundia"
	add_child(raiz)
	var mats_reg := {}
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		if str(n.name).begins_with("Agua"):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			# refaz a malha: aplica os ajustes de relevo da área inicial (a altura vem de `mapa`) e, na paleta natural,
			# usa faces planas (estilo low-poly) com a cor da região
			var antiga: Mesh = n.mesh
			var nova := ArrayMesh.new()
			var gt: Transform3D = n.global_transform
			for si in antiga.get_surface_count():
				var mat_orig: Material = antiga.surface_get_material(si)
				var nome_mat := str(mat_orig.resource_name)
				var arr := antiga.surface_get_arrays(si)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for vi in vs.size():
					var wv: Vector3 = gt * vs[vi]
					var ny := mapa.altura(wv.x, wv.z)
					if absf(ny - wv.y) > 0.001:
						vs[vi].y += ny - wv.y
				arr[Mesh.ARRAY_VERTEX] = vs
				var st := SurfaceTool.new()
				st.create_from_arrays(arr)
				st.deindex()
				st.generate_normals()
				if MAPA_COR_ORIGINAL:
					st.set_material(mat_orig)
				else:
					if not mats_reg.has(nome_mat):
						mats_reg[nome_mat] = _material_regiao(nome_mat)
					st.set_material(mats_reg[nome_mat])
				st.commit(nova)
			n.mesh = nova
			n.create_trimesh_collision()
	_montar_mar_mapa()
	_montar_ponte()


# paleta natural por região (cor da planície, cor das partes altas, faixa de areia, flores)
const SHADER_RELEVO := """
shader_type spatial;
uniform vec3 cor_a : source_color = vec3(0.4, 0.6, 0.3);
uniform vec3 cor_b : source_color = vec3(0.5, 0.5, 0.5);
uniform float h_ini = 30.0;
uniform float h_fim = 90.0;
uniform float areia = 0.0;
uniform vec3 areia_c = vec3(0.0, 0.0, 0.0);
uniform float flores = 0.0;
uniform vec3 cor_areia : source_color = vec3(0.89, 0.80, 0.58);
uniform vec3 cor_rocha : source_color = vec3(0.46, 0.44, 0.44);
uniform vec3 f1 : source_color = vec3(0.95, 0.55, 0.70);
uniform vec3 f2 : source_color = vec3(0.98, 0.88, 0.35);
uniform vec3 f3 : source_color = vec3(0.95, 0.95, 0.95);
uniform vec3 cor_terra : source_color = vec3(0.66, 0.52, 0.33);
uniform vec4 trilha[16];
uniform int n_trilha = 0;
varying vec3 wp;
float hs(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float k = hs(floor(wp.xz / 7.0));
	vec3 c = mix(cor_a, cor_b, smoothstep(h_ini, h_fim, wp.y + k * 8.0));
	if (areia > 0.5 && (wp.y < 1.0 + k * 0.5 || (wp.y < 4.6 + k * 0.7 && length(wp.xz - areia_c.xy) < areia_c.z + k * 10.0))) { c = cor_areia; }
	if (flores > 0.5 && k > 0.93) {
		float q = hs(floor(wp.xz / 7.0) + 3.7);
		c = q < 0.33 ? f1 : (q < 0.66 ? f2 : f3);
	}
	c = mix(c, cor_rocha, smoothstep(0.82, 0.66, nw.y));
	if (n_trilha > 0) {        // caminho de terra batida
		float dt = 1.0e9;
		for (int i = 0; i < 16; i++) {
			if (i >= n_trilha) { break; }
			vec2 a = trilha[i].xy;
			vec2 ab = trilha[i].zw - a;
			float t = clamp(dot(wp.xz - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
			dt = min(dt, length(wp.xz - (a + ab * t)));
		}
		float larg = 1.25 + 0.4 * hs(floor(wp.xz / 2.5) + 9.1);
		c = mix(c, cor_terra * (0.92 + 0.16 * hs(floor(wp.xz / 1.6))), 1.0 - smoothstep(larg - 0.18, larg, dt));
	}
	c *= 0.90 + 0.2 * k;
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

const PALETA_REGIAO := {
	"Regiao_Norte":        [Color(0.42, 0.52, 0.36), Color(0.50, 0.52, 0.56), 40.0, 100.0, 0.0, 0.0],
	"Regiao_Nordeste":     [Color(0.80, 0.68, 0.28), Color(0.62, 0.58, 0.34), 60.0, 120.0, 0.0, 0.0],
	"Regiao_Leste":        [Color(0.45, 0.54, 0.22), Color(0.50, 0.50, 0.32), 60.0, 120.0, 0.0, 0.0],
	"Regiao_Sudeste":      [Color(0.16, 0.38, 0.17), Color(0.34, 0.44, 0.28), 60.0, 120.0, 0.0, 0.0],
	"Regiao_Sul":          [Color(0.50, 0.68, 0.34), Color(0.52, 0.56, 0.40), 60.0, 120.0, 0.0, 1.0],
	"Regiao_Sudoeste":     [Color(0.40, 0.60, 0.30), Color(0.50, 0.52, 0.40), 50.0, 110.0, 1.0, 0.0],
	"Regiao_Oeste":        [Color(0.20, 0.46, 0.28), Color(0.40, 0.50, 0.34), 50.0, 110.0, 1.0, 0.0],
	"Regiao_Centro_Oeste": [Color(0.58, 0.54, 0.36), Color(0.52, 0.48, 0.42), 50.0, 110.0, 0.0, 0.0],
	"Regiao_Centro":       [Color(0.52, 0.64, 0.34), Color(0.52, 0.56, 0.40), 60.0, 120.0, 0.0, 0.0],
}


func _material_regiao(nome: String) -> Material:
	var pal = PALETA_REGIAO.get(nome, PALETA_REGIAO["Regiao_Centro"])
	var sh := Shader.new()
	sh.code = SHADER_RELEVO
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("cor_a", pal[0])
	m.set_shader_parameter("cor_b", pal[1])
	m.set_shader_parameter("h_ini", pal[2])
	m.set_shader_parameter("h_fim", pal[3])
	m.set_shader_parameter("areia", pal[4])
	m.set_shader_parameter("flores", pal[5])
	m.set_shader_parameter("areia_c", Vector3(MAPA_PRAIA.x, MAPA_PRAIA.y, 30.0))     # a praia é só um trecho compacto
	var seg := PackedVector4Array()
	for lista in [MAPA_TRILHA, MAPA_TRILHA_TOPO, MAPA_TRILHA_MATA]:
		for i in range(lista.size() - 1):
			var a: Vector2 = lista[i]
			var b: Vector2 = lista[i + 1]
			seg.append(Vector4(a.x, a.y, b.x, b.y))
	var n_seg := seg.size()
	while seg.size() < 16:
		seg.append(Vector4())
	m.set_shader_parameter("trilha", seg)
	m.set_shader_parameter("n_trilha", n_seg)
	return m


# oceano ao redor do mapa (o mar de dentro já vem no .glb); o material serve ao _process (ondas)
func _montar_mar_mapa() -> void:
	mat_mar = StandardMaterial3D.new()
	mat_mar.albedo_color = Color(0.05, 0.25, 0.55, 0.8)
	mat_mar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_mar.roughness = 0.08
	mat_mar.metallic = 0.15
	var rr := FastNoiseLite.new()
	rr.frequency = 0.02
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.noise = rr
	mat_mar.normal_enabled = true
	mat_mar.normal_texture = nt
	mat_mar.normal_scale = 0.6
	mat_mar.uv1_scale = Vector3(60, 60, 1)
	var m := 2048.0
	var g := 9000.0
	# quatro faixas em volta do quadrado do mapa
	var faixas := [
		[Vector2(-g, -g), Vector2(-m, g)],       # oeste
		[Vector2(m, -g), Vector2(g, g)],         # leste
		[Vector2(-m, -g), Vector2(m, -m)],       # norte
		[Vector2(-m, m), Vector2(m, g)],         # sul
	]
	for f in faixas:
		var pl := PlaneMesh.new()
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		pl.size = b - a
		var mi := MeshInstance3D.new()
		mi.mesh = pl
		mi.material_override = mat_mar
		mi.position = Vector3((a.x + b.x) * 0.5, -0.05, (a.y + b.y) * 0.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


# ponte de madeira low-poly sobre o rio principal (o rio tem ~50 m de largura e ~1,2 m de fundo aqui)
func _montar_ponte() -> void:
	var z := MAPA_PONTE_Z
	var x0 := -320.0
	var x1 := -232.0
	var y0 := _altura(x0, z) + 0.12
	var y1 := _altura(x1, z) + 0.12
	var comp := Vector2(x1 - x0, y1 - y0).length()
	var ang := atan2(y1 - y0, x1 - x0)
	var largura := 4.2
	var centro := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z)

	var mat_tab := StandardMaterial3D.new()
	mat_tab.albedo_color = Color(0.55, 0.38, 0.22)
	mat_tab.roughness = 1.0
	var mat_viga := StandardMaterial3D.new()
	mat_viga.albedo_color = Color(0.36, 0.24, 0.14)
	mat_viga.roughness = 1.0

	ponte_corpo = StaticBody3D.new()
	ponte_corpo.name = "PonteRio"
	ponte_corpo.position = centro
	ponte_corpo.rotation = Vector3(0.0, 0.0, ang)       # inclinada para acompanhar as duas margens
	add_child(ponte_corpo)

	# piso (tábuas em faixas, só visual) + colisão única
	var n_tab := int(comp / 0.9)
	var tab_c := comp / n_tab
	for i in n_tab:
		var mt := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(tab_c - 0.07, 0.22, largura)
		mt.mesh = bx
		mt.material_override = mat_tab if i % 2 == 0 else mat_viga
		mt.position = Vector3(-comp * 0.5 + tab_c * (i + 0.5), 0.0, 0.0)
		ponte_corpo.add_child(mt)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(comp, 0.5, largura)
	col.shape = sh
	col.position = Vector3(0.0, -0.14, 0.0)
	ponte_corpo.add_child(col)

	# vigas laterais, corrimãos e postes (com colisão nos corrimãos para ninguém cair do lado)
	for lado in [-1.0, 1.0]:
		var zz: float = lado * (largura * 0.5 - 0.1)
		var viga := MeshInstance3D.new()
		var bv := BoxMesh.new()
		bv.size = Vector3(comp, 0.35, 0.2)
		viga.mesh = bv
		viga.material_override = mat_viga
		viga.position = Vector3(0.0, -0.22, zz)
		ponte_corpo.add_child(viga)
		var rail := MeshInstance3D.new()
		var br := BoxMesh.new()
		br.size = Vector3(comp, 0.12, 0.14)
		rail.mesh = br
		rail.material_override = mat_viga
		rail.position = Vector3(0.0, 1.0, zz)
		ponte_corpo.add_child(rail)
		var cr := CollisionShape3D.new()
		var sr := BoxShape3D.new()
		sr.size = Vector3(comp, 1.2, 0.2)
		cr.shape = sr
		cr.position = Vector3(0.0, 0.55, zz)
		ponte_corpo.add_child(cr)
		var n_poste := int(comp / 5.5) + 1
		for k in n_poste + 1:
			var poste := MeshInstance3D.new()
			var bp := BoxMesh.new()
			bp.size = Vector3(0.22, 1.2, 0.22)
			poste.mesh = bp
			poste.material_override = mat_viga
			poste.position = Vector3(-comp * 0.5 + comp * k / float(n_poste), 0.5, zz)
			ponte_corpo.add_child(poste)

	# pilares de madeira dentro do rio (do leito até o piso)
	var xp := x0 + 20.0
	while xp < x1 - 14.0:
		var yb := _altura(xp, z)
		var ys: float = lerpf(y0, y1, (xp - x0) / (x1 - x0))
		if yb < ys - 0.8:
			for lado2 in [-1.0, 1.0]:
				var pil := MeshInstance3D.new()
				var cil := CylinderMesh.new()
				cil.top_radius = 0.28
				cil.bottom_radius = 0.34
				cil.height = ys - yb + 0.2
				cil.radial_segments = 6
				pil.mesh = cil
				pil.material_override = mat_viga
				pil.position = Vector3(xp, (ys + yb) * 0.5 - 0.1, z + lado2 * (largura * 0.5 - 0.5))
				add_child(pil)
		xp += 12.0


# árvores e pedras do mapa, por região e por pedaço de 512 m (cada pedaço some ao longe)
func _plantar_mapa() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE + 5
	var mat_tronco := StandardMaterial3D.new()
	mat_tronco.albedo_color = Color(0.40, 0.28, 0.18)
	mat_tronco.roughness = 1.0
	var mat_folha := StandardMaterial3D.new()
	mat_folha.albedo_color = Color(0.20, 0.55, 0.25)
	mat_folha.roughness = 1.0
	mat_folha.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_copa := StandardMaterial3D.new()
	mat_copa.albedo_color = Color(0.18, 0.46, 0.20)
	mat_copa.roughness = 1.0
	var mat_pinho := StandardMaterial3D.new()
	mat_pinho.albedo_color = Color(0.10, 0.32, 0.20)
	mat_pinho.roughness = 1.0
	var mat_pedra := StandardMaterial3D.new()
	mat_pedra.albedo_color = Color(0.48, 0.47, 0.50)
	mat_pedra.roughness = 1.0
	var m_tronco := CylinderMesh.new()
	m_tronco.top_radius = 0.13
	m_tronco.bottom_radius = 0.2
	m_tronco.height = 1.0
	m_tronco.radial_segments = 6
	var m_folha := BoxMesh.new()
	m_folha.size = Vector3(2.3, 0.04, 0.55)
	var m_copa := SphereMesh.new()
	m_copa.radius = 1.0
	m_copa.height = 2.0
	m_copa.radial_segments = 7
	m_copa.rings = 4
	var m_pinho := CylinderMesh.new()
	m_pinho.top_radius = 0.0
	m_pinho.bottom_radius = 1.0
	m_pinho.height = 1.0
	m_pinho.radial_segments = 7
	var m_pedra := SphereMesh.new()
	m_pedra.radius = 1.0
	m_pedra.height = 2.0
	m_pedra.radial_segments = 6
	m_pedra.rings = 3

	for cj in 8:
		for ci in 8:
			var cx0 := -2048.0 + ci * 512.0
			var cz0 := -2048.0 + cj * 512.0
			var c0 := Vector3(cx0 + 256.0, 0.0, cz0 + 256.0)
			var t_tronco: Array[Transform3D] = []
			var t_palma: Array[Transform3D] = []
			var t_copa: Array[Transform3D] = []
			var t_pinho: Array[Transform3D] = []
			var t_pedra: Array[Transform3D] = []
			var tentativas := 1500
			if ci <= 1 and (cj == 4 or cj == 5):
				tentativas = 30000 if ci == 0 else 9000                # a floresta costeira que cerca a área inicial é bem mais densa
			for k in tentativas:
				var x := cx0 + rng.randf() * 512.0
				var z := cz0 + rng.randf() * 512.0
				var rg := mapa.regiao(x, z)
				var dens: float = DENS_REGIAO[rg]
				var h := mapa.altura(x, z)
				if rg == MapaV2.SUDOESTE and h < 7.0:
					dens = 0.35                   # palmeiras na praia
				if h > 5.0 and Vector2(x, z).distance_to(MAPA_FLORESTA) < 450.0 and (rg == MapaV2.SUDOESTE or rg == MapaV2.OESTE):
					dens = 0.7                    # floresta costeira logo depois da areia
				if tentativas > 1500:
					dens = 0.9 if mapa.no_muro(x, z) else dens * 1500.0 / tentativas
				if ci == 0 and _na_mata(x, z):
					dens = 0.9                    # mata fechada dos dois lados do ramal (a emboscada sai daqui)
				if rng.randf() > dens:
					continue
				if mapa.prof_agua(x, z) > 0.0:
					continue
				if h < 0.8 or h > 150.0:
					continue
				if mapa.inclinacao(x, z) > 22.0:
					continue
				if _perto_de_marcos(x, z, 8.0):
					continue
				var pos := Vector3(x, h, z) - c0
				if rg == MapaV2.SUDOESTE and h < 7.0:
					# palmeira de praia
					var ht := rng.randf_range(4.5, 7.5)
					var lean := deg_to_rad(rng.randf_range(2.0, 9.0))
					var al := rng.randf() * TAU
					var b := Basis(Vector3(cos(al), 0.0, sin(al)), lean)
					t_tronco.append(Transform3D(b * Basis.from_scale(Vector3(1.0, ht, 1.0)), pos + b * Vector3(0.0, ht * 0.5, 0.0)))
					var topo := pos + b * Vector3(0.0, ht, 0.0)
					for kk in 5:
						var th := kk * TAU / 5.0 + rng.randf_range(-0.2, 0.2)
						var rot := b * Basis(Vector3.UP, th) * Basis(Vector3.BACK, deg_to_rad(-24.0 + rng.randf_range(-6.0, 6.0)))
						t_palma.append(Transform3D(rot, topo + rot * Vector3(1.15, 0.0, 0.0)))
				elif h > 70.0 or (rg == MapaV2.NORTE and h > 40.0):
					var hp := rng.randf_range(5.0, 9.0)
					t_tronco.append(Transform3D(Basis.from_scale(Vector3(1.0, 1.5, 1.0)), pos + Vector3(0.0, 0.75, 0.0)))
					t_pinho.append(Transform3D(Basis.from_scale(Vector3(hp * 0.28, hp, hp * 0.28)), pos + Vector3(0.0, 1.0 + hp * 0.5, 0.0)))
				else:
					var ht2 := rng.randf_range(2.4, 4.0)
					t_tronco.append(Transform3D(Basis.from_scale(Vector3(1.3, ht2, 1.3)), pos + Vector3(0.0, ht2 * 0.5, 0.0)))
					var s := rng.randf_range(1.8, 2.8)
					t_copa.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * 0.85, s)),
						pos + Vector3(0.0, ht2 + s * 0.5, 0.0)))
			for k in 30:
				var x2 := cx0 + rng.randf() * 512.0
				var z2 := cz0 + rng.randf() * 512.0
				var rg2 := mapa.regiao(x2, z2)
				if rng.randf() > (0.9 if rg2 == MapaV2.NORTE or rg2 == MapaV2.CENTRO_OESTE else 0.3):
					continue
				if mapa.prof_agua(x2, z2) > 0.0 or _perto_de_marcos(x2, z2, 8.0):
					continue
				var h2 := mapa.altura(x2, z2)
				if h2 < 0.4:
					continue
				var e := rng.randf_range(0.8, 2.6)
				t_pedra.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(e, e * rng.randf_range(0.4, 0.9), e)),
					Vector3(x2, h2 - 0.1, z2) - c0))
			_mm_pedaco(m_tronco, mat_tronco, t_tronco, c0)
			_mm_pedaco(m_folha, mat_folha, t_palma, c0)
			_mm_pedaco(m_copa, mat_copa, t_copa, c0)
			_mm_pedaco(m_pinho, mat_pinho, t_pinho, c0)
			_mm_pedaco(m_pedra, mat_pedra, t_pedra, c0)


func _mm_pedaco(malha: Mesh, mat: Material, trs: Array[Transform3D], centro: Vector3) -> void:
	if trs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = trs.size()
	for i in trs.size():
		mm.set_instance_transform(i, trs[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.position = centro
	inst.visibility_range_end = 700.0
	inst.visibility_range_end_margin = 80.0
	add_child(inst)


# afogamento: no mapa real a água funda (mar e rio) devolve o jogador ao último ponto seguro
func _vigiar_agua() -> void:
	if mapa == null or jogador == null:
		return
	var p := jogador.global_position
	var prof := mapa.prof_agua(p.x, p.z)
	var sup := mapa.altura(p.x, p.z) + prof
	if prof > 0.9 and p.y < sup - 0.3:
		jogador.global_position = ultimo_seguro + Vector3(0.0, 0.3, 0.0)
		jogador.velocity = Vector3.ZERO
		return
	if tempo >= seguro_prox and jogador.is_on_floor() and prof < 0.3:
		seguro_prox = tempo + 0.5
		var ok := true
		for k in 6:
			var a := k * TAU / 6.0
			if mapa.prof_agua(p.x + cos(a) * 4.0, p.z + sin(a) * 4.0) > 0.5:
				ok = false
				break
		if ok:
			ultimo_seguro = p
