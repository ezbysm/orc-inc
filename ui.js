'use strict';
const {companies, units, lands, contractors, contractRate, news, sum, fmt, price, change, benefit, unitPower, power, cost, income,
  upkeep, reward, marketValue, reachable, phase, phases, fee, buyTotal, affordable, dividend,
  enemyNames, enemyIndex, intents}=Game;
const paths={
  home:'M2 21h20M4 20V8l2 1 2-1v5h8V8l2 1 2-1v12M10 21v-4a2 2 0 014 0v4M12 13V2l6 2-6 2',
  map:'M2 6l7-3 6 3 7-3v15l-7 3-6-3-7 3zM9 3v15m6-12v15',
  book:'M6 3h14v18H6a2 2 0 010-4h14M4 19V5a2 2 0 012-2M8 3v14M12 8h5m-5 4h3',
  sound:'M3 9h4l5-5v16l-5-5H3zM16 8q4 4 0 8M19 5q7 7 0 14',
  mute:'M3 9h4l5-5v16l-5-5H3zM16 9l6 6m0-6l-6 6',
  help:'M22 12a10 10 0 11-20 0 10 10 0 0120 0M9 9a3 3 0 116 0c0 2-3 2-3 5M12 17h.01',
  settings:'M10 2h4l.6 2.6 2.2 1 2.4-1.2L22 8l-1.9 2v4l1.9 2-2.8 3.6-2.4-1.2-2.2 1L14 22h-4l-.6-2.6-2.2-1-2.4 1.2L2 16l1.9-2v-4L2 8l2.8-3.6 2.4 1.2 2.2-1zM16 12a4 4 0 11-8 0 4 4 0 018 0',
  sun:'M18 12a6 6 0 11-12 0 6 6 0 0112 0M12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2',
  day:'M3 5h18v16H3zM3 10h18M7 3v4m10-4v4M7 14h1m3 0h1m3 0h1M7 17h1m3 0h1',
  shield:'M12 2l9 3v6q0 7-9 11-9-4-9-11V5zM12 6v12M6 8l6-2 6 2',
  army:'M16 21v-2q0-5-5-5H8q-5 0-5 5v2M6 7a3.5 3.5 0 107 0 3.5 3.5 0 10-7 0M16 4q6 3 0 7m2 3q4 1 4 6',
  sword:'M4 20l3-3m-4-4 8 8m-5-5 13-14 3 0 0 3L8 18M13 15l4 3 2-2-4-4M9 11 2 5V2h3l6 6m10 5-8 8m5-4 3 3',
  flag:'M5 22V3m0 1q3-3 8-1t8 0v10q-3 2-8 0t-8 1',
  chart:'M3 3v18h19M6 14l5-5 3 3 7-8m-6 0h6v6',
  bank:'M2 8l10-6 10 6zM5 11v7m5-7v7m4-7v7m5-7v7M2 21h20',
  paper:'M3 5h15v14q0 2 2 2H5q-2 0-2-2zM20 21q2 0 2-2V9h-4M7 9h7m-7 4h7m-7 4h4',
  next:'M9 5l7 7-7 7', skip:'M5 6l6 6-6 6m8-12 6 6-6 6',
  close:'M5 5l14 14m0-14L5 19', plus:'M5 12h14M12 5v14', minus:'M5 12h14',
  check:'M4 12l5 5L20 6', lock:'M5 10h14v11H5zM8 10V7a4 4 0 118 0v3',
  pin:'M12 22S4 14 4 10a8 8 0 1116 0c0 4-8 12-8 12M15 10a3 3 0 11-6 0 3 3 0 016 0',
  coin:'M3 8a9 4 0 1018 0A9 4 0 103 8v8a9 4 0 0018 0V8M3 12a9 4 0 0018 0',
  bow:'M3 3q18 2 18 18L3 3M3 21 21 3m-6 0h6v6',
  magic:'M3 21 16 8m-4-5 5 1 4-2-1 5 2 4-5-1-4 2 1-5zM5 6v5M2.5 8.5h5M17 16v5m-2.5-2.5h5'
};
const icon=(name,size=20)=>`<svg width="${size}" height="${size}" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="${paths[name]}"/></svg>`;
const art=(i)=>`<i class="asset icon${i}"></i>`;
const portrait=i=>`<div class="portrait unit${i}"></div>`;
const corners='<i class="corner tl"></i><i class="corner tr"></i><i class="corner bl"></i><i class="corner br"></i>';
const $=s=>document.querySelector(s);
const root=$('#game'), modal=$('#modal'), saveKey='orc-inc-v1';
let g=Game.create(), selected=0, qty=1, days=30, screen='home', target=1, holding=false, busy=false;
let toastTimer, audio, silentStorage=false;
try{
  const data=JSON.parse(localStorage.getItem(saveKey));
  if(data?.version===1) g={...g,...data};
} catch { silentStorage=true; }
if(g.battle) screen='battle';
const save=()=>{
  try{localStorage.setItem(saveKey,JSON.stringify(g));}
  catch{silentStorage=true;}
};
function toast(text) {
  const el=$('#toast');
  (modal.open?modal:document.body).append(el);
  el.textContent=text;
  el.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer=setTimeout(()=>el.classList.remove('show'),2400);
}
function tone(hz,end,duration,vol=0.075,delay=0,type='sine') {
  if(g.muted||!window.AudioContext) return;
  audio??=new AudioContext();
  if(audio.state==='suspended') audio.resume();
  const o=audio.createOscillator(), v=audio.createGain(), t=audio.currentTime+delay;
  o.type=type;
  o.frequency.setValueAtTime(hz,t);
  o.frequency.exponentialRampToValueAtTime(end,t+duration);
  v.gain.setValueAtTime(vol,t);
  v.gain.exponentialRampToValueAtTime(.0001,t+duration);
  o.connect(v).connect(audio.destination);
  o.start(t); o.stop(t+duration);
}
function chime(notes) {
  notes.forEach((note,i)=>tone(note,note,.45,.08,i*.095));
}
function impact() {
  tone(155,32,.42,.3,0,'triangle');
  tone(860,45,.16,.065,0,'sawtooth');
  tone(102,38,.5,.18,.07);
  tone(1660,910,.25,.04,.04);
}
const signed=n=>(n>0?'+':'')+fmt(n);
const trend=n=>n>0?'up':n<0?'down':'flat';
const pct=n=>(n>0?'+':'')+n.toFixed(2)+'%';
const smallButton=(action,name,label)=>`<button class="bare" data-act="${action}" aria-label="${label}" title="${label}">${icon(name,21)}</button>`;
function header(){
  return `<header><div class="top">
    <button class="brand" data-act="home">${art(5)}오크 주식회사</button>
    <nav>${[['home','본영'],['map','세계 지도'],['book','상단 장부']].map(([key,label])=>
      `<button class="${screen===key?'active':''}" data-act="${key}">${icon(key)}${label}</button>`).join('')}</nav>
    <div class="tools">
      <button class="balance" data-act="book" title="자산 현황">${art(4)}<b>${fmt(g.gold)}</b> G</button>
      ${smallButton('audio',g.muted?'mute':'sound',g.muted?'소리 켜기':'소리 끄기')}
      ${smallButton('help','help','게임 안내')}${smallButton('settings','settings','설정')}
    </div>
  </div></header>`;
}
function footer(){
  return `<footer class="panel">
    <button class="day" data-act="book">${icon('day',22)}제 ${fmt(g.day)}일</button>
    <button class="news" data-act="news">${icon('paper')}<strong>왕국 소식</strong><span>${news[g.news][0]}</span>${icon('next',16)}</button>
    <button class="gold nextDay" data-act="day">${icon('sun',22)}다음 날 ${icon('skip',17)}</button>
  </footer>`;
}
const stat=(key,name,value)=>`<div class="stat">${icon(key,30)}<div><small>${name}</small><b>${value}</b></div></div>`;
function home(){
  return `<section class="base">
    <div class="camp panel">${corners}
      <div class="overview">
        ${stat('sword','총 전투력',fmt(power(g)))}
        ${stat('army','총 병력',fmt(sum(g.army))+'<em>명</em>')}
        ${stat('flag','점령 영지',g.owned.length+'<em> / '+lands.length+'</em>')}
        <button class="march" data-act="map">${icon('map',22)}세계 지도${icon('next',17)}</button>
      </div>
    </div>
    <div class="legion panel">
      <div class="sectionTitle"><h2>${icon('shield',23)}군단 현황</h2><div class="rule"></div>
        <button class="upkeep" data-act="book">일일 유지비 ${art(4)}<b>${fmt(upkeep(g))} G</b></button>
      </div>
      <div class="units">${units.map((u,i)=>`
        <button class="unit" data-act="hire" data-i="${i}">
          ${portrait(i)}
          <div class="unitInfo">
            <div><h3>${u.name}</h3><span>${icon('sword',15)}${fmt(g.army[i]*unitPower(g,i))}</span></div>
            <strong>${fmt(g.army[i])}<em>명</em></strong>
          </div>
          <div class="recruit">${icon('plus',16)}모집 <i></i>${art(4)}${fmt(cost(g,i))}</div>
        </button>`).join('')}
      </div>
    </div>
  </section>`;
}
function spark(s) {
  const h=s.history.slice(-21),lo=Math.min(...h),range=Math.max(1,Math.max(...h)-lo);
  const points=h.map((n,j)=>j*4+','+(24-21*(n-lo)/range)).join(' ');
  return `<svg viewBox="0 0 80 28" preserveAspectRatio="none" class="spark ${trend(change(s))}"><polyline fill="none" stroke="currentColor" stroke-width="1.7" points="${points}"/></svg>`;
}
function chart(s) {
  const series=s.history.slice(-days-1), p=price(s);
  const candles=series.slice(1).map((close,j)=>{
    const open=series[j], wick=Math.ceil(Math.max(open,close)*.018);
    return {open,close,high:Math.max(open,close)+1+(open+close)%wick,low:Math.min(open,close)-1-(close*2+open)%wick};
  });
  const max=Math.max(...candles.map(c=>c.high)), min=Math.min(...candles.map(c=>c.low));
  const y=n=>9+114*(max-n)/(max-min);
  const dx=344/days;
  const grid=[0,1,2,3].map(j=>{
    const n=Math.round(max-j*(max-min)/3);
    return `<path class="grid" d="M0 ${y(n)} H345"/><text x="397" y="${y(n)+4}">${Math.abs(y(n)-y(p))<17?"":n}</text>`;
  }).join('');
  const bars=candles.map(({open,close,high,low},j)=>{
    const x=dx*(j+.5);
    return `<g class="${trend(close-open)}"><title>${days-j-1?days-j-1+'일 전':'오늘'} · 시가 ${open} / 종가 ${close} G</title>
      <path stroke="currentColor" d="M${x} ${y(high)}V${y(low)}"/>
      <rect fill="currentColor" x="${x-dx*.32}" y="${y(Math.max(open,close))}" width="${dx*.64}" height="${Math.max(1,Math.abs(y(open)-y(close)))}"/></g>`;
  }).join('');
  return `<svg class="chart" viewBox="0 0 400 154" preserveAspectRatio="none" role="img" aria-label="최근 ${days}일 주가">
    ${grid}${bars}
    <g class="${trend(change(s))}">
      <path d="M0 ${y(p)}H350" stroke="currentColor" stroke-dasharray="4 3"/>
      <rect fill="currentColor" x="350" y="${y(p)-9}" width="50" height="18" rx="2"/>
      <text x="392" y="${y(p)+4}" class="last">${p}</text>
    </g>
    ${[0,1,2,3].map(j=>`<text x="${[0,121,237,344][j]}" style="text-anchor:${j===0?'start':j===3?'end':'middle'}" y="151">${j===3?'오늘':Math.round(days*(3-j)/3)+'일 전'}</text>`).join('')}
  </svg>`;
}
function exchange(){
  const s=g.stocks[selected],c=companies[selected],diff=change(s);
  return `<section class="exchange panel">
    <div class="exchangeTitle"><h2>${icon('chart',23)}왕립 거래소</h2><button data-act="news" class="open"><i></i>개장 중</button></div>
    <div class="tabs">
      <button class="${holding?'':'chosen'}" data-act="prices">종목 시세</button>
      <button class="${holding?'chosen':''}" data-act="holdings">보유 주식</button>
    </div>
    <div class="market">
      <div class="row labels">${holding?'<span>종목명</span><span>보유량</span><span>평균 단가</span><span>평가 손익</span>':'<span>종목명</span><span></span><span>현재가</span><span>등락률</span>'}</div>
      ${g.stocks.map((t,i)=>holding&&!t.qty?'':`
      <button data-act="stock" data-i="${i}" class="row quote ${i===selected?'selected':''}">
        <span>${art(i)}${companies[i][0]}</span>
        ${holding?`<span>${fmt(t.qty)}주</span><span>${fmt(t.basis/t.qty)}</span><span class="${trend(price(t)*t.qty-t.basis)}">${signed(price(t)*t.qty-t.basis)}</span>`:
          `${spark(t)}<b>${fmt(price(t))}</b><span class="${trend(change(t))}">${pct(change(t))}</span>`}
      </button>`).join('')}
      ${holding&&!marketValue(g)?
       '<button class="empty" data-act="prices">보유한 주식이 없습니다.<br><b>종목 시세 보기 ›</b></button>':''}
    </div>
    <div class="detail">
      <div class="line"><button class="symbol" data-act="info">${c[0]}${icon('help',15)}</button>
        <div class="range">${[10,20,30].map(n=>`<button data-act="range" data-i="${n}" class="${n===days?'chosen':''}">${n}일</button>`).join('')}</div>
      </div>
      <div class="current ${trend(diff)}"><strong>${fmt(price(s))} <em>G</em></strong>${diff>0?'▲':diff<0?'▼':''} ${Math.abs(price(s)-s.history.at(-2))} (${pct(diff)})</div>
      ${chart(s)}
    </div>
    <div class="orders">
      <div class="line"><button class="own" data-act="info">보유 <b>${fmt(s.qty)}주</b></button>
        <div class="qty">${smallButton('minus','minus','한 주 빼기')}<input id="quantity" aria-label="주문 수량" inputmode="numeric" maxlength="8" value="${qty}"><span>주</span>${smallButton('plus','plus','한 주 더하기')}</div>
        <button data-act="max" class="max">최대</button>
      </div>
      <div class="trade"><button class="buy" data-act="buy">매수</button><button class="sell" data-act="sell">매도</button></div>
    </div>
  </section>`;
}
const item=(a,b)=>`<div class="item"><span>${a}</span><b>${b}</b></div>`;
function world(){
  const l=lands[target], own=g.owned.includes(target), can=reachable(g,target), all=g.owned.length===lands.length;
  return `<section class="atlas panel">
    <div class="sectionTitle"><h2>${icon('map',24)}에르덴 대륙</h2><div class="rule"></div> 점령 영지 <b>${g.owned.length} / ${lands.length}</b></div>
    <div class="mapStage"><div class="mapArt">
      <svg viewBox="0 0 100 100" preserveAspectRatio="none">${lands.map((region,i)=>region.links.map(j=>
        `<line x1="${region.x}" y1="${region.y}" x2="${lands[j].x}" y2="${lands[j].y}" class="${g.owned.includes(i)||g.owned.includes(j)?'road':''}"/>`).join('')).join('')}</svg>
      ${lands.map((region,i)=>`<button class="marker ${g.owned.includes(i)?'ours':reachable(g,i)?'enemy':'locked'} ${target===i?'target':''}" style="left:${region.x}%;top:${region.y}%" data-act="target" data-i="${i}">
        <i>${icon(g.owned.includes(i)?'flag':reachable(g,i)?'sword':'lock',19)}</i><b>${region.name}</b></button>`).join('')}
    </div></div>
    <div class="legend"><span>◆ 아군 영지</span><span>◆ 진군 가능</span><span>◆ 미연결</span></div>
  </section>
  <section class="mission panel">
    <div class="scout ${own?'friendly':'unit'+(enemyIndex(target)+3)}">
      <div><small>${own?'오크 주식회사':enemyNames[enemyIndex(target)]}</small><h1>${l.name}</h1></div>
    </div>
    <div class="brief">
      <h2>${icon('flag')}<span class="regionName">${l.name} · </span>${all?'대륙 통일':own?'영지 정보':'원정 계획'}</h2>
      ${item('아군 전투력',fmt(power(g)))}
      ${own?item('기본 일일 수입',(target?80:200)+' G'):
        item('적군 전투력',fmt(l.power))+item('점령 보상',fmt(reward(target))+' G')+item('일일 수입 증가','+80 G')+item('점령 시 보급 계약',companies[contractors[target]][0])}
      <p>${all?'아홉 영지에 당신의 깃발이 휘날립니다.':own?'길로 이어진 적 영지를 선택하세요.':!can?'길이 이어진 이웃 영지를 먼저 점령하세요.':power(g)<l.power*.75?'적이 강합니다. 본영에서 군단을 보강하세요.':'적의 태세에 맞는 명령으로 치명타를 노리세요.'}</p>
      ${!own?`<button class="march wide" data-act="battle" ${!can||!power(g)?'disabled':''}>${icon('sword')}${can?'출정하기':'진군 불가'}</button>`:''}
      <button class="plain wide" data-act="home">${icon('home')}본영 복귀</button>
    </div>
  </section>`;
}
function fighter(ours){
  const b=g.battle, max=ours?power(g):lands[b.i].power, hp=ours?b.hp:b.enemy;
  const face=ours?g.army.findIndex(n=>n):3+enemyIndex(b.i);
  return `<div class="fighter ${ours?'ally':'foe'}">
    <div class="health"><h2>${ours?'오크 주식회사':enemyNames[enemyIndex(b.i)]}</h2>
      <div class="bar"><div style="width:${100*hp/max}%"></div></div><b>${fmt(hp)} / ${fmt(max)}</b></div>
    <div class="duel">${portrait(face)}${corners}</div>
  </div>`;
}
function battlefield(){
  const b=g.battle;
  return `<div class="field panel">
    <div class="battleTitle"><div><small>제 ${b.round} 합</small><h1>${lands[b.i].name} 전투</h1></div>
    <button class="plain" data-act="retreat">철수</button></div>
    <div class="arena">${fighter(true)}<div class="vs">VS</div>${fighter(false)}</div>
    <div class="ordersBattle">
      <div class="intent">적의 태세 <b>${intents[b.intent]}</b> <span>·</span> ${units[b.intent].skill}에 취약</div>
      <div class="skills">${units.map((u,i)=>`<button data-act="strike" data-i="${i}" class="${b.intent===i?'advantage':''}" ${!g.army[i]?'disabled':''}>
        ${portrait(i)}<div><small>${u.name}</small><b>${u.skill}</b></div>${icon(['sword','bow','magic'][i],24)}</button>`).join('')}</div>
    </div>
  </div>`;
}
function render(transition=false){
  root.innerHTML=header()+(screen==='battle'?battlefield():`<main class="${screen}">${screen==='home'?home()+exchange():world()}</main>`+footer());
  if(transition) {
    (root.querySelector('main,.field')).animate([{opacity:0,transform:'translateY(7px)'},{opacity:1,transform:'none'}],{duration:300});
    window.scrollTo(0,0);
  }
  save();
}
modal.addEventListener('close',()=>{
  const message=modal.querySelector('#toast');
  if(message) document.body.append(message);
});
function dialog(title,content){
  if(modal.querySelector('#toast')) document.body.append($('#toast'));
  modal.innerHTML=`<div class="dialogHead"><h2>${title}</h2>${smallButton('close','close','닫기')}</div><div class="dialogBody">${content}</div>`;
  if(!modal.open) modal.showModal();
  modal.scrollTop=0;
}
const action=(key,text,kind='gold')=>`<button class="wide ${kind}" data-act="${key}">${text}</button>`;
function ledger(){
  dialog(icon('book')+'상단 장부',`
    ${item('총자산 (골드 + 주식)',fmt(g.gold+marketValue(g))+' G')}
    ${item('보유 골드',fmt(g.gold)+' G')}${item('주식 평가액',fmt(marketValue(g))+' G')}
    ${item('누적 실현 손익',signed(g.realized)+' G')}${item('누적 배당',fmt(g.dividends)+' G')}
    ${item('일일 수입 − 유지비',fmt(income(g))+' − '+fmt(upkeep(g))+' = '+signed(income(g)-upkeep(g))+' G')}
    <h3>상단 일지</h3>
    <div class="log">${g.log.map(entry=>`<p><b>${entry.day}일</b>${entry.message}</p>`).join('')}</div>
  `);
}
function bulletin(){
  const [msg,a,b,c,d]=news[g.news];
  dialog(icon('paper')+'왕국 소식',`
    <p>${msg}</p>
    ${companies.map((c,i)=>contractRate(g,i)?item(c[0]+' 보급 계약','+'+contractRate(g,i)+'%p'):'').join('')}
    ${item('내일의 시장 전망',phases[phase(g)])}
    ${[[a,b],[c,d]].map(([i,n])=>item(companies[i][0],n>0?'수요 증가 예상 ▲':'수요 감소 예상 ▼')).join('')}
    <p>주가는 소식과 경기, 종목별 변동성에 따라 움직입니다. 전망과 다른 결과가 나올 수도 있습니다.</p>
    ${item('다음 배당일','제 '+(g.day+5-g.day%5)+'일')}
    ${item('현재가 기준 예상 배당',fmt(sum(companies.map((_,i)=>dividend(g,i))))+' G')}
    ${action('close','확인')}`);
}
function stockInfo(){
  const c=companies[selected],s=g.stocks[selected];
  dialog(art(selected)+c[0],
    (contractRate(g,selected)?item('보급 계약 효과','내일 +'+contractRate(g,selected)+'%p'):'')+
    item('보유 주식',fmt(s.qty)+'주')+item('평균 단가',s.qty?fmt(s.basis/s.qty)+' G':'—')+
    item('평가 손익',signed(price(s)*s.qty-s.basis)+' G')+
    item('5일마다 지급되는 배당률',c[3]+'%')+item('변동성',c[2]>=10?'높음':c[2]<6?'낮음':'보통')+
    item('10주 보유 혜택',c[4])+item('혜택 상태',benefit(g,selected)?'적용 중':'미적용')+
    action('close','확인'));
}
function order(buy){
  const s=g.stocks[selected],total=price(s)*qty;
  if(!qty) return toast('주문 수량을 입력하세요.');
  if(buy&&g.gold<buyTotal(s,qty)) return toast('골드가 부족합니다. 최대 '+fmt(affordable(g,selected))+'주까지 매수할 수 있습니다.');
  if(!buy&&s.qty<qty) return toast('보유 수량이 부족합니다. 현재 '+fmt(s.qty)+'주 보유 중입니다.');
  const verb=buy?'매수':'매도';
  dialog(art(selected)+companies[selected][0]+' '+verb,
    item('주문',fmt(price(s))+' G × '+fmt(qty)+'주')+item('거래 수수료 0.5%',fmt(fee(total))+' G')+
    item(buy?'결제 금액':'수령 금액',fmt(total+(buy?1:-1)*fee(total))+' G')+
    item('거래 후 보유량',fmt(s.qty+(buy?qty:-qty))+'주')+
    '<p>10주 이상 보유 시 '+companies[selected][4]+' · 배당률 '+companies[selected][3]+'%</p>'+
    action(buy?'confirmBuy':'confirmSell',verb+' 확정',buy?'buy':'sell'));
}
let recruitIndex=0,packs=1;
function hire(){
  const u=units[recruitIndex],base=cost(g,recruitIndex);
  dialog(icon('shield')+u.name+' 모집',`
    <div class="hireArt unit${recruitIndex}"></div>
    ${item('1개 부대',u.size+'명 · '+fmt(base)+' G')}
    ${item('전투 명령',u.skill+' ('+intents[recruitIndex]+'에 강함)')}
    <div class="pack">${smallButton('less','minus','부대 빼기')}<b>${packs}개 부대</b>${smallButton('more','plus','부대 더하기')}</div>
    ${item('병력 증가','+'+fmt(u.size*packs)+'명')}${item('기본 전투력 증가','+'+fmt(unitPower(g,recruitIndex)*u.size*packs))}
    ${action('recruit',fmt(base*packs)+' G · 모집 확정')}`);
}
function howTo(){
  dialog(icon('help')+'상인의 길',`
  <p>황금 평원의 평범한 인간 상인인 당신은 작은 용병단을 인수했습니다. 오크 주식회사를 키워 에르덴 대륙의 아홉 영지를 통일하세요.</p>
  <h3>1. 왕국 소식을 읽고 투자하세요</h3>
  <p>하단 소식은 다음 날 주가의 단서입니다. 거래소에서 종목을 선택하고 수량을 입력해 매수하세요. 보유 주식에서 평가 손익을 보고 매도할 수 있습니다. 양쪽 모두 수수료 0.5%가 붙습니다.</p>
  <p>종목 이름 옆 물음표로 배당률과 10주 이상 보유 혜택을 확인하세요. 5일마다 전날 종가와 보유량을 기준으로 배당합니다. 경기는 5일 주기로 회복기, 호황기, 긴축기를 거칩니다.</p>
  <h3>2. 군단을 모집하세요</h3>
  <p>병종 카드를 눌러 모집합니다. 매일 영지 수입에서 병력 1명당 0.6 G를 지출합니다. 결산 후 골드가 모자라면 병력의 6%가 이탈합니다. 상단 장부에서 수입과 지출을 확인하세요.</p>
  <h3>3. 지도를 열고 진군하세요</h3>
  <p>붉은 영지를 눌러 출정하세요. 전투 중 금빛 명령은 적의 태세에 강합니다. 전투에서 잃은 체력에 비례해 병력이 줄어듭니다. 승리하면 전리품과 영지 수입을 얻습니다. 해당 지역의 보급 계약 기업은 다음 날 주가 변동률이 8%p 올라갑니다. 다른 요인으로 주가가 하락할 수도 있습니다.</p>
  ${action('close','확인')}`);
}
function summary(result){
  const complete=result.won&&g.owned.length===lands.length;
  dialog(icon('flag')+(complete?'에르덴 대륙 통일':result.title),`
    <div class="result ${result.won?'victory':''}">${complete?'세계 정복':result.won?'승리':result.title}</div>
    <p>${complete?'제 '+g.day+'일, 평범한 상인이었던 당신은 아홉 영지를 하나로 묶었습니다. 오크 주식회사의 황금기가 시작됩니다.':result.won?lands[result.i].name+'에 상단의 깃발이 올랐습니다.':'병력을 정비하고 다시 도전하세요.'}</p>
    ${item('병력 손실',result.lost+'명')}
    ${result.won?item('점령 보상','+'+fmt(reward(result.i))+' G')+item('기본 일일 수입','+80 G')+item(companies[contractors[result.i]][0]+' 보급 계약','내일 +8%p'):''}
    ${action('home','본영 복귀')}${action('close','지도 보기','plain')}`);
}
function finish(){
  const result=Game.resolve(g);
  screen='map'; target=result.i; busy=false;
  chime(result.won?[392,494,587,784]:[294,220,147]);
  render(true); summary(result);
}
const wait=ms=>new Promise(done=>setTimeout(done,ms));
function attackFX(side,n,crit,skill=0){
  const victim=$(side+' .duel');
  const field=$('.field');
  impact();
  if(skill===1) [0,.07,.14].forEach(t=>tone(1920,180,.18,.05,t,'triangle'));
  if(skill===2) [330,495,660].forEach(hz=>tone(hz,hz*3,.41,.075));
  field.animate([0,1,-1,.7,-.8,.5,0].map(d=>({transform:'translate('+d*8+'px,'+d*-4+'px)'})),{duration:310});
  victim.animate([{filter:'brightness(3)',transform:'scale(.92)'},{filter:'brightness(1)',transform:'none'}],{duration:390});
  const slash=document.createElement('div');
  slash.className='slash effect'+skill;
  slash.innerHTML='<b>'+(crit?'치명타! ':'')+'−'+fmt(n)+'</b>';
  victim.append(slash);
  for(let i=0;i<22;i++){
    const p=document.createElement('i');
    slash.append(p);
    p.animate([{transform:'translate(0,0)',opacity:1},{transform:'translate('+(Math.random()-.5)*430+'px,'+(Math.random()-.5)*390+'px)',opacity:0}],{duration:330+Math.random()*360,fill:'forwards'});
  }
  const b=g.battle,foe=side==='.foe',now=foe?b.enemy:b.hp,max=foe?lands[b.i].power:power(g);
  $(side+' .bar div').style.width=(100*now/max)+'%';
  $(side+' .health b').textContent=fmt(now)+' / '+fmt(max);
}
async function strike(i){
  const result=Game.strike(g,i);
  if(!result) return;
  busy=true;
  const b=g.battle;
  $('.field').classList.add('fighting');
  $('.ally .portrait').className='portrait unit'+i;
  function lunge(side,dir){
    $(side+' .duel').animate([{transform:'none'},{transform:'translateX('+dir*41+'%) scale(1.1)',offset:.55},{transform:'none'}],{duration:410});
  }
  lunge('.ally',1);
  await wait(195);
  attackFX('.foe',result.hit,result.critical,i);
  await wait(490);
  if(result.damage) {
    lunge('.foe',-1);
    await wait(195);
    attackFX('.ally',result.damage,false);
    await wait(550);
  }
  if(!b.enemy||!b.hp) return finish();
  busy=false; render();
}
function setQty(n) {
  qty=Math.max(1,Math.min(99999999,n));
  $('#quantity').value=qty;
}
document.addEventListener('input',e=>{
  if(e.target.id==='quantity') {
    e.target.value=e.target.value.replace(/[^0-9]/g,'');
    qty=Number(e.target.value);
  }
});
function go(where) {
  modal.close();
  if(where==='map') target=lands.findIndex((_,i)=>reachable(g,i));
  if(target<0) target=0;
  screen=where; render(true);
}
document.addEventListener('click',e=>{
  if(busy) return;
  if(e.target===modal) {
    const box=modal.getBoundingClientRect();
    if(e.clientX<box.left||e.clientX>box.right||e.clientY<box.top||e.clientY>box.bottom) modal.close();
    return;
  }
  const btn=e.target.closest('button[data-act]');
  if(!btn) return;
  const a=btn.dataset.act, i=Number(btn.dataset.i);
  if(a!=='audio') tone(560,310,.065,.035);
  switch(a){
    case 'close': modal.close(); return;
    case 'audio':
      g.muted=!g.muted; tone(520,690,.2); toast(g.muted?'소리를 껐습니다.':'소리를 켰습니다.'); break;
    case 'settings':
      return dialog(icon('settings')+'게임 설정',`
        ${item('진행 상황','제 '+g.day+'일 · 영지 '+g.owned.length+'개')}
        <p>${silentStorage?'이 브라우저에서 자동 저장을 사용할 수 없습니다.':'이 브라우저에 진행 상황이 자동 저장됩니다. 다른 브라우저나 파일 경로에서는 저장 정보가 다를 수 있습니다.'}</p>
        ${action('audio',g.muted?'효과음 켜기':'효과음 끄기','plain')}
        ${action('reset','새 게임','plain')}`);
    case 'reset':
      return dialog('새 게임','<p>현재 상단의 기록과 영지를 모두 지우고 첫날부터 다시 시작할까요?</p>'+action('new','처음부터 시작','buy')+action('close','취소','plain'));
    case 'new':
      g={...Game.create(),muted:g.muted}; selected=0; qty=1; days=30; holding=false; return go('home');
    case 'help': return howTo();
    case 'book': return ledger();
    case 'news': return bulletin();
    case 'home': case 'map':
      if(g.battle) return toast('전투를 마치거나 철수하세요.');
      return go(a);
    case 'day':{
      const msg=Game.nextDay(g);
      chime([440,660]); render();
      toast(g.log[1]?.day===g.day?g.log[1].message:msg);
      $('.day').animate([{color:'#fff',transform:'scale(1.12)'},{transform:'none'}],{duration:430});
      document.querySelectorAll('.quote').forEach((row,j)=>row.animate([{backgroundColor:change(g.stocks[row.dataset.i])>0?'#99382e88':'#214e8588'},{backgroundColor:'transparent'}],{duration:540,delay:50*j}));
      return;
    }
    case 'stock': selected=i; qty=1; break;
    case 'range': days=i; break;
    case 'info': return stockInfo();
    case 'prices': case 'holdings':
      holding=a==='holdings';
      if(holding&&!g.stocks[selected].qty) selected=Math.max(0,g.stocks.findIndex(s=>s.qty));
      qty=1; break;
    case 'minus': return setQty(qty-1);
    case 'plus': return setQty(qty+1);
    case 'max':{
      const n=holding?g.stocks[selected].qty:affordable(g,selected);
      return n?setQty(n):toast(holding?'보유 주식이 없습니다.':'골드가 부족합니다.');
    }
    case 'buy': case 'sell': return order(a==='buy');
    case 'confirmBuy': case 'confirmSell':{
      const err=Game.trade(g,selected,qty,a==='confirmBuy');
      if(err) return toast(err);
      if(holding&&!g.stocks[selected].qty) holding=false;
      qty=1; chime([740,988,1319]); toast(g.log[0].message); break;
    }
    case 'hire': recruitIndex=i; packs=1; return hire();
    case 'less': packs=Math.max(1,packs-1); return hire();
    case 'more':
      if((packs+1)*cost(g,recruitIndex)>g.gold) return toast('골드가 부족합니다.');
      packs++; return hire();
    case 'recruit':{
      const err=Game.recruit(g,recruitIndex,packs);
      if(err) {modal.close();return toast(err);}
      toast(g.log[0].message); chime([196,294,392]); break;
    }
    case 'target': target=i; break;
    case 'battle':
      if(Game.startBattle(g,target)){tone(150,43,1,.21,0,'triangle');go('battle');}
      return;
    case 'strike': return strike(i);
    case 'retreat': return dialog('전투에서 철수','<p>지금까지 입은 피해에 따라 병력을 잃습니다. 철수할까요?</p>'+action('leave','철수','buy')+action('close','계속 전투','plain'));
    case 'leave': modal.close(); return finish();
  }
  modal.close(); render();
});
render();
