using System;
using UnityEngine.UIElements;
namespace Perekupshchik {
 [Serializable] public sealed class EstateLifestyle {
  public bool[] owned=new bool[9], furniture=new bool[3];
  public int car=-1,look=-1;
  static readonly string[] Names={"Линия S","Север X","Искра GT","Выходной","Деловой стиль","Вечерний выход","Кресло","Рабочий стол","Диван"};
  static readonly int[] Prices={6500,32000,98000,550,2400,8800,950,2600,4900};
  static readonly int[] Comforts={8,16,25,4,9,15,10,15,25};
  static readonly int[] Boosts={10,22,40};
  public int CarBoost=>car>=0&&car<3?Boosts[car]:0;
  bool Active(int i)=>i<3?car==i:i<6?look==i:furniture[i-6];
  public int Comfort {get{int n=0;for(int i=0;i<9;i++)if(Active(i))n+=Comforts[i];return n;}}
  void Equip(int i,bool on){if(i<3)car=on?i:-1;else if(i<6)look=on?i:-1;else furniture[i-6]=on;}
  public void Render(VisualElement root,Func<long> balance,Action<long> change,Action back,Action save){
   root.Clear();root.Add(new Button(back){text="Назад"});root.Add(new Label("Инвентарь • "+balance()+" ₽ • комфорт "+Comfort));
   for(int i=0;i<9;i++){
    int id=i;long price=Prices[i]*100L;
    root.Add(new Label(Names[i]+" • "+price+" ₽ • комфорт +"+Comforts[i]));
    if(!owned[i]){
     root.Add(new Button(()=>{if(balance()<price)return;change(-price);owned[id]=true;Equip(id,true);save();Render(root,balance,change,back,save);}){text="Купить"});
    }else{
     root.Add(new Button(()=>{change(0);Equip(id,!Active(id));save();Render(root,balance,change,back,save);}){text=Active(i)?"Снять":"Использовать"});
     if(i<3)root.Add(new Button(()=>{change(price*7/10);if(Active(id))Equip(id,false);owned[id]=false;save();Render(root,balance,change,back,save);}){text="Продать за "+price*7/10+" ₽"});
    }
   }
  }
 }
}
