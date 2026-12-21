using System;
using System.Collections.Generic;
namespace Perekupshchik {
 [Serializable] public sealed class EstateOfflineProperty {
  public string id;
  public int kind,tier,style,kit;
  public long value,baseRent,defects,repairPaid,rentBonus,lastRentAt;
  public bool upgraded,rented;
  public long Pending(long now){
   if(!rented||now<=lastRentAt)return 0;
   return checked(((now-lastRentAt)/60000)*(baseRent+rentBonus));
  }
  public long Collect(long now){
   long amount=Pending(now);
   if(rented&&now>lastRentAt)lastRentAt+=((now-lastRentAt)/60000)*60000;
   return amount;
  }
  public bool StartRent(long now){if(rented)return false;rented=true;lastRentAt=now;return true;}
  public long StopRent(long now){long amount=Collect(now);rented=false;lastRentAt=0;return amount;}
  public bool Repair(int level,int design,int furniture,long now,ref long balance){
   if(upgraded||design<0||design>2||defects<0||defects%100!=0)return false;
   var q=EstateRepair.Calculate(kind,level,furniture,defects/100);
   if(balance<q.cost)return false;
   long accrued=Pending(now);
   long nextBalance=checked(balance-q.cost+accrued);
   long nextValue=checked(value+q.increase);
   Collect(now);if(rented)lastRentAt=now;
   balance=nextBalance;value=nextValue;repairPaid=q.cost;rentBonus=q.rentBonus;
   tier=level;style=design;kit=furniture;upgraded=true;return true;
  }
 }
 [Serializable] public sealed class EstateOfflinePortfolio {
  public List<EstateOfflineProperty> homes=new List<EstateOfflineProperty>();
  public bool Buy(int kind,long price,long value,long rent,ref long balance){
   if(kind<0||kind>2||price<=0||value<=0||rent<0||balance<price)return false;
   homes.Add(new EstateOfflineProperty{id=Guid.NewGuid().ToString("N"),kind=kind,value=value,baseRent=rent});
   balance-=price;return true;
  }
 }
}
