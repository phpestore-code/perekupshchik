using System;
namespace Perekupshchik {
 public static class EstateOfflineJobs {
  public static readonly string[] Ids={"courier","builder","loader","taxi","electrician"};
  public static readonly string[] Names={"Курьер","Строитель","Грузчик","Таксист","Электрик"};
  public static readonly string[,] Orders={
   {"Доставка еды","Посылка в жилой район","Срочная доставка документов"},
   {"Укладка кирпича","Ремонт стены","Строительство перегородки"},
   {"Разгрузка коробок","Перенос мебели","Большая поставка"},
   {"Короткая поездка","Поездка через город","Срочный заказ"},
   {"Проверка проводки","Ремонт выключателя","Подключение освещения"}};
  static readonly int[,] Pay={{96,206,326},{103,218,341},{98,210,330},{100,214,336},{105,222,347}};
  public static int Duration(int tier)=>10*(tier+1);
  public static int Cost(int tier)=>5*(tier+1);
  public static int Level(int xp)=>Math.Max(0,xp)/100+1;
  public static int BasePay(int profession,int tier,int xp,int carBoost=0){
   double boost=profession==0||profession==3?carBoost/100.0:0;
   return (int)Math.Floor(Pay[profession,tier]*(1+Math.Min(20,Level(xp)-1)*.03)*(1+boost)+.5);
  }
  public static int Reward(int pay,int mistakes)=>Math.Max((int)Math.Floor(pay*(1-Math.Max(0,mistakes)*.1)),(int)Math.Floor(pay*.5));
  public static int Experience(int tier,int mistakes)=>Math.Max(5,25-Math.Max(0,mistakes)*5)*(1+tier);
 }
}
