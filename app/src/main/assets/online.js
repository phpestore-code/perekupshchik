(()=>{const url='https://nvahcfpicvkuabkcxqvt.supabase.co',key='sb_publishable_-5KXo2-BCp7BfTtD-sk4VA_S1CNhvHK';
const root=document.getElementById('net'),storage='estate-online-v1';
let session=null,p=null,page='intro',busy=false,end=0;
try{session=JSON.parse(localStorage.getItem(storage))}catch{}
const rub=n=>Number(n).toLocaleString('ru-RU')+' ₽',names=['','Комната','Студия','Двухкомнатная'],cost=[0,1200000,2200000,3900000],rate=[0,18000,36000,70000];
function saveAuth(s){
 session=s?{access_token:s.access_token,refresh_token:s.refresh_token,expires_at:s.expires_at}:null;
 if(session)localStorage.setItem(storage,JSON.stringify(session));else localStorage.removeItem(storage)
}
async function request(path,data,token){
 const ctl=new AbortController(),timer=setTimeout(()=>ctl.abort(),16000);
 try{
 const headers={apikey:key,'Content-Type':'application/json'};
 if(token)headers.Authorization='Bearer '+token;
 const r=await fetch(url+path,{method:'POST',headers,body:JSON.stringify(data),signal:ctl.signal});
 if(r.status===204)return null;
 const x=await r.json();
 if(!r.ok){
 const msg=x.message||x.msg||x.error_description||'';
 if(r.status===429)throw Error('Слишком много попыток. Подожди немного.');
 if(/not confirmed/i.test(msg))throw Error('Подтверди почту по ссылке из письма и войди снова.');
 if(/invalid login/i.test(msg))throw Error('Проверь почту и пароль.');
 if(path.includes('grant_type=refresh')&&[400,401,403].includes(r.status)){saveAuth(null);p=null;draw('login');throw Error('Войди снова. Срок сессии истёк.')}
 throw Error(/[а-яё]/i.test(msg)?msg:'Запрос отклонён. Проверь данные и обнови экран.');
 }
 return x
 }finally{clearTimeout(timer)}
}
async function sync(op='state',args={},next=page){
 if(!session)return draw('login');
 if(session.expires_at*1000<Date.now()+60000)saveAuth(await request('/auth/v1/token?grant_type=refresh_token',{refresh_token:session.refresh_token}));
 p=await request('/rest/v1/rpc/estate_phone',{op,args},session.access_token);
 lastSync=stamp=Date.now();end=stamp+p.left*1000;
 draw(p.new?'nick':next)
}
const b=(id,title,main=false,icon='')=>`<button type="button" data-do="${id}" class="${main?'primary':''}">${icon?appIcon(icon):''}${title}</button>`;
const line=(a,c)=>`<div class="line">${a}${c}</div>`;
function content(){
 if(page==='intro')return `<div class="switch48"><small>Москва</small><b>4.11</b></div>
 <div class="logo"><small>Империя недвижимости</small><h1>Перекупщик</h1><p>Один город. Тысячи возможностей.</p></div>
 ${b('connect',session?'Продолжить онлайн':'Играть онлайн',true,'city')}${b('offline','Играть офлайн',false,'home')}<p>У каждого режима свой прогресс</p>`;
 if(['login','signup','nick'].includes(page)){
 const nick=page==='nick',reg=page==='signup';
 return `<div class="switch48">${b('intro','‹ Назад')}<small>Онлайн</small></div>
 <div class="logo"><small>Москва · Сервер 01</small><h1>${nick?'Твой профиль':reg?'Регистрация':'Вход в игру'}</h1></div><form>
 ${nick?'<label>Ник для рынка и рейтинга<input name="nick" required minlength="3" maxlength="18" placeholder="Например, Городской"></label><p>На старте получишь 100 000 ₽. Ник будет виден другим игрокам.</p>':
 '<label>Почта<input type="email" name="email" autocomplete="email" placeholder="Электронная почта" required></label><label>Пароль<input type="password" name="password" autocomplete="'+(reg?'new':'current')+'-password" minlength="8" placeholder="Минимум 8 символов" required></label>'}
 <button class="primary">${nick?'Создать профиль':reg?'Зарегистрироваться':'Войти'}</button></form>
 ${nick?b('exit','Выйти из аккаунта'):b(reg?'login':'signup',reg?'Уже есть аккаунт':'Создать аккаунт')}<p>Онлайн-прогресс сохраняется на сервере</p>`}
 const title={desk:'Мой город',market:'Рынок жилья',mine:'Мои объекты',top:'Лучшие агенты',profile:'Мой профиль'}[page];
 const head=line('<h1>'+title+'</h1>',b('refresh','Обновить'));
 const lvl=1+Math.floor(p.jobs/10),rent=p.homes.reduce((s,h)=>s+h.rent,0);
 if(page==='desk'||page==='profile'){
 const info=`<section><div class="line"><div class="line">${face(p)}<b>${esc3(p.nick)}</b></div><small>Ур. ${lvl}</small></div>
 <div><p>На счёте</p><strong>${rub(p.cash)}</strong></div><div class="line">В портфеле · ${p.homes.length}<b class="green48">+${rub(bonusRent(p.homes.reduce((s,h)=>s+(doc(h).leased===false?0:rate[h.kind]+(doc(h).repair?5000:0)),0)))}/мин</b></div></section>`;
 return head+info+`<section><small>Карьера</small>${line('Проведено показов','<b>'+p.jobs+'</b>')}<div class="meter48"><i style="width:${p.jobs%10*10}%"></i></div><p>Показов до нового уровня · ${10-p.jobs%10}</p><hr><b class="green48">✓ Прогресс сохранён</b><p>Войди с этой же почтой на другом устройстве, чтобы продолжить игру.</p></section>`
 }
 if(page==='top')return head+'<section><small>Топ-10 по числу показов</small>'+p.top.map((v,i)=>line('<b>'+(i+1)+'. '+esc3(v.nick)+'</b>','<b class="green48">'+v.jobs+'</b>')).join('')+'</section>';
 const balance=head+(p.battle.bonus?'<p>Бонус за районы · +'+p.battle.bonus+'% уже учтён в аренде</p>':'')+'<section>'+line('Баланс','<b>'+rub(p.cash)+'</b>')+'</section>';
 const card=(k,who,body)=>`<section>${pic46(k+5,true)}<small>${who}</small><h2>${names[k]}</h2><p>Аренда · ${rub(bonusRent(rate[k]))}/мин</p>${body}</section>`;
 if(page==='market')return balance+'<small>От игроков</small>'+(p.market.length?p.market.map((h,i)=>card(h.kind,esc3(h.nick)+' · № '+h.id,b('trade-'+i,'Купить · '+rub(h.price),true)+b('quote-'+h.id,'Предложить цену')+b('dm-'+h.owner,'Написать продавцу'))).join(''):'<p>Пока нет объявлений от других игроков.</p>')+'<small>От города</small>'+[1,2,3].map(k=>card(k,'Москва',b('buy-'+k,'Купить · '+rub(cost[k]),true))).join('');
 return balance+(p.homes.length?b('rent','Собрать аренду · '+rub(bonusRent(rent)),true)+'<p>Доход копится до 24 часов. Перед продажей собери аренду.</p>'+p.homes.map(h=>card(h.kind,'Объект № '+h.id, b('lease-'+h.id,doc(h).leased===false?'Сдать в аренду':'Снять с аренды')+(doc(h).repair?'<p>После ремонта · +5 000 ₽/мин до бонуса</p>':'')+(doc(h).cost?'<p>Вложено · '+rub(doc(h).cost+doc(h).repair)+'</p>':'')+(ownLot(h)?b('lot-'+ownLot(h).id,'Идут торги'):h.price?b('cancel-'+h.id,'Снять с рынка · '+rub(h.price)):`<label>Цена продажи, ₽<input type="number" id="price${h.id}" data-id="${h.id}" data-cost="${doc(h).cost?doc(h).cost+doc(h).repair:0}" value="${cost[h.kind]}"></label><p id="profit${h.id}">${doc(h).cost?"Прибыль при продаже · "+rub(cost[h.kind]-doc(h).cost-doc(h).repair):"Цена покупки неизвестна"}</p>${b('list-'+h.id,'Выставить на рынок',true)+b('sell-'+h.id,'На аукцион · 3 мин')}`))).join(''):'<section><h2>Начни с комнаты</h2><p>Цена 1 200 000 ₽. Проводи показы, чтобы накопить на первую покупку.</p>'+b('market','На рынок',true)+'</section>')
}
let draft='';
root.oninput=e=>{if(+e.target.dataset.cost){document.getElementById('profit'+e.target.dataset.id).textContent='Прибыль при продаже · '+rub(+e.target.value-Number(e.target.dataset.cost));return}if(e.target.id==='find51'){search=e.target.value;root.querySelector('#rows51').innerHTML=list51();return}if(e.target.matches('.send49 input'))draft=e.target.value};
let tab='public',peer=null,personId=null,lotId=null,attached=null,stamp=0,revision=0,polling=false;
const person=id=>id===p.id?p:p.people.find(x=>x.id===id)||{id,nick:'Игрок '+id,avatar:0};
const face=x=>`<i class="av49 a${x.avatar||0} ${x.online||x.id===p.id?'live':''}"></i>`;
const nick=id=>esc3(person(id).nick);
const meter=n=>`<div class="meter48"><i style="width:${n}%"></i></div>`;
const club=()=>p.companies.find(c=>c.id===p.company);
const progress=c=>`${line('<h2>Компания «'+esc3(c.name)+'»</h2>','<b>'+c.progress+'%</b>')}${meter(c.progress)}`;
const item=x=>`<button data-do="person-${x.id}">${face(x)}<b>${esc3(x.nick)}</b>${x.friend==='incoming'?' · Заявка':''}</button>`;
const buttonRow=(list,active,cls='tabs49')=>`<div class="${cls}">${list.map(([id,text])=>`<button data-do="${id}" class="${active===id?'active':''}">${text}</button>`).join('')}</div>`;
let district=1;
const areas=['','Набережная','Центр','Окраина'];
const contracts=['Показ квартиры','Сдача в аренду','Ремонт квартиры','Продажа жилья'];
const bonusRent=value=>Math.floor(value*(100+p.battle.bonus)/100);
const num50=n=>Number(n).toLocaleString('ru-RU');
function war(){
 const x=p.battle,d=x.districts[district-1],teams=d.leaders,a=x.active;
 const title=page==='battle'?'Битва за район':page==='missions'?'Задачи команды':'Итоги тура';
 const header=line('<h1>'+title+'</h1>',page==='battle'?b('rewards','Итоги'+(x.rewards.length?' · '+x.rewards.length:'')):b('battle','‹ Карта'));
 if(page==='rewards')return header+`<div class="cup50"><b>${x.rewards.length?'1 место':'Престиж'}</b><span>${x.rewards.length?esc3(x.rewards[0].name):x.prestige+' ★'}</span></div>
 ${x.rewards.map(r=>`<section class="prize50"><small>${areas[r.district]} · ${esc3(r.name)}</small><strong>+${rub(r.amount)}</strong>${b('claim-'+r.id,'Забрать награду',true)}</section>`).join('')}
 <section><h2>Победители прошлой недели</h2>${x.districts.map(v=>line('<span>'+areas[v.id]+'</span>','<b>'+esc3(v.owner||'—')+'</b>')).join('')}
 <p>Престиж · ${x.prestige} ★ &nbsp; Аренда · +${x.bonus}%</p></section>
 <p>Тур завершается в понедельник в 00:00 UTC. При равенстве очков побеждает команда, которая раньше набрала свой результат. За каждый выигранный район компания получает +10% к аренде на неделю, а каждый, кто принёс ей очки в этом районе, может забрать 120 000 ₽ и звезду престижа.</p>`;
 if(page==='missions'){
 const c=club(),area=a?a.district:district,v=x.districts[area-1];
 if(!c)return header+'<section>Для участия нужна компания.'+b('business','Создать или найти',true)+'</section>';
 return header+`<section class="squad50"><h2>${esc3(c.name)} · ${areas[area]}</h2><p>Команда · ${num50(v.score)} очков &nbsp; Мой вклад · ${num50(v.mine)}</p></section>
 ${pic46(7,true)}
 ${contracts.map((label,i)=>`<button class="mission50" data-do="task-${i}" ${a||x.locked?'disabled':''}>${appIcon(['tasks','key','repair','cash'][i])}<div><b>${label}</b><p>${15+i*10} сек · Выполнено ${v.counts[i]}</p></div><strong>+${40+i*20}</strong></button>`).join('')}
 ${a?b('collect',contracts[a.task],true):x.locked?'<p>До следующего тура очки можно набирать только за прежнюю компанию.</p>':'<p>Нажми на задание, дождись окончания таймера и забери очки до конца тура. Это заказы клиентов. Твоё жильё останется у тебя.</p>'}`
 }
 return header+buttonRow(areas.slice(1).map((name,i)=>['area-'+(i+1),name]),'area-'+district)+
 `<div class="zone50">${teams.slice(0,2).map(t=>'<b>'+esc3(t.name)+'</b>').join('')}</div>
 <section class="score50"><div class="line"><h2>${areas[district]}</h2><span id="round50"></span></div>
 <p>${d.owner?'Контроль · '+esc3(d.owner):'Район свободен'} · Ваши очки · ${num50(d.score)}</p>
 ${teams.slice(0,2).map(t=>`<div class="team50"><b>${esc3(t.name)}</b><i><em style="width:${t.score/teams[0].score*100}%"></em></i><strong>${num50(t.score)}</strong></div>`).join('')||'<p>Начни тур и выведи свою компанию в лидеры.</p>'}
 ${p.company?b('missions',a?'Задание · '+areas[a.district]:'Помочь команде',true):b('business','Вступить в компанию',true)}</section>
 ${teams.length>2?'<section>'+teams.slice(2).map((t,i)=>line('<b>'+(i+3)+'. '+esc3(t.name)+'</b>',num50(t.score))).join('')+'</section>':''}
 <p>За победу в районе — 120 000 ₽ активным участникам и +10% к аренде компании на следующую неделю.</p>`
}
function timer50(){
 if(!p?.battle)return;
 const elapsed=Math.floor((Date.now()-stamp)/1000),a=p.battle.active;
 const timer=root.querySelector('#round50'),el=root.querySelector('[data-do="collect"]');
 if(timer){
 const s=Math.max(0,p.battle.left-elapsed);
 timer.textContent='До финиша · '+(s>=86400?Math.floor(s/86400)+' дн. ':'')+[Math.floor(s/3600)%24,Math.floor(s/60)%60,s%60].map(n=>String(n).padStart(2,'0')).join(':')
 }
 if(el&&a){const s=a.left-elapsed;el.disabled=s>0;el.textContent=s>0?contracts[a.task]+' · '+s+' сек':'Забрать '+(40+a.task*20)+' очков'}
}

let channel='public',filter='all',search='',listing=null,folder=0;
const apps=['Рынок','Работа','Аренда','Ремонт','Торги','Телега','Друзья','Бизнес','Районы','Рейтинг','Награды','Настройки','Сделки','Компания','События','Сервисы','Сберегай','Инвентарь','Мои объекты','Госслуги'];
const routes=['market','work','mine','fix','auction','chat','friends','business','battle','top','rewards','settings','folder-12','folder-13','folder-14','folder-15','bank','bag','mine','gov'];
const folders=[[0,4,18,16],[7,6,8,5],[8,9,10,4],[19,17,11,16]];
function ico(i){
 const k=i%4,r=Math.floor(i/4),size=r===4?146:144;
 const x=(r===4?[56,249,444,638]:[52,251,448,646])[k],y=[719,927,1135,1348,1663][r];
 if(i===5)return '<i class="ic51 plane51"><svg viewBox="0 0 60 60"><path fill="white" d="M5 26L54 8 44 52 28 39 19 46 17 33Z"/><path fill="#9ad6ff" d="M17 33L48 14 24 36 19 46Z"/></svg></i>';
 if(i>=12&&i<16)return '<i class="ic51 group51">'+folders[i-12].map(ico).join('')+'</i>';
 return `<i class="ic51" style="background-size:${84100/size}% auto;background-position:${x*100/(841-size)}% ${y*100/(1870-size)}%"></i>`
}
const badge=n=>n?'<em class="badge51">'+n+'</em>':'';
const history51=k=>k==='public'?p.messages.filter(m=>!m.recipient):k.startsWith('u')?p.messages.filter(m=>m.recipient&&(m.sender===+k.slice(1)||m.recipient===+k.slice(1))):p.mail.filter(m=>m.channel===k);
const marker=k=>'read51.'+p.id+'.'+k;
function seen(k){const a=history51(k);if(a.length)localStorage.setItem(marker(k),a[a.length-1].id)}
const unread=k=>history51(k).filter(m=>m.sender!==p.id&&m.id>Number(localStorage.getItem(marker(k))||0)).length;
function threads(){
 const channels=[['public','Общий чат',8],...p.rooms.map(g=>['g'+g.id,g.title,6])];
 if(club())channels.push(['c'+p.company,'Компания «'+club().name+'»',7]);
 const ids=new Set(p.messages.filter(m=>m.recipient).map(m=>m.sender===p.id?m.recipient:m.sender));
 p.terms.forEach(d=>ids.add(d.buyer===p.id?d.seller:d.buyer));
 for(const id of ids)channels.push(['u'+id,person(id).nick,-1]);
 return channels.concat([['lots','Торги',4],['bank','Сберегай',16],['gov','Госслуги',19],['jobs','Работа',1]])
}
function app51(i,n=0){
 return `<button aria-label="${apps[i]}" data-do="${routes[i]}"><span>${ico(i)}${badge(n)}</span>${i<16?apps[i]:''}</button>`
}
function desktop(){
 const all=threads().reduce((s,c)=>s+unread(c[0]),0),counts={5:all,6:p.people.filter(x=>x.friend==='incoming').length,10:p.battle.rewards.length,13:p.company?unread('c'+p.company):0};
 return `<main class="body49 phone51">
 <div class="status51"><b id="hour51"></b><span>● &nbsp;${p.online} в сети</span><b>▂▄▆ &nbsp;▰</b></div>
 <button class="glass51 money51" data-do="bank">${ico(16)}<div>Сберегай · Основной счёт<strong>${rub(p.cash)}</strong><span>Аренда +${rub(bonusRent(p.homes.reduce((s,h)=>s+(doc(h).leased===false?0:rate[h.kind]+(doc(h).repair?5000:0)),0)))}/мин</span></div></button>
 <button class="glass51 estate51" data-do="mine">${appIcon('city')} Мои объекты <span>${p.homes.length} шт.</span></button>
 <div class="widgets51"><button class="glass51" data-do="profile"><i class="xp51" style="--p:${p.jobs%10*10}%"><b>${1+Math.floor(p.jobs/10)}</b></i><div>${esc3(p.nick)}<p>${p.jobs%10} / 10 показов</p></div></button>
 <button class="glass51" data-do="auction"><div>${ico(4)} Аукцион<strong>Лотов · ${p.lots.length}</strong><p>${p.lots.length?'До конца <span data-time="'+p.lots[0].left+'"></span>':'Открыть торги'}</p></div></button></div>
 <div class="apps51">${routes.slice(0,16).map((_,i)=>app51(i,counts[i])).join('')}</div>
 <button class="find51" data-do="search">⌕ &nbsp; Поиск</button>
 <div class="dock51">${[16,17,18,19].map(i=>app51(i)).join('')}</div></main>`
}
const header51=(i,back='desk')=>`<div class="bar51">${b(back,'‹')}${ico(i)}${apps[i]}</div>`;
const search51=()=>'<input id="find51" placeholder="Поиск по имени или ID" autocomplete="off">';
function list51(){
 const q=search.toLowerCase(),match=(name,id)=>name.toLowerCase().includes(q)||String(id).includes(q);
 const others=p.people.filter(x=>x.id!==p.id&&match(x.nick,x.id));
 if(page==='search')return apps.map((n,i)=>n.toLowerCase().includes(q)?b(routes[i],n):'').join('')||'<p>Ничего не найдено</p>';
 if(page==='contacts')return others.map(x=>b('dm-'+x.id,face(x)+esc3(x.nick)+' · ID '+x.id)).join('')||'<p>Игроков пока нет</p>';
 const rows=threads().filter(([k,name])=>match(name,k.slice(1))&&(filter==='all'||(filter==='direct'?k.startsWith('u'):/^(public|c|g)/.test(k))));
 const tail=k=>history51(k).slice(-1)[0];
 return rows.sort((a,b)=>Date.parse(tail(b[0])?.at||'1970')-Date.parse(tail(a[0])?.at||'1970')).map(([k,name,i])=>`<button class="row51" data-do="room-${k}">${i<0?face(person(+k.slice(1))):ico(i)}<div><b>${esc3(name)}</b><p>${esc3(tail(k)?.body||'Пока нет сообщений')}</p></div>${badge(unread(k))} ›</button>`).join('')||'<p>Начни новый чат</p>'
}
function inbox(){
 return header51(5)+'<h1>Чаты</h1>'+search51()+buttonRow([['all','Все'],['direct','Личные'],['groups','Группы']],filter)+'<div id="rows51">'+list51()+'</div>'+b('contacts','Новый чат',true)+b('newgroup','Создать группу')
}
function thread51(){
 const direct=channel.startsWith('u'),who=direct?person(peer):null,meta=threads().find(c=>c[0]===channel);
 const system=['gov','jobs','lots','bank'].includes(channel);
 const lines=history51(channel);
 const offers=direct?p.terms.filter(d=>[d.seller,d.buyer].includes(peer)):[];
 const terms=offers.map(d=>{
 const incoming=d.actor!==p.id;
 return `<section><b>${names[d.kind]} №${d.home} · ${rub(d.amount)}</b>${d.phase==='agreed'?(p.id===d.buyer?b('deal-'+d.id,'Подтвердить покупку',true):'Ожидаем оплату'):incoming?b('agree-'+d.id,'Согласиться',true)+b('counter-'+d.id,'Предложить другую цену'):'Ожидаем ответа'}${b('reject-'+d.id,'Отменить предложение')}</section>`
 }).join('');
 const rows=lines.map(m=>{
 const h=p.market.find(y=>y.id===m.home&&y.owner===m.sender)|| (m.sender===p.id&&p.homes.find(y=>y.id===m.home&&y.price));
 return `<div class="msg49 ${m.sender===p.id?'mine49':''}">${m.sender?face(person(m.sender)):''}<div class="bubble49">${m.sender&&!direct?'<b data-do="person-'+m.sender+'">'+nick(m.sender)+'</b>':''}<p>${esc3(m.body)}${m.delta?' · '+rub(m.delta):''}</p>${h?pic46(h.kind+5,true)+b('offer-'+h.id,names[h.kind]+' · '+rub(h.price))+(h.owner?b('quote-'+h.id,'Предложить цену',true):''):''}<time>${new Date(m.at).toLocaleTimeString('ru-RU',{hour:'2-digit',minute:'2-digit'})}</time></div></div>`
 }).join('');
 return header51(5,'chat')+(direct?b('person-'+peer,face(who)+esc3(who.nick)+(who.online?' · В сети':'')):'<h2>'+esc3(meta?.[1]||'Чат')+'</h2>')+'<div class="feed49">'+((rows+terms)||'<p>Сообщений пока нет</p>')+'</div>'+(system?b({gov:'gov',jobs:'work',bank:'bank',lots:'auction'}[channel],'Открыть раздел'):(attached?b('detach','Объект № '+attached+' ×'):'')+`<form class="send49">${direct||channel==='public'?b('attach','+'):''}<input name="body" placeholder="Сообщение" autocomplete="off" maxlength="300" required><button class="primary" aria-label="Отправить">➤</button></form>`)
}
function trade51(){
 const l=listing;
 return header51(5,'chat')+'<h1>Торг · '+nick(peer)+'</h1><section>'+pic46(l.kind+5,true)+'<h2>'+names[l.kind]+' №'+l.home+'</h2><p>Цена продавца</p><strong>'+rub(l.price)+'</strong></section>'+`<form><label>Моё предложение, ₽<input name="amount" type="number" min="100000" max="${l.price}" value="${l.amount}" required></label><p>Деньги спишутся только после согласования цены и подтверждения покупки.</p><button class="primary">Отправить предложение</button></form>`+b('thread','Вернуться в чат')
}
let recordId=0,bankMode='pay';
const doc=h=>p.docs.find(x=>x.id===h.id)||{};
const property=h=>names[h.kind]+' №'+h.id;
function paper(h){
 const v=doc(h);
 return `<section>${pic46(h.kind+5,true)}<h2>${property(h)}</h2><p>Владелец · ${esc3(p.nick)}</p><b class="green48">✓ Право зарегистрировано</b>${line('Цена покупки',v.cost?rub(v.cost):'—')}${line('Ремонт',rub(v.repair||0))}${b('mine','Открыть объекты')}</section>`
}
function bank51(){
 const ops=p.mail.filter(m=>m.channel==='bank').reverse();
 return header51(16)+'<h1>Мой счёт</h1><section class="green51"><p>Игровой баланс</p><strong>'+rub(p.cash)+'</strong><b>'+esc3(p.nick)+' · ID '+p.id+'</b></section>'+line(b('wallet','Наличные · '+rub(p.wallet)),b('save','Копилка · '+rub(p.savings)))+b('pay','Перевести игроку',true)+buttonRow([['ledger','Все'],['income','Доходы'],['expense','Расходы']],ledger)+'<section><h2>История операций</h2>'+ (ops.filter(x=>ledger==='ledger'||(ledger==='income'?x.delta>0:x.delta<0)).map(x=>line('<div>'+esc3(x.body)+'<p>'+new Date(x.at).toLocaleDateString('ru-RU')+'</p></div>','<b style="color:'+(x.delta>0?'#84f6bb':'#ff9494')+'">'+(x.delta>0?'+':'')+rub(x.delta)+'</b>')).join('')||'<p>Операций пока нет</p>')+'</section>'
}
let ledger='ledger';
function dock51(){
 const homes=p.homes;
 const empty='<section>У тебя пока нет недвижимости.'+b('market','На рынок',true)+'</section>';
 switch(page){
 case 'folder':return header51(folder)+'<div class="apps51">'+folders[folder-12].map(i=>app51(i)).join('')+'</div>';
 case 'search':return '<h1>Поиск</h1><input id="find51" placeholder="Название приложения"><div id="rows51">'+list51()+'</div>';
 case 'settings':return header51(11)+b('profile','Мой профиль')+b('intro','Сменить режим')+b('exit','Выйти из аккаунта');
 case 'bank':return bank51();
 case 'transfer':return header51(16,'bank')+'<h1>'+({pay:'Перевод игроку',wallet:'Наличные',save:'Копилка'})[bankMode]+'</h1><form>'+(bankMode==='pay'?'<label>ID получателя<input type="number" name="target" min="1" required></label>':'')+'<label>Сумма, ₽<input type="number" min="1" max="1000000000" required name="amount"></label><p>На счёте · '+rub(p.cash)+'</p><button class="primary">'+(bankMode==='pay'?'К подтверждению':'Со счёта')+'</button>'+(bankMode==='pay'?'':'<button name="reverse">Вернуть на счёт</button>')+'</form>';
 case 'bag':return header51(17)+'<h1>Инвентарь</h1>'+line(b('keys','Ключи'),b('docs','Документы'))+b('items','Вещи')+'<section><small>Паспорт игрока</small>'+line(face(p),'<b>'+esc3(p.nick)+' · ID '+p.id+'</b>')+'</section>'+b('book','Трудовая книжка')+b('contracts','Договоры');
 case 'items':return header51(17,'bag')+'<h1>Вещи</h1><section class="green51">Сберегай · Карта игрока<strong>'+rub(p.cash)+'</strong></section>'+b('bank','В банк');
 case 'book':return header51(17,'bag')+'<h1>Трудовая книжка</h1><section><h2>Агент по недвижимости</h2><p>Уровень '+(1+Math.floor(p.jobs/10))+' · Показов '+p.jobs+'</p>'+meter(p.jobs%10*10)+p.mail.filter(m=>m.channel==='jobs').reverse().slice(0,8).map(x=>line(new Date(x.at).toLocaleDateString('ru-RU'),'+50 000 ₽')).join('')+'</section>'+b('work','К работе',true);
 case 'gov':return header51(19)+'<h1>Мой кабинет</h1><section>'+line(face(p),'<b>'+esc3(p.nick)+' · ID '+p.id+'</b>')+'</section>'+b('docs','Недвижимость · '+homes.length)+b('bag','Мои документы')+b('taxes','Налоги')+b('room-gov','Уведомления');
 case 'paper':return header51(19,'docs')+(homes.filter(h=>h.id===recordId).map(paper).join('')||empty);
 case 'fix':case 'taxes':case 'keys':case 'docs':case 'contracts':
 return header51(page==='fix'?3:['taxes','docs'].includes(page)?19:17)+'<h1>'+({fix:'Ремонт',taxes:'Мои налоги',keys:'Мои ключи',docs:'Мои документы',contracts:'Договоры'})[page]+'</h1>'+(page==='taxes'?'<p>Игровой налог за день. Смена даты в 00:00 UTC.</p>':'')+(homes.map(h=>{
 const v=doc(h);
 return '<section>'+line(ico(page==='keys'?2:18),'<b>'+property(h)+'</b>')+(page==='fix'?(v.repair?'Ремонт завершён':b('repair-'+h.id,'Сделать ремонт · 150 000 ₽')):page==='taxes'?(v.paid?'Оплачено':b('tax-'+h.id,'Оплатить '+rub([0,2000,6000,4500][h.kind]),true)):b('paper-'+h.id,page==='keys'?'Открыть объект':'Открыть выписку'))+'</section>'
 }).join('')||empty)
 default:return '<h1>Раздел</h1>'
 }}
function openThread(k){
 if(channel!==k){draft='';attached=null}
 channel=k;peer=k.startsWith('u')?Number(k.slice(1)):null;
 tab=peer?'private':'public';seen(k);draw('thread')
}

function job(){return p.left===null?b('start','Начать показ · 15 сек',true,'clock'):b('finish','Идёт показ',true)}
function business(){
 const c=club();
 if(c)return `<h1>Бизнес</h1><section>${pic46(1,true)}${progress(c)}<h2>Строительство ЖК</h2><p>Каждый взнос в 50 000 ₽ добавляет 10%. За каждую долю получишь 65 000 ₽ после сдачи дома. Затем начнётся новый проект.</p>${b('build','Вложить 50 000 ₽',true,'crane')}</section>
 <section><small>Участники · ${c.members.length}</small>${c.members.map(id=>id===p.id?line('<b>Моя доля</b>','<span>'+((p.contribution||0)*10)+'%</span>'):item(person(id))).join('')}${b('leave','Выйти из компании')}</section>`;
 return `<h1>Бизнес</h1><form><h2>Собери команду</h2><p>Стройте жилые комплексы вместе и делите выручку по взносам.</p><input name="name" required minlength="3" maxlength="24" placeholder="Название компании"><button class="primary">Создать компанию</button></form>
 <small>Открытые компании</small>${p.companies.map(x=>`<section>${progress(x)}${b('join-'+x.id,'Вступить · '+x.members.length+' чел.')}</section>`).join('')||'<p>Стань первым основателем в городе.</p>'}`
}
function auction(){
 if(!p.lots.length)return '<h1>Аукцион</h1><section><h2>Открытых торгов пока нет</h2><p>Открой свои объекты и выбери стартовую цену. Торги идут 3 минуты. Если ставок нет, объект останется у тебя.</p>'+b('mine','Мои объекты',true)+'</section>';
 const l=p.lots.find(x=>x.id===lotId)||p.lots[0],amount=l.price+(l.bidder?50000:0);
 lotId=l.id;
 return `<h1>Аукцион</h1>${p.lots.length>1?'<div class="lots49">'+p.lots.map(x=>b('lot-'+x.id,'№ '+x.id,x.id===l.id)).join('')+'</div>':''}
 <div class="hero49">${pic46(l.kind+5,true)}<span class="time49" data-time="${l.left}"></span></div>
 <h2>${names[l.kind]} · ${nick(l.seller)}</h2><section class="price49"><p>${l.bidder?'Текущая ставка':'Стартовая цена'}</p><strong>${rub(l.price)}</strong></section>
 <section><h2>История ставок</h2>${l.bids.slice(0,4).map(x=>`<div class="line">${face(person(x.player))}<b>${nick(x.player)}</b><span>${rub(x.amount)}</span></div>`).join('')||'<p>Ставок ещё нет</p>'}</section>
 ${l.seller===p.id?'<p>Твой лот</p>':l.bidder===p.id?'<section>Твоя ставка лидирует</section>':b('bid-'+l.id+'-'+amount,'Ставка '+rub(amount),true)}`
}
function chat(){
 const tabs=buttonRow([['public','Общий'],['private','Личные'],['friends','Друзья']],tab);
 let html='<h1>Чаты</h1>'+tabs;
 if(tab==='friends'||(tab==='private'&&!peer)){
 const ids=[...new Set(p.messages.filter(m=>m.recipient).map(m=>m.sender===p.id?m.recipient:m.sender))].reverse();
 if(tab==='private')return html+'<section><small>Диалоги</small>'+ (ids.map(id=>b('dm-'+id,nick(id))).join('')||'<p>Выбери собеседника во вкладке «Друзья».</p>')+'</section>';
 const others=p.people.filter(x=>x.id!==p.id);
 return html+'<section><small>Друзья и заявки</small>'+(others.filter(x=>x.friend&&x.friend!=='none').map(item).join('')||'<p>Открой профиль игрока, чтобы добавить его в друзья.</p>')+'</section><section><small>Игроки города</small>'+ (others.filter(x=>!x.friend||x.friend==='none').map(item).join('')||'<p>Других игроков пока нет.</p>')+'</section>'
 }
 const msgs=p.messages.filter(m=>tab==='public'?!m.recipient:(m.sender===peer&&m.recipient===p.id)||(m.recipient===peer&&m.sender===p.id));
 return html+(peer?b('private','‹ '+nick(peer)):'')+'<div class="feed49">'+(msgs.map(m=>{
 const x=person(m.sender),h=p.market.find(y=>y.id===m.home&&y.owner===m.sender)|| (m.sender===p.id&&p.homes.find(y=>y.id===m.home&&y.price));
 return `<div class="msg49 ${m.sender===p.id?'mine49':''}">${face(x)}<div class="bubble49"><b data-do="person-${x.id}">${esc3(x.nick)}</b><p>${esc3(m.body)}</p>${h?pic46(h.kind+5,true)+b('offer-'+h.id,names[h.kind]+' · '+rub(h.price)):m.home?'<p>Объявление недоступно</p>':''}<time>${new Date(m.at).toLocaleTimeString('ru-RU',{hour:'2-digit',minute:'2-digit'})}</time></div></div>`
 }).join('')||'<section><p>Здесь появятся сообщения. Начни разговор или прикрепи объявление кнопкой «+».</p></section>')+'</div>'+ (attached?b('detach','Объект № '+attached+' ×'):'')+`<form class="send49">${b('attach','<svg aria-label="Прикрепить объявление" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M5 12h14M12 5v14"/></svg>')}<input name="body" placeholder="Написать…" autocomplete="off" maxlength="300" required><button class="primary" aria-label="Отправить">➤</button></form>`
}
const ownLot=h=>p.lots.find(x=>x.home===h.id);
function render49(){
 switch(page){
 case 'battle':case 'missions':case 'rewards':return war();
 case 'desk':return desktop();
 case 'friends':tab='friends';return '<h1>Друзья</h1>'+b('contacts','Найти игрока')+chat().split('</div>').slice(1).join('</div>');
 case 'thread':return thread51();
 case 'contacts':return header51(5,'chat')+'<h1>Новый чат</h1>'+search51()+'<div id="rows51">'+list51()+'</div>';
 case 'newgroup':return header51(5,'chat')+'<h1>Новая группа</h1><form><input name="title" minlength="2" maxlength="32" required placeholder="Название группы">'+(p.people.filter(x=>x.friend==='yes').map(x=>'<label class="line">'+esc3(x.nick)+'<input type="checkbox" name="member" value="'+x.id+'"></label>').join('')||'Сначала добавь друзей')+'<button class="primary">Создать</button></form>';
 case 'tradeform':return trade51();
 case 'auction':return auction();
 case 'chat':return inbox();
 case 'business':return business();
 case 'attach':return '<h1>Объявления</h1>'+ (p.homes.filter(h=>h.price).map(h=>b('link-'+h.id,names[h.kind]+' · '+rub(h.price))).join('')||'<section>Сначала выстави объект на рынок.'+b('mine','Мои объекты')+'</section>')+b('thread','Вернуться в чат');
 case 'person':{
 const x=person(personId),f=x.friend;
 return `<h1>Игрок</h1><section>${line(face(x),'<h2>'+esc3(x.nick)+'</h2>')}${line('Показы',x.jobs)}${line('Объекты',x.homes)}${b('dm-'+x.id,'Написать',true)}${f==='sent'||f==='yes'?b('unfriend-'+x.id,f==='yes'?'Удалить из друзей':'Отменить заявку'):b('friend-'+x.id,f==='incoming'?'Принять заявку':'Добавить в друзья')}${f==='incoming'?b('unfriend-'+x.id,'Отклонить'):''}</section>`
 }
 case 'work':return '<h1>Работа</h1><section>'+pic46(7,true)+'<h2>Показ квартиры</h2><p>За успешный показ ты получишь 50 000 ₽.</p>'+job()+'</section>'+b('top','Рейтинг',false,'trophy');
 case 'profile':return content()+`<section><small>Выбери портрет</small><div class="line">${[0,1,2,3].map(i=>`<button class="pick49" aria-label="Портрет ${i+1}" data-do="avatar-${i}">${face({avatar:i})}</button>`).join('')}</div></section>`+b('top','Рейтинг')+b('intro','Режимы игры')+b('exit','Выйти из аккаунта')
 case 'market':case 'mine':case 'top':return content();default:return dock51()
 }}
function shell(){
 if(page==='desk')return desktop();
 const parent=['tradeform','attach'].includes(page)?'thread':['thread','contacts','newgroup'].includes(page)?'chat':'desk';
 return '<main class="body49">'+render49()+'</main><div class="back51">'+(parent!=='desk'?b(parent,'‹ Назад'):'')+b('desk','Домой',false,'building')+'</div>'
}
function renderLive(){
 const feed=root.querySelector('.feed49'),box=root.querySelector('.body49');
 const scroll=box?.scrollTop||0,bottom=feed?feed.scrollHeight-feed.scrollTop-feed.clientHeight:0,top=feed?.scrollTop;
 if(page==='chat'){root.querySelector('#rows51').innerHTML=list51();return}
 if(feed){
 const temp=document.createElement('div');temp.innerHTML=thread51();seen(channel);
 const next=temp.querySelector('.feed49');
 if(next&&feed.innerHTML!==next.innerHTML){feed.innerHTML=next.innerHTML;feed.scrollTop=bottom<45?feed.scrollHeight:top}
 }else if(!root.querySelector('input')){draw(page);root.querySelector('.body49').scrollTop=scroll}
}
let lastSync=0;
setInterval(async()=>{
 if(document.hidden||root.hidden||busy||polling||!p||p.new||!root.querySelector('.play49')||Date.now()-lastSync<(['auction','chat','thread'].includes(page)?2400:12000))return;
 if(session.expires_at*1000<Date.now()+60000){if(!root.querySelector('input:focus'))run(()=>sync());return}
 const seq=revision;polling=true;lastSync=Date.now();
 try{
 const state=await request('/rest/v1/rpc/estate_phone',{op:'state',args:{}},session.access_token);
 if(seq!==revision||busy||state.new||root.hidden)return;
 if(document.getElementById('error48').textContent.startsWith('Нет связи'))note('');
 if(root.querySelector('input')&&!root.querySelector('.feed49')&&page!=='chat')return;
 p=state;stamp=Date.now();end=stamp+p.left*1000;renderLive()
 }catch{if(seq===revision&&!busy)note('Нет связи. Повторяем подключение…')}
 finally{polling=false}
},1000);
function socialClock(){
 const t=root.querySelector('[data-time]'),elapsed=Math.floor((Date.now()-stamp)/1000);
 if(t){
 const s=Math.max(0,Number(t.dataset.time)-elapsed);
 t.textContent=[Math.floor(s/60),s%60].map(v=>String(v).padStart(2,'0')).join(':');
 const bid=root.querySelector('[data-do^="bid-"]');if(bid)bid.disabled=!s
 }
 const build=root.querySelector('[data-do="build"]');
 if(build&&p){const n=p.buildLeft-elapsed;build.disabled=n>0;build.textContent=n>0?'Следующий взнос · '+n+' с':'Вложить 50 000 ₽'}
}

function draw(next){
 if(next==='intro'){draft='';tab='public';peer=attached=null}
 const old=page;page=next;root.hidden=false;
 const auth=['intro','nick','login','signup'].includes(page);
 root.innerHTML='<article class="'+(auth?'splash':'play49 page-'+page)+'">'+(auth?content():shell())+'<div role="status" id="error48"></div></article>';
 const feed=root.querySelector('.feed49');if(feed){feed.scrollTop=feed.scrollHeight;seen(channel);const field=root.querySelector('.send49 input');if(field)field.value=draft}
 if(old!==page)root.scrollTop=0;clock48()
}
function clock48(){const hr=root.querySelector('#hour51');if(hr)hr.textContent=new Date().toLocaleTimeString('ru-RU',{hour:'2-digit',minute:'2-digit'});socialClock();timer50();
 const el=root.querySelector('[data-do="finish"]');if(!el)return;
 const left=Math.ceil((end-Date.now())/1000);
 el.disabled=left>0;el.textContent=left>0?'Идёт показ · '+left+' сек':'Получить оплату'
}
function note(msg){document.getElementById('error48').textContent=msg}
async function run(fn){
 if(busy)return;
 busy=true;revision++;note('Подключение…');
 try{await fn()}catch(e){note(/[а-яё]/i.test(e.message)?e.message:'Нет ответа от сервера. Проверь интернет и обнови экран.')}
 finally{busy=false}
}
root.onsubmit=e=>{
 e.preventDefault();const data=Object.fromEntries(new FormData(e.target));
 run(async()=>{
 if(page==='business')return sync('team',{name:data.name});
 const form=new FormData(e.target);
 if(page==='newgroup'){await sync('room',{ids:form.getAll('member').map(Number),body:data.title},'chat');return}
 if(page==='transfer'){
 const id=Number(data.target),amount=Number(data.amount)*(e.submitter?.name==='reverse'?-1:1);
 const x=p.people.find(v=>v.id===id);
 if(bankMode==='pay'&&(!x||id===p.id))throw Error('Проверь ID получателя');
 if(confirm(bankMode==='pay'?'Перевести '+rub(amount)+' игроку '+x.nick+' (ID '+id+')?':'Подтвердить операцию на '+rub(Math.abs(amount))+'?'))return sync(bankMode,{id:id||null,amount},'bank');
 return note('')
 }
 if(page==='tradeform'){
 const l=listing,amount=Number(data.amount);
 return l.buyer?sync('counter',{id:l.id,expected:l.amount,amount},'thread'):sync('quote',{id:l.home,seller:l.owner,asking:l.price,amount},'thread')
 }
 if(page==='thread'){
 const saved=attached;attached=null;draft='';
 try{if(/^[cg]/.test(channel))await sync('say',{channel,body:data.body});
 else await sync('send',{body:data.body,recipient:peer,home:saved})}catch(e){draft=data.body;attached=saved;throw e}return
 }
 if(page==='nick')return sync('create',{nick:data.nick.trim()},'desk');
 const auth=await request('/auth/v1/'+(page==='signup'?'signup':'token?grant_type=password'),data);
 if(!auth.access_token){draw('login');return note('Подтверди почту по ссылке из письма. Затем вернись в игру и войди.')}
 saveAuth(auth);draw('intro');await sync('state',{},'desk')
 })
};
root.onclick=e=>{
 const el=e.target.closest('[data-do]');if(!el||busy)return;
 const [op,n]=el.dataset.do.split('-'),id=Number(n);
 run(async()=>{
 switch(op){
 case 'battle':case 'missions':case 'rewards':return sync('state',{},op);
 case 'area':district=id;return draw('battle');
 case 'task':return sync('mission',{district,task:id});
 case 'collect':district=p.battle.active?.district||district;return sync('collect',{},'battle');
 case 'claim':return sync('claim',{id});
 case 'folder':folder=id;return draw('folder');
 case 'paper':recordId=id;return draw('paper');
 case 'save':case 'pay':case 'wallet':bankMode=op;return draw('transfer');
 case 'ledger':case 'income':case 'expense':ledger=op;return draw('bank');
 case 'lease':{
 const was=doc({id}).leased!==false;
 if(confirm(was?'Снять с аренды? Несобранный доход пропадёт.':'Сдать объект в аренду?'))return sync(op,{id,was});break}
 case 'tax':case 'repair':if(confirm(op==='tax'?'Оплатить налог за объект №'+id+'?':'Потратить 150 000 ₽ на ремонт объекта №'+id+'? Доход вырастет на 5 000 ₽/мин.'))return sync(op,{id});break;
 case 'chat':filter='all';search='';return sync('state',{},'chat');
 case 'contacts':case 'search':case 'newgroup':search='';return draw(op);
 case 'all':case 'direct':case 'groups':filter=op;search='';return draw('chat');
 case 'friends':return draw('friends');
 case 'room':return openThread(n);
 case 'dm':return openThread('u'+id);
 case 'quote':{
 const h=p.market.find(x=>x.id===id);if(!h)throw Error('Объявление недоступно');
 channel='u'+h.owner;peer=h.owner;attached=null;draft='';listing={...h,home:h.id,amount:h.price};return draw('tradeform')}
 case 'counter':listing=p.terms.find(x=>x.id===id);return draw('tradeform');
 case 'deal':case 'agree':case 'reject':{
 const d=p.terms.find(x=>x.id===id);if(!d)throw Error('Условия изменились');
 if(confirm((op==='deal'?'Купить объект №'+d.home+' за ':op==='agree'?'Согласовать цену ':'Отменить предложение ')+rub(d.amount)+'?'))return sync(op,{id,expected:d.amount});break}
 case 'person':personId=id;return draw(id===p.id?'profile':'person');
 case 'avatar':return sync(op,{avatar:id});
 case 'friend':case 'unfriend':case 'join':return sync(op,{id});
 case 'leave':if(confirm('Выйти из компании? Активное задание отменится. После набора очков сменить команду в турнире можно только со следующей недели.'))return sync(op);break;
 case 'build':if(confirm('Вложить 50 000 ₽? До конца стройки выйти из компании нельзя.'))return sync(op);break;
 case 'link':attached=id;return draw('thread');
 case 'detach':attached=null;return draw('thread');
 case 'offer':{
 const ix=p.market.findIndex(x=>x.id===id);
 if(ix<0)return draw('mine');
 draw('market');root.querySelector('[data-do="trade-'+ix+'"]')?.closest('section').scrollIntoView();return}
 case 'lot':lotId=id;return draw('auction');
 case 'bid':{
 const price=Number(el.dataset.do.split('-')[2]);
 if(confirm('Сделать ставку '+rub(price)+'? Деньги резервируются до конца торгов или более высокой ставки.'))return sync('bid',{id,price});break}
 case 'sell':{
 const price=Number(document.getElementById('price'+id).value);
 if(!Number.isInteger(price)||price<100000||price>20000000)return note('Цена от 100 тысяч до 20 млн ₽');
 if(confirm('Открыть торги на 3 минуты от '+rub(price)+'? Отменить торги нельзя. Собери аренду до продажи.')){lotId=null;await sync('auction',{id,price},'auction');lotId=ownLot({id})?.id;draw('auction');return}break}
 case 'auction':case 'business':case 'work':return sync('state',{},op);
 case 'offline':root.hidden=true;home();return;
 case 'exit':try{await request('/auth/v1/logout?scope=local',{},session.access_token)}finally{saveAuth(null);p=null;draft='';attached=peer=lotId=null;tab='public';draw('intro')}return;
 case 'connect':return sync('state',{},'desk');
 case 'refresh':return sync();
 case 'start':case 'finish':case 'rent':return sync(op);
 case 'cancel':return sync(op,{id});
 case 'list':{
 const price=Number(document.getElementById('price'+id).value);
 if(!Number.isInteger(price)||price<100000||price>20000000)return note('Цена от 100 тысяч до 20 млн ₽');
 if(confirm('Выставить за '+rub(price)+'? После продажи несобранная аренда сгорит.'))return sync(op,{id,price});
 break}
 case 'buy':if(confirm('Купить за '+rub(cost[id])+'?'))return sync(op,{kind:id},'mine');break;
 case 'trade':{
 const h=p.market[id];if(confirm('Купить у '+h.nick+' за '+rub(h.price)+'?'))return sync(op,{id:h.id,price:h.price,seller:h.owner},'mine');break}
 case 'market':case 'mine':case 'top':case 'profile':case 'desk':return sync('state',{},op);
 default:return draw(op)
 }
 note('')
 })
};
window.onlineGame={visible:()=>!root.hidden,show:()=>draw('intro'),back(){
 if(root.hidden)return false;
 if(!busy)draw(['missions','rewards'].includes(page)?'battle':['tradeform','attach'].includes(page)?'thread':['thread','contacts','newgroup'].includes(page)?'chat':root.querySelector('.play49')&&page!=='desk'?'desk':'intro');
 return true
}};
setInterval(clock48,500);draw('intro');
})();






