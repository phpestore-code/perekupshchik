using System;
using System.Collections;
using System.Collections.Generic;
using UnityEngine;
namespace Perekupshchik {
 public sealed class EstateSocial {
  readonly EstateApi api; readonly EstateAuth auth;
  public EstateSocial(EstateApi api,EstateAuth auth){this.api=api;this.auth=auth;}
  [Serializable] sealed class Target {public long id;}
  [Serializable] sealed class Avatar {public int avatar;}
  [Serializable] sealed class Message {public long recipient;public string body;}
  static readonly HashSet<string> AdminOps=new HashSet<string>(StringComparer.Ordinal){"panel","rights","block","lookup","restore","judge","reply","announce","gift","promo","price","maintenance","canceltech","checked","statistics"};
  public IEnumerator Friend(long id,Action<string> ok,Action<string> fail)=>Call("friend",JsonUtility.ToJson(new Target{id=id}),ok,fail);
  public IEnumerator Unfriend(long id,Action<string> ok,Action<string> fail)=>Call("unfriend",JsonUtility.ToJson(new Target{id=id}),ok,fail);
  public IEnumerator SetAvatar(int avatar,Action<string> ok,Action<string> fail)=>Call("avatar",JsonUtility.ToJson(new Avatar{avatar=avatar}),ok,fail);
  public IEnumerator Send(long recipient,string body,Action<string> ok,Action<string> fail)=>Call("send",JsonUtility.ToJson(new Message{recipient=recipient,body=body}),ok,fail);
  [Serializable] sealed class RoomArgs {public long[] ids;public string body;}
  [Serializable] sealed class SayArgs {public string channel,body;}
  public IEnumerator Room(long[] ids,string title,Action<string> ok,Action<string> fail)=>Call("room",JsonUtility.ToJson(new RoomArgs{ids=ids,body=title}),ok,fail);
  public IEnumerator Say(string channel,string body,Action<string> ok,Action<string> fail)=>Call("say",JsonUtility.ToJson(new SayArgs{channel=channel,body=body}),ok,fail);
  [Serializable] sealed class FlagArgs {public long id;public string choice;}
  [Serializable] sealed class CodeArgs {public string code;}
  public IEnumerator Flag(long id,string reason,Action<string> ok,Action<string> fail)=>Call("flag",JsonUtility.ToJson(new FlagArgs{id=id,choice=reason}),ok,fail);
  public IEnumerator Redeem(string code,Action<string> ok,Action<string> fail)=>Call("redeem",JsonUtility.ToJson(new CodeArgs{code=code}),ok,fail);
  public IEnumerator Refresh(Action<string> ok,Action<string> fail)=>Call("state","{}",ok,fail);
  // Server must enforce administrative permissions; no privileged key is used.
  public IEnumerator Admin(string op,string args,Action<string> ok,Action<string> fail){
   if(!AdminOps.Contains(op)){fail("Неизвестная команда");yield break;}
   yield return Call("adm"+op,args,ok,fail);
  }
  IEnumerator Call(string op,string args,Action<string> ok,Action<string> fail){
   if(auth.Session==null){fail("Войдите в аккаунт");yield break;}
   if(auth.Session.expires_at<=DateTimeOffset.UtcNow.ToUnixTimeSeconds()+60){
    bool refreshed=false;yield return auth.RefreshSession(()=>refreshed=true,fail);if(!refreshed)yield break;
   }
   yield return api.World(op,args,auth.Session.access_token,ok,fail);
  }
 }
}
