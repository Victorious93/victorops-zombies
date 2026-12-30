extends GutTest
## v10.39 co-op M4 (docs/coop_scope.md): coming back after the Wi-Fi drops, and joining by QR code.

func test_version_is_10_39():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.39.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=49"))
	assert_eq(NetCodec.PROTOCOL, 4, "a phone on 10.38 is turned away instead of misreading HELLO and WELCOME")

func test_camera_permission_on():
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("permissions/camera=true"))

func test_hello_and_welcome_carry_the_token():
	var h := NetCodec.decode(NetCodec.hello("10.39.0", "rook", 12345))
	assert_eq(h.token, 12345); assert_eq(h.char, "rook")
	assert_eq(NetCodec.decode(NetCodec.hello("10.39.0", "rook")).token, 0, "a fresh join has no token")
	var w := NetCodec.decode(NetCodec.welcome(1, 777))
	assert_eq(w.your_id, 1); assert_eq(w.token, 777)

func test_an_older_hello_is_still_read_so_it_can_be_turned_away():
	var old := NetCodec.Writer.new(NetCodec.T.HELLO).u16(3).text("10.38.0").text("rook").bytes()
	var d := NetCodec.decode(old)
	assert_false(d.is_empty(), "the host must see the old version to say why it won't take it")
	assert_eq(d.protocol, 3); assert_eq(d.token, 0)

func test_qr_round_trips_every_level_and_mask():
	for ecc in [QrCode.Ecc.L, QrCode.Ecc.M, QrCode.Ecc.Q, QrCode.Ecc.H]:
		for m in 8:
			var g := QrCode.encode("VictorOps Zombies join 10.0.0.7", ecc, 0, m)
			assert_false(g.is_empty())
			assert_eq(QrCode.decode(g), "VictorOps Zombies join 10.0.0.7", "level %d mask %d" % [ecc, m])

func test_qr_versions_1_to_6():
	for n in [1, 20, 40, 70, 100, 130]:
		var t := "z".repeat(n)
		var g := QrCode.encode(t, QrCode.Ecc.L)
		assert_false(g.is_empty(), "%d bytes fit" % n)
		assert_eq(QrCode.decode(g), t)
	assert_eq(QrCode.encode("z".repeat(200), QrCode.Ecc.H), [], "too long for version 6 says so")

func test_reed_solomon_mends_errors():
	var data := [64, 86, 134, 86, 198, 198, 242, 7, 118, 247, 38, 198, 66, 0, 236, 17]
	var ec := QrCode.rs_encode(data, 10)
	var block := data + ec
	var hurt := block.duplicate()
	hurt[0] ^= 0x55; hurt[7] ^= 0x01; hurt[12] ^= 0xff; hurt[20] ^= 0x10; hurt[25] ^= 0x80
	assert_eq(QrCode.rs_correct(hurt, 10), block, "five errors in a block with ten ec codewords")
	hurt[3] ^= 0x22
	assert_eq(QrCode.rs_correct(hurt, 10), [], "six is one too many")

func test_scan_reads_a_turned_and_mirrored_code():
	var img := QrCode.to_image(QrCode.encode(QrScanner.payload("192.168.4.31")), 5, 6)
	var big := Image.create(img.get_width() + 160, img.get_height() + 120, false, Image.FORMAT_L8)
	big.fill(Color(0.8, 0.8, 0.8)); big.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(90, 40))
	assert_eq(QrScanner.address_in(QrScan.read_image(big)), "192.168.4.31")
	var turned := big.duplicate() as Image; turned.rotate_90(CLOCKWISE)
	assert_eq(QrScanner.address_in(QrScan.read_image(turned)), "192.168.4.31", "turned a quarter")
	var flipped := big.duplicate() as Image; flipped.flip_x()
	assert_eq(QrScanner.address_in(QrScan.read_image(flipped)), "192.168.4.31", "a front camera's mirror")

func test_scanned_text_must_be_a_game_address():
	assert_eq(QrScanner.address_in("VictorOps Zombies join 192.168.1.23"), "192.168.1.23")
	assert_eq(QrScanner.address_in("https://example.com/join 192.168.1.23"), "")
	assert_eq(QrScanner.address_in("VictorOps Zombies join 300.1.1.1"), "")
