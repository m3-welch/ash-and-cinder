extends GdUnitTestSuite
## FrameStats ring buffers (PAT-PRF-06): size, wrap, average and worst, CSV.


func test_default_capacity_is_five_minutes() -> void:
	assert_int(FrameStats.new().capacity).is_equal(18000)


func test_ring_wraps_and_keeps_the_newest() -> void:
	var s := FrameStats.new(4)
	for v: int in [10, 20, 30, 40, 50, 60]:
		s.record_frame(v)
		s.record_tick(v)
	assert_int(s.frames_kept()).is_equal(4)
	assert_array(Array(s.frame_times())).is_equal([30, 40, 50, 60])
	assert_array(Array(s.tick_times())).is_equal([30, 40, 50, 60])
	assert_int(s.frame_average(2)).is_equal(55)
	assert_int(s.frame_worst(10)).is_equal(60)
	assert_int(s.tick_average(4)).is_equal(45)


func test_empty_stats_are_zero() -> void:
	var s := FrameStats.new(8)
	assert_int(s.frame_average(120)).is_equal(0)
	assert_int(s.tick_worst(120)).is_equal(0)


func test_csv_has_a_row_per_kept_frame() -> void:
	var s := FrameStats.new(3)
	for i: int in range(5):
		s.record_frame(16667, 1048576 * 100, 1048576 * 50, 1250)
	var lines: PackedStringArray = s.to_csv().strip_edges().split("\n")
	assert_int(lines.size()).is_equal(4)
	assert_str(lines[0]).is_equal("frame,frame_ms,mem_static_mb,mem_video_mb,view_ms")
	assert_str(lines[1]).is_equal("2,16.667,100.00,50.00,1.250")


func test_view_time_average_and_worst() -> void:
	var s := FrameStats.new(10)
	for v: int in [1000, 3000, 2000]:
		s.record_frame(16667, 0, 0, v)
	assert_int(s.view_average(3)).is_equal(2000)
	assert_int(s.view_worst(3)).is_equal(3000)
