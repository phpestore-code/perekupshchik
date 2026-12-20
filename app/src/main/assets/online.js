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
 p=await request('/rest/v1/rpc/estate_social',{op,args},session.access_token);
 lastSync=stamp=Date.now();end=stamp+p.left*1000;
 draw(p.new?'nick':next)
}
const b=(id,title,main=false,icon='')=>`<button type="button" data-do="${id}" class="${main?'primary':''}">${icon?appIcon(icon):''}${title}</button>`;
const line=(a,c)=>`<div class="line">${a}${c}</div>`;
function content(){
 if(page==='intro')return `<div class="switch48"><small>Москва</small><b>4.9</b></div>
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
 <div><p>На счёте</p><strong>${rub(p.cash)}</strong></div><div class="line">В портфеле · ${p.homes.length}<b class="green48">+${rub(p.homes.reduce((s,h)=>s+rate[h.kind],0))}/мин</b></div></section>`;
 return head+info+`<section><small>Карьера</small>${line('Проведено показов','<b>'+p.jobs+'</b>')}<div class="meter48"><i style="width:${p.jobs%10*10}%"></i></div><p>Показов до нового уровня · ${10-p.jobs%10}</p><hr><b class="green48">✓ Прогресс сохранён</b><p>Войди с этой же почтой на другом устройстве, чтобы продолжить игру.</p></section>`
 }
 if(page==='top')return head+'<section><small>Топ-10 по числу показов</small>'+p.top.map((v,i)=>line('<b>'+(i+1)+'. '+esc3(v.nick)+'</b>','<b class="green48">'+v.jobs+'</b>')).join('')+'</section>';
 const balance=head+'<section>'+line('Баланс','<b>'+rub(p.cash)+'</b>')+'</section>';
 const card=(k,who,body)=>`<section>${pic46(k+5,true)}<small>${who}</small><h2>${names[k]}</h2><p>Аренда · ${rub(rate[k])}/мин</p>${body}</section>`;
 if(page==='market')return balance+'<small>От игроков</small>'+(p.market.length?p.market.map((h,i)=>card(h.kind,esc3(h.nick)+' · № '+h.id,b('trade-'+i,'Купить · '+rub(h.price),true))).join(''):'<p>Пока нет объявлений от других игроков.</p>')+'<small>От города</small>'+[1,2,3].map(k=>card(k,'Москва',b('buy-'+k,'Купить · '+rub(cost[k]),true))).join('');
 return balance+(p.homes.length?b('rent','Собрать аренду · '+rub(rent),true)+'<p>Доход копится до 24 часов. Перед продажей собери аренду.</p>'+p.homes.map(h=>card(h.kind,'Объект № '+h.id,ownLot(h)?b('lot-'+ownLot(h).id,'Идут торги'):h.price?b('cancel-'+h.id,'Снять с рынка · '+rub(h.price)):`<label>Цена продажи, ₽<input type="number" id="price${h.id}" value="${cost[h.kind]}"></label>${b('list-'+h.id,'Выставить на рынок',true)+b('sell-'+h.id,'На аукцион · 3 мин')}`)).join(''):'<section><h2>Начни с комнаты</h2><p>Цена 1 200 000 ₽. Проводи показы, чтобы накопить на первую покупку.</p>'+b('market','На рынок',true)+'</section>')
}
let draft='';
root.oninput=e=>{if(e.target.matches('.send49 input'))draft=e.target.value};
let tab='public',peer=null,personId=null,lotId=null,attached=null,stamp=0,revision=0,polling=false;
const person=id=>id===p.id?p:p.people.find(x=>x.id===id)||{id,nick:'Игрок '+id,avatar:0};
const face=x=>`<i class="av49 a${x.avatar||0} ${x.online||x.id===p.id?'live':''}"></i>`;
const nick=id=>esc3(person(id).nick);
const meter=n=>`<div class="meter48"><i style="width:${n}%"></i></div>`;
const club=()=>p.companies.find(c=>c.id===p.company);
const progress=c=>`${line('<h2>Компания «'+esc3(c.name)+'»</h2>','<b>'+c.progress+'%</b>')}${meter(c.progress)}`;
const item=x=>`<button data-do="person-${x.id}">${face(x)}<b>${esc3(x.nick)}</b>${x.friend==='incoming'?' · Заявка':''}</button>`;
const buttonRow=(list,active,cls='tabs49')=>`<div class="${cls}">${list.map(([id,text])=>`<button data-do="${id}" class="${active===id?'active':''}">${text}</button>`).join('')}</div>`;
function city(){
 const c=club(),pins=p.people.filter(x=>x.online&&x.id!==p.id).slice(0,3);
 return `<div class="line"><h1>Мой город</h1><button class="count49" data-do="friends">${p.online} в сети</button></div>
 <div class="map49">${pins.map((x,i)=>`<button data-do="person-${x.id}" class="pin49 p${i}">${face(x)}<b>${esc3(x.nick)}</b></button>`).join('')}</div>
 <section class="citycard49">${c?progress(c)+b('business','В компанию',true,'crane'):'<h2>Показ квартиры · +50 000 ₽</h2>'+job()}</section>
 <div class="quick49">${b('market','Рынок',false,'building')+b('mine','Объекты',false,'key')+b('work','Работа',false,'briefcase')}</div>`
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
 case 'desk':return city();
 case 'auction':return auction();
 case 'chat':return chat();
 case 'business':return business();
 case 'attach':return '<h1>Объявления</h1>'+ (p.homes.filter(h=>h.price).map(h=>b('link-'+h.id,names[h.kind]+' · '+rub(h.price))).join('')||'<section>Сначала выстави объект на рынок.'+b('mine','Мои объекты')+'</section>')+b('chat','Вернуться в чат');
 case 'person':{
 const x=person(personId),f=x.friend;
 return `<h1>Игрок</h1><section>${line(face(x),'<h2>'+esc3(x.nick)+'</h2>')}${line('Показы',x.jobs)}${line('Объекты',x.homes)}${b('dm-'+x.id,'Написать',true)}${f==='sent'||f==='yes'?b('unfriend-'+x.id,f==='yes'?'Удалить из друзей':'Отменить заявку'):b('friend-'+x.id,f==='incoming'?'Принять заявку':'Добавить в друзья')}${f==='incoming'?b('unfriend-'+x.id,'Отклонить'):''}</section>`
 }
 case 'work':return '<h1>Работа</h1><section>'+pic46(7,true)+'<h2>Показ квартиры</h2><p>За успешный показ ты получишь 50 000 ₽.</p>'+job()+'</section>'+b('top','Рейтинг',false,'trophy');
 case 'profile':return content()+`<section><small>Выбери портрет</small><div class="line">${[0,1,2,3].map(i=>`<button class="pick49" aria-label="Портрет ${i+1}" data-do="avatar-${i}">${face({avatar:i})}</button>`).join('')}</div></section>`+b('top','Рейтинг')+b('intro','Режимы игры')+b('exit','Выйти из аккаунта')
 default:return content()
 }}
function shell(){
 const icons={desk:appIcon('building'),chat:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M7 18 3 21V7q0-4 4-4h10q4 0 4 4v7q0 4-4 4Z M7 10h2m2 0h2m2 0h2"/></svg>',auction:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="m3 12 10-10 5 5L8 17Zm8-2 10 10M2 21h11"/></svg>',business:appIcon('chart')};
 const active=['person','attach'].includes(page)?'chat':icons[page]?page:'desk';
 return `<button class="hud49" data-do="profile">${face(p)}<div><b>${esc3(p.nick)}</b><small style="--xp49:${p.jobs%10*10}%">Ур. ${1+Math.floor(p.jobs/10)}</small></div><strong>${rub(p.cash)}</strong></button>
 <main class="body49">${render49()}</main><nav class="nav49">${Object.keys(icons).map((id,i)=>`<button data-do="${id}" class="${active===id?'active':''}">${icons[id]}${['Город','Чаты','Торги','Бизнес'][i]}</button>`).join('')}</nav>`
}
function renderLive(){
 const feed=root.querySelector('.feed49'),box=root.querySelector('.body49');
 const scroll=box?.scrollTop||0,bottom=feed?feed.scrollHeight-feed.scrollTop-feed.clientHeight:0,top=feed?.scrollTop;
 if(feed){
 const temp=document.createElement('div');temp.innerHTML=chat();
 const next=temp.querySelector('.feed49');
 if(next&&feed.innerHTML!==next.innerHTML){feed.innerHTML=next.innerHTML;feed.scrollTop=bottom<45?feed.scrollHeight:top}
 }else if(!root.querySelector('input')){draw(page);root.querySelector('.body49').scrollTop=scroll}
}
let lastSync=0;
setInterval(async()=>{
 if(document.hidden||root.hidden||busy||polling||!p||p.new||!root.querySelector('.play49')||Date.now()-lastSync<(['auction','chat'].includes(page)?2400:12000))return;
 if(session.expires_at*1000<Date.now()+60000){if(!root.querySelector('input:focus'))run(()=>sync());return}
 const seq=revision;polling=true;lastSync=Date.now();
 try{
 const state=await request('/rest/v1/rpc/estate_social',{op:'state',args:{}},session.access_token);
 if(seq!==revision||busy||state.new||root.hidden)return;
 if(document.getElementById('error48').textContent.startsWith('Нет связи'))note('');
 if(root.querySelector('input')&&!root.querySelector('.feed49'))return;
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
 const feed=root.querySelector('.feed49');if(feed){feed.scrollTop=feed.scrollHeight;root.querySelector('.send49 input').value=draft}
 if(old!==page)root.scrollTop=0;clock48()
}
function clock48(){socialClock();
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
 if(page==='chat'){
 const recipient=tab==='public'?null:peer;
 if(tab!=='public'&&!recipient)throw Error('Выбери собеседника');
 const saved=attached;attached=null;draft='';
 try{await sync('send',{body:data.body,recipient,home:saved})}catch(e){draft=data.body;attached=saved;throw e}return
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
 case 'public':case 'private':case 'friends':draft='';tab=op;peer=null;attached=null;return draw('chat');
 case 'dm':draft='';tab='private';peer=id;attached=null;return draw('chat');
 case 'person':personId=id;return draw(id===p.id?'profile':'person');
 case 'avatar':return sync(op,{avatar:id});
 case 'friend':case 'unfriend':case 'join':return sync(op,{id});
 case 'leave':if(confirm('Выйти из компании?'))return sync(op);break;
 case 'build':if(confirm('Вложить 50 000 ₽? До конца стройки выйти из компании нельзя.'))return sync(op);break;
 case 'link':attached=id;return draw('chat');
 case 'detach':attached=null;return draw('chat');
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
 case 'auction':case 'business':case 'chat':case 'work':return sync('state',{},op);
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
 if(!busy)draw(page==='attach'?'chat':root.querySelector('.play49')&&page!=='desk'?'desk':'intro');
 return true
}};
setInterval(clock48,500);draw('intro');
})();



