extends OmniLight3D
## Warm street-lamp flicker: mostly steady sodium light with a rare dip. Cosmetic only.
var base := 1.0
var t := 0.0
var _pool_base: Color
var _pool_ready := false

func _ready() -> void:
	base = light_energy

func _process(dt: float) -> void:
	t -= dt
	if t <= 0.0:
		var dip := randf() < CombatLook.FLICKER_DIP_CHANCE
		t = randf_range(CombatLook.FLICKER_DIP_WAIT.x, CombatLook.FLICKER_DIP_WAIT.y) if dip else randf_range(CombatLook.FLICKER_STEADY_WAIT.x, CombatLook.FLICKER_STEADY_WAIT.y)
		light_energy = base * CombatLook.flicker_mul(dip, randf())
	var pool := get_node_or_null("LightPool") as MeshInstance3D
	if pool and pool.material_override is StandardMaterial3D:
		var m: StandardMaterial3D = pool.material_override
		if not _pool_ready:
			_pool_base = m.albedo_color
			_pool_ready = true
		var k := light_energy / maxf(base, 0.001)
		m.albedo_color = Color(_pool_base.r * k, _pool_base.g * k, _pool_base.b * k, _pool_base.a)
