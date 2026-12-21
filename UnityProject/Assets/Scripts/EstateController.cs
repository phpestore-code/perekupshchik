using System;
using UnityEngine;
using UnityEngine.UIElements;
namespace Perekupshchik {
 [RequireComponent(typeof(EstateMenu),typeof(UIDocument))]
 public sealed class EstateController : MonoBehaviour {
  EstateMenu menu; UIDocument doc; EstateAuth auth; EstateProperty property;
  bool busy;
  void OnEnable(){menu=GetComponent<EstateMenu>();doc=GetComponent<UIDocument>();menu.Navigate+=Navigate;}
  void OnDisable(){if(menu!=null)menu.Navigate-=Navigate;}
  void Navigate(string route){
   if(busy)return;
   if(route=="login"){LoginScreen();return;}
   if(auth==null||auth.Session==null){LoginScreen();return;}
   if(route=="homes"||route=="rental"){HomesScreen();return;}
   if(route=="market"){MarketScreen();return;}
   var root=Screen("Раздел пока не подключён");root.Add(new Label(route));
  }
  VisualElement Screen(string title){
   var root=doc.rootVisualElement;root.Clear();
   var scroll=new ScrollView();root.Add(scroll);
   scroll.Add(new Button(()=>{if(!busy){menu.enabled=false;menu.enabled=true;}}){text="Назад"});
   scroll.Add(new Label(title));return scroll;
  }
  void LoginScreen(){
   var root=Screen("Вход в тестовую версию");
   var endpoint=new TextField("HTTPS тестового сервера");
   var key=new TextField("Публичный ключ тестового сервера");
   var email=new TextField("Почта");
   var password=new TextField("Пароль"){isPasswordField=true};
   var status=new Label("Рабочий сервер запрещён");
   root.Add(endpoint);root.Add(key);root.Add(email);root.Add(password);root.Add(status);
   root.Add(new Button(()=>{
    if(busy)return;
    try{var api=new EstateApi(endpoint.value,key.value);auth=new EstateAuth(api);property=new EstateProperty(api,auth);}
    catch(ArgumentException e){status.text=e.Message;return;}
    busy=true;
    StartCoroutine(auth.Login(email.value,password.value,()=>{
     password.value="";busy=false;HomesScreen();
    },error=>{busy=false;status.text=error;}));
   }){text="Войти"});
  }
  void RunProperty(Func<Action,Action<string>,System.Collections.IEnumerator> operation,Label status,Action refresh){
   if(busy)return;busy=true;status.text="Выполняется…";
   StartCoroutine(operation(()=>{busy=false;refresh();},error=>{busy=false;status.text=error;}));
  }
  void MarketScreen(){
   var root=Screen("Рынок недвижимости");
   var status=new Label("Предварительные цены; сервер проверяет актуальность");root.Add(status);
   string[] names={"Комната","Студия","Двухкомнатная квартира"};
   long[] prices={1200000,2200000,3900000};
   for(int i=0;i<names.Length;i++){
    int kind=i+1;long expected=prices[i];
    root.Add(new Label(names[i]+" • "+expected.ToString("N0")+" ₽"));
    root.Add(new Button(()=>RunProperty((ok,fail)=>property.Buy(kind,expected,ok,fail),status,HomesScreen)){text="Купить"});
   }
  }
  void HomesScreen(){
   var root=Screen("Мои объекты");var status=new Label("Загрузка…");root.Add(status);busy=true;
   StartCoroutine(property.Refresh(()=>{
    busy=false;var state=property.Snapshot;
    status.text=state.nick+" • "+state.cash.ToString("N0")+" ₽";
    root.Add(new Button(()=>RunProperty(property.CollectRent, status, HomesScreen)){text="Получить аренду"});
    foreach(var home in state.homes??Array.Empty<EstateHome>()){
     root.Add(new Label("Объект №"+home.id+" • тип "+home.kind+" • аренда "+home.rent+" ₽"));
     var price=new TextField("Цена продажи, ₽");root.Add(price);
     root.Add(new Button(()=>{
      if(!long.TryParse(price.value,out var amount)||amount<=0||amount>int.MaxValue){status.text="Проверьте цену";return;}
      RunProperty((ok,fail)=>property.List(home.id,amount,ok,fail),status,HomesScreen);
     }){text="Выставить на продажу"});
     root.Add(new Button(()=>RunProperty((ok,fail)=>property.Cancel(home.id,ok,fail),status,HomesScreen)){text="Снять объявление"});
    }
   },error=>{busy=false;status.text=error;}));
  }
 }
}
