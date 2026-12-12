const test=require('node:test');
const assert=require('node:assert/strict');
const G=require('../game.js');
const fixed=()=>0.5;

test('orders enforce integer shares, available funds including fees, and position limits',()=>{
  const g=G.create(), before=structuredClone(g);
  for (const n of [-1,0,0.1,NaN,Infinity,99999999]) assert.ok(G.trade(g,0,n,true));
  assert.ok(G.trade(g,0,1,false));
  assert.deepEqual(g,before);
  for(const cash of [0,128,129,500,12516,75000]) {
    g.gold=cash;
    const max=G.affordable(g,0);
    assert.ok(G.buyTotal(g.stocks[0],max)<=cash);
    assert.ok(G.buyTotal(g.stocks[0],max+1)>cash);
  }
});
test('average basis and realized return reconcile on partial and full sales',()=>{
  const g=G.create(),s=g.stocks[0],cash=g.gold;
  G.trade(g,0,12,true);
  assert.equal(s.basis,1544);
  s.history.push(160);
  G.trade(g,0,2,true);
  assert.equal(s.basis,1866);
  G.trade(g,0,7,false);
  assert.equal(g.realized,181);
  assert.equal(s.basis,933);
  G.trade(g,0,7,false);
  assert.equal(s.basis,0);
  assert.equal(g.gold-cash,g.realized);
});
test('shareholder perks apply at ten shares and disappear on sale',()=>{
  const g=G.create();
  for(let i=0;i<5;i++) assert.equal(G.trade(g,i,10,true),null);
  assert.equal(G.power(g),1478);
  assert.equal(G.cost(g,0),672);
  assert.equal(G.cost(g,1),576);
  assert.equal(G.income(g),250);
  for(let i=0;i<5;i++) G.trade(g,i,1,false);
  assert.equal(G.power(g),1200);
  assert.equal(G.cost(g,0),840);
  assert.equal(G.income(g),200);
});
test('fifth day settles dividends at the previous close and credits territory income',()=>{
  const g=G.create();
  G.trade(g,4,10,true);
  for(let i=0;i<3;i++) G.nextDay(g,fixed);
  assert.equal(g.dividends,0);
  const cash=g.gold,payout=G.dividend(g,4);
  G.nextDay(g,fixed);
  assert.equal(g.dividends,payout);
  assert.equal(g.gold,cash+payout+250-66);
  assert.equal(g.stocks[4].history.length,31);
});
test('unaffordable recruitment and military shortfall cannot produce negative currency',()=>{
  const g=G.create();
  assert.ok(G.recruit(g,2,1000));
  assert.equal(G.sum(g.army),110);
  g.gold=0;g.army=[500,20,30];
  G.nextDay(g,fixed);
  assert.equal(g.army[0],470);
  assert.equal(g.gold,0);
});
test('cannot attack disconnected land or collect a reward twice, contracts expire at close',()=>{
  const g=G.create();
  assert.equal(G.startBattle(g,8),false);
  assert.equal(G.startBattle(g,1),true);
  while(g.battle.enemy) G.strike(g,g.battle.intent,fixed);
  assert.ok(G.resolve(g).won);
  assert.equal(g.gold,12480+G.reward(1));
  assert.equal(G.startBattle(g,1),false);
  assert.equal(G.resolve(g),undefined);
  assert.equal(G.contractRate(g,0),8);
  G.nextDay(g,fixed);
  assert.equal(G.price(g.stocks[0]),152);
  assert.equal(G.contractRate(g,0),0);
});
test('retreat and defeat preserve enemy territory',()=>{
  const g=G.create();
  G.startBattle(g,1);
  assert.equal(G.resolve(g).title,'철수');
  g.army=[2,0,0];
  G.startBattle(g,2);
  assert.equal(G.strike(g,1),undefined);
  G.strike(g,0,fixed);
  assert.equal(G.resolve(g).title,'패배');
  assert.deepEqual(g.owned,[0]);
});
test('full campaign is winnable from initial funds using trades, hiring and combat',()=>{
  const g=G.create();
  for(let i=1;i<G.lands.length;i++){
    while(G.power(g)<G.lands[i].power){
      assert.ok(g.day<100);
      const [,a,b,c,d]=G.news[g.news];
      const company=b>0?a:d>0?c:4;
      const shares=G.affordable(g,company);
      if(shares) G.trade(g,company,shares,true);
      G.nextDay(g,fixed);
      if(shares) G.trade(g,company,shares,false);
      while(g.gold>5500 && G.power(g)<G.lands[i].power) G.recruit(g,1);
    }
    assert.ok(G.startBattle(g,i));
    while(g.battle.hp && g.battle.enemy) G.strike(g,g.battle.intent,fixed);
    assert.ok(G.resolve(g).won);
  }
  assert.equal(g.owned.length,9);
  assert.ok(g.realized>0);
});
