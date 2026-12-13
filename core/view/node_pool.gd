class_name NodePool
extends RefCounted
## Pre-made view nodes (PAT-PRF-03). Nodes are made once, up front, and shown or hidden; none
## are created or freed during play. When the pool is full, a request takes back the oldest node
## of the lowest priority below its own (effects); nodes with priority NEVER_TAKE (actor
## sprites, which mirror logic entities one to one) are never taken back.

const NEVER_TAKE: int = 1 << 30

## Nodes created over the pool's life (should equal the capacity).
var created: int = 0

var _free: Array[Node] = []
var _used: Array[Node] = []
var _priority: Dictionary = {}
var _order: Dictionary = {}
var _counter: int = 0


## [param factory] returns a new Node; called [param count] times now and never again.
func _init(factory: Callable, count: int) -> void:
	for i: int in range(count):
		var n: Node = factory.call()
		_hide(n)
		_free.append(n)
		created += 1


func size() -> int:
	return _free.size() + _used.size()


func in_use() -> int:
	return _used.size()


func all_nodes() -> Array[Node]:
	var out: Array[Node] = []
	out.append_array(_used)
	out.append_array(_free)
	return out


## A node for a new effect or view, shown, or null if the pool is full of nodes that matter as
## much or more.
func take(priority: int) -> Node:
	var n: Node = null
	if not _free.is_empty():
		n = _free.pop_back()
	else:
		n = _victim(priority)
		if n == null:
			return null
		_used.erase(n)
	_used.append(n)
	_priority[n] = priority
	_order[n] = _counter
	_counter += 1
	_show(n)
	return n


func give_back(n: Node) -> void:
	if not _used.has(n):
		return
	_used.erase(n)
	_priority.erase(n)
	_order.erase(n)
	_hide(n)
	_free.append(n)


func _victim(priority: int) -> Node:
	var best: Node = null
	var best_priority: int = 0
	var best_order: int = 0
	for n: Node in _used:
		var p: int = _priority[n]
		var o: int = _order[n]
		if p >= priority or p >= NEVER_TAKE:
			continue
		if best == null or p < best_priority or (p == best_priority and o < best_order):
			best = n
			best_priority = p
			best_order = o
	return best


static func _hide(n: Node) -> void:
	if n is CanvasItem:
		var c: CanvasItem = n
		c.visible = false


static func _show(n: Node) -> void:
	if n is CanvasItem:
		var c: CanvasItem = n
		c.visible = true
