extends RefCounted

# Each row is a lane at a different depth. Companies move up when their front rank breaks.
const FRAMES = [
	[[40,40,334,357],[415,8,332,391],[755,73,499,325]],
	[[15,431,301,408],[365,436,372,392],[784,400,447,440]],
	[[3,849,322,394],[325,846,433,397],[735,853,519,389]],
	[[50,101,310,280],[430,91,323,291],[794,106,432,274]],
	[[12,443,380,343],[426,446,366,351],[795,459,459,328]],
	[[26,929,355,236],[426,842,366,324],[779,851,468,315]]
]
const ALLY = preload("res://native/media/ally.webp")
const ENEMY = preload("res://native/media/rival.webp")
const GROUND = preload("res://native/media/field.webp")
const GOLD = Color("ffe797")
const MINT = Color("9cffe1")
const VIOLET = Color("db98ff")
const FIRE = Color("ff8940")
const COLORS = [GOLD,MINT,VIOLET,FIRE]
const ENTRY = 2.45
const DELAY = [0.46,0.82,0.68]

var army = []
var bolts = []
var particles = []
var words = []
var hp = []
var capacity = []
var counts = []
var remaining = []
var terrain = 0
var foe = 0
var intent = 0
var alive_types = []
var strength = []
var time = 0.0
var attack_clock = 0.0
var next_hit = ENTRY
var next_sound = 0.2
var order = -1
var order_time = 0.0
var critical = false
var cooldown = 0.0
var impact = 0.0
var stopped = 0.0
var flash = 0.0
var ripples = []
var punch = 0.0
var result = -1
var finish_clock = 0.0
var push = 0.0
var center = 720.0
var paused = false
var cmd_count = 0
var sfx: Callable
var reduced = false

func _init(c,region,sound):
	sfx = sound
	terrain = region
	foe = 3 if region<=2 else (4 if region<=6 else 5)
	intent = (region-1)%3
	capacity = [float(c.power()),float(c.data.lands[region].power)]
	hp = capacity.duplicate()
	counts = [clampi(ceili(c.count()*0.52),10,80),clampi(49+region*5,30,80)]
	remaining = counts.duplicate()
	for k in 3:
		strength.append(c.g.army[k]*c.unit_power(k)/float(c.power()))
		if c.g.army[k]>0: alive_types.append(k)
	# Equal numbers of files at each depth. Faces at the van, archers and casters behind.
	for side in 2:
		for n in counts[side]:
			var row = n%8
			var file = floori(n/8.0)
			var depth = row/7.0
			var f = n/float(counts[side])
			var kind = 0 if f<c.g.army[0]/float(c.count()) else (1 if f<(c.g.army[0]+c.g.army[1])/float(c.count()) else 2)
			if side:
				kind = foe
				if foe==4 and file>4: kind=3
				if foe==5 and (row%3!=1 or file%3!=1): kind=4
			var y = 310+depth*313+randf_range(-11,11)
			var size = (53+depth*57)*[1.0,0.93,0.96,0.83,1.0,1.38][kind]*randf_range(.95,1.06)
			var dir = 1 if side==0 else -1
			var x = 720-dir*(390+file*65+randf_range(-15,15))
			army.append({"id":n,"side":side,"dir":dir,"row":row,"file":file,"kind":kind,"y":y,"x":x,"sz":size,
				"seed":randf_range(0,TAU),"offset":randf_range(-12,12),"dead":-1.0,"hit":0.0,"swing":0.0,"run":true})
	army.sort_custom(func(a,b):return a.y<b.y)
	sfx.call("horn",-3)

func command(k):
	if paused or result!=-1 or cooldown>0 or time<ENTRY or not alive_types.has(k): return
	order = k
	cmd_count += 1
	critical = k==intent
	order_time = 0.0
	cooldown = 2.75
	sfx.call(["horn","arrows","magic"][k],-4)
	for a in army:
		if a.side==0 and a.kind==k and a.dead<0:
			a.swing = 0.65+randf()*0.2
	if k==1:
		for n in 42:
			var y = randf_range(305,600)
			missile(1,Vector2(center-randf_range(300,580),y),Vector2(center+randf_range(15,450),y+20),randf()*0.17,.65,randf_range(140,260))
	if k==2:
		for n in 12:
			var end = Vector2(center+randf_range(25,415),randf_range(318,624))
			missile(2,end+Vector2(-250,-580),end,n*.027,.54,0)

func missile(k,start,end,delay,duration,arc):
	bolts.append({"k":k,"a":start,"b":end,"t":-delay,"d":duration,"arc":arc})

func spray(pos,color,n,energy,dust=false):
	for j in n:
		var v = Vector2.from_angle(randf_range(-PI-.25,.25))*randf_range(energy*.25,energy)
		var life = randf_range(.19,.56)
		particles.append({"p":pos,"v":v,"life":life,"max":life,"col":color,"dust":dust})

func damage(side,amount,skill,crit=false):
	if result!=-1: return
	var big = skill>=0
	var col = COLORS[skill] if big else (GOLD if side else FIRE)
	hp[side] = maxf(0,hp[side]-amount)
	var need = remaining[side]-ceili(counts[side]*hp[side]/capacity[side])
	# Remove casualties from the exposed ranks. Preserve each unit's lane for reinforcements.
	var pool = []
	for a in army:
		if a.side==side and a.dead<0:
			pool.append(a)
	pool.shuffle()
	pool.sort_custom(func(a,b):return a.file<b.file)
	var pos = Vector2(center+(120 if side else -115),420)
	for j in mini(pool.size(),maxi(need,10 if big else 2)):
		var a = pool[j]
		a.hit = .3
		var here = Vector2(a.x,a.y-a.sz*.47)
		spray(here,col,10 if big else 5,450 if big else 250)
		if j<need:
			a.dead = 0.0
			remaining[side] -= 1
			for b in pool:
				if b.row==a.row and b.file>a.file: b.file-=1
	if big:
		impact = 16 if crit else 10
		punch = 0.105 if crit else .061
		stopped = .092 if crit else .055
		flash = .31 if crit else .19
		sfx.call("smash",0 if crit else -3)
		if skill==0: push = 86
		spray(pos,col,45,590)
		for i in 5:
			ripples.append({"p":Vector2(center+randf_range(24,172 if skill==0 else 330),325+i*65),"age":-i*.033,"kind":skill})
	words.append({"text":("치명타!  " if crit else "")+"-"+str(ceili(amount)), "p":pos+Vector2(randf_range(-40,40),randf_range(-67,42)),
		"age":0.0,"color":col,"big":big})
	if hp[side]<=0:
		result = 1-side
		sfx.call("win" if result==0 else "loss",-3)
		impact = 17
		flash = .28
		stopped = .12

func advance(dt):
	if paused: return
	impact = move_toward(impact,0,dt*35)
	flash = move_toward(flash,0,dt*1.85)
	punch = move_toward(punch,0,dt*.18)
	if stopped>0:
		stopped-=dt
		return
	if result!=-1:
		finish_clock+=dt
		dt *= .53
	time += dt
	cooldown = maxf(0,cooldown-dt)
	push = move_toward(push,0,dt*67)
	if time>=next_sound and result==-1:
		next_sound = time+randf_range(.18,.33)
		sfx.call("march" if time<ENTRY else "clash",-12 if time<ENTRY else -15)
	if time>=next_hit and result==-1:
		if next_hit==ENTRY:
			sfx.call("smash",-2)
			impact = 12
			flash = .14
		next_hit += .75
		attack_clock += 1
		damage(1,capacity[0]*randf_range(.017,.026),-1)
		damage(0,capacity[1]*randf_range(.035,.044),-1)
		if foe==5 and int(attack_clock)%3==0:
			for i in 7:
				var end = Vector2(center-randf_range(10,300),randf_range(320,610))
				missile(3,end+Vector2(480,-100),end,i*.035,.44,60)
			sfx.call("magic",-10)
	if order!=-1 and result==-1:
		order_time += dt
		if order_time>=DELAY[order]:
			var mult = (1.55 if critical else 1.0)*(1.0+minf(.30,strength[order]*.5))
			damage(1,capacity[0]*mult*randf_range(.094,.115),order,critical)
			intent = (intent+randi_range(1,2))%3
			order = -1
	center = 720+130*(hp[0]/capacity[0]-hp[1]/capacity[1])+push
	for a in army:
		if a.dead>=0:
			a.dead+=dt
			continue
		a.hit = maxf(0,a.hit-dt)
		a.swing = maxf(0,a.swing-dt)
		var space = 54+a.row*3
		var dest = center-a.dir*(32+a.file*space+sin(a.row*1.5+time)*19+absf(a.row-3.5)*11+a.offset)
		if order==0 and a.kind==0: dest+=order_time*115
		var speed = 164+18*sin(a.seed)
		if time<ENTRY:
			var gap = (1.0-time/ENTRY)*390
			dest -= gap*a.dir
			speed = 340
		a.run = time<ENTRY or absf(dest-a.x)>23
		a.x = move_toward(a.x,dest,speed*dt)
		if time>ENTRY and result==-1 and a.swing<=0 and randf()<dt*(1.9 if a.file<2 else .35):
			a.swing = .43
			if a.kind==1:
				missile(1,Vector2(a.x,a.y-a.sz*.65),Vector2(center+randf_range(20,270),a.y),.1,.7,110)
			elif a.file==0:
				spray(Vector2(a.x+36*a.dir,a.y-a.sz*.56),GOLD,4,230)
		if a.run and randf()<dt*1.8:
			spray(Vector2(a.x,a.y-5),Color("c99462"),1,79,true)
	for b in bolts:
		b.t+=dt
		if b.t>=b.d: spray(b.b,COLORS[b.k],12 if b.k!=1 else 4,330)
	bolts = bolts.filter(func(b):return b.t<b.d)
	for p in particles:
		p.life-=dt
		p.p+=p.v*dt
		p.v.y+=dt*(10 if p.dust else 920)
	particles = particles.filter(func(p):return p.life>0)
	for wave in ripples: wave.age+=dt
	ripples=ripples.filter(func(w):return w.age<.47)
	for w in words: w.age+=dt
	words = words.filter(func(w):return w.age<1)

func banner(v,x,y,d):
	var top = Vector2(x,y-174)
	v.draw_line(Vector2(x,y),top,Color("3c2119"),6)
	v.draw_line(Vector2(x-1,y),top,Color("c49250"),2)
	v.draw_colored_polygon(PackedVector2Array([top+Vector2(0,-17),top+Vector2(-6,3),top+Vector2(6,3)]),GOLD)
	var pts = PackedVector2Array()
	for i in 13:
		pts.append(top+Vector2(i*8*d,8+sin(i*.52-time*6)*i*.65))
	for i in range(12,-1,-1):
		pts.append(top+Vector2(i*8*d,60+sin(i*.52-time*6)*i*.65))
	v.draw_colored_polygon(pts,Color("136568") if d<0 else Color("831e22"))
	v.draw_polyline(pts,Color("e7b95e"),2)
	var mark = top+Vector2(42*d,34+sin(time*6)*3)
	v.draw_colored_polygon(PackedVector2Array([mark+Vector2(0,-19),mark+Vector2(12,0),mark+Vector2(0,19),mark+Vector2(-12,0)]),GOLD)
	v.draw_circle(mark,6,Color("563426"))

func paint(v):
	var zoom = 1.015 if reduced else 1.04+punch+.045*sin(time*.66)+.09*clampf(1-time/ENTRY,0,1)
	var shake = Vector2.ZERO if reduced else Vector2(cos(time*88),sin(time*57))*impact
	var origin = Vector2(720,430)*(1-zoom)+shake
	v.draw_set_transform(origin,0,Vector2.ONE*zoom)
	v.draw_texture_rect(GROUND,Rect2(-30,-16,1500,846),false)
	for a in army:
		if a.dead>.46: continue
		var bob = sin(a.seed+time*(18 if a.run else 4))
		var floor_pos = Vector2(a.x,a.y)
		if a.file==3 and (a.row==1 or a.row==5) and a.dead<0:
			v.draw_set_transform(origin,0,Vector2.ONE*zoom)
			banner(v,a.x,a.y,-a.dir)
		var size = a.sz
		var pos = floor_pos
		if a.dead>=0:
			pos.x-=a.dir*a.dead*240
		v.draw_set_transform(origin+pos*zoom,0,Vector2(zoom,zoom*.22))
		v.draw_circle(Vector2.ZERO,size*.42,Color(0.11,0.035,0,.56),18)
		var fr = 1 if a.run and bob>-.34 else 0
		pos.y-=absf(bob)*(8 if a.run else 1.8)
		if a.swing>0:
			fr = 2 if a.swing<.33 else 1
			if fr==2: pos.x+=a.dir*size*.18
		if a.hit>0: pos.x-=a.dir*22*sin(a.hit/.3*PI)
		var rot = 0.0
		var tint = Color.WHITE.lerp(Color("c99c80"),(8-a.row)*.035)
		if a.hit>.18: tint=Color(2.3,1.7,1.15)
		if a.dead>=0:
			rot = -a.dir*a.dead*3.7
			pos.y-=sin(a.dead*6.7)*42
			tint.a = 1-a.dead/.46
		var r = FRAMES[a.kind][fr]
		var w = size*r[2]/r[3]
		v.draw_set_transform(origin+pos*zoom,rot,Vector2.ONE*zoom)
		v.draw_texture_rect_region(ALLY if a.side==0 else ENEMY,Rect2(-w*.5,-size,w,size),Rect2(r[0],r[1],r[2],r[3]),tint)
	v.draw_set_transform(origin,0,Vector2.ONE*zoom)
	for b in bolts:
		if b.t<0: continue
		var u = b.t/b.d
		var pos = b.a.lerp(b.b,u)-Vector2(0,4*b.arc*u*(1-u))
		var dir = (b.b-b.a-Vector2(0,4*b.arc*(1-2*u))).normalized()
		if b.k==1:
			v.draw_line(pos-dir*43,pos,Color("54261a"),4)
			v.draw_line(pos-dir*45,pos,MINT,1.6)
			v.draw_line(pos-dir*8,pos,Color.WHITE,4)
		else:
			for i in 8:
				v.draw_circle(pos-dir*(i*11),18-i*1.9,Color(COLORS[b.k],.86-i*.09))
			v.draw_circle(pos,10,Color.WHITE)
	for p in particles:
		var u = p.life/p.max
		if p.dust: v.draw_circle(p.p,9+18*(1-u),Color(p.col,u*.32))
		else: v.draw_line(p.p,p.p-p.v*.036,Color(p.col,u),u*3.5)
	for wave in ripples:
		if wave.age<0: continue
		var t = wave.age/.47
		var col = COLORS[wave.kind]
		var r = 12+sqrt(t)*100
		# Hard white core, fading coloured edges, distinct silhouettes per skill.
		if wave.kind==0:
			var head = wave.p+Vector2(r*.44,-r*.6)
			var tail = wave.p+Vector2(-r*.98,r*.56)
			v.draw_line(head,tail,Color(FIRE,(1-t)*.7),23*(1-t))
			v.draw_line(head,tail,Color(Color.WHITE,1-t),8*(1-t))
			v.draw_arc(wave.p,r*.73,-1.4,1.3,24,Color(col,1-t),6*(1-t))
		else:
			v.draw_circle(wave.p,r*.74,Color(col,.35*(1-t)))
			v.draw_arc(wave.p,r,0,TAU,48,Color(col,1-t),7*(1-t))
			for i in 7:
				var ray=Vector2.from_angle(TAU*i/7.0+t)*r
				v.draw_line(wave.p+ray*.45,wave.p+ray*1.3,Color(Color.WHITE,1-t),4*(1-t))
	v.draw_set_transform(Vector2.ZERO)
	if not reduced and flash>0: v.draw_rect(Rect2(0,0,1440,810),Color(1,.84,.51,flash))
	for w in words:
		var size = (47 if w.big else 25)+int(11*exp(-w.age*10))
		v.label(w.text,w.p.x-182,w.p.y-103*w.age,364,size,Color(w.color,clampf((1-w.age)*2,0,1)),1,false,5)
