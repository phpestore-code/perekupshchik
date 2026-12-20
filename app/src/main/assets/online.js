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
 p=await request('/rest/v1/rpc/estate_play',{op,args},session.access_token);
 end=Date.now()+p.left*1000;
 draw(p.new?'nick':next)
}
const b=(id,title,main=false,icon='')=>`<button type="button" data-do="${id}" class="${main?'primary':''}">${icon?appIcon(icon):''}${title}</button>`;
const line=(a,c)=>`<div class="line">${a}${c}</div>`;
function content(){
 if(page==='intro')return `<div class="switch48"><small>Москва</small><b>4.8</b></div>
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
 const head=line(b(page==='desk'?'intro':'desk',page==='desk'?'‹ Режимы':'‹ Город'),b('refresh','Обновить'))+`<div class="head48"><small>Москва · Онлайн</small><h1>${title}</h1></div>`;
 const lvl=1+Math.floor(p.jobs/10),rent=p.homes.reduce((s,h)=>s+h.rent,0);
 if(page==='desk'||page==='profile'){
 const info=`<section><div class="line"><div class="line"><i class="face48"></i><b>${esc3(p.nick)}</b></div><small>Ур. ${lvl}</small></div>
 <div><p>На счёте</p><strong>${rub(p.cash)}</strong></div><div class="line">В портфеле · ${p.homes.length}<b class="green48">+${rub(p.homes.reduce((s,h)=>s+rate[h.kind],0))}/мин</b></div></section>`;
 if(page==='desk')return head+info+`<section><div class="line"><small>Работа агента</small><b class="green48">+50 000 ₽</b></div><h2>Показ квартиры</h2>
 ${p.left===null?b('start','Начать показ · 15 сек',true,'clock'):b('finish','Идёт показ',true)}</section>
 <div class="tile">${b('market','Рынок',false,'building')+b('mine','Мои объекты',false,'key')+b('top','Рейтинг',false,'trophy')+b('profile','Профиль',false,'profile')}</div>`;
 return head+info+`<section><small>Карьера</small>${line('Проведено показов','<b>'+p.jobs+'</b>')}<div class="meter48"><i style="width:${p.jobs%10*10}%"></i></div><p>До нового уровня ещё ${10-p.jobs%10} показов</p><hr><b class="green48">✓ Прогресс сохранён</b><p>Войди с этой же почтой на другом устройстве, чтобы продолжить игру.</p></section>${b('exit','Выйти из аккаунта')}`
 }
 if(page==='top')return head+'<section><small>Топ-10 по числу показов</small>'+p.top.map((v,i)=>line('<b>'+(i+1)+'. '+esc3(v.nick)+'</b>','<b class="green48">'+v.jobs+'</b>')).join('')+'</section>';
 const balance=head+'<section>'+line('Баланс','<b>'+rub(p.cash)+'</b>')+'</section>';
 const card=(k,who,body)=>`<section>${pic46(k+5,true)}<small>${who}</small><h2>${names[k]}</h2><p>Аренда · ${rub(rate[k])}/мин</p>${body}</section>`;
 if(page==='market')return balance+'<small>От игроков</small>'+(p.market.length?p.market.map((h,i)=>card(h.kind,esc3(h.nick)+' · № '+h.id,b('trade-'+i,'Купить · '+rub(h.price),true))).join(''):'<p>Пока нет объявлений от других игроков.</p>')+'<small>От города</small>'+[1,2,3].map(k=>card(k,'Москва',b('buy-'+k,'Купить · '+rub(cost[k]),true))).join('');
 return balance+(p.homes.length?b('rent','Собрать аренду · '+rub(rent),true)+'<p>Доход копится до 24 часов. Перед продажей собери аренду.</p>'+p.homes.map(h=>card(h.kind,'Объект № '+h.id,h.price?b('cancel-'+h.id,'Снять с рынка · '+rub(h.price)):`<label>Цена продажи, ₽<input type="number" id="price${h.id}" value="${cost[h.kind]}"></label>${b('list-'+h.id,'Выставить на рынок',true)}`)).join(''):'<section><h2>Начни с комнаты</h2><p>Цена 1 200 000 ₽. Проводи показы, чтобы накопить на первую покупку.</p>'+b('market','На рынок',true)+'</section>')
}
function draw(next){
 const old=page;page=next;root.hidden=false;
 root.innerHTML='<article class="'+(['intro','nick','login','signup'].includes(page)?'splash':'')+'">'+content()+'<div role="status" id="error48"></div></article>';
 if(old!==page)root.scrollTop=0;clock48()
}
function clock48(){
 const el=root.querySelector('[data-do="finish"]');if(!el)return;
 const left=Math.ceil((end-Date.now())/1000);
 el.disabled=left>0;el.textContent=left>0?'Идёт показ · '+left+' сек':'Получить оплату'
}
function note(msg){document.getElementById('error48').textContent=msg}
async function run(fn){
 if(busy)return;
 busy=true;note('Подключение…');
 try{await fn()}catch(e){note(/[а-яё]/i.test(e.message)?e.message:'Нет ответа от сервера. Проверь интернет и обнови экран.')}
 finally{busy=false}
}
root.onsubmit=e=>{
 e.preventDefault();const data=Object.fromEntries(new FormData(e.target));
 run(async()=>{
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
 case 'offline':root.hidden=true;home();return;
 case 'exit':try{await request('/auth/v1/logout?scope=local',{},session.access_token)}finally{saveAuth(null);p=null;draw('intro')}return;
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
 if(!busy)draw(['profile','mine','market','top'].includes(page)?'desk':'intro');
 return true
}};
setInterval(clock48,500);draw('intro');
})();
