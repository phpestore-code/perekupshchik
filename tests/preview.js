// CI-only fixture injected into temporary HTML copies. No live Supabase requests.
(() => {
  const view = location.pathname.split('/').pop().split('.')[0];
  const storage = 'estate-online-v1';
  const people = [
    {id: 1, nick: 'Александр', avatar: 0, online: true, friend: 'none', jobs: 67, homes: 1},
    {id: 2, nick: 'Мария', avatar: 1, online: true, friend: 'yes', jobs: 52, homes: 2},
    {id: 3, nick: 'Олег', avatar: 2, online: true, friend: 'yes', jobs: 43, homes: 3},
    {id: 4, nick: 'Анна', avatar: 3, online: true, friend: 'incoming', jobs: 31, homes: 1}
  ];
  const at = min => new Date(2026, 11, 20, 19, min).toISOString();
  const district = (id, owner, score, rival, counts) => ({
    id, owner, score, counts, ownerId:id===1?9:10, boost:[0,10,0,0], skyline:id===1?[{name:"Высота",count:2}]:[], history:[],
    mine: counts.reduce((sum, n, task) => sum + n * (40 + 20 * task), 0),
    leaders: [
      {id: 9, name: 'Высота', score},
      {id: 10, name: 'Вектор', score: rival}
    ].sort((a, b) => b.score - a.score)
  });
  const sample=[{body:'Доход от аренды',delta:98000,at:at(15)},{body:'Продажа студии',delta:2100000,at:at(12)},{body:'Кешбэк',delta:1500,at:at(10)}];
  const state = {
    bank52:{cards:[{kind:1,num:'710000006695'}],assets:[{asset52:14,kind52:1,value52:1200000}],recent:sample,rows:sample,transfers:[]},
    career:{wins:12,earned:115000},crew:{1:2,2:3,3:1},receipts:[],
    creator:view!=='guest',dailyReady:true,staff:view!=='guest',pending:1,rating:740,loans:[],forced:[],
    rates:{wage:50000,active:50000,prices:[1200000,2200000,3900000],taxes:[2000,6000,4500]},
    admin:{queue:[{id:12,message:1,sender:2,reason:'Спам',original:'Кто продаёт студию?',strikes:1}],appeals:[],team:[{player:3,rights:['review']}],alerts:[],audit:[],codes:[]},
    sites:[{id:1,title:'ЖК «Речной»',zone:1,developer:null,delivered:true,listed:true,available:48},{id:2,title:'Высота',zone:2,developer:1,floors:8,style:2,yard:3,stage:1,ready:new Date(Date.now()+780000).toISOString(),available:42,cost:80000000,revenue:12000000,listed:true}],
    units:[{id:1,num:7,site:1,kind:1,price:1800000},{id:2,num:8,site:1,kind:2,price:2400000}],
    id: 1, nick: 'Александр', avatar: 0, cash: 2460000, jobs: 67, left: null,
    online: 4, people,wallet:3700,savings:0,rooms:[],mail:[{id:1,body:"Ставку перебили",channel:"lots",at:at(15)}],terms:[],docs:[{id:14,cost:1200000,repair:150000,paid:false}],
    homes: [{id: 14, kind: 1, price: null, rent: 54000}],
    market: [{id: 23, kind: 2, nick: 'Мария', owner: 2, price: 2050000}],
    top: people.map(({nick, jobs}) => ({nick, jobs})),
    messages: [
      {id: 1, sender: 2, recipient: null, body: 'Кто продаёт студию?', home: null, at: at(24)},
      {id: 2, sender: 2, recipient: 1, body: 'Вот моя студия', home: 23, at: at(27)},
      {id: 3, sender: 1, recipient: 2, body: 'Торг уместен?', home: null, at: at(30)},
      {id: 4, sender: 2, recipient: 1, body: 'Да, торг уместен', home: null, at: at(31)}
    ],
    lots: [{id: 7, home: 35, kind: 2, seller: 4, price: 2050000, bidder: 2, left: 168,
      bids: [{player: 2, amount: 2050000}, {player: 3, amount: 2000000}]}],
    companies: [
      {id: 9, name: 'Высота', progress: 60, completed: 3, members: [1, 2, 3]},
      {id: 10, name: 'Вектор', progress: 40, completed: 2, members: [4]}
    ],
    company: 9, contribution: 2, buildLeft: 0,
    battle: {
      site:2,left: 8048, prestige: 3, bonus: 10, active: null, locked: false,
      districts: [
        district(1, 'Высота', 1240, 1180, [8, 2, 1, 0]),
        district(2, 'Вектор', 980, 840, [3, 1, 2, 1]),
        district(3, 'Вектор', 760, 640, [1, 3, 0, 2]), ...[4,5,6,7].map(i=>({...district(i,null,0,0,[0,0,0,0]),ownerId:null,leaders:[]}))
      ],
      rewards: [{id: 15, district: 1, name: 'Высота', amount: 120000}]
    }
  };
  if(['agency','exchange','shift','rentdeal','hires','applicants','employees','adverts','branch'].includes(view)){
    const end=new Date(Date.now()+1240000).toISOString();
    state.city51={xp:160,agencies:[{boss:1,title:'Высота',zones:[2,1],sales:2050000,spend:4321500},{boss:2,title:'Квартал',zones:[1],ad:true}],
    jobs:[{id:1,boss:1,worker:3,wage:60000,role51:1,phase:'active',progress:2,ends:end,salary:0,fee:0,bonus:0},
    {id:2,boss:2,wage:60000,role51:1,phase:'open'},{id:3,boss:2,wage:45000,role51:2,phase:'open'},
    {id:4,boss:2,wage:60000,role51:1,worker:1,phase:'active',progress:2,ends:end,salary:0,fee:61500,bonus:0},
    {id:5,boss:1,wage:60000,role51:1,phase:'open'}],
    requests:[{kind:'job',ad:5,player:4,note:'Провела 31 показ. Готова к смене.'},{kind:'lease',ad:8,player:3,note:'Хочу снять на полчаса.'}],
    leases:[{id:7,asset:14,kind:1,landlord:1,tenant:2,rate51:5000,paid:50000,deposit:15000,owed:0,phase:'active',ends:end},{id:8,asset:15,kind:2,landlord:1,rate51:6000,phase:'open'}]};
  }
  if(view==='contract'){state.left=12;state.assignment={kind:2,a:42,b:100,due:at(55),answer:null}}
  window.fetch = async () => ({ok: true, status: 200, json: async () => JSON.parse(JSON.stringify(state))});
  localStorage.removeItem(storage);
  if (!['intro','login'].includes(view)) {
    localStorage.setItem(storage, JSON.stringify({expires_at: 4102444800}));
  }
  window.addEventListener('load', async () => {
    const click = async id => {
      const button = document.querySelector('#net [data-do="' + id + '"]');
      if (!button) throw Error('Missing preview control: ' + id);
      button.click();
      await new Promise(resolve => setTimeout(resolve, 35));
    };
    if (view === 'intro') return;
    await click('connect');
    if (['login','desk'].includes(view)) return;
    if (view === 'top' && !document.querySelector('#net [data-do="top"]')) await click('profile');
    if (['missions', 'rewards'].includes(view)) await click('battle');
    if(['thread','tradeform'].includes(view)){await click('chat');await click('room-u2');if(view==='tradeform')await click('quote-23');return}
    if(['agency','exchange','shift','rentdeal','hires','applicants','employees','adverts','branch'].includes(view)){
    const end=new Date(Date.now()+1240000).toISOString();
    state.city51={xp:160,agencies:[{boss:1,title:'Высота',zones:[2,1],sales:2050000,spend:4321500},{boss:2,title:'Квартал',zones:[1],ad:true}],
    jobs:[{id:1,boss:1,worker:3,wage:60000,role51:1,phase:'active',progress:2,ends:end,salary:0,fee:0,bonus:0},
    {id:2,boss:2,wage:60000,role51:1,phase:'open'},{id:3,boss:2,wage:45000,role51:2,phase:'open'},
    {id:4,boss:2,wage:60000,role51:1,worker:1,phase:'active',progress:2,ends:end,salary:0,fee:61500,bonus:0},
    {id:5,boss:1,wage:60000,role51:1,phase:'open'}],
    requests:[{kind:'job',ad:5,player:4,note:'Провела 31 показ. Готова к смене.'},{kind:'lease',ad:8,player:3,note:'Хочу снять на полчаса.'}],
    leases:[{id:7,asset:14,kind:1,landlord:1,tenant:2,rate51:5000,paid:50000,deposit:15000,owed:0,phase:'active',ends:end},{id:8,asset:15,kind:2,landlord:1,rate51:6000,phase:'open'}]};
  }
  if(view==='contract'){await click('work');return}
    if(view==='guest'){if(document.querySelector('#net [data-do="office"]'))throw Error('staff leak');return}
    if(view==='loan'){await click('market');await click('newbuild');await click('building5-1');await click('flat-1');await click('plan5-1');return}
    if(view==='site'){await click('business');await click('developer');await click('site-2');return}
    if(view==='reviewcase'){await click('office');await click('reports');await click('reviewcase-12');return}
    if(['agency','employees','hires','adverts','branch'].includes(view)){await click('business');await click('agency');if(view!=='agency')await click(view==='hires'?'employees':view);if(view==='hires')await click('shift-5');return}
    if(view==='exchange'||view==='shift'){await click('work');await click(view==='shift'?'shift-4':'exchange');return}
    if(view==='applicants'||view==='rentdeal'){await click('rental');await click('tenants');await click(view==='applicants'?'rentdeal-8':'rentdeal-7');return}
    if(view==='swipe'){state.bank52.cards.push({kind:2,num:'710000003234'},{kind:3,num:'710000000034'});await click('bank');let deck=document.querySelector('.deck53');deck.scrollLeft=deck.scrollWidth;return}
    if(view==='premier'){await click('bank');await click('cards52');let box=document.querySelector('#net .body49');box.scrollTop=box.scrollHeight;return}
    if(view.endsWith('52')){await click('bank');await click(view);return}
    await click(view);
  });
})();

