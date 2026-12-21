using System;
using System.Collections.Generic;
using System.Linq;
namespace Perekupshchik {
[Serializable] public class Expansion {
 public static long Round(double n){return (long)Math.Floor(n+.5);}
 public static long[] RepairQuote(string type,int tier,int kit,long defects){
  if(tier<0||tier>2||kit<0||kit>2||defects<0)throw new ArgumentException();
  int unit=type=="flat"?7000:type=="studio"?3500:1500;
  int rent=type=="flat"?60:type=="studio"?40:22;
  return new[]{Round(unit*new[]{.4,1,1.8}[tier])+kit*800+defects,Round(unit*2*new[]{.46,1,1.52}[tier])+kit*950,Round(rent*new[]{.45,1,2.1}[tier])+kit*14};
 }
 [Serializable] public class Project {public int type;public long cost,value,rent,end;}
 public List<Project> projects=new List<Project>();
 public bool Build(EstateEconomy e,int type,double multiplier,long now){
  if(type<0||type>2||multiplier<=0||projects.Count>=3)return false;
  long cost=Round(new[]{35000,90000,250000}[type]*multiplier);
  if(!e.Spend(cost))return false;
  projects.Add(new Project{type=type,cost=cost,value=Round(new[]{44000,116000,325000}[type]*multiplier),rent=new[]{420,980,2400}[type],end=now+new[]{480000,900000,1500000}[type]});return true;
 }
 public bool Collect(EstateEconomy e,int index,long now){
  if(index<0||index>=projects.Count||now<projects[index].end)return false;
  var p=projects[index];e.properties.Add(new EstateProperty{name=new[]{"Таунхаус","Жилой дом","Бизнес-центр"}[p.type],purchasePrice=p.cost,value=p.value,rentRate=p.rent});projects.RemoveAt(index);return true;
 }
 public bool opened;public int office=1,branches;
 public static readonly string[] Staff={"Алина Ким","Марк Левин","София Орлова","Илья Фомин","Дарья Волкова","Антон Рой","Нина Бельская","Олег Мирный","Ева Морозова","Тимур Ли"};
 static readonly int[] Skill={8,9,10,7,11,12,7,12,13,14},HireCost={1500,1800,2200,1300,2600,3000,1300,3000,3400,3900},Wage={16,18,20,15,22,25,15,25,26,28};
 public int[] ranks=new int[10];
 public long last,held,partial,till,workMs;
 public long Rate(){long net=0;for(int i=0;i<10;i++)if(ranks[i]>0)net+=14+(Skill[i]+(ranks[i]-1)*3)*4+10*(office-1)-Wage[i]-(ranks[i]-1)*4;return Round(net*(1+.2*branches));}
 public void Settle(long now){long elapsed=opened&&ranks.Any(x=>x>0)?Math.Max(0,Math.Min(3600000-held,now-last)):0;long rate=Rate();long first=60000-workMs;if(elapsed>=first){till+=partial+rate*first+(elapsed-first)/60000*rate*60000;workMs=(elapsed-first)%60000;partial=workMs*rate;}else{workMs+=elapsed;partial+=elapsed*rate;}held+=elapsed;last=now;}
 public bool Open(EstateEconomy e,long now){if(opened||!e.Spend(5000))return false;last=now;opened=true;return true;}
 public bool Hire(EstateEconomy e,int i,long now){if(!opened||i<0||i>=10||ranks[i]>0||ranks.Count(x=>x>0)>=new[]{5,7,10}[office-1]||!e.Spend(HireCost[i]))return false;Settle(now);ranks[i]=1;return true;}
 public bool Train(EstateEconomy e,int i,long now){if(i<0||i>=10||ranks[i]<1||ranks[i]>=5||!e.Spend(ranks[i]*900))return false;Settle(now);ranks[i]++;return true;}
 public bool Upgrade(EstateEconomy e,long now){if(!opened||office>=3||!e.Spend(office==1?10000:25000))return false;Settle(now);office++;return true;}
 public bool Branch(EstateEconomy e,long now){if(!opened||branches>=3||!e.Spend(20000*(branches+1)))return false;Settle(now);branches++;return true;}
 public long CollectBusiness(EstateEconomy e,long now){Settle(now);long amount=till/60000;if(amount<=0)return 0;till-=amount*60000;held=workMs;e.bank+=amount;return amount;}
 public string day;public long[] stats=new long[3];public bool[] claimed=new bool[3];
 public void ResetDay(string date){if(day==date)return;day=date;stats=new long[3];claimed=new bool[3];}
 public bool Claim(EstateEconomy e,int i,string date){ResetDay(date);if(i<0||i>=3||claimed[i]||stats[i]<new[]{2,3000,1}[i])return false;claimed[i]=true;e.bank+=new[]{90,180,100}[i];return true;}
}
}
