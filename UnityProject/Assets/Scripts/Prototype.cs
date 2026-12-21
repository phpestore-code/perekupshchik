using UnityEngine;
namespace Perekupshchik {
public class Prototype : MonoBehaviour {
 const string SaveKey="estate_unity_test_v1";
 EstateEconomy game;
 Vector2 scroll;
 string status="";
 [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
 static void Boot() {
  if(Object.FindObjectOfType<Prototype>()==null) new GameObject("Estate prototype").AddComponent<Prototype>();
 }
 void Awake(){
  game=new EstateEconomy();
  if(PlayerPrefs.HasKey(SaveKey)){
   try { var loaded=JsonUtility.FromJson<EstateEconomy>(PlayerPrefs.GetString(SaveKey)); if(loaded!=null && loaded.properties!=null) game=loaded; }
   catch(System.Exception){status="Не удалось загрузить тестовое сохранение";}
  }
 }
 void Save(){PlayerPrefs.SetString(SaveKey,JsonUtility.ToJson(game));PlayerPrefs.Save();}
 void OnApplicationPause(bool paused){if(paused)Save();}
 string Money(long n)=> (n*100m).ToString("N0")+" ₽";
 void OnGUI(){
  float scale=Mathf.Min(Screen.width/400f,Screen.height/650f);
  GUI.matrix=Matrix4x4.TRS(new Vector3((Screen.width-400*scale)/2,(Screen.height-650*scale)/2,0),Quaternion.identity,new Vector3(scale,scale,1));
  GUILayout.BeginArea(new Rect(12,12,376,626),GUI.skin.box);
  GUILayout.Label("Перекупщик недвижимости 4.11 — Unity");
  GUILayout.Label("Банк: "+Money(game.bank));
  GUILayout.Label("Капитал: "+Money(game.Total));
  GUILayout.Label("Объекты: "+game.properties.Count);
  GUILayout.Space(10);
  GUILayout.Label("Тестовый рынок");
  if(GUILayout.Button("Купить объект за "+Money(800),GUILayout.Height(45))){
   status=game.BuyCash(new EstateProperty{name="Тестовая квартира",purchasePrice=800,value=1000})?"Объект куплен":"Недостаточно денег";Save();
  }
  if(GUILayout.Button("Ипотека: взнос 20 000 ₽",GUILayout.Height(40))){
   status=game.BuyMortgage(new EstateProperty{name="Тестовая квартира",purchasePrice=800,value=1000},10000)?"Ипотека оформлена":"Недостаточно денег или лимита";Save();
  }
  GUILayout.Label("Долг: "+Money(game.Debt));
  scroll=GUILayout.BeginScrollView(scroll);
  for(int i=0;i<game.properties.Count;i++){
   var p=game.properties[i];
   GUILayout.Label(p.name+" · "+Money(p.value));
   long now=System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
   if(!p.rented && GUILayout.Button("Сдать в аренду (тестовая ставка)")){
    game.StartRent(p,now,360);Save();
   }
   if(p.rented && GUILayout.Button("Получить аренду")){
    status="Получено: "+Money(game.CollectRent(p,now));Save();
   }
   if(p.mortgageBalance>0){
    GUILayout.Label("Остаток ипотеки: "+Money(p.mortgageBalance));
    if(GUILayout.Button("Внести платёж")){status=game.PayMortgage(p,false)?"Платёж внесён":"Недостаточно денег";Save();}
    if(GUILayout.Button("Погасить полностью")){status=game.PayMortgage(p,true)?"Долг погашен":"Недостаточно денег";Save();}
   }
   long net=EstateEconomy.SaleNet(p);
   GUILayout.Label("Налог: "+Money(EstateEconomy.SaleTax(p)));
   if(net>=0 && GUILayout.Button("Продать за "+Money(net),GUILayout.Height(40))){
    game.bank+=net;game.properties.RemoveAt(i);Save();status="Объект продан";break;
   }
  }
  GUILayout.EndScrollView();
  GUILayout.Label(status);
  GUILayout.Label("Локальная тестовая версия. Сервер не подключён.");
  GUILayout.EndArea();
 }
}
}
