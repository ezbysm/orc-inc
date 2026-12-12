extends RefCounted

var data = JSON.parse_string(FileAccess.get_file_as_string("res://native/data.json"))
var g: Dictionary
var can_continue = false
var save_path = "user://campaign.dat"
var error = ""

func _init(test = false):
	if test:
		save_path = "user://test-campaign.dat"
	g = data.initial.duplicate(true)
	if FileAccess.file_exists(save_path):
		var f = FileAccess.open(save_path, FileAccess.READ)
		if f:
			var saved = f.get_var()
			if saved is Dictionary and saved.get("version") == 1 and saved.has_all(g.keys()):
				g = saved
				can_continue = true

func reset():
	g = data.initial.duplicate(true)
	save()

func save():
	var f = FileAccess.open(save_path+".tmp", FileAccess.WRITE)
	if f:
		f.store_var(g)
		f.close()
		if DirAccess.rename_absolute(save_path+".tmp", save_path) == OK:
			can_continue = true
			error = ""
			return
	error = "저장 실패 · 디스크 공간과 쓰기 권한을 확인하세요."

func note(msg):
	g.log.push_front({"day":g.day,"message":msg})
	if g.log.size()>100:
		g.log.pop_back()

func fmt(n):
	var s = str(absi(roundi(n)))
	var i = s.length()-3
	while i>0:
		s = s.insert(i,",")
		i -= 3
	return ("-" if n<0 else "")+s

func sign_num(n):
	return ("+" if n>0 else "")+fmt(n)

func price(i):
	return g.stocks[i].history.back()

func perk(i):
	return g.stocks[i].qty >= 10

func unit_power(i):
	return data.units[i].power * (1.4 if i==2 and perk(2) else 1.0)

func power():
	var total = 0.0
	for i in 3:
		total += unit_power(i)*g.army[i]
	return roundi(total*(1.12 if perk(1) else 1.0))

func count():
	return int(g.army[0]+g.army[1]+g.army[2])

func cost(i):
	var reduced = (i==0 and perk(0)) or (i==1 and perk(3))
	return roundi(data.units[i].cost*(0.8 if reduced else 1.0))

func upkeep():
	return floori(count()*0.6)

func income():
	return floori((200+(g.owned.size()-1)*80)*(1.25 if perk(4) else 1.0))

func reach(i):
	if g.owned.has(float(i)): return false
	for j in g.owned:
		if data.lands[i].links.has(float(j)) or data.lands[j].links.has(float(i)):
			return true
	return false

func reward(i):
	return roundi(data.lands[i].power*0.65)

func max_buy(i):
	return floori(g.gold*200.0/(201.0*price(i)))

func fee(i,q):
	return ceili(price(i)*q*0.005)

func trade(i,q,buy):
	var s = g.stocks[i]
	var gross = price(i)*q
	var charge = fee(i,q)
	if q<=0: return "수량을 확인하세요."
	if buy:
		if gross+charge>g.gold: return "수수료를 포함한 골드가 부족합니다."
		g.gold -= gross+charge
		s.basis += gross+charge
		s.qty += q
	else:
		if q>s.qty: return "보유 주식이 부족합니다."
		var basis = roundi(s.basis*q/float(s.qty))
		s.basis -= basis
		s.qty -= q
		g.gold += gross-charge
		g.realized += gross-charge-basis
	note(data.companies[i][0]+" "+fmt(q)+"주 "+("매수" if buy else "매도")+" · 수수료 "+fmt(charge)+" G")
	save()
	return g.log[0].message

func hire(i,q):
	var u = data.units[i]
	var total = cost(i)*q
	if q<1 or total>g.gold: return "모집에 필요한 골드가 부족합니다."
	g.army[i] += u.size*q
	g.gold -= total
	note(u.name+" "+fmt(u.size*q)+"명 합류 · -"+fmt(total)+" G")
	save()
	return g.log[0].message

func phase():
	return floori((g.day-1)/5.0)%3

func tomorrow():
	var event = data.news[g.news]
	var payout = 0
	var cash = income()-upkeep()
	for i in 5:
		var p = price(i)
		var s = g.stocks[i]
		var c = data.companies[i]
		if int(g.day+1)%5==0:
			payout += floori(p*s.qty*c[3]/100.0)
		var shock = event[2] if i==event[1] else (event[4] if i==event[3] else 0)
		var rate = shock+[0.4,1.7,-1.6][phase()]+8*g.contracts.count(float(i))+randf_range(-c[2],c[2])+log(float(c[1])/p)*4
		s.history.pop_front()
		s.history.append(maxi(10,roundi(p*(1.0+rate/100.0))))
	g.contracts.clear()
	g.gold += cash+payout
	g.dividends += payout
	g.news = (int(g.news)+randi_range(1,data.news.size()-1))%data.news.size()
	g.day += 1
	note("일일 결산 "+sign_num(cash)+" G"+(" · 배당 +"+fmt(payout)+" G" if payout else ""))
	if g.gold<0:
		g.gold = 0
		for i in 3: g.army[i] = floori(g.army[i]*0.94)
		note("군비 부족으로 병력 6%가 이탈했습니다.")
	save()
	return g.log[0].message

func settle(i,won,hp_ratio,retreat):
	var old = count()
	var loss = (0.18 if won else 0.32)*(1.0-hp_ratio)
	for j in 3:
		g.army[j] -= roundi(g.army[j]*loss)
	if won and reach(i):
		g.gold += reward(i)
		g.owned.append(float(i))
		g.contracts.append(data.contractors[i])
		note(data.companies[data.contractors[i]][0]+" 보급 계약 · 다음 날 주가 변동률 +8%p")
	var lost = old-count()
	note(data.lands[i].name+(" 점령" if won else (" 철수" if retreat else " 패배"))+" · 병력 손실 "+fmt(lost)+"명")
	g.battle = null
	save()
	return lost
