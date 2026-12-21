using System;
using System.Collections;
using UnityEngine;
namespace Perekupshchik {
 public sealed class EstateCompetition {
  readonly EstateApi api; readonly EstateAuth auth;
  public EstateCompetition(EstateApi api,EstateAuth auth){this.api=api;this.auth=auth;}
  [Serializable] sealed class BidArgs {public long id,price;}
  [Serializable] sealed class MissionArgs {public int district,task;}
  [Serializable] sealed class Target {public long id;}
  public IEnumerator Auction(long home,long price,Action<string> ok,Action<string> fail)=>Call("auction",JsonUtility.ToJson(new BidArgs{id=home,price=price}),ok,fail);
  public IEnumerator Bid(long lot,long price,Action<string> ok,Action<string> fail)=>Call("bid",JsonUtility.ToJson(new BidArgs{id=lot,price=price}),ok,fail);
  public IEnumerator Mission(int district,int task,Action<string> ok,Action<string> fail)=>Call("mission",JsonUtility.ToJson(new MissionArgs{district=district,task=task}),ok,fail);
  public IEnumerator Collect(Action<string> ok,Action<string> fail)=>Call("collect","{}",ok,fail);
  public IEnumerator Claim(long id,Action<string> ok,Action<string> fail)=>Call("claim",JsonUtility.ToJson(new Target{id=id}),ok,fail);
  [Serializable] sealed class TeamArgs {public string name;}
  [Serializable] sealed class BuildArgs {public int district;}
  public IEnumerator Team(string name,Action<string> ok,Action<string> fail)=>Call("team",JsonUtility.ToJson(new TeamArgs{name=name}),ok,fail);
  public IEnumerator Join(long id,Action<string> ok,Action<string> fail)=>Call("join",JsonUtility.ToJson(new Target{id=id}),ok,fail);
  public IEnumerator Leave(Action<string> ok,Action<string> fail)=>Call("leave","{}",ok,fail);
  public IEnumerator Build(int district,Action<string> ok,Action<string> fail)=>Call("build",JsonUtility.ToJson(new BuildArgs{district=district}),ok,fail);
  public IEnumerator Refresh(Action<string> ok,Action<string> fail)=>Call("state","{}",ok,fail);
  IEnumerator Call(string op,string args,Action<string> ok,Action<string> fail){
   if(auth.Session==null){fail("Войдите в аккаунт");yield break;}
   if(auth.Session.expires_at<=DateTimeOffset.UtcNow.ToUnixTimeSeconds()+60){
    bool refreshed=false;yield return auth.RefreshSession(()=>refreshed=true,fail);if(!refreshed)yield break;
   }
   yield return api.World(op,args,auth.Session.access_token,ok,fail);
  }
 }
}
