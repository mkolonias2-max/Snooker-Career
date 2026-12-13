extends RefCounted

# Pure planar physics; rendering never changes results.
const L = 1.785
const W = 0.89
const R = 0.02625
const DT = 1.0 / 240.0
const POCKET = 0.054
const SPOTS = {2: Vector2(-1.05,0.29), 3: Vector2(-1.05,-0.29), 4: Vector2(-1.05,0), 5: Vector2(0,0), 6: Vector2(0.89,0), 7: Vector2(1.46,0)}
var pockets: Array[Vector2] = []
var balls: Array[Dictionary] = []
var sunk: Array[int] = []
var first_hit = -1
var spin = 0.0
var moving = false
var rng = RandomNumberGenerator.new()

func _init():
	for x in [-L,0.0,L]:
		for y in [-W,W]:
			pockets.append(Vector2(x,y))

func rack():
	balls.clear()
	add_ball(0,Vector2(-1.28,0.19))
	for value in range(2,8):
		add_ball(value,SPOTS[value])
	for row in range(5):
		for col in range(row+1):
			add_ball(1,Vector2(0.965+row*R*1.76,(col-row*0.5)*R*2.02))
	sunk.clear()
	first_hit = -1
	moving = false

func add_ball(value: int, p: Vector2):
	balls.append({"value":value,"p":p,"v":Vector2.ZERO,"live":true})

func strike(direction: Vector2, speed: float, effect: float):
	if moving or not balls[0].live: return
	first_hit = -1
	sunk.clear()
	spin = effect
	balls[0].v = direction.normalized()*speed
	moving = true

func step():
	if not moving: return
	for b in balls:
		if not b.live: continue
		var v: Vector2 = b.v
		b.p += v * DT
		b.v = v.move_toward(Vector2.ZERO,0.49*DT)
		var p: Vector2 = b.p
		for pocket in pockets:
			if p.distance_to(pocket) < POCKET:
				b.live = false
				b.v = Vector2.ZERO
				sunk.append(balls.find(b))
				break
		if not b.live: continue
		if abs(p.x) > L-R:
			b.p.x = sign(p.x)*(L-R)
			b.v.x *= -0.78
		if abs(p.y) > W-R:
			b.p.y = sign(p.y)*(W-R)
			b.v.y *= -0.78
	for i in range(balls.size()):
		var a = balls[i]
		if not a.live: continue
		for j in range(i+1,balls.size()):
			var b = balls[j]
			if not b.live: continue
			var d: Vector2 = b.p-a.p
			var dist = d.length()
			if dist >= R*2.0: continue
			var n = d.normalized() if dist > 0.00001 else Vector2.RIGHT
			var correction = n*(R*2.0-dist+0.00001)*0.5
			a.p -= correction
			b.p += correction
			var rel: float = (a.v-b.v).dot(n)
			if rel <= 0.0: continue
			var impulse = n*rel*0.97
			a.v -= impulse
			b.v += impulse
			if i == 0 and first_hit < 0:
				first_hit = j
				a.v += n*rel*spin*0.26
				spin = 0.0
	moving = false
	for b in balls:
		if b.live and b.v.length() > 0.004:
			moving = true
			break
	if not moving:
		for b in balls: b.v = Vector2.ZERO

func reds() -> int:
	var count = 0
	for b in balls:
		if b.live and b.value == 1: count += 1
	return count

func free_position(p: Vector2, ignore: int) -> bool:
	for i in range(balls.size()):
		if i != ignore and balls[i].live and balls[i].p.distance_to(p) < R*2.02:
			return false
	return true

func respot(i: int):
	var value: int = balls[i].value
	var p: Vector2 = SPOTS.get(value,Vector2(-1.25,0.19))
	if not free_position(p,i):
		for v in range(7,1,-1):
			if free_position(SPOTS[v],i):
				p = SPOTS[v]
				break
	if not free_position(p,i):
		for k in range(1,120):
			var q = p+Vector2(k*R*0.5,0)
			if q.x < L-R and free_position(q,i):
				p = q
				break
	balls[i].p = p
	balls[i].v = Vector2.ZERO
	balls[i].live = true

func clear_path(a: Vector2,b: Vector2, ignore_a: int,ignore_b: int) -> bool:
	var d = b-a
	if d.length_squared() < 0.000001: return false
	for i in range(balls.size()):
		if i == ignore_a or i == ignore_b or not balls[i].live: continue
		var t = clampf((balls[i].p-a).dot(d)/d.length_squared(),0.0,1.0)
		if balls[i].p.distance_to(a+d*t) < R*2.03: return false
	return true

# Candidate ghost-ball geometry, with skill-based execution error.
func plan(legal: Array[int], skills: Array, safety_only: bool = false) -> Dictionary:
	var cue: Vector2 = balls[0].p
	var best: Dictionary = {}
	var quality = -INF
	if not safety_only:
		for i in legal:
			var p: Vector2 = balls[i].p
			for hole in pockets:
				var out = (hole-p).normalized()
				var ghost = p-out*R*2.0
				if abs(ghost.x)>L-R or abs(ghost.y)>W-R: continue
				var aim = (ghost-cue).normalized()
				var cut = aim.dot(out)
				if cut < 0.30 or not clear_path(cue,ghost,0,i) or not clear_path(p,hole,0,i): continue
				var distance = cue.distance_to(ghost)
				var difficulty = distance*0.7+p.distance_to(hole)*0.5+(1-cut)*1.8
				var score = 4.0-difficulty+float(balls[i].value)*float(skills[1])/180.0
				if score > quality:
					quality = score
					best = {"i":i,"aim":aim,"distance":distance,"cut":cut,"path":p.distance_to(hole),"pot":true}
	# Safety selection: low-quality attacks are declined by better tacticians.
	if best.is_empty() or (quality < 0.9+float(skills[8])/22.0 and rng.randf()<0.65):
		var closest = -1
		var dist = INF
		for i in legal:
			var d = cue.distance_to(balls[i].p)
			if d < dist and clear_path(cue,balls[i].p,0,i):
				dist = d
				closest = i
		if closest < 0:
			# One-cushion escape candidate using mirrored target.
			for i in legal:
				var p: Vector2 = balls[i].p
				for side in [-1,1]:
					var reflected = Vector2(p.x,2.0*side*(W-R)-p.y)
					var dir = (reflected-cue).normalized()
					var hit = (side*(W-R)-cue.y)/dir.y if abs(dir.y)>0.001 else -1.0
					if hit>0 and abs((cue+dir*hit).x)<L-R:
						return {"i":i,"dir":dir.rotated(rng.randfn(0,0.004*(21-skills[7]))),"speed":2.4,"spin":0.0,"pot":false}
			closest = legal[0]
		var dir = (Vector2(balls[closest].p)-cue).normalized()
		return {"i":closest,"dir":dir.rotated(rng.randfn(0,0.003*(21-skills[7]))),"speed":sqrt(1.0+dist*0.98) if dist<10 else 1.8,"spin":-0.15,"pot":false}
	var routine = best.distance < 0.6 and best.cut > 0.65
	var pot_skill = float(skills[1] if routine else skills[0])
	var end_skill = float(skills[10]) if reds()==0 else pot_skill
	var error = (21.0-(pot_skill*0.46+float(skills[4])*0.32+end_skill*0.22))*0.0009
	if abs(cue.x)>L-0.12 or abs(cue.y)>W-0.12:
		error += (20.0-float(skills[6]))*0.0006
	error *= 1.0+best.distance*0.4
	var speed = sqrt(0.98*(best.distance+best.path/maxf(0.20,best.cut*best.cut))+0.55)
	var effect = clampf((float(skills[2])+float(skills[3])-20.0)/20.0,-0.7,0.7)
	effect *= float(skills[5])/20.0
	return {"i":best.i,"dir":Vector2(best.aim).rotated(rng.randfn(0,error)),"speed":clampf(speed,0.8,4.0),"spin":effect,"pot":true}
