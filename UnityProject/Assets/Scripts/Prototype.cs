using UnityEngine;
namespace Perekupshchik {
public class Prototype : MonoBehaviour {
 const string SaveKey="estate_unity_test_v1";
 EstateEconomy game;
 Vector2 scroll;
 int page;
 int selected;
 System.Random rng=new System.Random();
 string status="";
 [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
 static void Boot() {
  if(Object.FindObjectOfType<Prototype>()==null) new GameObject("Estate prototype").AddComponent<Prototype>();
 }
 void Awake(){
  game=new EstateEconomy();
  if(PlayerPrefs.HasKey(SaveKey)){
   try { var loaded=JsonUtility.FromJson<EstateEconomy>(PlayerPrefs.GetString(SaveKey)); if(loaded!=null && loaded.properties!=null) game=loaded; }
   catch(System.Exception){status="Не удалось загрузить тестовое сохранение";}
  }
 }
 void Update(){if(game==null)return;if(game.work==null)game.work=new WorkState();if(game.empire==null)game.empire=new Empire();if(game.expansion==null)game.expansion=new Expansion();game.expansion.ResetDay(System.DateTime.Now.ToString("yyyy-MM-dd"));long before=game.bank;long now=System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();game.work.Tick(now,game.empire.Comfort());if(game.work.Complete(game,now)){game.expansion.stats[0]++;game.expansion.stats[1]+=game.bank-before;game.board=null;status="Заказ выполнен";Save();}}
 void Save(){PlayerPrefs.SetString(SaveKey,JsonUtility.ToJson(game));PlayerPrefs.Save();}
 void OnApplicationPause(bool paused){if(paused)Save();}
 string Money(long n)=> (n*100m).ToString("N0")+" ₽";
 void DrawWork(){
  var w=game.work;long now=System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
  GUILayout.Label("Энергия: "+(int)w.energy+" / 100");
  scroll=GUILayout.BeginScrollView(scroll);
  if(!w.active){
   if(GUILayout.Button(w.resting?"Закончить отдых":"Отдохнуть")){if(w.resting)w.resting=false;else w.Rest(now);Save();}
   for(int i=0;i<5;i++)if(GUILayout.Button(WorkState.Names[i]+" · Ур. "+EstateEconomy.Level(w.xp[i])))selected=i;
   GUILayout.Label(WorkState.Names[selected]);
   for(int t=0;t<3;t++)if(GUILayout.Button(WorkState.Orders[selected,t]+" · "+(10*(t+1))+" сек.")){
    if(w.Accept(selected,t,now,game.empire.CarBonus(selected))){game.board=JobBoard.Create(w,rng);Save();}else status="Недостаточно энергии или идёт отдых";
   }
  }else{
   GUILayout.Label("Этап "+Mathf.Min(4,w.stage+1)+"/4 · Ошибок: "+w.mistakes);
   GUILayout.Label("Осталось секунд: "+System.Math.Max(0,(w.endsAt-now+999)/1000));
   if(w.stage>=4)GUILayout.Label("Ожидание окончания смены");
   else{
    if(game.board==null){game.board=JobBoard.Create(w,rng);Save();}
    var b=game.board;int count=0,cols=3;string[] labels=null;
    switch(w.profession){
     case 0: count=b.n*b.n;cols=b.n;labels=new string[count];for(int i=0;i<count;i++)labels[i]=i==b.pos?"Вы":i==b.parcel&&!b.got?"Груз":i==b.n-1?"Дом":b.trees.Contains(i)?"Парк":"·";break;
     case 1: GUILayout.Label("Чертёж: "+string.Join(" ",b.plan)+" · уложено "+b.laid.Count);labels=b.bricks.ConvertAll(x=>x.ToString()).ToArray();break;
     case 2: cols=b.n;GUILayout.Label("Выбран груз: "+b.pick);labels=b.slots.ConvertAll(x=>x==0?"—":x.ToString()).ToArray();var all=new System.Collections.Generic.List<string>(labels);all.AddRange(b.boxes.ConvertAll(x=>x+" кг"));labels=all.ToArray();break;
     case 3: GUILayout.Label("Свободная полоса: "+(b.road[0]+1));labels=new[]{"1","2","3"};break;
     case 4: cols=b.angles.Count;labels=b.angles.ConvertAll(x=>x==0?"—":"|").ToArray();break;
    }
    if(labels!=null){int clicked=-1;for(int i=0;i<labels.Length;i+=cols){GUILayout.BeginHorizontal();for(int k=i;k<System.Math.Min(i+cols,labels.Length);k++)if(GUILayout.Button(labels[k],GUILayout.Height(36)))clicked=k;GUILayout.EndHorizontal();}
    if(clicked>=0){int result=b.Play(w,clicked);if(result==1)game.board=w.stage<4?JobBoard.Create(w,rng):null;if(result<0)status="Ошибка";Save();}}
   }
   if(GUILayout.Button("Отказаться от заказа")){w.Cancel();game.board=null;Save();}
  }
  GUILayout.EndScrollView();
 }
 void DrawExpansion(){
  var x=game.expansion;long now=System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
  scroll=GUILayout.BeginScrollView(scroll);
  if(page==2){
   if(!x.opened){if(GUILayout.Button("Открыть компанию · "+Money(5000))){x.Open(game,now);Save();}}
   else{
    GUILayout.Label("Офис "+x.office+" · филиалы "+x.branches+" · "+Money(x.Rate())+"/мин");
    if(GUILayout.Button("Получить прибыль")){long amount=x.CollectBusiness(game,now);x.stats[1]+=amount;status=Money(amount);Save();}
    if(GUILayout.Button("Улучшить офис")){x.Upgrade(game,now);Save();}
    if(GUILayout.Button("Открыть филиал")){x.Branch(game,now);Save();}
    for(int i=0;i<Expansion.Staff.Length;i++){if(GUILayout.Button(Expansion.Staff[i]+(x.ranks[i]==0?" · нанять":" · обучить (ур. "+x.ranks[i]+")"))){if(x.ranks[i]==0)x.Hire(game,i,now);else x.Train(game,i,now);Save();}}
   }
  }else if(page==3){
   for(int i=0;i<3;i++)if(GUILayout.Button(new[]{"Таунхаус","Жилой дом","Бизнес-центр"}[i]+" · "+Money(new[]{35000,90000,250000}[i]))){x.Build(game,i,1,now);Save();}
   for(int i=0;i<x.projects.Count;i++){GUILayout.Label("Проект · "+System.Math.Max(0,(x.projects[i].end-now)/1000)+" сек.");if(GUILayout.Button("Завершить строительство")&&x.Collect(game,i,now)){Save();break;}}
  }else{
   for(int i=0;i<3;i++){GUILayout.Label(new[]{"Рабочая смена","Деньги любят счёт","Доход от аренды"}[i]+" · "+x.stats[i]+"/"+new[]{2,3000,1}[i]);if(!x.claimed[i]&&GUILayout.Button("Получить награду")){x.Claim(game,i,System.DateTime.Now.ToString("yyyy-MM-dd"));Save();}}
  }
  GUILayout.EndScrollView();
 }
 void DrawEmpire(){
  var e=game.empire;long now=System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
  scroll=GUILayout.BeginScrollView(scroll);
  if(page==5){
   for(int i=0;i<4;i++)if(GUILayout.Button(Empire.MegaNames[i]+" · "+Money(Empire.MegaCost[i]))){status=e.StartMega(game,i,now)?"Проект начат":"Недоступно";Save();}
   for(int i=0;i<e.mega.Count;i++){GUILayout.Label(Empire.MegaNames[e.mega[i].type]+" · "+System.Math.Max(0,(e.mega[i].end-now)/1000)+" сек.");if(GUILayout.Button("Завершить")&&e.CollectMega(game,i,now)){Save();break;}}
  }else if(page==6||page==7){
   bool luxury=page==6;var names=luxury?Empire.LuxuryNames:Empire.LandNames;var costs=luxury?Empire.LuxuryCost:Empire.LandCost;var owned=luxury?e.luxury:e.lands;
   for(int i=0;i<4;i++){GUILayout.Label(names[i]+" · "+Money(costs[i]));if(owned[i])GUILayout.Label("Приобретено");else if(GUILayout.Button("Купить")){status=(luxury?e.BuyLuxury(game,i):e.BuyLand(game,i))?"Куплено":"Недостаточно денег";Save();}}
  }else if(page==8){
   GUILayout.Label("Накопления: "+Money(game.savings));
   if(GUILayout.Button("В накопления · "+Money(1000))){e.Transfer(game,true);Save();}
   if(GUILayout.Button("На счёт · "+Money(1000))){e.Transfer(game,false);Save();}
   foreach(long amount in new long[]{10000,50000,100000})if(GUILayout.Button("Облигации · "+Money(amount))){e.BuyBond(game,amount,now);Save();}
   for(int i=0;i<e.bonds.Count;i++){GUILayout.Label(Money(e.bonds[i].amount)+" · "+System.Math.Max(0,(e.bonds[i].end-now)/1000)+" сек.");if(GUILayout.Button("Погасить")){long profit=e.CollectBond(game,i,now);if(profit>0){game.expansion.stats[1]+=profit;Save();break;}}}
  }else{
   GUILayout.Label("Комфорт: "+e.Comfort());
   for(int i=0;i<9;i++){GUILayout.Label(Empire.Goods[i]+" · "+Money(Empire.GoodsCost[i]));if(!e.owned[i]){if(GUILayout.Button("Купить")){e.BuyGood(game,i);Save();}}else{if(GUILayout.Button(e.equipped[i]?"Снять":"Использовать")){e.Equip(i,!e.equipped[i]);Save();}if(i<3&&GUILayout.Button("Продать автомобиль")){e.SellCar(game,i);Save();}}}
  }
  GUILayout.EndScrollView();
 }
 void OnGUI(){
  float scale=Mathf.Min(Screen.width/400f,Screen.height/650f);
  GUI.matrix=Matrix4x4.TRS(new Vector3((Screen.width-400*scale)/2,(Screen.height-650*scale)/2,0),Quaternion.identity,new Vector3(scale,scale,1));
  GUILayout.BeginArea(new Rect(12,12,376,626),GUI.skin.box);
  GUILayout.Label("Перекупщик недвижимости 4.11 — Unity");
  GUILayout.Label("Банк: "+Money(game.bank));
  GUILayout.Label("Капитал: "+Money(game.Total));
  GUILayout.Label("Объекты: "+game.properties.Count);
  int next=GUILayout.Toolbar(page<5?page:-1,new[]{"Объекты","Работа","Бизнес","Стройка","Задания"});if(next>=0&&next!=page){page=next;scroll=Vector2.zero;}
  int extra=GUILayout.Toolbar(page>=5?page-5:-1,new[]{"Мегастройки","Элита","Город","Банк","Магазин"});if(extra>=0&&extra+5!=page){page=extra+5;scroll=Vector2.zero;}
  if(page!=0){if(page==1)DrawWork();else if(page>=5)DrawEmpire();else DrawExpansion();GUILayout.Label(status);GUILayout.EndArea();return;}
  GUILayout.Space(10);
  GUILayout.Label("Тестовый рынок");
  if(GUILayout.Button("Купить объект за "+Money(800),GUILayout.Height(45))){
   status=game.BuyCash(new EstateProperty{name="Тестовая квартира",purchasePrice=800,value=1000})?"Объект куплен":"Недостаточно денег";Save();
  }
  if(GUILayout.Button("Ипотека: взнос 20 000 ₽",GUILayout.Height(40))){
   status=game.BuyMortgage(new EstateProperty{name="Тестовая квартира",purchasePrice=800,value=1000},10000)?"Ипотека оформлена":"Недостаточно денег или лимита";Save();
  }
  GUILayout.Label("Долг: "+Money(game.Debt));
  scroll=GUILayout.BeginScrollView(scroll);
  for(int i=0;i<game.properties.Count;i++){
   var p=game.properties[i];
   GUILayout.Label(p.name+" · "+Money(p.value));
   long now=System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
   if(!p.rented && GUILayout.Button("Сдать в аренду (тестовая ставка)")){
    game.StartRent(p,now,(p.rentRate>0?p.rentRate:360)+(!p.rented&&p.rentRate==0?p.rentBonus:0));Save();
   }
   if(p.rented && GUILayout.Button("Получить аренду")){
    long amount=game.CollectRent(p,now);if(amount>0){game.expansion.stats[2]++;game.expansion.stats[1]+=amount;}status="Получено: "+Money(amount);Save();
   }
   if(p.mortgageBalance>0){
    GUILayout.Label("Остаток ипотеки: "+Money(p.mortgageBalance));
    if(GUILayout.Button("Внести платёж")){status=game.PayMortgage(p,false)?"Платёж внесён":"Недостаточно денег";Save();}
    if(GUILayout.Button("Погасить полностью")){status=game.PayMortgage(p,true)?"Долг погашен":"Недостаточно денег";Save();}
   }
   if(!p.upgraded){for(int t=0;t<3;t++){var q=Expansion.RepairQuote(p.type,t,0,0);if(GUILayout.Button(new[]{"Косметический","Капитальный","Дизайнерский"}[t]+" ремонт · "+Money(q[0]))){if(game.Spend(q[0])){game.CollectRent(p,now);p.upgraded=true;p.repairPaid=q[0];p.value+=q[1];p.rentBonus=q[2];if(p.rented)p.rentRate+=q[2];Save();}else status="Недостаточно денег";break;}}}
   long net=EstateEconomy.SaleNet(p);
   GUILayout.Label("Налог: "+Money(EstateEconomy.SaleTax(p)));
   if(net>=0 && GUILayout.Button("Продать за "+Money(net),GUILayout.Height(40))){
    game.bank+=net;game.properties.RemoveAt(i);Save();status="Объект продан";break;
   }
  }
  GUILayout.EndScrollView();
  GUILayout.Label(status);
  GUILayout.Label("Локальная тестовая версия. Сервер не подключён.");
  GUILayout.EndArea();
 }
}
}
