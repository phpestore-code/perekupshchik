using System;
using System.Collections.Generic;
namespace Perekupshchik {
[Serializable] public class EstateProperty {
 public string name;
 public long purchasePrice, value, repairPaid, interest44, mortgageBalance;
}
[Serializable] public class EstateEconomy {
 // Original 4.11 monetary unit is 100 RUB.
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
 public static int Level(int xp) => xp/100+1;
 public static int XpProgress(int xp) => xp%100;
 public static double RestEnergy(double energy,double elapsedSeconds,double comfort) =>
  Math.Min(100,energy+Math.Max(0,elapsedSeconds)*(1+comfort/100));
}
}
