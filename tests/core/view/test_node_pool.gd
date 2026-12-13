extends GdUnitTestSuite
## NodePool (PAT-PRF-03): nodes made up front, priority take-back, actors never taken.

var _pool: NodePool


func before_test() -> void:
	_pool = NodePool.new(func() -> Node: return Node2D.new(), 3)


func after_test() -> void:
	for n: Node in _pool.all_nodes():
		n.free()


func test_nodes_are_made_up_front_and_hidden() -> void:
	assert_int(_pool.created).is_equal(3)
	assert_int(_pool.size()).is_equal(3)
	for n: Node in _pool.all_nodes():
		var c: CanvasItem = n
		assert_bool(c.visible).is_false()


func test_take_shows_and_give_back_hides() -> void:
	var n: Node2D = _pool.take(1)
	assert_bool(n.visible).is_true()
	assert_int(_pool.in_use()).is_equal(1)
	_pool.give_back(n)
	assert_bool(n.visible).is_false()
	assert_int(_pool.in_use()).is_equal(0)


func test_full_pool_takes_back_oldest_lowest_priority() -> void:
	var a: Node = _pool.take(2)
	var b: Node = _pool.take(1)
	var c: Node = _pool.take(1)
	assert_object(_pool.take(1)).is_null()
	var d: Node = _pool.take(3)
	assert_object(d).is_same(b)
	var e: Node = _pool.take(3)
	assert_object(e).is_same(c)
	var f: Node = _pool.take(3)
	assert_object(f).is_same(a)
	assert_int(_pool.created).is_equal(3)


func test_actors_are_never_taken_back() -> void:
	for i: int in range(3):
		_pool.take(NodePool.NEVER_TAKE)
	assert_object(_pool.take(NodePool.NEVER_TAKE)).is_null()
	assert_object(_pool.take(NodePool.NEVER_TAKE + 1)).is_null()
