using System;
using System.Collections.Generic;
namespace Perekupshchik {
[Serializable] public class EstateProperty {
 public string name,type="flat";
 public bool upgraded;
 public long rentBonus;
 public long purchasePrice, value, repairPaid, interest44, mortgageBalance;
 public long mortgagePart, rentRate, lastRentAt, rentRemainder;
 public bool rented;
}
[Serializable] public class EstateEconomy {
 // Original 4.11 monetary unit is 100 RUB.
 public WorkState work=new WorkState();
 public JobBoard board;
 public Expansion expansion=new Expansion();
 public Empire empire=new Empire();
 public long bank=1000, cash=0, savings=0;
 public List<EstateProperty> properties=new List<EstateProperty>();
 public long Total => bank+cash+savings;
 public bool Spend(long amount) {
  if(amount<0 || bank<amount) return false;
  bank-=amount; return true;
 }
 public bool BuyCash(EstateProperty p) {
  if(p==null || properties.Contains(p) || p.purchasePrice<0 || !Spend(p.purchasePrice)) return false;
  properties.Add(p); return true;
 }
 public static long SaleGross(EstateProperty p) => (long)Math.Floor(p.value*0.9m);
 public static long SaleTax(EstateProperty p) {
  long profit=SaleGross(p)-p.purchasePrice-p.repairPaid-p.interest44;
  return Math.Max(0,profit)/10;
 }
 public static long SaleNet(EstateProperty p) => SaleGross(p)-SaleTax(p)-p.mortgageBalance;
 public long Debt { get { long sum=0; foreach(var p in properties) sum+=p.mortgageBalance; return sum; } }
 public bool BuyMortgage(EstateProperty p,long creditLimit) {
  if(p==null || properties.Contains(p) || p.purchasePrice<=0) return false;
  long down=(long)Math.Ceiling(p.purchasePrice/4m);
  long principal=p.purchasePrice-down;
  long interest=(long)Math.Ceiling(principal*0.08m);
  long due=principal+interest;
  if(Debt+due>creditLimit || !Spend(down)) return false;
  p.mortgageBalance=due; p.interest44=interest;
  p.mortgagePart=(long)Math.Ceiling(due/10m);
  properties.Add(p); return true;
 }
 public bool PayMortgage(EstateProperty p,bool full) {
  if(!properties.Contains(p) || p.mortgageBalance<=0) return false;
  long amount=full?p.mortgageBalance:Math.Min(p.mortgageBalance,p.mortgagePart);
  if(!Spend(amount)) return false;
  p.mortgageBalance-=amount; return true;
 }
 public bool StartRent(EstateProperty p,long nowMs,long fixedRate) {
  if(!properties.Contains(p)||p.rented||fixedRate<=0) return false;
  p.rented=true;p.lastRentAt=nowMs;p.rentRate=fixedRate;return true;
 }
 public long CollectRent(EstateProperty p,long nowMs) {
  if(!properties.Contains(p)||!p.rented) return 0;
  long elapsed=Math.Min(3600000,Math.Max(0,nowMs-p.lastRentAt));
  long minutes=elapsed/60000;
  if(minutes==0)return 0;
  long gross=minutes*p.rentRate;
  long units=gross+p.rentRemainder;
  long tax=units/20;
  p.rentRemainder=units%20;
  p.lastRentAt=nowMs-elapsed%60000;
  bank+=gross-tax;return gross-tax;
 }
 public static int Level(int xp) => xp/100+1;
 public static int XpProgress(int xp) => xp%100;
 public static double RestEnergy(double energy,double elapsedSeconds,double comfort) =>
  Math.Min(100,energy+Math.Max(0,elapsedSeconds)*(1+comfort/100));
}
}
