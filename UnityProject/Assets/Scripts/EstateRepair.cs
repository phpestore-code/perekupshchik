using System;
using UnityEngine.UIElements;
namespace Perekupshchik {
 public static class EstateRepair {
  public static readonly string[] Packages={"Косметический","Капитальный","Дизайнерский"};
  public static readonly string[] Styles={"Сканди","Лофт","Арт-деко"};
  public static readonly string[] Kits={"Базовая","Комфорт","Люкс"};
  static readonly int[] Units={1500,3500,7000}, Rent={22,40,60};
  static readonly double[] Cost={.4,1,1.8}, Increase={.46,1,1.52}, Bonus={.45,1,2.1};
  public struct Quote {public long cost,increase,rentBonus;}
  static long Round(double n)=>(long)Math.Floor(n+.5);
  public static Quote Calculate(int kind,int tier,int kit,long defects=0){
   if(kind<0||kind>2||tier<0||tier>2||kit<0||kit>2||defects<0)throw new ArgumentOutOfRangeException();
   return new Quote{cost=checked((Round(Units[kind]*Cost[tier])+kit*800+defects)*100),increase=(Round(Units[kind]*2*Increase[tier])+kit*950)*100,rentBonus=(Round(Rent[kind]*Bonus[tier])+kit*14)*100};
  }
  public static void Render(VisualElement root){
   root.Add(new Label("Калькулятор офлайн-ремонта • без списания средств"));
   var kind=new DropdownField("Объект",new System.Collections.Generic.List<string>{"Комната","Студия","Квартира"},0);
   var tier=new DropdownField("Ремонт",new System.Collections.Generic.List<string>(Packages),1);
   var style=new DropdownField("Стиль",new System.Collections.Generic.List<string>(Styles),0);
   var kit=new DropdownField("Мебель",new System.Collections.Generic.List<string>(Kits),0);
   var defects=new IntegerField("Дефекты, ₽");root.Add(kind);root.Add(tier);root.Add(style);root.Add(kit);root.Add(defects);
   var result=new Label();root.Add(result);var photos=new VisualElement();root.Add(photos);
   Action draw=()=>{
    if(defects.value<0||defects.value%100!=0){result.text="Введите расходы кратно 100 ₽";return;}
    var q=Calculate(kind.index,tier.index,kit.index,defects.value/100);
    result.text="Стоимость: "+q.cost+" ₽\nПрирост оценки: "+q.increase+" ₽\nБонус базовой аренды: "+q.rentBonus+" ₽/мин";
    photos.Clear();photos.Add(new Label("До ремонта"));EstateArt.Picture(photos,"room46_0");
    photos.Add(new Label("После ремонта"));EstateArt.Picture(photos,"estate46_"+(6+style.index));
   };
   kind.RegisterValueChangedCallback(e=>draw());tier.RegisterValueChangedCallback(e=>draw());style.RegisterValueChangedCallback(e=>draw());kit.RegisterValueChangedCallback(e=>draw());defects.RegisterValueChangedCallback(e=>draw());draw();
  }
 }
}
