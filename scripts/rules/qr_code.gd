class_name QrCode
extends RefCounted
## v10.39 co-op join by QR code (docs/coop_scope.md, M4). A small QR Code Model 2 encoder and grid decoder,
## written for this game (versions 1 to 6, byte mode, all four error-correction levels): the host phone
## shows its address as a code and the joining phone reads it with QrScan. Follows ISO/IEC 18004; the
## Reed-Solomon steps use the usual GF(256) layout (primitive polynomial 0x11d, generator roots a^0..a^n-1).
##
## A code is a grid: Array of PackedByteArray rows, 1 = dark module.

enum Ecc { L, M, Q, H }
const MAX_VERSION := 6
const FORMAT_BITS := { Ecc.L: 1, Ecc.M: 0, Ecc.Q: 3, Ecc.H: 2 }
## per version and level: [ec codewords per block, [[blocks, data codewords per block], ...]]
const BLOCKS := {
	1: { Ecc.L: [7, [[1, 19]]], Ecc.M: [10, [[1, 16]]], Ecc.Q: [13, [[1, 13]]], Ecc.H: [17, [[1, 9]]] },
	2: { Ecc.L: [10, [[1, 34]]], Ecc.M: [16, [[1, 28]]], Ecc.Q: [22, [[1, 22]]], Ecc.H: [28, [[1, 16]]] },
	3: { Ecc.L: [15, [[1, 55]]], Ecc.M: [26, [[1, 44]]], Ecc.Q: [18, [[2, 17]]], Ecc.H: [22, [[2, 13]]] },
	4: { Ecc.L: [20, [[1, 80]]], Ecc.M: [18, [[2, 32]]], Ecc.Q: [26, [[2, 24]]], Ecc.H: [16, [[4, 9]]] },
	5: { Ecc.L: [26, [[1, 108]]], Ecc.M: [24, [[2, 43]]], Ecc.Q: [18, [[2, 15], [2, 16]]], Ecc.H: [22, [[2, 11], [2, 12]]] },
	6: { Ecc.L: [18, [[2, 68]]], Ecc.M: [16, [[4, 27]]], Ecc.Q: [24, [[4, 19]]], Ecc.H: [28, [[4, 15]]] },
}
const ALIGN := { 2: 18, 3: 22, 4: 26, 5: 30, 6: 34 }   ## the one alignment centre (row = column) of v2-6

# ------------------------------------------------------------------------------------------- GF(256)
static var _exp := PackedByteArray()
static var _log := PackedInt32Array()

static func _tables() -> void:
	if _exp.size() > 0: return
	_exp.resize(512); _log.resize(256)
	var x := 1
	for i in 255:
		_exp[i] = x; _log[x] = i
		x <<= 1
		if x & 0x100: x ^= 0x11d
	for i in range(255, 512): _exp[i] = _exp[i - 255]

static func gf_mul(a: int, b: int) -> int:
	if a == 0 or b == 0: return 0
	return _exp[_log[a] + _log[b]]

static func gf_div(a: int, b: int) -> int:
	if a == 0: return 0
	return _exp[(_log[a] + 255 - _log[b]) % 255]

static func gf_pow(x: int, p: int) -> int:
	return _exp[posmod(_log[x] * p, 255)]

static func gf_inv(x: int) -> int:
	return _exp[255 - _log[x]]

# polynomials are Arrays of ints, highest power first
static func p_scale(p: Array, k: int) -> Array:
	var r: Array = []
	for c in p: r.append(gf_mul(c, k))
	return r

static func p_add(p: Array, q: Array) -> Array:
	var n := maxi(p.size(), q.size())
	var r: Array = []; r.resize(n); r.fill(0)
	for i in p.size(): r[i + n - p.size()] = p[i]
	for i in q.size(): r[i + n - q.size()] ^= q[i]
	return r

static func p_mul(p: Array, q: Array) -> Array:
	var r: Array = []; r.resize(p.size() + q.size() - 1); r.fill(0)
	for j in q.size():
		for i in p.size(): r[i + j] ^= gf_mul(p[i], q[j])
	return r

static func p_eval(p: Array, x: int) -> int:
	var y: int = p[0]
	for i in range(1, p.size()): y = gf_mul(y, x) ^ p[i]
	return y

## Returns [quotient, remainder].
static func p_div(dividend: Array, divisor: Array) -> Array:
	var out := dividend.duplicate()
	for i in dividend.size() - (divisor.size() - 1):
		var coef: int = out[i]
		if coef == 0: continue
		for j in range(1, divisor.size()):
			if divisor[j] != 0: out[i + j] ^= gf_mul(divisor[j], coef)
	var sep := out.size() - (divisor.size() - 1)
	return [out.slice(0, sep), out.slice(sep)]

static func rs_generator(nsym: int) -> Array:
	_tables()
	var g: Array = [1]
	for i in nsym: g = p_mul(g, [1, gf_pow(2, i)])
	return g

static func rs_encode(data: Array, nsym: int) -> Array:
	var padded := data.duplicate(); padded.resize(data.size() + nsym)
	for i in range(data.size(), padded.size()): padded[i] = 0
	return p_div(padded, rs_generator(nsym))[1]

## Corrects a block (data + ec codewords) in place-free style: returns the fixed block, or [] if it has more
## errors than its ec codewords can mend.
static func rs_correct(msg: Array, nsym: int) -> Array:
	_tables()
	var synd: Array = [0]
	var clean := true
	for i in nsym:
		var s := p_eval(msg, gf_pow(2, i))
		synd.append(s)
		if s != 0: clean = false
	if clean: return msg.duplicate()
	# Berlekamp-Massey
	var err_loc: Array = [1]; var old_loc: Array = [1]
	for i in nsym:
		var k := i + 1
		var delta: int = synd[k]
		for j in range(1, err_loc.size()): delta ^= gf_mul(err_loc[err_loc.size() - 1 - j], synd[k - j])
		old_loc.append(0)
		if delta != 0:
			if old_loc.size() > err_loc.size():
				var new_loc := p_scale(old_loc, delta)
				old_loc = p_scale(err_loc, gf_inv(delta))
				err_loc = new_loc
			err_loc = p_add(err_loc, p_scale(old_loc, delta))
	while err_loc.size() > 0 and err_loc[0] == 0: err_loc.pop_front()
	var errs := err_loc.size() - 1
	if errs * 2 > nsym or errs <= 0: return []
	# Chien search
	var rev := err_loc.duplicate(); rev.reverse()
	var err_pos: Array = []
	for i in msg.size():
		if p_eval(rev, gf_pow(2, i)) == 0: err_pos.append(msg.size() - 1 - i)
	if err_pos.size() != errs: return []
	# Forney
	var coef_pos: Array = []
	for p in err_pos: coef_pos.append(msg.size() - 1 - p)
	var e_loc: Array = [1]
	for c in coef_pos: e_loc = p_mul(e_loc, p_add([1], [gf_pow(2, c), 0]))
	var srev := synd.duplicate(); srev.reverse()
	var div: Array = [1]; for _i in e_loc.size(): div.append(0)   # x^(nsym_e + 1)
	var err_eval: Array = p_div(p_mul(srev, e_loc), div)[1]
	err_eval.reverse()
	var X: Array = []
	for c in coef_pos: X.append(gf_pow(2, c))
	var fixed := msg.duplicate()
	for i in X.size():
		var xi_inv := gf_inv(X[i])
		var prime := 1
		for j in X.size():
			if j != i: prime = gf_mul(prime, 1 ^ gf_mul(xi_inv, X[j]))
		if prime == 0: return []
		var ee := err_eval.duplicate(); ee.reverse()
		var y := gf_mul(X[i], p_eval(ee, xi_inv))
		fixed[err_pos[i]] ^= gf_div(y, prime)
	for i in nsym:
		if p_eval(fixed, gf_pow(2, i)) != 0: return []
	return fixed

# ------------------------------------------------------------------------------------------ layout
static func size_of(version: int) -> int:
	return 17 + 4 * version

static func data_capacity(version: int, ecc: int) -> int:
	var n := 0
	for g in BLOCKS[version][ecc][1]: n += g[0] * g[1]
	return n

## Which modules are fixed patterns (finders, timing, alignment, format, dark module).
static func function_mask(version: int) -> Array:
	var n := size_of(version)
	var f: Array = []
	for _y in n:
		var row := PackedByteArray(); row.resize(n); row.fill(0); f.append(row)
	for y in 9:
		for x in 9:
			f[y][x] = 1                       # top-left finder, separator, format
			if x < 8: f[y][n - 1 - x] = 1     # top-right
			if y < 8: f[n - 1 - y][x] = 1     # bottom-left
	for y in 9:
		f[y][n - 8] = 1                       # format next to the top-right finder
	for x in 9:
		f[n - 8][x] = 1                       # and under the bottom-left one
	for i in n:
		f[6][i] = 1; f[i][6] = 1
	if ALIGN.has(version):
		var c: int = ALIGN[version]
		for dy in range(-2, 3):
			for dx in range(-2, 3): f[c + dy][c + dx] = 1
	return f

static func _blank(n: int) -> Array:
	var g: Array = []
	for _y in n:
		var row := PackedByteArray(); row.resize(n); row.fill(0); g.append(row)
	return g

static func _draw_functions(g: Array, version: int) -> void:
	var n := size_of(version)
	for corner in [Vector2i(0, 0), Vector2i(n - 7, 0), Vector2i(0, n - 7)]:
		for y in 7:
			for x in 7:
				var ring := maxi(absi(x - 3), absi(y - 3))
				g[corner.y + y][corner.x + x] = 1 if ring != 2 else 0
	for i in range(8, n - 8):
		g[6][i] = 1 if i % 2 == 0 else 0
		g[i][6] = 1 if i % 2 == 0 else 0
	if ALIGN.has(version):
		var c: int = ALIGN[version]
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				g[c + dy][c + dx] = 1 if maxi(absi(dx), absi(dy)) != 1 else 0
	g[n - 8][8] = 1   # dark module

static func format_word(ecc: int, mask: int) -> int:
	var data: int = (FORMAT_BITS[ecc] << 3) | mask
	var rem := data
	for _i in 10: rem = (rem << 1) ^ ((rem >> 9) * 0x537)
	return ((data << 10) | (rem & 0x3ff)) ^ 0x5412

## Where the 15 format bits sit: [copy 1 cells, copy 2 cells], each [x, y] for bit i.
static func format_cells(n: int) -> Array:
	var a: Array = []; var b: Array = []
	for i in 6: a.append([8, i])
	a.append([8, 7]); a.append([8, 8]); a.append([7, 8])
	for i in range(9, 15): a.append([14 - i, 8])
	for i in 8: b.append([n - 1 - i, 8])
	for i in range(8, 15): b.append([8, n - 15 + i])
	return [a, b]

static func _draw_format(g: Array, ecc: int, mask: int) -> void:
	var n: int = g.size()
	var w := format_word(ecc, mask)
	for copy in format_cells(n):
		for i in 15:
			g[copy[i][1]][copy[i][0]] = (w >> i) & 1

static func mask_bit(mask: int, x: int, y: int) -> bool:
	match mask:
		0: return (x + y) % 2 == 0
		1: return y % 2 == 0
		2: return x % 3 == 0
		3: return (x + y) % 3 == 0
		4: return (x / 3 + y / 2) % 2 == 0
		5: return (x * y) % 2 + (x * y) % 3 == 0
		6: return ((x * y) % 2 + (x * y) % 3) % 2 == 0
		_: return ((x + y) % 2 + (x * y) % 3) % 2 == 0

## The data module cells in reading order (the two-column zig-zag from the bottom right).
static func data_cells(version: int) -> Array:
	var n := size_of(version)
	var f := function_mask(version)
	var cells: Array = []
	var right := n - 1
	while right >= 1:
		if right == 6: right = 5
		for vert in n:
			for j in 2:
				var x := right - j
				var upward := ((right + 1) & 2) == 0
				var y := (n - 1 - vert) if upward else vert
				if f[y][x] == 0: cells.append(Vector2i(x, y))
		right -= 2
	return cells

# ------------------------------------------------------------------------------------------ encode
## Smallest version that holds `text` at `ecc`, or 0 if it doesn't fit in version 6.
static func fit_version(text: String, ecc: int) -> int:
	var nbytes := text.to_utf8_buffer().size()
	for v in range(1, MAX_VERSION + 1):
		if 4 + 8 + nbytes * 8 <= data_capacity(v, ecc) * 8: return v
	return 0

## text -> grid. mask -1 picks the one with the lowest penalty. Returns [] if it doesn't fit.
static func encode(text: String, ecc := Ecc.M, version := 0, mask := -1) -> Array:
	_tables()
	if version == 0: version = fit_version(text, ecc)
	if version < 1 or version > MAX_VERSION: return []
	var raw := text.to_utf8_buffer()
	var cap := data_capacity(version, ecc)
	if 12 + raw.size() * 8 > cap * 8 or raw.size() > 255: return []
	var bits: Array = []
	_put(bits, 4, 4); _put(bits, raw.size(), 8)
	for b in raw: _put(bits, b, 8)
	_put(bits, 0, mini(4, cap * 8 - bits.size()))
	while bits.size() % 8 != 0: bits.append(0)
	var data: Array = []
	for i in range(0, bits.size(), 8):
		var v := 0
		for k in 8: v = (v << 1) | bits[i + k]
		data.append(v)
	var pad := 0
	while data.size() < cap:
		data.append(0xEC if pad % 2 == 0 else 0x11); pad += 1
	var words := interleave(data, version, ecc)
	var best: Array = []; var best_pen := 1 << 30
	for m in (range(8) if mask < 0 else [mask]):
		var g := _place(words, version, ecc, m)
		if mask >= 0: return g
		var pen := penalty(g)
		if pen < best_pen: best_pen = pen; best = g
	return best

## Split data into blocks, add each block's ec codewords, and interleave both the way a reader expects.
static func interleave(data: Array, version: int, ecc: int) -> Array:
	var spec: Array = BLOCKS[version][ecc]
	var nsym: int = spec[0]
	var blocks: Array = []; var ecs: Array = []
	var at := 0
	for grp in spec[1]:
		for _b in grp[0]:
			var blk := data.slice(at, at + grp[1]); at += grp[1]
			blocks.append(blk); ecs.append(rs_encode(blk, nsym))
	var out: Array = []
	var longest := 0
	for b in blocks: longest = maxi(longest, b.size())
	for i in longest:
		for b in blocks:
			if i < b.size(): out.append(b[i])
	for i in nsym:
		for e in ecs: out.append(e[i])
	return out

static func _place(words: Array, version: int, ecc: int, mask: int) -> Array:
	var g := _blank(size_of(version))
	_draw_functions(g, version)
	var cells := data_cells(version)
	var i := 0
	for c in cells:
		var bit := 0
		if i < words.size() * 8: bit = (words[i >> 3] >> (7 - (i & 7))) & 1
		i += 1
		if mask_bit(mask, c.x, c.y): bit ^= 1
		g[c.y][c.x] = bit
	_draw_format(g, ecc, mask)
	return g

## ISO 18004 mask penalty (rules N1-N4).
static func penalty(g: Array) -> int:
	var n: int = g.size(); var pen := 0
	for dir in 2:
		for a in n:
			var run := 1
			for b in range(1, n):
				var cur: int = g[a][b] if dir == 0 else g[b][a]
				var prev: int = g[a][b - 1] if dir == 0 else g[b - 1][a]
				if cur == prev:
					run += 1
					if run == 5: pen += 3
					elif run > 5: pen += 1
				else: run = 1
	for y in n - 1:
		for x in n - 1:
			var c: int = g[y][x]
			if c == g[y][x + 1] and c == g[y + 1][x] and c == g[y + 1][x + 1]: pen += 3
	var pat1 := [1, 0, 1, 1, 1, 0, 1, 0, 0, 0, 0]; var pat2 := [0, 0, 0, 0, 1, 0, 1, 1, 1, 0, 1]
	for a in n:
		for b in n - 10:
			var h1 := true; var h2 := true; var v1 := true; var v2 := true
			for k in 11:
				if g[a][b + k] != pat1[k]: h1 = false
				if g[a][b + k] != pat2[k]: h2 = false
				if g[b + k][a] != pat1[k]: v1 = false
				if g[b + k][a] != pat2[k]: v2 = false
			pen += 40 * (int(h1) + int(h2) + int(v1) + int(v2))
	var dark := 0
	for row in g:
		for c in row: dark += c
	pen += 10 * (absi(dark * 20 - n * n * 10) / (n * n))
	return pen

# ------------------------------------------------------------------------------------------ decode
## grid -> text, or "" if it can't be read. Tries the grid as given.
static func decode(g: Array) -> String:
	_tables()
	var n: int = g.size()
	if n < 21 or (n - 17) % 4 != 0: return ""
	var version := (n - 17) / 4
	if version > MAX_VERSION: return ""
	var fm := read_format(g)
	if fm.is_empty(): return ""
	var ecc: int = fm.ecc; var mask: int = fm.mask
	var cells := data_cells(version)
	var words: Array = []
	var cur := 0; var nb := 0
	for c in cells:
		var bit: int = g[c.y][c.x]
		if mask_bit(mask, c.x, c.y): bit ^= 1
		cur = (cur << 1) | bit; nb += 1
		if nb == 8:
			words.append(cur); cur = 0; nb = 0
	var spec: Array = BLOCKS[version][ecc]
	var nsym: int = spec[0]
	var sizes: Array = []
	for grp in spec[1]:
		for _b in grp[0]: sizes.append(grp[1])
	var nblocks := sizes.size()
	var blocks: Array = []
	for s in sizes: blocks.append([])
	var at := 0
	var longest: int = sizes.max()
	for i in longest:
		for b in nblocks:
			if i < sizes[b]: blocks[b].append(words[at]); at += 1
	for i in nsym:
		for b in nblocks: blocks[b].append(words[at]); at += 1
	var data: Array = []
	for b in nblocks:
		var fixed := rs_correct(blocks[b], nsym)
		if fixed.is_empty(): return ""
		data.append_array(fixed.slice(0, sizes[b]))
	return _parse(data, version)

## The format word nearest a valid one (both copies tried), as {ecc, mask}, or {} if neither is close.
static func read_format(g: Array) -> Dictionary:
	var n: int = g.size()
	var best := {}; var best_d := 4
	for copy in format_cells(n):
		var w := 0
		for i in 15: w |= (int(g[copy[i][1]][copy[i][0]]) & 1) << i
		for e in [Ecc.L, Ecc.M, Ecc.Q, Ecc.H]:
			for m in 8:
				var d := _popcount(w ^ format_word(e, m))
				if d < best_d: best_d = d; best = {"ecc": e, "mask": m}
	return best

static func _popcount(v: int) -> int:
	var c := 0
	while v != 0: c += v & 1; v >>= 1
	return c

static func _parse(data: Array, version: int) -> String:
	var bits: Array = []
	for b in data:
		for i in range(7, -1, -1): bits.append((b >> i) & 1)
	var at := 0
	var out := PackedByteArray()
	while at + 4 <= bits.size():
		var mode := _take(bits, at, 4); at += 4
		if mode == 0: break
		if mode != 4: return ""   # only byte mode: what encode() writes and what an address needs
		var count := _take(bits, at, 8); at += 8
		if count < 0 or at + count * 8 > bits.size(): return ""
		for _i in count:
			out.append(_take(bits, at, 8)); at += 8
	return out.get_string_from_utf8()

static func _put(bits: Array, v: int, nbits: int) -> void:
	for i in range(nbits - 1, -1, -1): bits.append((v >> i) & 1)

static func _take(bits: Array, at: int, nbits: int) -> int:
	if at + nbits > bits.size(): return -1
	var v := 0
	for i in nbits: v = (v << 1) | int(bits[at + i])
	return v

## The grid as an image, `scale` pixels per module with a 4-module quiet zone (for the screen).
static func to_image(g: Array, scale := 8, quiet := 4) -> Image:
	var n: int = g.size()
	var px := (n + quiet * 2) * scale
	var img := Image.create(px, px, false, Image.FORMAT_L8)
	img.fill(Color.WHITE)
	for y in n:
		for x in n:
			if g[y][x] == 1: img.fill_rect(Rect2i((x + quiet) * scale, (y + quiet) * scale, scale, scale), Color.BLACK)
	return img
