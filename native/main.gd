extends Node2D

const Campaign = preload("res://native/campaign.gd")
const Battle = preload("res://native/battle.gd")
const SANS = preload("res://native/media/Sans.otf")
const SERIF = preload("res://native/media/Serif.otf")
const LOGO = preload("res://native/media/logo.webp")
const SEAL = preload("res://native/media/seal.png")
const CAMP = preload("res://art/camp.webp")
const MAP = preload("res://art/map.webp")
const SCREEN = Rect2(0,0,1440,810)
const GOLD = Color("edc47b")
const INK = Color("10141b")
const TEXT = Color("fff4de")
const GRAY = Color("b9b6ad")
const UP = Color("ff8374")
const DOWN = Color("80b5ff")
const GREEN = Color("7fe2bc")
const EDGE = Color("846845")
const FINE = Color("413e39")
const PANEL = Color("171b22")
const SHADE = Color(0.025,0.028,0.034,.87)

var tour = OS.get_cmdline_user_args().has("--demo")
var c = Campaign.new(tour)
var d = c.data
var portraits = []
var icons = []
var sounds = {}
var track = ""
var music = AudioStreamPlayer.new()
var music_on = DisplayServer.get_name()!="headless"
var sound_on = DisplayServer.get_name()!="headless"
var reduced = false
var controls = []
var mouse = Vector2.ZERO
var scene = "splash"
var age = 0.0
var elapsed = 0.0
var box = ""
var selected = 0
var shares = 1
var period = 30
var holding = false
var target = 1
var unit = 0
var packs = 1
var scroll = 0
var fight
var lost = 0
var retreated = false
var message = ""
var msg_time = 0.0
var next_order = 0
var video_step = 0
var closing = false
var candle_flash = 0.0

func _ready():
	get_tree().auto_accept_quit = false
	Engine.max_fps = 90
	get_window().min_size = Vector2i(880,495)
	for i in 6:
		portraits.append(load("res://art/unit%d.webp"%i))
		icons.append(load("res://art/icon%d.webp"%i))
	for key in ["opening","coin","click","march","realm","war","win","loss","arrows","magic","horn","smash","clash"]:
		sounds[key] = load("res://native/audio/"+key+".ogg")
	add_child(music)
	music.volume_db = -10
	if tour:
		seed(4271)
		c.can_continue=false
	else:
		var cfg = ConfigFile.new()
		if cfg.load("user://options.ini")==OK:
			music_on = cfg.get_value("sound","music",true)
			sound_on = cfg.get_value("sound","effects",true)
			reduced = cfg.get_value("view","reduced",false)
	sfx("opening",-4)

func sound_options():
	if not tour:
		var cfg = ConfigFile.new()
		cfg.set_value("sound","music",music_on)
		cfg.set_value("sound","effects",sound_on)
		cfg.set_value("view","reduced",reduced)
		cfg.save("user://options.ini")
	if fight: fight.reduced = reduced
	if music_on and not music.playing: music.play()
	if not music_on: music.stop()

func sfx(key,db=-9):
	if not sound_on: return
	var sound = AudioStreamPlayer.new()
	add_child(sound)
	sound.stream = sounds[key]
	sound.volume_db = db
	if key in ["clash","march","smash","coin"]:
		sound.pitch_scale = randf_range(.84,1.18)
	sound.finished.connect(sound.queue_free)
	sound.play()

func switch(where):
	msg_time=0.0
	scene = where
	box = ""
	age = 0
	controls.clear()
	var theme = "war" if scene=="battle" else "realm"
	if track!=theme:
		track=theme
		music.stream = sounds[track]
		music.stream.loop = true
		music.volume_db = -9 if track=="war" else -12
		if music_on: music.play()

func toast(s):
	message=s
	msg_time=2.0

func start_battle():
	fight = Battle.new(c,target,sfx)
	fight.reduced = reduced
	switch("battle")

func finish(retreat=false):
	retreated=retreat
	var won = fight.result==0 and not retreat
	lost=c.settle(target,won,fight.hp[0]/fight.capacity[0],retreat)
	if retreat: sfx("loss",-5)
	switch("map")
	box="result"

func _process(dt):
	if closing: return
	dt=minf(dt,.08)
	elapsed+=dt
	age+=dt
	msg_time-=dt
	candle_flash=maxf(0,candle_flash-dt)
	mouse=get_local_mouse_position()
	if scene=="splash" and age>=3.1: switch("title")
	if scene=="battle" and box=="":
		fight.advance(dt)
		if fight.finish_clock>2.25: finish()
	if tour: demo()
	queue_redraw()

func shutdown(code=0):
	if closing: return
	closing=true
	for node in get_children():
		if node is AudioStreamPlayer:
			node.stop()
			node.stream=null
	# Allow the mixer to release its active voices before freeing the scene.
	await get_tree().create_timer(.23).timeout
	get_tree().quit(code)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and scene=="battle" and not tour and fight and fight.result==-1:
		fight.paused=true

func _input(e):
	if tour or closing: return
	if e is InputEventMouseButton and e.pressed:
		if box=="book" and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			scroll=clampi(scroll+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,maxi(0,c.g.log.size()-7))
			return
		if e.button_index!=MOUSE_BUTTON_LEFT: return
		if scene=="splash":
			switch("title")
			return
		for hit in controls:
			if hit[0].has_point(get_local_mouse_position()):
				activate(hit[1],hit[2])
				return
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var key=e.keycode
	if key==KEY_F11:
		activate("full")
	elif key==KEY_ESCAPE:
		if box!="": box=""
		elif scene=="battle" and fight.result==-1: fight.paused=not fight.paused
		elif scene=="map": switch("camp")
		elif scene=="camp": box="options"
		elif scene=="splash": switch("title")
	elif scene=="splash": switch("title")
	elif box!="": return
	elif scene=="title" and key in [KEY_ENTER,KEY_SPACE]: activate("continue" if c.can_continue else "new")
	elif scene=="battle":
		if key==KEY_SPACE and fight.result==-1: fight.paused=not fight.paused
		elif key>=KEY_1 and key<=KEY_3: fight.command(key-KEY_1)
	elif key==KEY_M: activate("map" if scene=="camp" else "camp")
	elif key==KEY_N: activate("day")
	elif scene=="camp" and key>=KEY_0 and key<=KEY_9: shares=clampi(shares*10+key-KEY_0,1,999999)
	elif key==KEY_BACKSPACE: shares=maxi(0,floori(shares/10.0))

func activate(key,k=0):
	if key!="skill": sfx("click",-14)
	match key:
		"new":
			if c.can_continue: box="reset"
			else: activate("reset")
		"reset":
			c.reset()
			selected=0
			shares=1
			holding=false
			target=1
			switch("camp")
			box="intro"
		"continue","camp","title": switch("camp" if key=="continue" else key)
		"quit": shutdown()
		"map":
			if not c.reach(target):
				for i in 9:
					if c.reach(i):
						target=i
						break
			switch("map")
		"options","help","book","news":
			scroll=0
			box=key
		"close": box=""
		"full":
			if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"music","sound","reduced":
			if key=="music": music_on=not music_on
			if key=="sound": sound_on=not sound_on
			if key=="reduced": reduced=not reduced
			sound_options()
		"day":
			toast(c.tomorrow())
			sfx("coin")
			candle_flash=.57
		"hire":
			unit=k
			packs=1
			box="hire"
		"packs": packs=clampi(packs+k,1,maxi(1,floori(c.g.gold/float(c.cost(unit)))))
		"enlist":
			toast(c.hire(unit,packs))
			sfx("march")
			box=""
		"stock":
			selected=k
			shares=1
		"period": period=k
		"shares": shares=clampi(shares+k,1,999999)
		"max": shares=maxi(1,c.g.stocks[selected].qty if holding else c.max_buy(selected))
		"holding":
			holding=k==1
			shares=1
			if holding and not c.g.stocks[selected].qty:
				for i in 5:
					if c.g.stocks[i].qty>0:
						selected=i
						break
		"buy","sell":
			if shares<1: toast("주문 수량을 입력하세요.")
			elif key=="buy" and shares>c.max_buy(selected): toast("골드 부족 · 최대 "+c.fmt(c.max_buy(selected))+"주 매수 가능")
			elif key=="sell" and shares>c.g.stocks[selected].qty: toast("보유한 수량보다 많이 매도할 수 없습니다.")
			else: box=key
		"execute":
			toast(c.trade(selected,shares,box=="buy"))
			sfx("coin",-4)
			if c.g.stocks[selected].qty==0: holding=false
			shares=1
			box=""
		"target": target=k
		"march":
			if c.reach(target) and c.power()>0: start_battle()
		"skill": fight.command(k)
		"pause": fight.paused=not fight.paused
		"retreat": box="retreat"
		"leave": finish(true)
		"scroll": scroll=clampi(scroll+k,0,maxi(0,c.g.log.size()-7))
	controls.clear()

# Coordinates use a 1440 by 810 design canvas; Godot scales input and drawing together.
func label(s,x,y,w,sz,col=TEXT,align=0,serif=false,outline=0):
	var font=SERIF if serif else SANS
	var pos=Vector2(x,y+sz)
	var t=str(s)
	var px=sz
	while px>10 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
		px-=1
	if outline:
		draw_string_outline(font,pos,t,align,w,px,outline,Color(.035,.018,.015,col.a*.88))
	draw_string(font,pos,t,align,w,px,col)

func rect(x,y,w,h,col,border=null):
	var r=Rect2(x,y,w,h)
	draw_rect(r,col)
	if border: draw_rect(r,border,false,1.25)

func line(x,y,x2,y2,col,width=1.0):
	draw_line(Vector2(x,y),Vector2(x2,y2),col,width,true)

func ramp(r,a,b,vertical=true):
	var poly=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	draw_polygon(poly,PackedColorArray([a,a,b,b] if vertical else [a,b,b,a]))

func frame(x,y,w,h):
	rect(x,y,w,h,PANEL,EDGE)
	rect(x+4,y+4,w-8,h-8,Color(0,0,0,0),Color("403831"))
	for dir in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
		var pos=Vector2(x+(w if dir.x<0 else 0),y+(h if dir.y<0 else 0))
		draw_colored_polygon(PackedVector2Array([pos,pos+dir*Vector2(18,0),pos+dir*Vector2(4,4),pos+dir*Vector2(0,18)]),GOLD)

func cover(tex,r,fx=.5,fy=.5,tint=Color.WHITE):
	var dim=tex.get_size()
	var crop=r.size/maxf(r.size.x/dim.x,r.size.y/dim.y)
	draw_texture_rect_region(tex,r,Rect2((dim-crop)*Vector2(fx,fy),crop),tint)

func register(r,key,index=0):
	controls.append([r,key,index])
	return r.has_point(mouse)

func button(x,y,w,h,s,key,index=0,style=0,sz=17,enabled=true):
	var r=Rect2(x,y,w,h)
	var hover=enabled and register(r,key,index)
	var bg=[Color("262a30"),Color("bc8640"),Color("832826"),Color("2c518a"),Color("23544c")][style]
	var border=[EDGE,Color("ffdc92"),Color("d66a52"),Color("608dd1"),Color("65bc9e")][style]
	if not enabled:
		bg=INK
		border=FINE
	var fg=Color("281805") if style==1 else TEXT
	if hover:
		bg=bg.lightened(.15)
		border=TEXT
	ramp(r,bg.lightened(.28 if style==1 else .055),bg)
	draw_rect(r,border,false,1.5)
	if h>41: draw_rect(r.grow(-3),Color(border,.36),false,1)
	label(s,x+5,y+(h-sz)*.5-2,w-10,sz,fg if enabled else GRAY,1,h>=46)

func icon(i,x,y,sz):
	draw_texture_rect(icons[i],Rect2(x,y,sz,sz),false)

func embers(count):
	for i in count:
		var f=fmod(i*.313+elapsed*(.036+.008*(i%7)),1.0)
		var pos=Vector2(fmod(i*173+sin(i+elapsed)*33+1550,1440),810-f*834)
		draw_circle(pos,2+(i%3),Color(1,.37,.09,.12*sin(f*PI)))
		draw_circle(pos,1+(i%3)*.4,Color(1,.78,.31,.9*sin(f*PI)))

func _draw():
	controls.clear()
	if scene in ["title","splash"]: title()
	elif scene=="battle": battlefield()
	else:
		topbar()
		if scene=="camp":
			base()
			exchange()
		else: world()
		footer()
	if box!="":
		controls.clear()
		rect(0,0,1440,810,Color(.012,.018,.025,.77))
		dialog()
	if msg_time>0 and scene in ["camp","map"] and box=="":
		rect(406,650,628,58,SHADE,GOLD)
		label(message,421,665,598,19,GOLD,1)
	if c.error!="": label(c.error,310,40,820,20,UP,1,false,3)
	if age<.34:
		rect(0,0,1440,810,Color(0,0,0,1-age/.34))

func title():
	if scene=="splash":
		rect(0,0,1440,810,Color("080707"))
		ramp(Rect2(0,410,1440,400),Color(0,0,0,0),Color("361108"))
		embers(160)
		var t=clampf(age/.82,0,1)
		var w=838+135*pow(1-t,3)+age*6
		draw_texture_rect(LOGO,Rect2(720-w/2,392-w/4,w,w/2),false,Color(1,1,1,t))
		var x=200+age*490
		if x<1240:
			for j in 22:
				line(x-j*6,586,x-j*6+155,199,Color(1,.92,.7,.035*(1-j*.045)*t),7)
		label("O   R   C       I   N   C   .",300,645,840,19,Color(GOLD,t),1,true)
		if age>2.55: rect(0,0,1440,810,Color(0,0,0,(age-2.55)/.55))
		return
	cover(CAMP,SCREEN,.16+.07*sin(age*.09),.5)
	ramp(SCREEN,Color(0,0,0,.03),Color(.035,.035,.046,.88),false)
	ramp(Rect2(0,435,1440,375),Color(0,0,0,0),Color(.02,.024,.027,.9))
	embers(95)
	draw_texture_rect(LOGO,Rect2(676,48+sin(age*1.3)*3,668,334),false)
	var y=415
	if c.can_continue:
		button(836,y,350,55,"이어하기   ·   제 "+c.fmt(c.g.day)+"일","continue",0,1,21)
		y+=66
	button(836,y,350,55,"새 게임","new",0,0 if c.can_continue else 1,22)
	button(836,y+66,350,50,"환경 설정","options",0,0,18)
	button(836,y+126,350,50,"게임 종료","quit",0,0,18)
	label("ORC INC.     /     2.0",30,762,300,14,GRAY)
	label("F11   전체 화면",1130,760,275,14,GRAY,2)

func topbar():
	rect(0,0,1440,810,Color("0b1016"))
	ramp(Rect2(0,0,1440,73),Color("22262b"),INK)
	line(0,72,1440,72,EDGE)
	icon(5,23,6,61)
	label("오크 주식회사",95,16,267,29,GOLD,0,true)
	for i in 3:
		var x=422+i*139
		var key=["camp","map","book"][i]
		var hover=register(Rect2(x,0,139,72),key)
		if scene==key or hover:
			ramp(Rect2(x,0,139,72),Color(0,0,0,0),Color("533e21"))
			line(x,71,x+139,71,GOLD,3)
		label(["본영","세계 지도","상단 장부"][i],x,22,139,19,GOLD if scene==key else TEXT,1)
	icon(4,1004,17,38)
	label(c.fmt(c.g.gold)+" G",1048,19,175,23,GOLD)
	button(1232,17,83,38,"도움말","help",0,0,15)
	button(1325,17,88,38,"설정","options",0,0,15)

func footer():
	frame(24,730,1392,65)
	label("제 "+c.fmt(c.g.day)+"일",36,747,139,21,GOLD,1,true)
	line(182,745,182,780,EDGE)
	var hover=register(Rect2(186,732,1017,62),"news")
	label("왕국 소식",206,750,120,17,GOLD)
	label(d.news[c.g.news][0],310,750,777,17,TEXT if hover else GRAY)
	label("자세히  >",1095,751,106,15,GOLD,1)
	button(1217,738,190,49,"다음 날    »","day",0,1,20)

func base():
	frame(24,91,893,340)
	cover(CAMP,Rect2(28,95,885,332),.45,.12)
	ramp(Rect2(28,261,885,166),Color(0,0,0,0),Color(.02,.03,.045,.99))
	for i in 3:
		var x=61+i*192
		label(["총 전투력","총 병력","점령 영지"][i],x,339,169,16,GOLD)
		label([c.fmt(c.power()),c.fmt(c.count())+" 명",str(c.g.owned.size())+" / 9"][i],x,362,163,30,TEXT,0,false,2)
		if i<2: line(x+158,349,x+158,396,EDGE)
	button(680,343,197,57,"세계 지도    >","map",0,2,21)
	frame(24,448,893,265)
	label("군단 현황",47,460,152,22,TEXT,0,true)
	line(171,478,650,478,FINE)
	label("일일 유지비   "+c.fmt(c.upkeep())+" G",652,466,240,16,GOLD,2)
	for i in 3:
		var x=43+i*290
		var u=d.units[i]
		var r=Rect2(x,503,274,148)
		cover(portraits[i],r,.45,.19)
		ramp(Rect2(x,553,274,98),Color(0,0,0,0),Color(.018,.025,.033,.97))
		draw_rect(r,EDGE,false,1)
		label(u.name,x+15,583,162,21,TEXT,0,true,3)
		label("전투력  "+c.fmt(c.g.army[i]*c.unit_power(i)),x+15,615,152,15,GOLD)
		label(c.fmt(c.g.army[i])+" 명",x+157,601,102,22,TEXT,2,false,3)
		button(x,650,274,44,"+ "+c.fmt(u.size)+"명 모집      "+c.fmt(c.cost(i))+" G","hire",i,0,16)

func curve(i,x,y,w,h,mini):
	var prices=c.g.stocks[i].history.slice(-16 if mini else -period-1)
	var lo=prices.min()-1
	var hi=prices.max()+1
	var col=UP if prices[-1]>=prices[-2] else DOWN
	var dx=w/(prices.size()-1)
	if not mini:
		for j in 4:
			line(x,y+j*h/3,x+w,y+j*h/3,FINE)
			if absf(j/3.0-(hi-prices[-1])/(hi-lo))>.13:
				label(c.fmt(hi-j*(hi-lo)/3.0),x+w,y+j*h/3-9,49,12,GRAY,2)
	for j in range(1,prices.size()):
		var a=y+h*(hi-prices[j-1])/(hi-lo)
		var b=y+h*(hi-prices[j])/(hi-lo)
		var px=x+(j-.5)*dx
		if mini:
			line(px-dx*.5,a,px+dx*.5,b,col,1.65)
		else:
			var tint=UP if b<=a else DOWN
			line(px,minf(a,b)-4,px,maxf(a,b)+4,tint,1.4)
			rect(px-dx*.32,minf(a,b),dx*.64,maxf(2,absf(a-b)),tint)
			if j==prices.size()-1:
				rect(x+w+4,b-10,47,20,col)
				label(c.fmt(prices[j]),x+w+6,b-9,43,13,INK,1)

func exchange():
	frame(935,91,481,622)
	label("왕립 거래소",957,102,216,22,TEXT,0,true)
	label("●  개장 중    /    "+d.phases[c.phase()],1211,107,181,15,GREEN,2)
	for k in 2:
		button(953+k*221,143,221,32,["종목 시세","보유 주식"][k],"holding",k,1 if holding==(k==1) else 0,15)
	label("종목명",965,182,140,13,GRAY)
	if holding: label("수량",1114,182,83,13,GRAY,2)
	label("평균 단가" if holding else "현재가",1200,182,84,13,GRAY,2)
	label("평가 손익" if holding else "등락률",1290,182,99,13,GRAY,2)
	var row=0
	for i in 5:
		var st=c.g.stocks[i]
		if holding and not st.qty: continue
		var y=205+row*38
		row+=1
		var over=register(Rect2(949,y,452,38),"stock",i)
		var rate=(c.price(i)/float(st.history[-2])-1)*100
		var gain=st.qty*c.price(i)-st.basis
		var color=UP if (gain if holding else rate)>=0 else DOWN
		if selected==i or over:
			rect(949,y,452,38,Color("382f25") if selected==i else Color("272e34"))
			rect(949,y,3,38,GOLD)
		if candle_flash>0: rect(949,y,452,38,Color(color,candle_flash*.27))
		line(949,y+38,1401,y+38,FINE)
		icon(i,960,y+3,31)
		label(d.companies[i][0],997,y+7,123,16,GOLD if selected==i else TEXT)
		if holding: label(c.fmt(st.qty)+"주",1121,y+7,76,15,TEXT,2)
		else: curve(i,1128,y+8,81,23,true)
		label(c.fmt(st.basis/float(st.qty) if holding else c.price(i)),1209,y+7,75,16,TEXT,2)
		label(c.sign_num(gain) if holding else "%+.2f%%"%rate,1293,y+7,96,16,color,2)
	if row==0: label("보유 주식이 없습니다.",955,279,439,17,GRAY,1)
	var co=d.companies[selected]
	rect(947,402,457,190,Color("0f141a"))
	label(co[0]+"   "+c.fmt(c.price(selected))+" G",958,410,226,18,GOLD)
	for j in 3:
		var n=(j+1)*10
		button(1215+60*j,410,56,27,str(n)+"일","period",n,1 if n==period else 0,13)
	curve(selected,966,452,375,94,false)
	label("배당 "+c.fmt(co[3])+"%    /    10주 혜택   "+co[4],961,564,432,14,GREEN if c.perk(selected) else GRAY)
	label("보유  "+c.fmt(c.g.stocks[selected].qty)+"주",956,607,126,16,TEXT)
	button(1086,602,38,37,"-","shares",-1)
	rect(1125,602,96,37,INK,FINE)
	label(c.fmt(shares)+" 주",1128,608,90,16,TEXT,1)
	button(1223,602,38,37,"+","shares",1)
	button(1268,602,55,37,"+10","shares",10,0,15)
	button(1330,602,65,37,"최대","max",0,0,15)
	button(955,651,215,46,"매수","buy",0,2,19)
	button(1180,651,215,46,"매도","sell",0,3,19)

func world():
	frame(24,91,931,622)
	cover(MAP,Rect2(28,95,923,614))
	var coords=[]
	for l in d.lands: coords.append(Vector2(28+l.x*9.23,95+l.y*6.14))
	for i in 9:
		for j in d.lands[i].links:
			draw_dashed_line(coords[i],coords[j],Color("392216"),5,10)
			draw_dashed_line(coords[i],coords[j],GOLD,2,10)
	for i in 9:
		var pos=coords[i]
		var own=c.g.owned.has(float(i))
		var over=register(Rect2(pos-Vector2(60,32),Vector2(120,80)),"target",i)
		var clr=Color("14564e") if own else (Color("90261a") if c.reach(i) else INK)
		if target==i or over:
			draw_arc(pos,31+sin(elapsed*5)*2,0,TAU,44,GOLD,3,true)
		draw_circle(pos,24,GOLD)
		draw_circle(pos,22,clr)
		label("◆" if own else ("!" if c.reach(i) else "×"),pos.x-21,pos.y-17,42,27,TEXT,1)
		rect(pos.x-55,pos.y+24,110,30,GOLD if target==i else SHADE,EDGE)
		label(d.lands[i].name,pos.x-55,pos.y+28,110,15,INK if target==i else TEXT,1)
	frame(972,91,444,622)
	var own=c.g.owned.has(float(target))
	var foe=0 if target<=2 else (1 if target<=6 else 2)
	cover(CAMP if own else portraits[3+foe],Rect2(977,96,434,225),.4,.26)
	ramp(Rect2(977,209,434,112),Color(0,0,0,0),INK)
	label("에르덴 대륙   /   "+("아군 영지" if own else d.enemyNames[foe]),1001,234,380,16,GOLD)
	label(d.lands[target].name,1001,259,385,31,TEXT,0,true)
	var items=[["점령 영지",str(c.g.owned.size())+" / 9"],["아군 전투력",c.fmt(c.power())]]
	if not own:
		items.append_array([["적군 전투력",c.fmt(d.lands[target].power)],["점령 보상",c.fmt(c.reward(target))+" G"],["보급 계약",d.companies[d.contractors[target]][0]]])
	else:
		items.append(["기본 영지 수입","200 G" if target==0 else "80 G"])
	for i in items.size(): pair(998,336+42*i,389,items[i][0],items[i][1])
	label("붉은 영지를 선택해 진군하세요." if own else ("점령 시 계약 기업의 내일 등락률 +8%p" if c.reach(target) else "이웃 영지를 먼저 점령하세요."),995,553,395,16,GRAY,1)
	button(996,589,395,49,"출정하기","march",0,2,20,c.reach(target) and c.power()>0)
	button(996,649,395,44,"본영 복귀","camp")

func battlefield():
	fight.paint(self)
	ramp(Rect2(0,0,1440,154),Color(.022,.018,.03,.94),Color(0,0,0,0))
	ramp(Rect2(0,578,1440,232),Color(0,0,0,0),Color(.018,.016,.024,.98))
	for i in 2:
		var x=44+i*840
		var col=GREEN if not i else UP
		var ratio=fight.hp[i]/fight.capacity[i]
		label(["오크 주식회사",d.enemyNames[fight.foe-3]][i],x,20,512,24,TEXT,i*2,true,3)
		label(c.fmt(ceili(fight.hp[i]))+" / "+c.fmt(fight.capacity[i]),x,27,512,17,col,(1-i)*2,false,3)
		rect(x,63,512,20,INK,EDGE)
		rect(x+3+(1-ratio)*506*i,66,506*ratio,14,col)
		for j in range(1,10): line(x+j*51.2,66,x+j*51.2,80,Color(0,0,0,.35))
	label(d.lands[target].name+" 전투",568,17,304,27,GOLD,1,true,4)
	label("%02d : %02d"%[int(fight.time)/60,int(fight.time)%60],600,59,240,18,TEXT,1,false,3)
	var active=fight.result==-1
	if active:
		if fight.time<Battle.ENTRY:
			label("전   군     진   격",335,129,770,38,TEXT,1,true,6)
		elif fight.order!=-1:
			label(d.units[fight.order].skill+" !",335,130,770,39,Battle.COLORS[fight.order],1,true,6)
		if fight.paused:
			rect(0,0,1440,810,Color(0,0,0,.52))
			label("일시 정지",470,335,500,44,TEXT,1,true,5)
			label("Space 키로 전투 재개",470,409,500,19,GOLD,1,false,3)
		label("적 태세   "+d.intents[fight.intent]+"      /      "+d.units[fight.intent].skill+"에 취약",420,645,600,20,TEXT,1,false,4)
		button(38,718,174,50,"재개" if fight.paused else "일시 정지","pause")
		button(1228,718,174,50,"철수","retreat")
		for i in 3:
			var x=255+315*i
			var r=Rect2(x,691,300,96)
			var ready=fight.cooldown<=0 and fight.time>=Battle.ENTRY and fight.alive_types.has(i) and not fight.paused
			var over=register(r,"skill",i)
			var best=i==fight.intent
			var border=GOLD if best else EDGE
			ramp(r,Color("794823") if best else Color("292d36"),INK)
			draw_texture_rect(portraits[i],Rect2(x+8,699,80,80),false)
			label(d.units[i].name,x+103,704,130,15,GOLD)
			label(d.units[i].skill,x+103,729,181,22,TEXT,0,true)
			rect(x+258,703,27,27,INK,border)
			label(i+1,x+258,706,27,15,TEXT,1)
			if not ready:
				var fraction=fight.cooldown/2.75 if fight.cooldown>0 else 1.0
				rect(x,691,300*fraction,96,Color(.04,.06,.09,.65))
				if fight.cooldown>0:
					label("%.1f"%fight.cooldown,x+228,743,58,17,GOLD,2)
			draw_rect(r,TEXT if over and ready else border,false,3 if best else 1)
	else:
		label("승    리" if fight.result==0 else "패    배",200,168,1040,69,GOLD,1,true,9)

func pair(x,y,w,a,b):
	line(x,y+36,x+w,y+36,FINE)
	label(a,x,y+3,w*.45,16,GRAY)
	label(b,x+w*.45,y+3,w*.55,17,GOLD,2)

func dialog():
	var h={"book":610,"intro":443,"result":448,"help":520,"news":399,"options":493,"reset":242,"retreat":242,"hire":470}.get(box,391)
	var y=(810-h)/2.0
	var title_text={"book":"상단 장부","intro":"황금 평원의 상인","result":"원정 보고","help":"상인의 길","news":"왕국 소식","options":"환경 설정","reset":"새 게임","retreat":"철수","hire":d.units[unit].name+" 모집","buy":"매수 주문","sell":"매도 주문"}.get(box,"")
	frame(396,y,648,h)
	label(title_text,430,y+19,495,25,GOLD,0,true)
	button(972,y+18,43,39,"×","close",0,0,23)
	line(418,y+72,1021,y+72,EDGE)
	var start=y+86
	var end=y+h-75
	match box:
		"intro":
			cover(CAMP,Rect2(429,start,582,140),.35,.2)
			label("평범한 인간 상인이던 당신에게 용병단과 금화가 생겼습니다.",429,start+156,582,18,TEXT)
			label("왕국 소식을 읽고 다섯 기업에 투자해 군단을 키우세요.",429,start+191,582,18,TEXT)
			label("세계 지도에서 아홉 영지를 모두 차지하면 승리합니다.",429,start+226,582,18,GOLD)
			button(429,end,582,49,"오크 주식회사 설립","close",0,1,19)
		"options":
			var rows=[["배경 음악","music",music_on],["효과음","sound",sound_on],["화면 흔들림 줄이기","reduced",reduced],["전체 화면   F11","full",DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN]]
			for j in 4:
				label(rows[j][0],430,start+12+j*54,348,18,TEXT)
				button(834,start+6+j*54,176,40,"켜짐" if rows[j][2] else "꺼짐",rows[j][1],0,4 if rows[j][2] else 0)
			label("거래 · 모집 · 결산 · 원정 종료 후 자동 저장",425,start+238,590,16,GRAY,1)
			if scene!="title": button(430,end-56,580,45,"타이틀로 돌아가기","title")
			button(430,end,580,48,"닫기","close",0,1)
		"help":
			var tips=["왕국 소식은 다음 날의 시세에 영향을 줍니다.","매수와 매도 수수료는 각각 0.5%입니다. 5일마다 배당합니다.","10주 이상 보유하면 각 기업의 주주 혜택을 받습니다.","주문 수량은 버튼 또는 숫자 키와 Backspace로 조절하세요.","군단 카드에서 병사를 모집하고 일일 유지비를 확인하세요.","결산 후 골드가 부족하면 병력의 6%가 이탈합니다.","세계 지도에서 붉은 영지를 골라 출정하세요.","전투는 자동 진행됩니다. 금빛 명령을 내리면 치명타가 터집니다.","N   다음 날      M   지도      1 / 2 / 3   명령      Space   일시 정지"]
			for i in tips.size():
				label(tips[i],431,start+6+37*i,578,17,GOLD if i%3==0 else TEXT)
			button(429,end,582,48,"확인","close",0,1)
		"book":
			var value=0
			for i in 5: value+=c.price(i)*c.g.stocks[i].qty
			var rows=[["총자산",c.fmt(value+c.g.gold)+" G"],["주식 평가액",c.fmt(value)+" G"],["누적 실현 손익 / 배당",c.sign_num(c.g.realized)+" G   /   "+c.fmt(c.g.dividends)+" G"],["일일 수입 / 유지비",c.fmt(c.income())+" G   /   "+c.fmt(c.upkeep())+" G"]]
			for j in rows.size(): pair(430,start+40*j,580,rows[j][0],rows[j][1])
			for j in mini(7,c.g.log.size()-scroll):
				var entry=c.g.log[j+scroll]
				label(c.fmt(entry.day)+"일",430,start+187+j*35,73,15,GOLD)
				label(entry.message,507,start+187+j*35,500,16,TEXT)
			button(430,end,280,46,"최근 기록","scroll",-7,0,17,scroll>0)
			button(730,end,280,46,"이전 기록","scroll",7,0,17,scroll+7<c.g.log.size())
		"news":
			var ev=d.news[c.g.news]
			label(ev[0],430,start+5,580,18,TEXT)
			for i in 2:
				pair(430,start+48+i*40,580,d.companies[ev[1+i*2]][0],"수요 증가 예상" if ev[2+i*2]>0 else "수요 감소 예상")
			pair(430,start+128,580,"다음 배당일","제 "+c.fmt(c.g.day+5-int(c.g.day)%5)+"일")
			var names=[]
			for j in c.g.contracts: names.append(d.companies[j][0])
			label("보급 계약    "+("없음" if names.is_empty() else ", ".join(names)),430,start+187,580,16,GOLD)
			button(430,end,580,46,"확인","close",0,1)
		"hire":
			var u=d.units[unit]
			cover(portraits[unit],Rect2(431,start+3,163,170))
			pair(617,start+7,390,"부대 규모",c.fmt(u.size)+"명")
			pair(617,start+48,390,"전투 명령",u.skill)
			pair(617,start+89,390,"기본 전투력","+"+c.fmt(c.unit_power(unit)*u.size*packs))
			pair(617,start+130,390,"모집 병력",c.fmt(u.size*packs)+"명")
			button(431,start+208,76,46,"-","packs",-1)
			label(str(packs)+"개 부대",511,start+215,340,21,TEXT,1)
			button(851,start+208,72,46,"+","packs",1)
			button(933,start+208,74,46,"+5","packs",5)
			button(430,end,580,49,c.fmt(packs*c.cost(unit))+" G   모집 확정","enlist",0,1,19,c.g.gold>=packs*c.cost(unit))
		"reset","retreat":
			var leave=box=="retreat"
			label("지금까지의 피해에 따라 병력을 잃습니다. 철수할까요?" if leave else "저장한 상단과 영지 정보를 지우고 새로 시작할까요?",430,start+11,579,18)
			button(430,end,278,48,"취소","close")
			button(730,end,278,48,"철수" if leave else "새로 시작","leave" if leave else "reset",0,2)
		"result":
			var win=fight.result==0
			var final=win and c.g.owned.size()==9
			label("대륙 통일" if final else ("점령 성공" if win else ("철수" if retreated else "패배")),429,start,582,39,GOLD,1,true)
			label("평범한 상인이었던 당신은 이제 에르덴의 지배자입니다." if final else d.lands[target].name+" 전투",430,start+67,580,19,TEXT,1)
			pair(430,start+112,580,"병력 손실",c.fmt(lost)+"명")
			if win:
				pair(430,start+155,580,"점령 보상","+"+c.fmt(c.reward(target))+" G")
				pair(430,start+198,580,"보급 계약",d.companies[d.contractors[target]][0]+"   +8%p")
			else: label("본영에서 군단을 보강하고 다시 도전하세요.",430,start+184,580,18,TEXT,1)
			button(430,end,278,48,"지도 보기","close")
			button(730,end,278,48,"본영 복귀","camp",0,1)
		"buy","sell":
			var cost=c.price(selected)*shares
			var fee=c.fee(selected,shares)
			var buy=box=="buy"
			var rows=[["종목",d.companies[selected][0]],["주문",c.fmt(c.price(selected))+" G × "+c.fmt(shares)+"주"],["수수료",c.fmt(fee)+" G"],["결제 금액" if buy else "수령 금액",c.fmt(cost+fee if buy else cost-fee)+" G"]]
			for j in 4: pair(430,start+j*49,580,rows[j][0],rows[j][1])
			button(430,end,580,49,"매수 확정" if buy else "매도 확정","execute",0,2 if buy else 3,19)

# A deterministic demonstration uses its own save slot and normal game actions.
func demo():
	var steps=[[5.5,"reset"],[7.1,"close"],[8.6,"shares",10],[8.9,"buy"],[9.9,"execute"],[10.7,"day"],[11.4,"hire",0],[12.35,"enlist"],[13.1,"map"],[15.2,"march"]]
	if video_step<steps.size():
		var st=steps[video_step]
		if elapsed>=st[0]:
			activate(st[1],st[2] if st.size()>2 else 0)
			video_step+=1
	elif scene=="battle" and fight.time>2.95 and fight.cooldown<=0 and fight.result==-1:
		fight.command(next_order%3)
		next_order+=1
	elif scene=="map" and box=="result" and age>2.8:
		print("DEMO COMPLETE: ",c.g.owned," ",c.g.gold," ",c.g.army," ",fight.result)
		shutdown(0 if fight.result==0 else 1)
