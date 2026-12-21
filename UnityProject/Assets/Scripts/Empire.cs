using System;
using System.Collections.Generic;
namespace Perekupshchik {
[Serializable] public class Empire {
 public static readonly string[] MegaNames={"Небоскрёб","Жилой комплекс","Пятизвёздочный отель","Торговый центр"},LuxuryNames={"Пентхаус с террасой","Загородный особняк","Вилла у воды","Курортный комплекс"},LandNames={"Парковый квартал","Деловой квартал","Марина","Исторический центр"},Goods={"Линия S","Север X","Искра GT","Выходной","Деловой стиль","Вечерний выход","Кресло","Рабочий стол","Диван"};
 public static readonly long[] MegaCost={650000,420000,900000,1200000},LuxuryCost={320000,780000,1450000,2800000},LandCost={180000,350000,650000,950000},GoodsCost={6500,32000,98000,550,2400,8800,950,2600,4900};
 static readonly long[] MegaValue={980000,630000,1380000,1820000},MegaRent={1900,1250,2900,3800},LuxuryValue={465000,1120000,2100000,4100000},LuxuryRent={620,1450,2850,5600};
 static readonly int[] MegaMinutes={30,22,40,50},ComfortPoints={8,16,25,4,9,15,10,15,25};
 [Serializable] public class Timed {public int type;public long end,amount;}
 public List<Timed> mega=new List<Timed>(),bonds=new List<Timed>();
 public bool[] lands=new bool[4],luxury=new bool[4],owned=new bool[9],equipped=new bool[9];
 public bool StartMega(EstateEconomy e,int i,long now){if(i<0||i>=4||mega.Count>=3||!e.Spend(MegaCost[i]))return false;mega.Add(new Timed{type=i,end=now+MegaMinutes[i]*60000L});return true;}
 public bool CollectMega(EstateEconomy e,int i,long now){if(i<0||i>=mega.Count||now<mega[i].end)return false;int t=mega[i].type;e.properties.Add(new EstateProperty{name=MegaNames[t],type="mega",purchasePrice=MegaCost[t],value=MegaValue[t],rentRate=MegaRent[t],upgraded=true});mega.RemoveAt(i);return true;}
 public bool BuyLuxury(EstateEconomy e,int i){if(i<0||i>=4||luxury[i]||!e.Spend(LuxuryCost[i]))return false;luxury[i]=true;e.properties.Add(new EstateProperty{name=LuxuryNames[i],type="luxury",purchasePrice=LuxuryCost[i],value=LuxuryValue[i],rentRate=LuxuryRent[i],upgraded=true});return true;}
 public bool BuyLand(EstateEconomy e,int i){if(i<0||i>=4||lands[i]||!e.Spend(LandCost[i]))return false;lands[i]=true;return true;}
 public bool BuyBond(EstateEconomy e,long amount,long now){if((amount!=10000&&amount!=50000&&amount!=100000)||!e.Spend(amount))return false;bonds.Add(new Timed{amount=amount,end=now+86400000});return true;}
 public long CollectBond(EstateEconomy e,int i,long now){if(i<0||i>=bonds.Count||now<bonds[i].end)return 0;long amount=bonds[i].amount,payout=amount*108/100;e.bank+=payout;bonds.RemoveAt(i);return payout-amount;}
 public bool Transfer(EstateEconomy e,bool save){if(save){if(!e.Spend(1000))return false;e.savings+=1000;}else{if(e.savings<1000)return false;e.savings-=1000;e.bank+=1000;}return true;}
 public void Equip(int i,bool on){if(i<0||i>=9||!owned[i])return;if(on&&i<6){int start=i<3?0:3;for(int k=start;k<start+3;k++)equipped[k]=false;}equipped[i]=on;}
 public bool BuyGood(EstateEconomy e,int i){if(i<0||i>=9||owned[i]||!e.Spend(GoodsCost[i]))return false;owned[i]=true;Equip(i,true);return true;}
 public bool SellCar(EstateEconomy e,int i){if(i<0||i>=3||!owned[i])return false;owned[i]=equipped[i]=false;e.bank+=GoodsCost[i]*7/10;return true;}
 public int Comfort(){int sum=0;for(int i=0;i<9;i++)if(equipped[i])sum+=ComfortPoints[i];return sum;}
 public int CarBonus(int profession){if(profession!=0&&profession!=3)return 0;for(int i=0;i<3;i++)if(equipped[i])return new[]{10,22,40}[i];return 0;}
}
}
