extends SceneTree

const Campaign=preload("res://native/campaign.gd")
const Battle=preload("res://native/battle.gd")
var checks=0
var failures=0

func check(ok,description):
	checks+=1
	if not ok:
		printerr("FAIL ",description)
		failures+=1

func silent(_key,_volume):
	pass

func simulate(c,i,issue):
	var f=Battle.new(c,i,silent)
	f.paused=true
	f.advance(.1)
	check(f.time==0,"pause")
	f.paused=false
	for j in 1500:
		f.advance(.05)
		if issue and f.cooldown<=0:
			f.command(f.intent)
		if f.result!=-1:
			break
	check(f.result!=-1,"army reached a result")
	return f

func _init():
	seed(279)
	var c=Campaign.new(true)
	c.reset()
	check(c.g.gold==12480 and c.power()==1200,"starting army")
	c.trade(0,10,true)
	check(c.g.gold==11193 and c.cost(0)==672,"fee & shareholder cost")
	check(Campaign.new(true).g.gold==11193,"restored save")
	c.trade(0,11,false)
	check(c.g.stocks[0].qty==10,"oversell blocked")
	c.trade(0,10,false)
	check(c.g.realized==-14 and c.g.stocks[0].basis==0,"realized gain")
	c.trade(4,10,true)
	for i in 4: c.tomorrow()
	check(c.g.dividends>0 and c.income()==250,"dividends and tax")
	c.reset()
	check(not c.reach(8) and c.reach(1),"roads")
	var defeat=simulate(c,2,false)
	check(defeat.result==1,"enemy victory")
	c.settle(2,false,0,false)
	check(c.count()<110 and c.g.owned.size()==1,"casualties after defeat")
	c.reset()
	for i in range(1,9):
		for turn in 150:
			if c.power()>=c.data.lands[i].power: break
			var event=c.data.news[c.g.news]
			var symbol=event[1] if event[2]>0 else (event[3] if event[4]>0 else 4)
			var q=c.max_buy(symbol)
			if q>0: c.trade(symbol,q,true)
			c.tomorrow()
			if q>0: c.trade(symbol,q,false)
			while c.g.gold>5600 and c.power()<c.data.lands[i].power:
				c.hire((turn+i)%3,1)
		check(c.reach(i),"reachable")
		var f=simulate(c,i,true)
		check(f.result==0 and f.cmd_count>0,"territory "+str(i))
		c.settle(i,f.result==0,f.hp[0]/f.capacity[0],false)
		check(not c.reach(i) and c.g.contracts.has(c.data.contractors[i]),"occupation and supply")
	check(Campaign.new(true).g.owned.size()==9,"save full campaign")
	print("Native campaign: ",checks," checks, ",failures," failures, ",c.g.owned.size()," regions on day ",c.g.day)
	quit(1 if failures else 0)
