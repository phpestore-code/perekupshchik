using System;
using UnityEngine;
using UnityEngine.UIElements;
namespace Perekupshchik {
 public sealed class EstateOfflineWork {
  const string Key="estate.unity.offline.work.v1";
  [Serializable] sealed class State {
   public EstateEnergy energy=new EstateEnergy();
   public int[] xp=new int[5];
   public long earnings;
   public EstateLifestyle lifestyle=new EstateLifestyle();
   public int jobs;
   public Job job;
  }
  [Serializable] sealed class Job {
   public int profession,tier,stage,mistakes,pay;
   public long ends;
   public EstateJobBoard board;
  }
  State state; VisualElement root,body; Label timer;
  readonly System.Random random=new System.Random();
  static long Now()=>DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
  public void Render(VisualElement parent){
   root=parent;
   try{state=JsonUtility.FromJson<State>(PlayerPrefs.GetString(Key,""));}catch(Exception){}
   if(state==null||state.energy==null||state.xp==null||state.xp.Length!=5)state=new State();
   if(state.lifestyle==null)state.lifestyle=new EstateLifestyle();
   body=new VisualElement();root.Add(body);Draw();
   body.schedule.Execute(Tick).Every(250);
  }
  void Save(){PlayerPrefs.SetString(Key,JsonUtility.ToJson(state));PlayerPrefs.Save();}
  void Tick(){
   bool resting=state.energy.resting;state.energy.Update(Now(),state.lifestyle.Comfort);
   if(state.job!=null&&state.job.stage>=4&&Now()>=state.job.ends){
    var j=state.job;state.earnings+=EstateOfflineJobs.Reward(j.pay,j.mistakes)*100L;
    state.xp[j.profession]+=EstateOfflineJobs.Experience(j.tier,j.mistakes);state.jobs++;state.job=null;Save();Draw();return;
   }
   if(resting&&!state.energy.resting){Save();Draw();}
   if(timer!=null)timer.text=state.job==null?"Энергия: "+state.energy.DisplayEnergy+"/100":"Осталось: "+Math.Max(0,(state.job.ends-Now()+999)/1000)+" сек.";
  }
  void Draw(){
   body.Clear();timer=new Label();body.Add(timer);
   body.Add(new Label("Заработано: "+state.earnings+" ₽ • заказов: "+state.jobs));
   if(state.job==null){
    body.Add(new Button(()=>{if(state.energy.resting)state.energy.StopRest(Now(),state.lifestyle.Comfort);else state.energy.StartRest(Now(),state.lifestyle.Comfort,false);Save();Draw();}){text=state.energy.resting?"Закончить отдых":"Отдохнуть"});
    body.Add(new Label("Комфорт: "+state.lifestyle.Comfort+" • баланс: "+state.earnings+" ₽"));
    body.Add(new Button(()=>{body.Clear();state.lifestyle.Render(body,()=>state.earnings,delta=>{state.energy.Update(Now(),state.lifestyle.Comfort);state.earnings+=delta;Save();},()=>{Save();Draw();});}){text="Магазин и инвентарь"});
    body.Add(new Button(()=>{body.Clear();body.Add(new Button(Draw){text="Назад"});EstateRepair.Render(body);}){text="Ремонт — расчёт сметы"});
    for(int p=0;p<5;p++){
     int profession=p;body.Add(new Label(EstateOfflineJobs.Names[p]+" • XP "+state.xp[p]));
     for(int t=0;t<3;t++){
      int tier=t;body.Add(new Button(()=>Start(profession,tier)){text=EstateOfflineJobs.Orders[p,t]+" • "+EstateOfflineJobs.Cost(t)+" энергии • "+EstateOfflineJobs.BasePay(p,t,state.xp[p],state.lifestyle.CarBoost)*100+" ₽"});
     }
    }
   }else{
    var j=state.job;body.Add(new Label(EstateOfflineJobs.Orders[j.profession,j.tier]+" • этап "+Math.Min(4,j.stage+1)+"/4 • ошибок "+j.mistakes));
    if(j.stage>=4)body.Add(new Label("Готово! Ожидание окончания смены."));
    else DrawBoard(j.board);
    body.Add(new Button(()=>{state.job=null;Save();Draw();}){text="Отказаться от заказа"});
   }
   if(timer!=null)timer.text=state.job==null?"Энергия: "+state.energy.DisplayEnergy+"/100":"Осталось: "+Math.Max(0,(state.job.ends-Now()+999)/1000)+" сек.";
  }
  void Start(int p,int t){
   if(state.job!=null||!state.energy.TrySpend(EstateOfflineJobs.Cost(t),Now(),state.lifestyle.Comfort))return;
   state.job=new Job{profession=p,tier=t,pay=EstateOfflineJobs.BasePay(p,t,state.xp[p]),ends=Now()+1000L*EstateOfflineJobs.Duration(t),board=EstateJobBoard.Create(p,t,0,random)};
   Save();Draw();
  }
  void Play(int i){
   var j=state.job;if(j==null||j.stage>=4)return;
   var result=j.board.Play(i);
   if(result==EstateJobBoard.Move.Mistake)j.mistakes++;
   if(result==EstateJobBoard.Move.Complete){j.stage++;j.board=j.stage<4?EstateJobBoard.Create(j.profession,j.tier,j.stage,random):null;}
   Save();Draw();
  }
  void Grid(int count,int columns,Func<int,string> label,int offset=0){
   VisualElement row=null;
   for(int i=0;i<count;i++){
    if(i%columns==0){row=new VisualElement();row.style.flexDirection=FlexDirection.Row;body.Add(row);}
    int index=i+offset;var b=new Button(()=>Play(index)){text=label(i)};b.style.flexGrow=1;b.style.minHeight=44;row.Add(b);
   }
  }
  void DrawBoard(EstateJobBoard b){
   switch(b.profession){
    case 0: Grid(b.n*b.n,b.n,i=>i==b.pos?(b.got?"Курьер+":"Курьер"):i==b.parcel&&!b.got?"Груз":i==b.n-1?"Дом":b.trees.Contains(i)?"Сквер":"·");break;
    case 1: body.Add(new Label("План: "+string.Join(" ",b.plan)+" • уложено: "+string.Join(" ",b.laid)));Grid(b.bricks.Count,3,i=>b.bricks[i].ToString());break;
    case 2: body.Add(new Label("Выбрано: "+b.pick+" кг"));Grid(b.slots.Count,b.n,i=>b.slots[i]>0?b.slots[i]+" кг":i<b.n?"Верх":"Низ");Grid(b.boxes.Count,b.n,i=>b.boxes[i]+" кг",2*b.n);break;
    case 3: body.Add(new Label("Свободные полосы: "+string.Join(" → ",b.road.GetRange(0,Math.Min(3,b.road.Count)))));Grid(3,3,i=>i==b.lane?"Такси":(i+1).ToString());break;
    case 4: Grid(b.angles.Count,b.angles.Count,i=>b.angles[i]==0?"━":"┃");break;
   }
  }
 }
}
