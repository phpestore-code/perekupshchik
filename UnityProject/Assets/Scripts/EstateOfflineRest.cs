using System;
using UnityEngine;
using UnityEngine.UIElements;
namespace Perekupshchik {
 public sealed class EstateOfflineRest {
  const string Key="estate.unity.offline.energy.v1";
  EstateEnergy energy;
  static long Now()=>DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
  public EstateOfflineRest(){
   try{energy=JsonUtility.FromJson<EstateEnergy>(PlayerPrefs.GetString(Key,"{}"));}catch(Exception){}
   if(!PlayerPrefs.HasKey(Key)||energy==null)energy=new EstateEnergy();
   energy.Update(Now(),0);Save();
  }
  public void Save(){PlayerPrefs.SetString(Key,JsonUtility.ToJson(energy));PlayerPrefs.Save();}
  public void Render(VisualElement root){
   root.Add(new Label("Офлайн • предварительный экран отдыха"));
   var bar=new ProgressBar{lowValue=0,highValue=100};root.Add(bar);
   var status=new Label("Комфорт: 0 / 100 • +10 энергии за 10 секунд");root.Add(status);
   var button=new Button();root.Add(button);
   Action tick=()=>{
    bool wasResting=energy.resting;
    energy.Update(Now(),0);
    bar.value=(float)energy.energy;bar.title=energy.DisplayEnergy+" / 100";
    button.text=energy.resting?"Закончить отдых":"Отдохнуть";
    button.SetEnabled(energy.resting||energy.energy<100);
    if(wasResting&&!energy.resting)Save();
   };
   button.clicked+=()=>{
    if(energy.resting)energy.StopRest(Now(),0);
    else energy.StartRest(Now(),0,false);
    Save();tick();
   };
   tick();bar.schedule.Execute(tick).Every(250);
  }
 }
}
