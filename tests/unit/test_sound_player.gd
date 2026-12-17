extends ColonyTest
## SoundPlayer keeps the names of what it started only as far back as anybody asks for them.


func test_a_long_session_keeps_only_the_latest_names() -> void:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	player.set_process(false)
	for i: int in SoundPlayer.STARTED_KEPT * 2:
		player._process(5.0)
		assert_true(player.play(&"coin" if i % 2 else &"hit"), "(sound %d starts)" % i)
	player._process(5.0)
	player.play(&"wipe")
	var started: Array[StringName] = player.drain_started()
	assert_eq(started.size(), SoundPlayer.STARTED_KEPT, "the older ones are let go")
	assert_eq(started[-1], &"wipe", "the latest is kept")
