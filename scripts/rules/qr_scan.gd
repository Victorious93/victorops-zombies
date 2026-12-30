class_name QrScan
extends RefCounted
## v10.39: find a QR code in a camera picture and read it (QrCode decodes the grid). Written for the co-op
## join screen: one code, held up to the camera, versions 1 to 6. Steps: shrink the picture, threshold it
## against a blurred copy of itself, find the three finder squares by their 1:1:3:1:1 stripes, find the
## alignment square (version 2 and up) to undo tilt, sample each module, and try the result both as seen
## and mirrored (a front camera flips the picture).

const WORK_SIZE := 480   ## longest side the picture is shrunk to before scanning

## Returns the text, or "".
static func read_image(src: Image) -> String:
	var bin := binarize(src)
	if bin.is_empty(): return ""
	return read_bits(bin.bits, bin.w, bin.h)

## {bits: PackedByteArray (1 = dark), w, h}, or {} for an empty picture.
static func binarize(src: Image) -> Dictionary:
	if src == null or src.is_empty(): return {}
	var img := src.duplicate() as Image
	if img.is_compressed(): img.decompress()
	if img.get_format() != Image.FORMAT_L8: img.convert(Image.FORMAT_L8)
	var w := img.get_width(); var h := img.get_height()
	var k := float(WORK_SIZE) / float(maxi(w, h))
	if k < 1.0:
		w = maxi(int(w * k), 21); h = maxi(int(h * k), 21)
		img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var blur := img.duplicate() as Image   # local brightness: halve down to about 10 cells across (each step a
	while blur.get_width() > 20 and blur.get_height() > 20:   # true 2x2 average), then stretch back smoothly
		blur.resize(maxi(blur.get_width() / 2, 1), maxi(blur.get_height() / 2, 1), Image.INTERPOLATE_BILINEAR)
	blur.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var px := img.get_data(); var bl := blur.get_data()
	var bits := PackedByteArray(); bits.resize(w * h)
	for i in w * h:
		bits[i] = 1 if px[i] + 8 < bl[i] else 0
	return {"bits": bits, "w": w, "h": h}

static func read_bits(bits: PackedByteArray, w: int, h: int) -> String:
	var cands := _find_finders(bits, w, h)
	if cands.size() < 3: return ""
	cands.sort_custom(func(a, b): return a.hits > b.hits)
	cands = cands.slice(0, 6)
	for i in cands.size():
		for j in range(i + 1, cands.size()):
			for k in range(j + 1, cands.size()):
				var t := _order([cands[i], cands[j], cands[k]])
				if t.is_empty(): continue
				for mirrored in [false, true]:
					var s := _try(bits, w, h, t, mirrored)
					if s != "": return s
	return ""

# --------------------------------------------------------------------------------------- finders
## Finder centres: [{pos: Vector2, ms: module size px, hits}]
static func _find_finders(bits: PackedByteArray, w: int, h: int) -> Array:
	var found: Array = []
	var step := 1 if h < 300 else 2
	for y in range(0, h, step):
		var c := [0, 0, 0, 0, 0]; var state := 0
		var row := y * w
		for x in w + 1:
			var dark := x < w and bits[row + x] == 1
			if dark:
				if state % 2 == 1: state += 1   # light -> dark
				c[state] += 1
				continue
			if state % 2 == 1:
				c[state] += 1; continue
			if state == 0:
				if c[0] > 0: state = 1; c[1] = 1
				continue
			if state == 4:   # the fifth stripe just ended
				if _ratio_ok(c):
					_check(bits, w, h, float(x) - c[4] - c[3] - c[2] * 0.5 - 0.5, float(y), c, found)
				c = [c[2], c[3], c[4], 1, 0]; state = 3
				continue
			state += 1; c[state] = 1
	return found

static func _ratio_ok(c: Array) -> bool:
	var total := 0
	for v in c:
		if v == 0: return false
		total += v
	if total < 7: return false
	var m := total / 7.0; var tol := m * 0.6
	return absf(c[0] - m) < tol and absf(c[1] - m) < tol and absf(c[2] - 3.0 * m) < tol * 3.0 and absf(c[3] - m) < tol and absf(c[4] - m) < tol

static func _px(bits: PackedByteArray, w: int, h: int, x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= w or y >= h: return 0
	return bits[y * w + x]

## Run along a line through (cx, cy) in direction d; returns [centre offset, total length] or [] if the
## 1:1:3:1:1 pattern isn't there.
static func _cross(bits: PackedByteArray, w: int, h: int, cx: float, cy: float, d: Vector2, limit: int) -> Array:
	var x0 := int(round(cx)); var y0 := int(round(cy))
	if _px(bits, w, h, x0, y0) != 1: return []
	var c := [0, 0, 0, 0, 0]
	var i := 0   # backwards: centre dark, light ring, outer dark
	while _px(bits, w, h, int(round(cx - d.x * i)), int(round(cy - d.y * i))) == 1 and i < limit: c[2] += 1; i += 1
	while _px(bits, w, h, int(round(cx - d.x * i)), int(round(cy - d.y * i))) == 0 and i < limit: c[1] += 1; i += 1
	while _px(bits, w, h, int(round(cx - d.x * i)), int(round(cy - d.y * i))) == 1 and i < limit: c[0] += 1; i += 1
	var back: int = c[2]
	i = 1
	while _px(bits, w, h, int(round(cx + d.x * i)), int(round(cy + d.y * i))) == 1 and i < limit: c[2] += 1; i += 1
	while _px(bits, w, h, int(round(cx + d.x * i)), int(round(cy + d.y * i))) == 0 and i < limit: c[3] += 1; i += 1
	while _px(bits, w, h, int(round(cx + d.x * i)), int(round(cy + d.y * i))) == 1 and i < limit: c[4] += 1; i += 1
	if not _ratio_ok(c): return []
	var centre_from_start := float(c[2]) * 0.5 - float(back) + 0.5
	return [centre_from_start, c[0] + c[1] + c[2] + c[3] + c[4]]

static func _check(bits: PackedByteArray, w: int, h: int, cx: float, cy: float, counts: Array, found: Array) -> void:
	var total: int = counts[0] + counts[1] + counts[2] + counts[3] + counts[4]
	var v := _cross(bits, w, h, cx, cy, Vector2(0, 1), total * 2)
	if v.is_empty(): return
	cy = round(cy) + v[0]   # pixel-index coordinates: pixel i's centre is at i
	var hz := _cross(bits, w, h, cx, cy, Vector2(1, 0), total * 2)
	if hz.is_empty(): return
	cx = round(cx) + hz[0]
	var dg := _cross(bits, w, h, cx, cy, Vector2(1, 1).normalized(), total * 2)
	if dg.is_empty(): return
	var dg2 := _cross(bits, w, h, cx, cy, Vector2(1, -1).normalized(), total * 2)
	# a line across a tilted square is longer than its side: the shortest of four directions is the closest
	var ms := float(mini(mini(hz[1], v[1]), dg[1] if dg2.is_empty() else mini(dg[1], dg2[1]))) / 7.0
	var at := Vector2(cx, cy)
	for f in found:
		if f.pos.distance_to(at) < ms * 3.0 and absf(f.ms - ms) < ms * 0.6:
			f.pos = (f.pos * f.hits + at) / (f.hits + 1); f.ms = (f.ms * f.hits + ms) / (f.hits + 1); f.hits += 1
			return
	found.append({"pos": at, "ms": ms, "hits": 1})

## Three finders -> [top-left, top-right, bottom-left] as positions, or [] if they can't be one code.
static func _order(f: Array) -> Array:
	var ms: float = (f[0].ms + f[1].ms + f[2].ms) / 3.0
	for e in f:
		if absf(e.ms - ms) > ms * 0.5: return []
	var p: Array = [f[0].pos, f[1].pos, f[2].pos]
	var d01: float = p[0].distance_to(p[1]); var d02: float = p[0].distance_to(p[2]); var d12: float = p[1].distance_to(p[2])
	var a: Vector2; var b: Vector2; var c: Vector2   # a: the corner opposite the longest side
	if d12 >= d01 and d12 >= d02: a = p[0]; b = p[1]; c = p[2]
	elif d02 >= d01: a = p[1]; b = p[0]; c = p[2]
	else: a = p[2]; b = p[0]; c = p[1]
	var s1 := a.distance_to(b); var s2 := a.distance_to(c)
	if s1 < ms * 10.0 or absf(s1 - s2) > maxf(s1, s2) * 0.35: return []
	var hyp := b.distance_to(c)
	if absf(hyp - sqrt(s1 * s1 + s2 * s2)) > hyp * 0.2: return []
	if (b - a).cross(c - a) < 0.0: var t := b; b = c; c = t   # screen y points down: b right, c down
	return [a, b, c, ms]

# -------------------------------------------------------------------------------------- sampling
static func _try(bits: PackedByteArray, w: int, h: int, t: Array, mirrored: bool) -> String:
	var tl: Vector2 = t[0]; var tr: Vector2 = t[1]; var bl: Vector2 = t[2]; var ms: float = t[3]
	if mirrored: var s := tr; tr = bl; bl = s   # a flipped picture: the corners swap, and the grid comes out the right way
	var est := ((tl.distance_to(tr) + tl.distance_to(bl)) * 0.5) / ms + 7.0
	var base := int(round(est))
	for dim in [base, base + 1, base - 1, base + 2, base - 2, base + 3, base - 3]:
		if dim < 21 or (dim - 17) % 4 != 0: continue
		var version: int = (dim - 17) / 4
		if version > QrCode.MAX_VERSION: continue
		for nudge in NUDGES:   # a tilted code bends away from the three-finder guess at its fourth corner
			var g := _sample(bits, w, h, tl, tr, bl, dim, version, ms, nudge)
			if g.is_empty(): continue
			var s := QrCode.decode(g)
			if s != "": return s
	return ""

const NUDGES := [Vector2.ZERO, Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0, 0.7), Vector2(0, -0.7),
	Vector2(0.7, 0.7), Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7),
	Vector2(1.4, 0), Vector2(-1.4, 0), Vector2(0, 1.4), Vector2(0, -1.4)]

## Module (col, row) centres -> picture. Affine from the three finders, then a perspective fix through the
## alignment square when there is one.
## `nudge` (modules) moves the fourth point: the alignment square, or for version 1 the far corner.
static func _sample(bits: PackedByteArray, w: int, h: int, tl: Vector2, tr: Vector2, bl: Vector2, dim: int, version: int, ms: float, nudge := Vector2.ZERO) -> Array:
	var span := float(dim) - 7.0
	var ux := (tr - tl) / span; var uy := (bl - tl) / span
	var origin := tl - ux * 3.5 - uy * 3.5
	var to_img := func(mx: float, my: float) -> Vector2: return origin + ux * mx + uy * my
	var c := float(dim) - 3.5
	var fourth := Vector2(c, c)
	var at: Vector2 = to_img.call(c, c)
	if QrCode.ALIGN.has(version):
		fourth = Vector2.ONE * (float(QrCode.ALIGN[version]) + 0.5)
		at = to_img.call(fourth.x, fourth.y)
		var found := _find_alignment(bits, w, h, at, ms, (ux.length() + uy.length()) * 0.5)
		if found != Vector2.INF: at = found
	at += ux * nudge.x + uy * nudge.y
	var H := homography([Vector2(3.5, 3.5), Vector2(c, 3.5), Vector2(3.5, c), fourth], [tl, tr, bl, at])
	var g: Array = []
	for r in dim:
		var row := PackedByteArray(); row.resize(dim)
		for col in dim:
			var p: Vector2 = _apply(H, float(col) + 0.5, float(r) + 0.5) if not H.is_empty() else to_img.call(float(col) + 0.5, float(r) + 0.5)
			var xi := int(round(p.x)); var yi := int(round(p.y))
			if xi < 0 or yi < 0 or xi >= w or yi >= h: return []
			row[col] = bits[yi * w + xi]
		g.append(row)
	return g

## The alignment square nearest `guess`: dark centre, light ring at one module, dark ring at two.
static func _find_alignment(bits: PackedByteArray, w: int, h: int, guess: Vector2, ms: float, mod: float) -> Vector2:
	var best := Vector2.INF; var best_score := 13
	var r := int(ceil(mod * 4.0))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var cx := guess.x + dx; var cy := guess.y + dy
			if _px(bits, w, h, int(cx), int(cy)) != 1: continue
			var score := 1
			for k in 8:
				var a := TAU * k / 8.0
				var dir := Vector2(cos(a), sin(a))
				var inner := Vector2(cx, cy) + dir * mod * (1.0 if k % 2 == 0 else 1.2)
				var outer := Vector2(cx, cy) + dir * mod * (2.0 if k % 2 == 0 else 2.6)
				if _px(bits, w, h, int(inner.x), int(inner.y)) == 0: score += 1
				if _px(bits, w, h, int(outer.x), int(outer.y)) == 1: score += 1
			if score > best_score or (score == best_score and best != Vector2.INF and Vector2(cx, cy).distance_to(guess) < best.distance_to(guess)):
				best_score = score; best = Vector2(cx, cy)
	return best

static func _transpose(g: Array) -> Array:
	var n: int = g.size()
	var t: Array = []
	for y in n:
		var row := PackedByteArray(); row.resize(n)
		for x in n: row[x] = g[x][y]
		t.append(row)
	return t

## Plane-to-plane map from four point pairs: [h0..h7] with h8 = 1, or [] if the points are degenerate.
static func homography(src: Array, dst: Array) -> Array:
	var A: Array = []
	for i in 4:
		var s: Vector2 = src[i]; var d: Vector2 = dst[i]
		A.append([s.x, s.y, 1.0, 0.0, 0.0, 0.0, -d.x * s.x, -d.x * s.y, d.x])
		A.append([0.0, 0.0, 0.0, s.x, s.y, 1.0, -d.y * s.x, -d.y * s.y, d.y])
	for col in 8:   # Gaussian elimination with partial pivoting
		var piv := col
		for r in range(col + 1, 8):
			if absf(A[r][col]) > absf(A[piv][col]): piv = r
		if absf(A[piv][col]) < 1e-9: return []
		var tmp = A[col]; A[col] = A[piv]; A[piv] = tmp
		for r in 8:
			if r == col: continue
			var f: float = A[r][col] / A[col][col]
			if f == 0.0: continue
			for c in range(col, 9): A[r][c] -= f * A[col][c]
	var hv: Array = []
	for i in 8: hv.append(A[i][8] / A[i][i])
	return hv

static func _apply(hv: Array, x: float, y: float) -> Vector2:
	var den: float = hv[6] * x + hv[7] * y + 1.0
	return Vector2((hv[0] * x + hv[1] * y + hv[2]) / den, (hv[3] * x + hv[4] * y + hv[5]) / den)
