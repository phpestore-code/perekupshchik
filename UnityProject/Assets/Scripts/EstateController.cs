using System;
using UnityEngine;
using UnityEngine.UIElements;
namespace Perekupshchik {
 [RequireComponent(typeof(EstateMenu),typeof(UIDocument))]
 public sealed class EstateController : MonoBehaviour {
  EstateMenu menu; UIDocument doc; EstateAuth auth; EstateProperty property; EstateBank bank; EstateBusiness business; EstateCareer career; EstateCompetition competition; EstateSocial social;
  bool busy;
  void OnEnable(){menu=GetComponent<EstateMenu>();doc=GetComponent<UIDocument>();menu.Navigate+=Navigate;}
  void OnDisable(){if(menu!=null)menu.Navigate-=Navigate;}
  void Navigate(string route){
   if(busy)return;
   if(route=="login"){LoginScreen();return;}
   if(route=="work"&&(auth==null||auth.Session==null)){var offline=Screen("Офлайн-работа");new EstateOfflineWork().Render(offline);return;}
   if(auth==null||auth.Session==null){LoginScreen();return;}
   if(route=="homes"||route=="rental"){HomesScreen();return;}
   if(route=="market"){MarketScreen();return;}
   if(route=="bank"){BankScreen();return;}
   if(route=="work"){WorkScreen();return;}
   if(route=="business"){ConstructionScreen();return;}
   if(route=="lots"){CompetitionScreen(false);return;}
   if(route=="battle"){CompetitionScreen(true);return;}
   if(route=="chat"||route=="friends"||route=="profile"){SocialScreen(route);return;}
   var root=Screen("Раздел пока не подключён");root.Add(new Label(route));
  }
  VisualElement Screen(string title){
   var root=doc.rootVisualElement;root.Clear();
   var scroll=new ScrollView();root.Add(scroll);
   scroll.Add(new Button(()=>{if(!busy){menu.enabled=false;menu.enabled=true;}}){text="Назад"});
   scroll.Add(new Label(title));return scroll;
  }
  [Serializable] sealed class ConstructionState {public long id,cash;public string halt;public Site[] sites;public Unit[] units;}
  [Serializable] sealed class Site {public long id,developer,cost,revenue;public int zone,floors,stage,available;public string title,ready;public bool listed,delivered;}
  [Serializable] sealed class Unit {public long id,site,price;public int num,kind;public bool mine;}
  [Serializable] sealed class BuildArgs {public long id,price;public int floors,style,yard,layout,plan;public string title;}
  void BuildAction(string op,BuildArgs args,Label status){
   if(busy)return;busy=true;
   StartCoroutine(business.Execute(op,JsonUtility.ToJson(args),raw=>{
    busy=false;ConstructionScreen();
   },error=>{busy=false;status.text=error;}));
  }
  void ConstructionScreen(){
   var root=Screen("Строительство и новостройки");root.Add(new Button(AgencyScreen){text="Агентства недвижимости"});root.Add(new Button(()=>CompetitionScreen(true)){text="Компании и районы"});var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(business.Execute("state","{}",raw=>{
    busy=false;ConstructionState state;
    try{state=JsonUtility.FromJson<ConstructionState>(raw);}catch(Exception){status.text="Ошибка данных";return;}
    if(state==null){status.text="Нет данных";return;}
    if(!string.IsNullOrEmpty(state.halt)){status.text=state.halt;return;}
    status.text="Баланс: "+state.cash+" ₽";
    var title=new TextField("Название ЖК");var zone=new IntegerField("Участок 1–7"){value=1};root.Add(title);root.Add(zone);
    root.Add(new Button(()=>{if(zone.value<1||zone.value>7||title.value.Trim().Length<3||title.value.Trim().Length>28){status.text="Проверьте участок и название";return;}BuildAction("land",new BuildArgs{id=zone.value,title=title.value.Trim()},status);}){text="Купить землю • 8 000 000 ₽"});
    foreach(var site in state.sites??Array.Empty<Site>()){
     root.Add(new Label(site.title+" • этажей "+site.floors+" • свободно "+site.available));
     if(site.delivered)root.Add(new Label("Дом сдан"));else if(!string.IsNullOrEmpty(site.ready))root.Add(new Label("Готовность: "+site.ready));
     if(site.developer==state.id&&state.id>0){
      root.Add(new Label("Затраты: "+site.cost+" ₽ • выручка: "+site.revenue+" ₽"));
      if(site.stage==0){
       var floors=new IntegerField("Этажи 3–8"){value=3};var style=new IntegerField("Стиль 1–3"){value=1};var yard=new IntegerField("Двор 1–3"){value=1};var layout=new IntegerField("Планировка 1–3"){value=1};
       root.Add(floors);root.Add(style);root.Add(yard);root.Add(layout);
       root.Add(new Button(()=>{
        if(floors.value<3||floors.value>8||style.value<1||style.value>3||yard.value<1||yard.value>3||layout.value<1||layout.value>3){status.text="Проверьте проект";return;}
        BuildAction("design",new BuildArgs{id=site.id,floors=floors.value,style=style.value,yard=yard.value,layout=layout.value},status);
       }){text="Утвердить проект"});
      }else if(!site.listed)root.Add(new Button(()=>BuildAction("publish",new BuildArgs{id=site.id},status)){text="Открыть продажи"});
     }else if(site.listed){
      foreach(var unit in state.units??Array.Empty<Unit>()){
       if(unit.site!=site.id||unit.mine)continue;
       root.Add(new Button(()=>BuildAction("unit",new BuildArgs{id=unit.id,price=unit.price,plan=0},status)){text="Квартира №"+unit.num+" • "+unit.price+" ₽"});
      }
     }
    }
   },error=>{busy=false;status.text=error;}));
  }
  [Serializable] sealed class AgencyEnvelope {public long id;public string halt;public CityData city51;}
  [Serializable] sealed class CityData {public Agency[] agencies;public AgencyJob[] jobs;public AgencyRequest[] requests;public Lease[] leases;}
  [Serializable] sealed class Agency {public long boss,spend,sales;public string title,promoted;public int[] zones;public bool ad;}
  [Serializable] sealed class AgencyJob {public long id,boss,worker,wage,bonus,asset;public int role51,progress;public string phase,ends;}
  [Serializable] sealed class AgencyRequest {public string kind,text;public long ad,player;}
  [Serializable] sealed class AgencyArgs {public long id,person,amount,previous;public string text,kind;}
  void AgencyAction(string op,AgencyArgs args,Label status){
   if(busy)return;busy=true;
   StartCoroutine(business.Execute(op,JsonUtility.ToJson(args),raw=>{busy=false;AgencyScreen();},error=>{busy=false;status.text=error;}));
  }
  void AgencyScreen(){
   var root=Screen("Агентства недвижимости");root.Add(new Button(LeaseScreen){text="Аренда между игроками"});var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(business.Execute("state","{}",raw=>{
    busy=false;AgencyEnvelope state;
    try{state=JsonUtility.FromJson<AgencyEnvelope>(raw);}catch(Exception){status.text="Ошибка данных";return;}
    if(state==null||state.city51==null){status.text="Нет данных агентств";return;}
    if(!string.IsNullOrEmpty(state.halt)){status.text=state.halt;return;}
    status.text="Агентства и вакансии";
    Agency own=null;
    foreach(var a in state.city51.agencies??Array.Empty<Agency>()){
     root.Add(new Label(a.title+" • районы "+string.Join(", ",a.zones??Array.Empty<int>())+(a.ad?" • реклама":"")));
     if(a.boss==state.id&&state.id>0)own=a;
    }
    var zone=new IntegerField("Район 1–7"){value=1};root.Add(zone);
    if(own==null){
     var name=new TextField("Название агентства");root.Add(name);
     root.Add(new Button(()=>{if(zone.value<1||zone.value>7||name.value.Trim().Length<3||name.value.Trim().Length>24){status.text="Проверьте название и район";return;}AgencyAction("agency51",new AgencyArgs{id=zone.value,text=name.value.Trim()},status);}){text="Открыть офис • 3 000 000 ₽"});
    }else{
     root.Add(new Label("Расходы: "+own.spend+" ₽ • продажи: "+own.sales));
     root.Add(new Button(()=>{if(zone.value<1||zone.value>7)return;AgencyAction("branch51",new AgencyArgs{id=zone.value},status);}){text="Открыть филиал • 1 200 000 ₽"});
     if(!own.ad)root.Add(new Button(()=>AgencyAction("ads51",new AgencyArgs(),status)){text="Реклама на сутки • 30 000 ₽"});
     var role=new IntegerField("Роль 1–2"){value=1};var wage=new IntegerField("Оплата"){value=10000};root.Add(role);root.Add(wage);
     root.Add(new Button(()=>{if(role.value<1||role.value>2||wage.value<10000||wage.value>500000){status.text="Проверьте условия";return;}AgencyAction("hire51",new AgencyArgs{id=role.value,amount=wage.value},status);}){text="Создать вакансию"});
    }
    foreach(var job in state.city51.jobs??Array.Empty<AgencyJob>()){
     root.Add(new Label("Вакансия №"+job.id+" • "+job.wage+" ₽ • "+job.phase+" • "+job.progress+"/3"));
     if(job.phase=="open"&&job.boss!=state.id){
      var message=new TextField("Сообщение работодателю");root.Add(message);
      root.Add(new Button(()=>{if(message.value.Trim().Length<2||message.value.Trim().Length>120)return;AgencyAction("request51",new AgencyArgs{id=job.id,kind="job",text=message.value.Trim()},status);}){text="Откликнуться"});
     }
     if(job.boss==state.id&&job.phase=="open"){
      foreach(var req in state.city51.requests??Array.Empty<AgencyRequest>())if(req.kind=="job"&&req.ad==job.id)root.Add(new Button(()=>AgencyAction("offer51",new AgencyArgs{id=job.id,kind="job",person=req.player},status)){text="Предложить договор игроку "+req.player});
     }
     if(job.boss==state.id&&job.phase=="active"&&job.role51==1&&job.asset==0){
      var asset=new IntegerField("ID выставленного объекта");root.Add(asset);
      root.Add(new Button(()=>{if(asset.value>0)AgencyAction("assign51",new AgencyArgs{id=job.id,person=asset.value},status);}){text="Поручить продажу"});
     }
     if(job.worker==state.id&&job.phase=="active"&&job.asset>0)root.Add(new Button(()=>AgencyAction("advertise51",new AgencyArgs{id=job.id},status)){text="Рекламировать объект"});
     if(job.boss==state.id&&(job.phase=="active"||job.phase=="done")&&!string.IsNullOrEmpty(job.ends)){
      var bonus=new IntegerField("Премия");root.Add(bonus);
      root.Add(new Button(()=>{if(bonus.value>=1&&bonus.value<=1000000)AgencyAction("bonus51",new AgencyArgs{id=job.id,amount=bonus.value,previous=job.bonus},status);}){text="Выплатить премию"});
     }
     if(job.worker==state.id&&job.phase=="offer")root.Add(new Button(()=>AgencyAction("signjob51",new AgencyArgs{id=job.id},status)){text="Подписать договор"});
     if((job.boss==state.id||job.worker==state.id)&&job.phase!="done"&&(job.phase!="active"||(job.worker==state.id&&job.progress>=3)))root.Add(new Button(()=>AgencyAction("closejob51",new AgencyArgs{id=job.id},status)){text="Закрыть договор"});
    }
   },error=>{busy=false;status.text=error;}));
  }
  [Serializable] sealed class Lease {public long id,landlord,tenant,asset,rate51,deposit,paid,owed;public int minutes;public string phase,ends;}
  void LeaseAction(string op,AgencyArgs args,Label status){
   if(busy)return;busy=true;
   StartCoroutine(business.Execute(op,JsonUtility.ToJson(args),raw=>{busy=false;LeaseScreen();},error=>{busy=false;status.text=error;}));
  }
  void LeaseScreen(){
   var root=Screen("Аренда между игроками");var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(business.Execute("state","{}",raw=>{
    busy=false;AgencyEnvelope state;
    try{state=JsonUtility.FromJson<AgencyEnvelope>(raw);}catch(Exception){status.text="Ошибка данных";return;}
    if(state==null||state.city51==null){status.text="Нет данных";return;}
    if(!string.IsNullOrEmpty(state.halt)){status.text=state.halt;return;}
    status.text="Объявления и договоры";
    var asset=new IntegerField("ID свободного объекта");var rate=new IntegerField("Ставка за минуту"){value=1000};root.Add(asset);root.Add(rate);
    root.Add(new Button(()=>{if(asset.value>0&&rate.value>=1000&&rate.value<=50000)LeaseAction("rentad51",new AgencyArgs{id=asset.value,amount=rate.value},status);else status.text="Проверьте объект и ставку";}){text="Разместить объявление"});
    foreach(var l in state.city51.leases??Array.Empty<Lease>()){
     root.Add(new Label("Объект №"+l.asset+" • "+l.rate51+" ₽/мин • "+l.phase));
     if(l.phase=="open"&&l.landlord!=state.id){
      var msg=new TextField("Сообщение владельцу");root.Add(msg);
      root.Add(new Button(()=>{if(msg.value.Trim().Length>=2&&msg.value.Trim().Length<=120)LeaseAction("request51",new AgencyArgs{id=l.id,kind="lease",text=msg.value.Trim()},status);}){text="Подать заявку"});
     }
     if(l.phase=="open"&&l.landlord==state.id){
      foreach(var req in state.city51.requests??Array.Empty<AgencyRequest>())if(req.kind=="lease"&&req.ad==l.id)root.Add(new Button(()=>LeaseAction("offer51",new AgencyArgs{id=l.id,kind="lease",person=req.player},status)){text="Предложить договор игроку "+req.player});
     }
     if(l.phase=="offer"&&l.tenant==state.id)root.Add(new Button(()=>LeaseAction("signlease51",new AgencyArgs{id=l.id},status)){text="Подписать • "+(4*l.rate51)+" ₽"});
     if(l.phase=="active")root.Add(new Label("Залог: "+l.deposit+" ₽ • оплачено: "+l.paid+" ₽ • долг: "+l.owed+" ₽ • до "+l.ends));
     if(l.phase!="done"&&(l.tenant==state.id||(l.landlord==state.id&&(l.phase!="active"||l.owed>0))))root.Add(new Button(()=>LeaseAction("closelease51",new AgencyArgs{id=l.id},status)){text="Закрыть договор"});
    }
   },error=>{busy=false;status.text=error;}));
  }
  [Serializable] sealed class CompetitionState {public long id,company,contribution;public Team[] companies;public string halt;public Lot[] lots;public Battle battle;}
  [Serializable] sealed class Team {public long id;public string name;public int progress;public long[] members;}
  [Serializable] sealed class Lot {public long id,home,seller,bidder,price;public int kind,left;public LotBid[] bids;}
  [Serializable] sealed class LotBid {public long player,amount;}
  [Serializable] sealed class Battle {public int left,bonus,site;public long prestige;public bool locked;public District[] districts;public Mission active;public Prize[] rewards;}
  [Serializable] sealed class District {public int id;public string owner;public long score,mine;public Leader[] leaders;public int[] boost,counts;public Tower[] skyline;public Victory[] history;}
  [Serializable] sealed class Tower {public string name;public int count;}
  [Serializable] sealed class Victory {public string week,name;}
  [Serializable] sealed class Leader {public long id,score;public string name;}
  [Serializable] sealed class Mission {public int district,task,left;}
  [Serializable] sealed class Prize {public long id,amount;public int district;public string name;}
  void CompetitionAction(Func<Action<string>,Action<string>,System.Collections.IEnumerator> op,Label status,bool battle){
   if(busy)return;busy=true;StartCoroutine(op(raw=>{busy=false;CompetitionScreen(battle);},error=>{busy=false;status.text=error;}));
  }
  void Countdown(VisualElement root,int seconds){
   var label=new Label();root.Add(label);var end=DateTimeOffset.UtcNow.AddSeconds(Math.Max(0,seconds));
   Action tick=()=>label.text="Осталось: "+Math.Max(0,(long)Math.Ceiling((end-DateTimeOffset.UtcNow).TotalSeconds))+" сек.";
   tick();label.schedule.Execute(tick).Every(1000);
  }
  void CompetitionScreen(bool battle){
   var root=Screen(battle?"Районы и соревнования":"Аукцион");var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(competition.Refresh(raw=>{
    busy=false;CompetitionState state;
    try{state=JsonUtility.FromJson<CompetitionState>(raw);}catch(Exception){status.text="Ошибка данных";return;}
    if(state==null){status.text="Нет данных";return;}
    if(!string.IsNullOrEmpty(state.halt)){status.text=state.halt;return;}
    status.text="Обновлено";root.Add(new Button(()=>CompetitionScreen(battle)){text="Обновить"});
    if(!battle){
     var home=new IntegerField("ID своего объекта");var price=new IntegerField("Стартовая цена"){value=100000};root.Add(home);root.Add(price);
     var confirm=new Toggle("Подтверждаю: торги нельзя отменить");root.Add(confirm);
     root.Add(new Button(()=>{if(!confirm.value||home.value<=0||price.value<100000||price.value>20000000){status.text="Проверьте цену, объект и подтверждение";return;}CompetitionAction((ok,fail)=>competition.Auction(home.value,price.value,ok,fail),status,false);}){text="Открыть торги"});
     foreach(var lot in state.lots??Array.Empty<Lot>()){
      root.Add(new Label("Лот №"+lot.id+" • объект "+lot.home+" • "+lot.price+" ₽"));Countdown(root,lot.left);
      foreach(var bid in lot.bids??Array.Empty<LotBid>())root.Add(new Label("Игрок "+bid.player+" • "+bid.amount+" ₽"));
      if(lot.seller!=state.id&&lot.bidder!=state.id){
       long amount=lot.price+(lot.bidder>0?50000:0);
       var agree=new Toggle("Подтверждаю резервирование "+amount+" ₽");root.Add(agree);
       root.Add(new Button(()=>{if(agree.value)CompetitionAction((ok,fail)=>competition.Bid(lot.id,amount,ok,fail),status,false);}){text="Сделать ставку"});
      }
     }
    }else if(state.battle!=null){
     var b=state.battle;root.Add(new Label("Престиж: "+b.prestige+" • бонус аренды "+b.bonus+"%"));Countdown(root,b.left);
     if(b.active!=null){root.Add(new Label("Активное задание • район "+b.active.district));Countdown(root,b.active.left);root.Add(new Button(()=>CompetitionAction(competition.Collect,status,true)){text="Завершить задание"});}
     string[] names={"","Набережная","Центр","Окраина","Спальный район","Элитный квартал","Деловой район","Промзона"};
     string[] tasks={"Показ квартиры","Сдача в аренду","Ремонт квартиры","Продажа жилья"};
     Team own=null;
     foreach(var team in state.companies??Array.Empty<Team>()){
      if(team.id==state.company&&state.company>0)own=team;
      root.Add(new Label(team.name+" • "+team.progress+"% • участников "+(team.members?.Length??0)));
      if(state.company==0)root.Add(new Button(()=>CompetitionAction((ok,fail)=>competition.Join(team.id,ok,fail),status,true)){text="Вступить"});
     }
     if(own==null&&state.company==0){
      var name=new TextField("Название компании");root.Add(name);
      root.Add(new Button(()=>{var n=name.value.Trim();if(n.Length>=3&&n.Length<=24)CompetitionAction((ok,fail)=>competition.Team(n,ok,fail),status,true);else status.text="Название: 3–24 символа";}){text="Создать компанию"});
     }
     if(own!=null){
      root.Add(new Label("Моя доля: "+state.contribution*10+"%"));
      var leave=new Toggle("Подтверждаю выход из компании");root.Add(leave);
      root.Add(new Button(()=>{if(leave.value)CompetitionAction(competition.Leave,status,true);}){text="Выйти"});
     }
     var map=new VisualElement();map.style.height=300;map.style.backgroundColor=new Color(.09f,.18f,.24f);root.Add(map);
     EstateArt.Background(map,"city49");
     int[] px={0,44,51,18,80,22,76,82},py={0,85,44,23,85,59,23,57};
     foreach(var d in b.districts??Array.Empty<District>()){
      if(d.id<1||d.id>7)continue;
      var pin=new Label(names[d.id]+(string.IsNullOrEmpty(d.owner)?"":" ⚑"));pin.style.position=Position.Absolute;pin.style.left=Length.Percent(px[d.id]);pin.style.top=Length.Percent(py[d.id]);pin.style.translate=new Translate(Length.Percent(-50),Length.Percent(-50));map.Add(pin);
     }
     foreach(var d in b.districts??Array.Empty<District>()){
      root.Add(new Label((d.id>=1&&d.id<=7?names[d.id]:"Район "+d.id)+" • "+d.owner+" • команда "+d.score+" • мой вклад "+d.mine));
      foreach(var tower in d.skyline??Array.Empty<Tower>())root.Add(new Label(tower.name+" • домов "+tower.count));
      foreach(var victory in d.history??Array.Empty<Victory>())root.Add(new Label(victory.week+" • "+victory.name));
      if(own!=null&&(b.site==0||b.site==d.id)){
       var pledge=new Toggle("Подтверждаю взнос 50 000 ₽");root.Add(pledge);
       root.Add(new Button(()=>{if(pledge.value)CompetitionAction((ok,fail)=>competition.Build(d.id,ok,fail),status,true);}){text="Вложить в строительство"});
      }
      foreach(var leader in d.leaders??Array.Empty<Leader>())root.Add(new Label(leader.name+" • "+leader.score));
      if(b.active==null&&!b.locked)for(int t=0;t<4;t++){int task=t;root.Add(new Button(()=>CompetitionAction((ok,fail)=>competition.Mission(d.id,task,ok,fail),status,true)){text=tasks[t]});}
     }
     foreach(var prize in b.rewards??Array.Empty<Prize>())root.Add(new Button(()=>CompetitionAction((ok,fail)=>competition.Claim(prize.id,ok,fail),status,true)){text="Забрать "+prize.amount+" ₽ • "+prize.name});
    }
   },error=>{busy=false;status.text=error;}));
  }
  [Serializable] sealed class SocialState {public long id,company,cash;public int avatar,jobs;public bool staff,creator;public string nick,halt;public Person[] people;public ChatMessage[] messages,mail;public ChatRoom[] rooms;}
  [Serializable] sealed class Person {public long id;public int avatar,jobs,homes;public string nick,friend;public bool online;}
  [Serializable] sealed class ChatMessage {public long id,sender,recipient;public string body,channel,at;}
  [Serializable] sealed class ChatRoom {public long id;public string title;}
  void SocialAction(Func<Action<string>,Action<string>,System.Collections.IEnumerator> op,Label status,Action next){
   if(busy)return;busy=true;StartCoroutine(op(raw=>{busy=false;next();},error=>{busy=false;status.text=error;}));
  }
  void SocialScreen(string route,string channel="public",long peer=0){
   var root=Screen(route=="profile"?"Профиль":route=="friends"?"Друзья":"Чат");var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(social.Refresh(raw=>{
    busy=false;SocialState state;
    try{state=JsonUtility.FromJson<SocialState>(raw);}catch(Exception){status.text="Ошибка данных";return;}
    if(state==null){status.text="Нет данных";return;}
    if(!string.IsNullOrEmpty(state.halt)){status.text=state.halt;return;}
    status.text="Обновлено";root.Add(new Button(()=>SocialScreen(route,channel,peer)){text="Обновить"});
    if(route=="profile"){
     EstateArt.Picture(root,"faces49_"+state.avatar,100);
     root.Add(new Label(state.nick+" • ID "+state.id+" • заказов "+state.jobs));
     root.Add(new Label("Баланс: "+state.cash+" ₽"));
     if(state.staff)root.Add(new Button(AdminScreen){text="Администрация"});
     var code=new TextField("Промокод");root.Add(code);
     root.Add(new Button(()=>{if(!string.IsNullOrWhiteSpace(code.value))SocialAction((ok,fail)=>social.Redeem(code.value.Trim(),ok,fail),status,()=>SocialScreen(route));}){text="Активировать промокод"});
     var avatar=new IntegerField("Номер аватара"){value=state.avatar};root.Add(avatar);
     root.Add(new Button(()=>{if(avatar.value>=0)SocialAction((ok,fail)=>social.SetAvatar(avatar.value,ok,fail),status,()=>SocialScreen(route));}){text="Изменить аватар"});
     return;
    }
    if(route=="friends"){
     var search=new TextField("Имя или ID");root.Add(search);var list=new VisualElement();root.Add(list);
     Action draw=()=>{
      list.Clear();foreach(var person in state.people??Array.Empty<Person>()){
       if(person.id==state.id||(!string.IsNullOrEmpty(search.value)&&!(person.nick??"").ToLowerInvariant().Contains(search.value.ToLowerInvariant())&&!person.id.ToString().Contains(search.value)))continue;
       list.Add(new Label(person.nick+" • ID "+person.id+(person.online?" • в сети":"")+" • "+person.friend+" • объектов "+person.homes));
       if(person.friend=="none"||person.friend=="incoming")list.Add(new Button(()=>SocialAction((ok,fail)=>social.Friend(person.id,ok,fail),status,()=>SocialScreen(route))){text=person.friend=="incoming"?"Принять":"Добавить"});
       else list.Add(new Button(()=>SocialAction((ok,fail)=>social.Unfriend(person.id,ok,fail),status,()=>SocialScreen(route))){text="Удалить / отменить заявку"});
       list.Add(new Button(()=>SocialScreen("chat","u"+person.id,person.id)){text="Написать"});
      }
     };search.RegisterValueChangedCallback(e=>draw());draw();return;
    }
    root.Add(new Button(()=>SocialScreen("chat")){text="Общий чат"});
    root.Add(new Button(()=>SocialScreen("friends")){text="Контакты"});
    if(state.company>0)root.Add(new Button(()=>SocialScreen("chat","c"+state.company)){text="Чат компании"});
    foreach(var room in state.rooms??Array.Empty<ChatRoom>())root.Add(new Button(()=>SocialScreen("chat","g"+room.id)){text=room.title});
    var title=new TextField("Название группы");var members=new TextField("ID участников через запятую");root.Add(title);root.Add(members);
    root.Add(new Button(()=>{
     var ids=new System.Collections.Generic.List<long>();
     foreach(var part in members.value.Split(',')){if(!long.TryParse(part.Trim(),out long id)||id<=0||id==state.id){status.text="Проверьте ID";return;}if(!ids.Contains(id))ids.Add(id);}
     if(string.IsNullOrWhiteSpace(title.value)||ids.Count==0)return;
     SocialAction((ok,fail)=>social.Room(ids.ToArray(),title.value.Trim(),ok,fail),status,()=>SocialScreen("chat"));
    }){text="Создать группу"});
    root.Add(new Label("Канал: "+channel));
    var messages=channel=="public"||peer>0?state.messages:state.mail;
    foreach(var m in messages??Array.Empty<ChatMessage>()){
     bool show=peer>0?((m.sender==state.id&&m.recipient==peer)||(m.sender==peer&&m.recipient==state.id)):channel=="public"?m.recipient==0:m.channel==channel;
     if(show){
      root.Add(new Label(m.sender+" • "+m.body));
      if(channel=="public"&&m.sender!=state.id){
       foreach(var reason in new[]{"Спам","Оскорбление","Обман"})root.Add(new Button(()=>SocialAction((ok,fail)=>social.Flag(m.id,reason,ok,fail),status,()=>SocialScreen("chat"))){text="Жалоба: "+reason});
      }
     }
    }
    var body=new TextField("Сообщение"){multiline=true};root.Add(body);
    root.Add(new Button(()=>{
     var msg=body.value.Trim();if(msg.Length==0)return;
     SocialAction((ok,fail)=>channel=="public"||peer>0?social.Send(peer,msg,ok,fail):social.Say(channel,msg,ok,fail),status,()=>SocialScreen("chat",channel,peer));
    }){text="Отправить"});
   },error=>{busy=false;status.text=error;}));
  }
  [Serializable] sealed class AdminEnvelope {public bool staff,creator;public int online;public AdminData admin;public string halt;}
  [Serializable] sealed class AdminData {public Report[] queue;public Appeal[] appeals;public AuditEntry[] audit;public Alert[] alerts;public long id,cash;public int homes;public string nick;public bool blocked;public Penalty[] history;public AdminDeal[] deals;public StatPoint[] series;}
  [Serializable] sealed class Penalty {public string why,at;public bool revoked;public int duration;}
  [Serializable] sealed class AdminDeal {public long id,asset,buyer,cost,owner;public int kind;public string at;public bool restored;}
  [Serializable] sealed class StatPoint {public int y;public string x;}
  void AdminRead(string op,AdminArgs args,Action<AdminEnvelope> draw,Label status){
   if(busy)return;busy=true;
   StartCoroutine(social.Admin(op,JsonUtility.ToJson(args),raw=>{
    busy=false;AdminEnvelope result;
    try{result=JsonUtility.FromJson<AdminEnvelope>(raw);}catch(Exception){status.text="Ошибка данных";return;}
    if(result==null||!result.staff){status.text="Нет доступа";return;}
    draw(result);
   },error=>{busy=false;status.text=error;}));
  }
  void AdminPlayer(long id){
   var root=Screen("Карточка игрока");var status=new Label("Загрузка…");root.Add(status);
   root.Add(new Button(AdminScreen){text="К администрации"});
   AdminRead("lookup",new AdminArgs{id=id},state=>{
    var a=state.admin;if(a==null||a.id!=id){status.text="Игрок не найден";return;}
    status.text=a.nick+" • ID "+a.id+(a.blocked?" • заблокирован":" • доступ открыт");
    foreach(var h in a.history??Array.Empty<Penalty>())root.Add(new Label(h.at+" • "+h.why+" • "+(h.revoked?"Снято":h.duration+" ч")));
    if(!state.creator)return;
    root.Add(new Label("Баланс "+a.cash+" ₽ • объектов "+a.homes));
    foreach(var d in a.deals??Array.Empty<AdminDeal>()){
     root.Add(new Label("Сделка №"+d.id+" • объект "+d.asset+" • "+d.cost+" ₽ • "+d.at));
     if(d.owner==0&&!d.restored){
      var confirm=new Toggle("Подтверждаю проверку и восстановление");root.Add(confirm);
      root.Add(new Button(()=>{if(confirm.value)SocialAction((ok,fail)=>social.Admin("restore",JsonUtility.ToJson(new AdminArgs{id=d.id}),ok,fail),status,()=>AdminPlayer(id));}){text="Восстановить отсутствующий объект"});
     }
    }
   },status);
  }
  void AdminStats(int days){
   var root=Screen("Статистика сервера");var status=new Label("Загрузка…");root.Add(status);
   root.Add(new Button(AdminScreen){text="К администрации"});
   foreach(int period in new[]{1,7,30})root.Add(new Button(()=>AdminStats(period)){text=period+" дн."});
   AdminRead("statistics",new AdminArgs{days=days},state=>{
    if(!state.creator){status.text="Нет доступа";return;}
    status.text="В сети: "+state.online;
    var series=state.admin?.series??Array.Empty<StatPoint>();int max=1;foreach(var point in series)max=Math.Max(max,point.y);
    foreach(var point in series){root.Add(new Label(point.x+" • "+point.y));var bar=new ProgressBar{lowValue=0,highValue=max,value=point.y};root.Add(bar);}
   },status);
  }
  [Serializable] sealed class AuditEntry {public long actor,target;public string at,action;}
  [Serializable] sealed class Alert {public long id,player,amount;public string at;}
  [Serializable] sealed class Report {public long id,message,sender;public string reason,original;}
  [Serializable] sealed class Appeal {public long id,player;public string why,appeal;}
  [Serializable] sealed class AdminArgs {public long id;public string body,code,ticket,start;public string[] permissions;public bool hide,revoke,on,pause,falseAlarm;public int hours,amount,count,days;}
  void AdminAction(string op,AdminArgs args,Label status){
   SocialAction((ok,fail)=>social.Admin(op,JsonUtility.ToJson(args),ok,fail),status,AdminScreen);
  }
  void AdminScreen(){
   if(busy)return;
   var root=Screen("Администрация");var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(social.Admin("panel","{}",raw=>{
    busy=false;AdminEnvelope state;
    try{state=JsonUtility.FromJson<AdminEnvelope>(raw);}catch(Exception){status.text="Ошибка данных";return;}
    if(state==null||!state.staff){status.text="Нет доступа";return;}
    status.text="Жалобы и обращения";
    foreach(var report in state.admin?.queue??Array.Empty<Report>()){
     root.Add(new Label("Жалоба №"+report.id+" • "+report.reason+" • "+report.original));
     var reason=new TextField("Причина решения");var hide=new Toggle("Скрыть сообщение");var hours=new IntegerField("Мут: 0, 1, 6 или 24 часа");var confirm=new Toggle("Подтверждаю решение");root.Add(reason);root.Add(hide);root.Add(hours);root.Add(confirm);
     root.Add(new Button(()=>{if(confirm.value&&!string.IsNullOrWhiteSpace(reason.value)&&(hours.value==0||hours.value==1||hours.value==6||hours.value==24))AdminAction("judge",new AdminArgs{id=report.message,body=reason.value,hide=hide.value,hours=hours.value},status);}){text="Применить решение"});
    }
    foreach(var appeal in state.admin?.appeals??Array.Empty<Appeal>()){
     root.Add(new Label("Обращение "+appeal.player+" • "+appeal.appeal));
     var reply=new TextField("Ответ");var revoke=new Toggle("Снять ограничение");root.Add(reply);if(state.creator)root.Add(revoke);
     root.Add(new Button(()=>{if(!string.IsNullOrWhiteSpace(reply.value))AdminAction("reply",new AdminArgs{id=appeal.id,body=reply.value,revoke=state.creator&&revoke.value},status);}){text="Ответить"});
    }
    var target=new IntegerField("ID игрока");var why=new TextField("Причина");var confirmBlock=new Toggle("Подтверждаю изменение доступа");root.Add(target);root.Add(why);root.Add(confirmBlock);
    root.Add(new Button(()=>{if(target.value>0)AdminPlayer(target.value);}){text="Найти игрока"});
    foreach(bool block in new[]{true,false})root.Add(new Button(()=>{if(confirmBlock.value&&target.value>0&&!string.IsNullOrWhiteSpace(why.value))AdminAction("block",new AdminArgs{id=target.value,on=block,body=why.value},status);}){text=block?"Заблокировать":"Разблокировать"});
    if(!state.creator)return;
    root.Add(new Button(()=>AdminStats(1)){text="Статистика сервера"});
    var scopes=new[]{"review","hide","mute","block"};var toggles=new Toggle[scopes.Length];
    for(int i=0;i<scopes.Length;i++){toggles[i]=new Toggle(scopes[i]);root.Add(toggles[i]);}
    var confirmRights=new Toggle("Подтверждаю замену всех прав");root.Add(confirmRights);
    root.Add(new Button(()=>{if(!confirmRights.value||target.value<=0)return;var rights=new System.Collections.Generic.List<string>();for(int i=0;i<scopes.Length;i++)if(toggles[i].value)rights.Add(scopes[i]);AdminAction("rights",new AdminArgs{id=target.value,permissions=rights.ToArray()},status);}){text="Сохранить права"});
    var gift=new IntegerField("Подарок в рублях");var confirmGift=new Toggle("Подтверждаю выдачу подарка");root.Add(gift);root.Add(confirmGift);
    string ticket=Guid.NewGuid().ToString("N");
    root.Add(new Button(()=>{if(confirmGift.value&&target.value>0&&gift.value>=1&&gift.value<=10000000&&!string.IsNullOrWhiteSpace(why.value))AdminAction("gift",new AdminArgs{id=target.value,amount=gift.value,body=why.value,ticket=ticket},status);}){text="Выдать подарок"});
    var index=new IntegerField("Параметр экономики 0–6");var value=new IntegerField("Новая сумма");var confirmPrice=new Toggle("Подтверждаю изменение для всех игроков");root.Add(index);root.Add(value);root.Add(confirmPrice);
    root.Add(new Button(()=>{int i=index.value,v=value.value;if(!confirmPrice.value||i<0||i>6||v<(i==0?1000:i<4?100000:0)||v>(i==0?500000:i<4?20000000:100000))return;AdminAction("price",new AdminArgs{id=i,amount=v},status);}){text="Изменить экономику"});
    var start=new TextField("Начало ISO 8601 с часовым поясом");var duration=new IntegerField("Минуты"){value=30};var pause=new Toggle("Приостановить игровые таймеры"){value=true};var confirmTech=new Toggle("Подтверждаю изменение техработ");root.Add(start);root.Add(duration);root.Add(pause);root.Add(confirmTech);
    root.Add(new Button(()=>{if(confirmTech.value&&duration.value>=1&&duration.value<=240&&DateTimeOffset.TryParse(start.value,out var time)&&time>DateTimeOffset.UtcNow&&!string.IsNullOrWhiteSpace(why.value))AdminAction("maintenance",new AdminArgs{start=time.ToUniversalTime().ToString("o"),amount=duration.value,pause=pause.value,body=why.value},status);}){text="Запланировать техработы"});
    root.Add(new Button(()=>{if(confirmTech.value)AdminAction("canceltech",new AdminArgs(),status);}){text="Отменить техработы"});
    root.Add(new Label("Античит"));
    foreach(var alert in state.admin?.alerts??Array.Empty<Alert>()){
     root.Add(new Label(alert.player+" • "+alert.amount+" ₽ • "+alert.at));
     foreach(bool falseAlarm in new[]{false,true})root.Add(new Button(()=>AdminAction("checked",new AdminArgs{id=alert.id,falseAlarm=falseAlarm},status)){text=falseAlarm?"Ложная тревога":"Проверено"});
    }
    root.Add(new Label("Журнал действий"));
    foreach(var entry in state.admin?.audit??Array.Empty<AuditEntry>())root.Add(new Label(entry.at+" • "+entry.actor+" • "+entry.action+" • "+entry.target));
    var announcement=new TextField("Системное объявление");var confirmNews=new Toggle("Подтверждаю отправку всем игрокам");root.Add(announcement);root.Add(confirmNews);
    root.Add(new Button(()=>{if(confirmNews.value&&!string.IsNullOrWhiteSpace(announcement.value))AdminAction("announce",new AdminArgs{body=announcement.value},status);}){text="Опубликовать"});
    var code=new TextField("Код");var amount=new IntegerField("Награда");var count=new IntegerField("Активаций");var days=new IntegerField("Дней");var confirmCode=new Toggle("Подтверждаю создание промокода");root.Add(code);root.Add(amount);root.Add(count);root.Add(days);root.Add(confirmCode);
    root.Add(new Button(()=>{if(confirmCode.value&&amount.value>0&&count.value>0&&days.value>0&&!string.IsNullOrWhiteSpace(code.value))AdminAction("promo",new AdminArgs{code=code.value,amount=amount.value,count=count.value,days=days.value},status);}){text="Создать промокод"});
   },error=>{busy=false;status.text=error;}));
  }
  void LoginScreen(){
   var root=Screen("Вход в тестовую версию");
   var endpoint=new TextField("HTTPS тестового сервера");
   var key=new TextField("Публичный ключ тестового сервера");
   var email=new TextField("Почта");
   var password=new TextField("Пароль"){isPasswordField=true};
   var status=new Label("Рабочий сервер запрещён");
   root.Add(endpoint);root.Add(key);root.Add(email);root.Add(password);root.Add(status);
   root.Add(new Button(()=>{
    if(busy)return;
    try{var api=new EstateApi(endpoint.value,key.value);auth=new EstateAuth(api);property=new EstateProperty(api,auth);bank=new EstateBank(api,auth);business=new EstateBusiness(api,auth);career=new EstateCareer(api,auth);competition=new EstateCompetition(api,auth);social=new EstateSocial(api,auth);}
    catch(ArgumentException e){status.text=e.Message;return;}
    busy=true;
    StartCoroutine(auth.Login(email.value,password.value,()=>{
     password.value="";busy=false;HomesScreen();
    },error=>{busy=false;status.text=error;}));
   }){text="Войти"});
  }
  void RunProperty(Func<Action,Action<string>,System.Collections.IEnumerator> operation,Label status,Action refresh){
   if(busy)return;busy=true;status.text="Выполняется…";
   StartCoroutine(operation(()=>{busy=false;refresh();},error=>{busy=false;status.text=error;}));
  }
  [Serializable] sealed class BankRecipient {public long id;public string nick;}
  [Serializable] sealed class BankEnvelope {public BankData bank52;public string halt;public int rating;public BankLoan[] loans;}
  [Serializable] sealed class BankData {public BankRecipient recipient;public BankCard[] cards;public BankRow[] rows;public BankDeposit deposit;public BankAsset[] assets;}
  [Serializable] sealed class BankLoan {public long id,total,paid,fine,auction;public int term,step,overdue;public bool closed;}
  [Serializable] sealed class Repayment {public long id,amount;public int plan;}
  void RepayLoan(BankLoan loan,bool full,Label status){
   if(busy||loan.closed||loan.auction>0||loan.term<=0)return;
   long amount=(full?loan.total:(loan.total*loan.step+loan.term-1)/loan.term)-loan.paid+loan.fine;
   if(amount<=0)return;
   busy=true;
   StartCoroutine(business.Execute("repay",JsonUtility.ToJson(new Repayment{id=loan.id,amount=amount,plan=full?1:0}),raw=>{busy=false;BankDetails();},error=>{busy=false;status.text=error+" • обновите график перед повтором";}));
  }
  [Serializable] sealed class BankAsset {public long asset52,value52;}
  [Serializable] sealed class BankCard {public string num;public int kind;public bool locked;}
  [Serializable] sealed class BankRow {public string body,at;public long delta;}
  [Serializable] sealed class BankDeposit {public string due;public long principal,profit;}
  void BankDetails(int offset=0){
   var root=Screen("Карты, вклады и история");
   var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(bank.History(0,offset,raw=>{
    busy=false;BankEnvelope data;
    try{data=JsonUtility.FromJson<BankEnvelope>(raw);}catch(Exception){status.text="Ошибка ответа";return;}
    if(data?.bank52==null){status.text=data?.halt??"Нет банковских данных";return;}
    status.text="Рейтинг: "+data.rating;
    foreach(var card in data.bank52.cards??Array.Empty<BankCard>()){
     root.Add(new Label(card.num+" • "+(card.locked?"Заблокирована":"Активна")));
     root.Add(new Button(()=>BankMutation((id,ok,fail)=>bank.Block(card.num,!card.locked,id,ok,fail),status)){text=card.locked?"Разблокировать":"Заблокировать"});
     root.Add(new Button(()=>BankMutation((id,ok,fail)=>bank.Renew(card.num,id,ok,fail),status)){text="Перевыпустить карту"});
    }
    var deposit=data.bank52.deposit;
    if(deposit!=null&&!string.IsNullOrEmpty(deposit.due)){
     root.Add(new Label("Вклад: "+deposit.principal+" ₽ • до "+deposit.due));
     root.Add(new Button(()=>BankMutation((id,ok,fail)=>bank.CloseDeposit(deposit.due,id,ok,fail),status)){text="Закрыть вклад (досрочно без процентов)"});
    }else{
     var sum=new TextField("Сумма вклада");var term=new DropdownField("Дней",new System.Collections.Generic.List<string>{"7","14","30"},0);root.Add(sum);root.Add(term);
     root.Add(new Button(()=>{
      if(!long.TryParse(sum.value,out var n)||n<1000||n>1000000000){status.text="Проверьте сумму";return;}
      int days=int.Parse(term.value);BankMutation((id,ok,fail)=>bank.Deposit(n,0,days,id,ok,fail),status);
     }){text="Открыть вклад"});
    }
    root.Add(new Label("Кредитные договоры"));
    foreach(var loan in data.loans??Array.Empty<BankLoan>()){
     root.Add(new Label("Договор №"+loan.id+" • оплачено "+loan.paid+" из "+loan.total+" ₽"));
     if(loan.closed){root.Add(new Label("Погашен"));continue;}
     if(loan.auction>0){root.Add(new Label("Объект на аукционе"));continue;}
     if(loan.term<=0||loan.step<1||loan.step>loan.term)continue;
     long due=(loan.total*loan.step+loan.term-1)/loan.term-loan.paid+loan.fine;
     root.Add(new Label("Платёж "+loan.step+"/"+loan.term+" • просрочка "+loan.overdue+" дн. • штраф "+loan.fine+" ₽"));
     root.Add(new Button(()=>RepayLoan(loan,false,status)){text="Внести платёж "+due+" ₽"});
     root.Add(new Button(()=>RepayLoan(loan,true,status)){text="Погасить полностью "+(loan.total-loan.paid+loan.fine)+" ₽"});
    }
    root.Add(new Label("Кредит под залог"));
    foreach(var asset in data.bank52.assets??Array.Empty<BankAsset>()){
     if(asset.value52<16667)continue;
     long limit=Math.Min(100000000L,asset.value52*6/10);
     root.Add(new Label("Объект №"+asset.asset52+" • лимит "+limit+" ₽"));
     var creditAmount=new TextField("Сумма кредита");
     var plan=new DropdownField("Вид",new System.Collections.Generic.List<string>{"Под залог","Кредитная карта"},0);
     var duration=new DropdownField("Срок, дней",new System.Collections.Generic.List<string>{"10","20","30","45","60"},1);
     root.Add(creditAmount);root.Add(plan);root.Add(duration);
     var quote=new Label();root.Add(quote);
     Action showQuote=()=>{
      int k=plan.index==1?5:4;
      int days=k==5?20:int.Parse(duration.value);
      int bp=k==5?40:data.rating>=700?15:data.rating>=500?21:30;
      duration.SetEnabled(k!=5);
      if(long.TryParse(creditAmount.value,out var n)&&n>=10000&&n<=limit)
       quote.text="К возврату: "+(n+(n*days*bp+9999)/10000)+" ₽ • "+days+" дн.";
      else quote.text="Сумма от 10 000 до "+limit+" ₽";
     };
     creditAmount.RegisterValueChangedCallback(e=>showQuote());plan.RegisterValueChangedCallback(e=>showQuote());duration.RegisterValueChangedCallback(e=>showQuote());showQuote();
     root.Add(new Button(()=>{
      if(!long.TryParse(creditAmount.value,out var n)||n<10000||n>limit){status.text="Проверьте сумму";return;}
      int k=plan.index==1?5:4;int days=k==5?20:int.Parse(duration.value);
      int bp=k==5?40:data.rating>=700?15:data.rating>=500?21:30;
      BankMutation((id,ok,fail)=>bank.Borrow(asset.asset52,n,k,days,bp,id,ok,fail),status);
     }){text="Оформить кредит"});
    }
    root.Add(new Label("История операций"));
    var rows=data.bank52.rows??Array.Empty<BankRow>();
    for(int i=0;i<Math.Min(10,rows.Length);i++)root.Add(new Label(rows[i].body+" • "+rows[i].delta+" ₽"));
    if(offset>0)root.Add(new Button(()=>{if(!busy)BankDetails(Math.Max(0,offset-10));}){text="Предыдущая страница"});
    if(rows.Length>10)root.Add(new Button(()=>{if(!busy)BankDetails(offset+10);}){text="Следующая страница"});
   },error=>{busy=false;status.text=error;}));
  }
  void BankMutation(Func<Guid,Action<string>,Action<string>,System.Collections.IEnumerator> operation,Label status){
   if(busy)return;busy=true;var id=Guid.NewGuid();
   StartCoroutine(operation(id,raw=>{busy=false;BankDetails();},error=>{busy=false;status.text=error+" • проверьте историю перед повтором";}));
  }
  void BankScreen(){
   var root=Screen("Банк");
   var status=new Label("Переводы • тестовый сервер");status.style.whiteSpace=WhiteSpace.Normal;root.Add(status);
   var by=new DropdownField("Поиск",new System.Collections.Generic.List<string>{"id","card"},0);
   var target=new TextField("ID игрока или номер карты");
   var amount=new TextField("Сумма, ₽");
   root.Add(by);root.Add(target);root.Add(amount);
   BankRecipient recipient=null;string foundBy=null,foundTarget=null;
   Guid receipt=Guid.Empty;long pendingAmount=0;
   var send=new Button(){text="Подтвердить перевод"};send.SetEnabled(false);
   Action reset=()=>{recipient=null;receipt=Guid.Empty;send.SetEnabled(false);};
   by.RegisterValueChangedCallback(e=>reset());target.RegisterValueChangedCallback(e=>reset());
   amount.RegisterValueChangedCallback(e=>{if(!busy){receipt=Guid.Empty;}});
   root.Add(new Button(()=>{
    if(busy)return;reset();foundBy=by.value;foundTarget=target.value.Trim();if(string.IsNullOrEmpty(foundTarget))return;
    busy=true;status.text="Поиск…";
    StartCoroutine(bank.Find(foundBy,foundTarget,raw=>{
     busy=false;
     try{recipient=JsonUtility.FromJson<BankEnvelope>(raw)?.bank52?.recipient;}catch(Exception){recipient=null;}
     if(recipient==null||recipient.id<=0||by.value!=foundBy||target.value.Trim()!=foundTarget){reset();status.text="Получатель не подтверждён";return;}
     status.text="Получатель: "+recipient.nick+" (ID "+recipient.id+")";send.SetEnabled(true);
    },error=>{busy=false;status.text=error;}));
   }){text="Найти получателя"});
   send.clicked+=()=>{
    if(busy||recipient==null)return;
    if(!long.TryParse(amount.value,out var value)||value<1||value>1000000000){status.text="Проверьте сумму";return;}
    if(receipt==Guid.Empty){receipt=Guid.NewGuid();pendingAmount=value;}
    if(value!=pendingAmount){status.text="Сумма изменена. Найдите получателя снова";return;}
    busy=true;send.SetEnabled(false);by.SetEnabled(false);target.SetEnabled(false);amount.SetEnabled(false);
    StartCoroutine(bank.Send(foundBy,foundTarget,recipient.id,value,receipt,raw=>{
     busy=false;reset();by.SetEnabled(true);target.SetEnabled(true);amount.SetEnabled(true);status.text="Ответ получен. Проверьте баланс и историю.";
    },error=>{busy=false;send.SetEnabled(true);status.text=error+" • повтор использует тот же номер операции";}));
   };
   root.Add(send);
   root.Add(new Button(()=>{if(!busy)BankDetails();}){text="Карты, вклады и история"});
  }
  void WorkScreen(){
   var root=Screen("Работа и карьера");var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(career.Refresh(()=>{
    busy=false;var state=career.Snapshot;
    status.text="Баланс: "+state.cash+" ₽ • работ: "+state.jobs;
    if(state.career!=null)root.Add(new Label("Успешные контракты: "+state.career.wins+" • бонусы "+state.career.earned+" ₽"));
    root.Add(new Button(()=>RunProperty(career.StartJob,status,WorkScreen)){text="Начать работу"});
    for(int i=1;i<=3;i++){
     int kind=i;root.Add(new Button(()=>RunProperty((ok,fail)=>career.StartContract(kind,ok,fail),status,WorkScreen)){text="Контракт "+kind});
    }
    var task=state.assignment;
    if(task!=null&&!string.IsNullOrEmpty(task.due)){
     root.Add(new Label("Задание "+task.kind+" • данные: "+task.a+", "+task.b));
     var timer=new Label();root.Add(timer);
     if(DateTimeOffset.TryParse(task.due,out var deadline)){
      Action tick=()=>{var seconds=Math.Max(0,(long)Math.Ceiling((deadline-DateTimeOffset.UtcNow).TotalSeconds));timer.text="Осталось: "+TimeSpan.FromSeconds(seconds).ToString(@"hh\:mm\:ss");};
      tick();timer.schedule.Execute(tick).Every(1000);
     }
     var answer=new TextField("Ответ");root.Add(answer);
     root.Add(new Button(()=>{
      if(!int.TryParse(answer.value,out var value)||value<1||value>20000000){status.text="Проверьте ответ";return;}
      RunProperty((ok,fail)=>career.SubmitAnswer(value,task.due,ok,fail),status,WorkScreen);
     }){text="Отправить ответ"});
    }
    root.Add(new Button(()=>RunProperty(career.Finish,status,WorkScreen)){text="Завершить работу и получить оплату"});
   },error=>{busy=false;status.text=error;}));
  }
  void PropertyGallery(string title,Action back){
   var root=Screen(title);root.Add(new Button(back){text="Назад к объектам"});
   root.Add(new Label("Иллюстрации из оригинальной игры • не фотографии конкретного объекта"));
   var picture=new VisualElement();root.Add(picture);
   int selected=0;string[] labels={"Гостиная","Кухня","Ванная","Спальное место","Фасад"};
   Action draw=()=>{picture.Clear();picture.Add(new Label(labels[selected]));EstateArt.Picture(picture,selected==4?"estate46_4":"room46_"+selected,300);};
   var row=new VisualElement();row.style.flexDirection=FlexDirection.Row;row.style.flexWrap=Wrap.Wrap;root.Add(row);
   for(int i=0;i<labels.Length;i++){int index=i;row.Add(new Button(()=>{selected=index;draw();}){text=labels[i]});}
   draw();
  }
  void MarketScreen(){
   var root=Screen("Рынок недвижимости");
   var status=new Label("Предварительные цены; сервер проверяет актуальность");root.Add(status);
   string[] names={"Комната","Студия","Двухкомнатная квартира"};
   long[] prices={1200000,2200000,3900000};
   for(int i=0;i<names.Length;i++){
    int kind=i+1;long expected=prices[i];
    root.Add(new Label(names[i]+" • "+expected.ToString("N0")+" ₽"));
    string title=names[i];root.Add(new Button(()=>PropertyGallery(title,MarketScreen)){text="Галерея"});
    root.Add(new Button(()=>RunProperty((ok,fail)=>property.Buy(kind,expected,ok,fail),status,HomesScreen)){text="Купить"});
   }
  }
  void HomesScreen(){
   var root=Screen("Мои объекты");var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(property.Refresh(()=>{
    busy=false;var state=property.Snapshot;
    status.text=state.nick+" • "+state.cash.ToString("N0")+" ₽";
    root.Add(new Button(()=>RunProperty(property.CollectRent, status, HomesScreen)){text="Получить аренду"});
    foreach(var home in state.homes??Array.Empty<EstateHome>()){
     root.Add(new Label("Объект №"+home.id+" • тип "+home.kind+" • аренда "+home.rent+" ₽"));
     root.Add(new Button(()=>PropertyGallery("Объект №"+home.id,HomesScreen)){text="Галерея"});
     var price=new TextField("Цена продажи, ₽");root.Add(price);
     root.Add(new Button(()=>{
      if(!long.TryParse(price.value,out var amount)||amount<=0||amount>int.MaxValue){status.text="Проверьте цену";return;}
      RunProperty((ok,fail)=>property.List(home.id,amount,ok,fail),status,HomesScreen);
     }){text="Выставить на продажу"});
     root.Add(new Button(()=>RunProperty((ok,fail)=>property.Cancel(home.id,ok,fail),status,HomesScreen)){text="Снять объявление"});
    }
   },error=>{busy=false;status.text=error;}));
  }
 }
}
