extends GutTest
## v10.23: the Victory Diner is two storeys: an upper floor over the north part with two staircases, version.

func test_version_is_10_24():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.26.0")

func test_upper_floor_clears_every_door_and_frame_below():
	# door frames reach 3.0 m, shop frames 2.9 m, window frames 2.3 m; the deck's underside must sit above them
	assert_gt(FacilityMap.UPPER_Y - 0.2, 3.0 + 0.2)
	assert_gte(FacilityMap.DINER_H - FacilityMap.UPPER_Y, 3.0, "headroom upstairs")

func test_two_staircases_make_a_loop_and_stay_walkable():
	assert_eq(FacilityMap.STAIRS.size(), 2, "up one, down the other")
	var slope := rad_to_deg(atan2(FacilityMap.UPPER_Y, FacilityMap.STAIR_Z0 - FacilityMap.UPPER_Z1))
	assert_lt(slope, 40.0, "under the 45 degree floor and navmesh slope limits")
	assert_gt(absf(FacilityMap.STAIRS[0] - FacilityMap.STAIRS[1]), FacilityMap.STAIR_W + 1.0, "room to pass between them")
	for x: float in FacilityMap.STAIRS:
		assert_lt(x + FacilityMap.STAIR_W * 0.5, -0.35 - 0.2, "the centre route to the north door stays clear")

func test_ceiling_heights():
	assert_eq(FacilityMap.new().ceiling_y(0, 5), FacilityMap.DINER_H)
	var m := FacilityMap.new()
	assert_almost_eq(m.ceiling_y(0, -6), FacilityMap.UPPER_Y - 0.2, 0.001, "under the upper floor")
	assert_eq(m.ceiling_y(0, -6, true), FacilityMap.DINER_H, "above it")
	assert_eq(m.ceiling_y(18, 0), FacilityMap.H, "other rooms keep their height")
	assert_lt(m.lamp_y(0, 0), FacilityMap.DINER_H - 1.0, "lamps hang down from the tall roof")
	assert_almost_eq(m.lamp_y(18, 0), FacilityMap.H - 0.3, 0.001)
	m.free()
