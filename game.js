'use strict';
const Game = (() => {
  const companies = [
    // name, reference price, volatility, five-day dividend %, shareholder benefit
    ['오크 용병단', 128, 8, 1, '오크 모집비 −20%'],
    ['드워프 철공소', 245, 6, 2, '총 전투력 +12%'],
    ['마탑 연구소', 372, 12, 0, '마법사 전투력 +40%'],
    ['엘프 무역상회', 186, 7, 2, '궁수 모집비 −20%'],
    ['왕립 은행', 94, 4, 4, '영지 수입 +25%']
  ];
  const units = [
    {name:'오크 전사', skill:'강철 돌격', power:8, size:10, cost:840},
    {name:'엘프 궁수', skill:'화살 폭우', power:12, size:6, cost:720},
    {name:'인간 마법사', skill:'비전 폭발', power:20, size:4, cost:880}
  ];
  // Roads are bidirectional. A newly captured province unlocks its neighbors.
  const lands = [
    {name:'황금 평원', x:32, y:72, power:0, links:[]},
    {name:'안개숲', x:17, y:49, power:1100, links:[0]},
    {name:'은빛 항구', x:52, y:74, power:1570, links:[0]},
    {name:'바람 언덕', x:43, y:46, power:2100, links:[1,2]},
    {name:'서리 요새', x:31, y:21, power:2750, links:[1,3]},
    {name:'검은 관문', x:69, y:59, power:3450, links:[2,3]},
    {name:'별의 성채', x:59, y:23, power:4300, links:[4,3]},
    {name:'잿빛 황야', x:82, y:38, power:5200, links:[5,6]},
    {name:'용의 심장', x:86, y:13, power:7200, links:[7]}
  ];
  // A supply contract adds one positive shock at the next close.
  const contractors = [null,0,3,4,1,0,2,1,2];
  const contractRate = (g,i) => g.contracts.filter(n=>n===i).length * 8;
  const news = [
    ['북부 국경에 전운이 감돌며 오크 용병 수요가 급증하고 있습니다.',0,10,1,5],
    ['철광맥이 발견됐습니다. 드워프 철공소가 채굴권을 확보했습니다.',1,12,4,2],
    ['마력 폭풍으로 연구소가 폐쇄되고 해상 교역도 흔들립니다.',2,-14,3,-5],
    ['마탑의 순간이동 주문이 교역에 도입됩니다. 마법과 무역에 호재입니다.',2,14,3,6],
    ['왕국이 금리를 인상했습니다. 은행 수익은 늘고 연구 자금은 줄어듭니다.',4,6,2,-8],
    ['남부 항로가 열리며 엘프 상단과 왕립 은행의 수혜가 예상됩니다.',3,11,4,3],
    ['휴전 협상으로 용병과 철제 장비 주문이 줄고 있습니다.',0,-9,1,-7],
    ['왕실이 마법 광석에 관세를 부과합니다. 철공소와 마탑이 반발합니다.',1,-10,2,-7],
    ['마탑이 오크 호위대를 고용했습니다. 마법석 탐사가 시작됩니다.',0,7,2,12],
    ['해적이 남쪽 항로를 봉쇄했습니다. 상단이 용병을 급히 구합니다.',3,-11,0,8]
  ];
  const sum = a => a.reduce((x,y)=>x+y,0);
  const fmt = n => Math.round(n).toLocaleString('en-US');
  const price = stock => stock.history.at(-1);
  const change = stock => (price(stock)/stock.history.at(-2)-1)*100;
  const benefit = (g,i) => g.stocks[i].qty >= 10;
  const unitPower = (g,i) => units[i].power * (i===2 && benefit(g,2) ? 1.4 : 1);
  const power = g => Math.round(sum(g.army.map((n,i)=>n*unitPower(g,i))) * (benefit(g,1)?1.12:1));
  function cost(g,i) {
    const discount = (i===0 && benefit(g,0)) || (i===1 && benefit(g,3));
    return Math.round(units[i].cost * (discount ? 0.8 : 1));
  }
  const income = g => Math.floor((200+(g.owned.length-1)*80)*(benefit(g,4)?1.25:1));
  const upkeep = g => Math.floor(sum(g.army)*0.6);
  const reward = i => Math.round(lands[i].power*0.65);
  const marketValue = g => sum(g.stocks.map(s=>s.qty*price(s)));
  const reachable = (g,i) => !g.owned.includes(i) && g.owned.some(j=>lands[j].links.includes(i)||lands[i].links.includes(j));
  const phase = g => Math.floor((g.day-1)/5)%3;
  const phases = ['회복기','호황기','긴축기'];
  const fee = amount => Math.ceil(amount*0.005);
  const buyTotal = (s,q) => price(s)*q+fee(price(s)*q);
  const affordable = (g,i) => Math.floor(Math.floor(g.gold*200/201)/price(g.stocks[i]));
  const dividend = (g,i) => Math.floor(price(g.stocks[i])*g.stocks[i].qty*companies[i][3]/100);
  function note(g,message) {
    g.log.unshift({day:g.day,message});
    g.log.length = Math.min(100,g.log.length);
    return message;
  }
  function create() {
    const prior = [
      [82,86,84,91,95,90,88,93,98,96,102,109,105,107,103,99,104,109,114,112,118,123,118,114,111,115,121,125,118,120],
      [281,275,266,271,275,264,267,258,263,260,257,249,255,251,246,251,259,262,253,246,239,237,240,246,242,250,255,263,256,253],
      [296,302,317,308,329,331,339,324,331,343,337,343,352,367,359,352,345,336,335,324,341,348,362,351,339,353,347,354,366,356],
      [217,213,206,211,207,198,194,186,190,186,180,192,198,201,199,197,193,198,205,209,205,193,201,197,189,183,189,196,193,190],
      [86,87,86,85,86,87,89,88,87,88,89,90,89,90,89,87,86,88,89,88,89,90,92,91,92,91,90,92,91,93]
    ];
    const g = {
      version:1, contracts:[], day:1, gold:12480, army:[60,35,15], owned:[0], news:0,
      stocks:companies.map((c,i)=>({history:[...prior[i],c[1]],qty:0,basis:0})),
      log:[], realized:0, dividends:0, battle:null, muted:false
    };
    note(g,'평범한 인간 상인인 당신은 황금 평원에서 오크 주식회사를 세웠습니다. 투자로 군단을 키워 아홉 영지를 통일하세요.');
    return g;
  }
  function trade(g,i,q,buy) {
    const s=g.stocks[i];
    if (!Number.isSafeInteger(q) || q<1) return '수량을 한 주 이상 입력하세요.';
    const amount=q*price(s), charge=fee(amount);
    if (buy) {
      if (amount+charge>g.gold) return '수수료를 포함한 골드가 부족합니다.';
      g.gold-=amount+charge;
      s.basis+=amount+charge;
      s.qty+=q;
    } else {
      if (q>s.qty) return '보유 수량이 부족합니다.';
      const basis=Math.round(s.basis*q/s.qty);
      g.gold+=amount-charge;
      g.realized+=amount-charge-basis;
      s.basis-=basis;
      s.qty-=q;
    }
    note(g,companies[i][0]+' '+fmt(q)+'주 '+(buy?'매수':'매도')+' · '+fmt(amount)+' G (수수료 '+fmt(charge)+' G)');
    return null;
  }
  function recruit(g,i,q=1) {
    const total=cost(g,i)*q;
    if (!Number.isSafeInteger(q)||q<1||total>g.gold) return '모집에 필요한 골드가 부족합니다.';
    g.gold-=total;
    g.army[i]+=units[i].size*q;
    note(g,units[i].name+' '+fmt(units[i].size*q)+'명 합류 · −'+fmt(total)+' G');
    return null;
  }
  function nextDay(g,random=Math.random) {
    const [,a,b,c,d]=news[g.news];
    const cash=income(g)-upkeep(g);
    const payout=(g.day+1)%5===0 ? sum(companies.map((_,i)=>dividend(g,i))) : 0;
    const cycle=[0.4,1.7,-1.6][phase(g)];
    g.stocks.forEach((s,i)=>{
      const p=price(s), [,base,vol]=companies[i];
      const shock=i===a?b:i===c?d:0;
      const rate=shock+cycle+contractRate(g,i)+(random()*2-1)*vol+Math.log(base/p)*4;
      s.history.shift();
      s.history.push(Math.max(10,Math.round(p*(1+rate/100))));
    });
    g.contracts=[];
    g.gold+=payout+cash;
    g.dividends+=payout;
    g.news=(g.news+1+Math.floor(random()*(news.length-1)))%news.length;
    g.day++;
    if (g.gold<0) {
      g.army=g.army.map(n=>Math.floor(n*0.94));
      g.gold=0;
      note(g,'군비 부족으로 병력 6%가 이탈했습니다.');
    }
    return note(g,'일일 결산 '+(cash>=0?'+':'')+fmt(cash)+' G'+(payout?' · 배당 +'+fmt(payout)+' G':''));
  }
  const enemyNames=['고블린 약탈단','흑철 기사단','화염룡 군단'];
  const enemyIndex = i => i<=2 ? 0 : i<=6 ? 1 : 2;
  const intents=['방진','강습','장벽'];
  function startBattle(g,i) {
    if (!reachable(g,i)||!power(g)||g.battle) return false;
    g.battle={i,hp:power(g),enemy:lands[i].power,round:1,intent:(i-1)%3};
    return true;
  }
  // Each enemy stance is vulnerable to one corps. A depleted corps cannot act.
  function strike(g,skill,random=Math.random) {
    const b=g.battle;
    if (!b||!g.army[skill]) return;
    const critical=skill===b.intent;
    const multiplier=1+Math.min(0.25,g.army[skill]*unitPower(g,skill)/power(g)*0.5);
    const hit=Math.ceil(power(g)*(0.18+random()*0.055)*multiplier*(critical?1.45:1));
    b.enemy=Math.max(0,b.enemy-hit);
    const damage=b.enemy ? Math.ceil(lands[b.i].power*(0.22+random()*0.045)*(critical?0.67:1)) : 0;
    b.hp=Math.max(0,b.hp-damage);
    b.round++;
    b.intent=(b.intent+1+Math.floor(random()*2))%3;
    return {critical,hit,damage};
  }
  function resolve(g) {
    const b=g.battle;
    if (!b) return;
    const won=!b.enemy;
    const ratio=won ? 0.18 : 0.32;
    const loss=ratio*(1-b.hp/power(g));
    const before=sum(g.army);
    g.army=g.army.map(n=>Math.max(0,n-Math.round(n*loss)));
    const lost=before-sum(g.army);
    if (won) {
      g.gold+=reward(b.i);
      g.owned.push(b.i);
      g.contracts.push(contractors[b.i]);
      note(g,companies[contractors[b.i]][0]+' 보급 계약 · 내일 주가 변동률 +8%p');
    }
    g.battle=null;
    const title=won?'점령 성공':b.hp?'철수':'패배';
    note(g,lands[b.i].name+' '+title+' · 병력 손실 '+lost+'명'+(won?' · +'+fmt(reward(b.i))+' G':''));
    return {i:b.i,won,lost,title};
  }
  return {companies, units, lands, contractors, contractRate, news, sum, fmt, price, change, benefit, unitPower, power, cost, income,
    upkeep, reward, marketValue, reachable, phase, phases, fee, buyTotal, affordable, dividend, create,
    trade, recruit, nextDay, enemyNames, enemyIndex, intents, startBattle, strike, resolve};
})();
if (typeof module !== 'undefined') module.exports=Game;
