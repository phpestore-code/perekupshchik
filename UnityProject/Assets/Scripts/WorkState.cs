using System;
namespace Perekupshchik {
[Serializable] public class WorkState {
 public static readonly string[] Names={"Курьер","Строитель","Грузчик","Таксист","Электрик"};
 public static readonly string[,] Orders={{"Доставка еды","Посылка в жилой район","Срочная доставка документов"},{"Укладка кирпича","Ремонт стены","Строительство перегородки"},{"Разгрузка коробок","Перенос мебели","Большая поставка"},{"Короткая поездка","Поездка через город","Срочный заказ"},{"Проверка проводки","Ремонт выключателя","Подключение освещения"}};
 static readonly int[,] Pay={{96,206,326},{103,218,341},{98,210,330},{100,214,336},{105,222,347}};
 public int[] xp=new int[5];
 public double energy=100;
 public bool resting,active;
 public long lastEnergyAt,endsAt,pay;
 public int profession,tier,stage,mistakes,jobs;
 public void Tick(long now,double comfort=0){
  if(resting && lastEnergyAt>0)energy=EstateEconomy.RestEnergy(energy,(now-lastEnergyAt)/1000d,comfort);
  if(energy>=100)resting=false;
  lastEnergyAt=now;
 }
 public bool Rest(long now){Tick(now);if(active||energy>=100)return false;resting=true;return true;}
 public bool Accept(int id,int difficulty,long now,int carBonus=0){
  Tick(now);
  if(id<0||id>=5||difficulty<0||difficulty>=3||active||resting||energy<5*(difficulty+1))return false;
  profession=id;tier=difficulty;stage=mistakes=0;
  pay=(long)Math.Floor(Pay[id,tier]*(1+Math.Min(20,xp[id]/100)*0.03)*(1+carBonus/100d)+0.5);
  energy-=5*(tier+1);endsAt=now+10000*(tier+1);active=true;return true;
 }
 public bool Complete(EstateEconomy economy,long now){
  if(!active||stage<4||now<endsAt)return false;
  int errors=Math.Max(0,mistakes);
  long reward=Math.Max((long)Math.Floor(pay*(1-errors*0.1)),pay/2);
  economy.bank+=reward;xp[profession]+=Math.Max(5,25-errors*5)*(tier+1);
  jobs++;active=false;return true;
 }
 public void Cancel(){active=false;}
}
}
