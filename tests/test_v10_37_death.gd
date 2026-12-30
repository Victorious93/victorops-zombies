extends GutTest
## v10.37: no bead / pixel / box look on hits and kills. Gibs are a blood spray (no rigid bodies),
## a kill no longer throws the neon spark burst or bloom, and corpses sink at the end.

func test_gibs_spawn_no_rigid_bodies():
	var fx := Fx.new(); add_child_autofree(fx)
	fx.gibs(Vector3.ZERO, 9)
	var bodies := 0
	for c in fx.get_children():
		if c is RigidBody3D: bodies += 1
	assert_eq(bodies, 0, "no box gibs")

func test_kill_burst_has_no_neon_pop():
	var fx := Fx.new(); add_child_autofree(fx)
	var n: int = fx.kills_pop
	var b: int = fx.kills_burst
	fx.kill_burst(Vector3.ZERO, false)
	fx.kill_burst(Vector3.ZERO, true)
	assert_eq(fx.kills_pop, n, "no neon kill bloom")
	assert_eq(fx.kills_burst, b + 2, "kill counter still counts")
	for c in fx.get_children():
		assert_false(c.is_in_group("fx_pop"), "no bloom quad")

func test_corpse_sinks_late():
	assert_true(Zombie.DEATH_SINK_TIME <= 1.2, "body lies for most of its time before sinking")
	var src := FileAccess.get_file_as_string("res://scripts/game/zombie.gd")
	assert_true(src.contains("if t < DEATH_SINK_TIME: global_position.y -= dt * 0.45"), "ragdoll sinks at the end")
