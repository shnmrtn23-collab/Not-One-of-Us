class_name QR
extends RefCounted
## A small QR code maker for the "scan to join" link: byte mode, low error
## correction, versions 1-5 (up to 106 characters). Follows the layout in
## ISO 18004; checked against a real decoder in tests/web_host_test.gd.

const DATA_BYTES := [0, 19, 34, 55, 80, 108]
const EC_BYTES := [0, 7, 10, 15, 20, 26]


## Rows of booleans (true = dark), or [] if the text is too long.
static func encode(text: String) -> Array:
	var bytes := text.to_utf8_buffer()
	var ver := 0
	for v in range(1, 6):
		if bytes.size() + 2 <= DATA_BYTES[v]:
			ver = v
			break
	if ver == 0:
		return []
	# Bit stream: mode 0100, 8-bit count, the bytes, terminator, padding.
	var bits: Array[int] = []
	_put(bits, 0b0100, 4)
	_put(bits, bytes.size(), 8)
	for b in bytes:
		_put(bits, b, 8)
	var cap: int = DATA_BYTES[ver] * 8
	_put(bits, 0, mini(4, cap - bits.size()))
	while bits.size() % 8 != 0:
		bits.append(0)
	var data: Array[int] = []
	for i in range(0, bits.size(), 8):
		var v := 0
		for j in 8:
			v = (v << 1) | bits[i + j]
		data.append(v)
	var pad := [0xEC, 0x11]
	var k := 0
	while data.size() < DATA_BYTES[ver]:
		data.append(pad[k % 2])
		k += 1
	var all := data.duplicate()
	all.append_array(_rs(data, EC_BYTES[ver]))

	var size := 17 + 4 * ver
	var m := []
	var fn := []
	for y in size:
		var row := []
		var frow := []
		row.resize(size)
		frow.resize(size)
		row.fill(false)
		frow.fill(false)
		m.append(row)
		fn.append(frow)
	var setf := func(x: int, y: int, dark: bool) -> void:
		m[y][x] = dark
		fn[y][x] = true
	for i in size:
		setf.call(6, i, i % 2 == 0)
		setf.call(i, 6, i % 2 == 0)
	for c in [Vector2i(3, 3), Vector2i(size - 4, 3), Vector2i(3, size - 4)]:
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var x: int = c.x + dx
				var y: int = c.y + dy
				if x >= 0 and x < size and y >= 0 and y < size:
					var d := maxi(absi(dx), absi(dy))
					setf.call(x, y, d != 2 and d != 4)
	if ver >= 2:
		var p := size - 7
		for c in [Vector2i(p, p)]:
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					setf.call(c.x + dx, c.y + dy, maxi(absi(dx), absi(dy)) != 1)
	_format(m, fn, size, 0, setf)  # reserve
	setf.call(8, size - 8, true)

	var i := 0
	var right := size - 1
	while right >= 1:
		if right == 6:
			right = 5
		for vert in size:
			for j in 2:
				var x := right - j
				var upward := ((right + 1) & 2) == 0
				var y := size - 1 - vert if upward else vert
				if not fn[y][x] and i < all.size() * 8:
					m[y][x] = ((all[i >> 3] >> (7 - (i & 7))) & 1) == 1
					i += 1
		right -= 2
	# Mask 0: flip where (x + y) is even.
	for y in size:
		for x in size:
			if not fn[y][x] and (x + y) % 2 == 0:
				m[y][x] = not m[y][x]
	_format(m, fn, size, 0, setf)
	return m


## A crisp image of the code with a white border, `scale` pixels a module.
static func image(text: String, scale := 8, border := 4) -> Image:
	var m := encode(text)
	if m.is_empty():
		return null
	var n: int = m.size()
	var side := (n + border * 2) * scale
	var img := Image.create(side, side, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in n:
		for x in n:
			if m[y][x]:
				img.fill_rect(Rect2i((x + border) * scale, (y + border) * scale, scale, scale), Color.BLACK)
	return img


static func _put(bits: Array[int], v: int, n: int) -> void:
	for i in range(n - 1, -1, -1):
		bits.append((v >> i) & 1)


static func _format(_m: Array, _fn: Array, size: int, mask: int, setf: Callable) -> void:
	var data := (1 << 3) | mask  # error correction L = 01
	var rem := data
	for i in 10:
		rem = (rem << 1) ^ ((rem >> 9) * 0x537)
	var b := ((data << 10) | rem) ^ 0x5412
	var bit := func(i: int) -> bool: return ((b >> i) & 1) == 1
	for i in 6:
		setf.call(8, i, bit.call(i))
	setf.call(8, 7, bit.call(6))
	setf.call(8, 8, bit.call(7))
	setf.call(7, 8, bit.call(8))
	for i in range(9, 15):
		setf.call(14 - i, 8, bit.call(i))
	for i in 8:
		setf.call(size - 1 - i, 8, bit.call(i))
	for i in range(8, 15):
		setf.call(8, size - 15 + i, bit.call(i))


static func _mul(x: int, y: int) -> int:
	var z := 0
	for i in range(7, -1, -1):
		z = ((z << 1) ^ ((z >> 7) * 0x11D)) & 0xFF
		z ^= ((y >> i) & 1) * x
	return z


static func _rs(data: Array[int], degree: int) -> Array[int]:
	var div: Array[int] = []
	div.resize(degree)
	div.fill(0)
	div[degree - 1] = 1
	var root := 1
	for i in degree:
		for j in degree:
			div[j] = _mul(div[j], root)
			if j + 1 < degree:
				div[j] ^= div[j + 1]
		root = _mul(root, 0x02)
	var res: Array[int] = []
	res.resize(degree)
	res.fill(0)
	for b in data:
		var factor: int = b ^ res[0]
		res.remove_at(0)
		res.append(0)
		for i in degree:
			res[i] ^= _mul(div[i], factor)
	return res
