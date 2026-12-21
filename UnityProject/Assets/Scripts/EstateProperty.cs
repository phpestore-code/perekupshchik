using System;
using System.Collections;
using UnityEngine;

namespace Perekupshchik {
    [Serializable] public sealed class EstateHome {
        public long id;
        public int kind;
        public long price;
        public long rent;
    }
    [Serializable] public sealed class EstateSnapshot {
        public long id;
        public string nick;
        public long cash;
        public int jobs;
        public EstateHome[] homes;
        public string halt;
    }
    public sealed class EstateProperty {
        readonly EstateApi api;
        readonly EstateAuth auth;
        public EstateSnapshot Snapshot { get; private set; }
        public EstateProperty(EstateApi api, EstateAuth auth) { this.api = api; this.auth = auth; }
        [Serializable] sealed class Purchase { public int kind; public long expected; }
        [Serializable] sealed class Listing { public long id; public long price; }
        [Serializable] sealed class Trade { public long id; public long price; public long seller; }
        [Serializable] sealed class Target { public long id; }
        public IEnumerator Refresh(Action done, Action<string> fail) => Execute("state","{}",done,fail);
        public IEnumerator Buy(int kind,long expected,Action done,Action<string> fail) => Execute("buy",JsonUtility.ToJson(new Purchase{kind=kind,expected=expected}),done,fail);
        public IEnumerator CollectRent(Action done,Action<string> fail) => Execute("rent","{}",done,fail);
        public IEnumerator List(long id,long price,Action done,Action<string> fail) => Execute("list",JsonUtility.ToJson(new Listing{id=id,price=price}),done,fail);
        public IEnumerator Cancel(long id,Action done,Action<string> fail) => Execute("cancel",JsonUtility.ToJson(new Target{id=id}),done,fail);
        public IEnumerator TradeHome(long id,long price,long seller,Action done,Action<string> fail) => Execute("trade",JsonUtility.ToJson(new Trade{id=id,price=price,seller=seller}),done,fail);
        IEnumerator Execute(string op,string args,Action done,Action<string> fail) {
            if(auth.Session==null){fail("Войдите в аккаунт");yield break;}
            if(auth.Session.expires_at <= DateTimeOffset.UtcNow.ToUnixTimeSeconds()+60){
                bool ok=false;
                yield return auth.RefreshSession(()=>ok=true,fail);
                if(!ok)yield break;
            }
            yield return api.World(op,args,auth.Session.access_token,raw=>{
                EstateSnapshot next;
                try {next=JsonUtility.FromJson<EstateSnapshot>(raw);}
                catch(Exception){fail("Некорректный ответ сервера");return;}
                if(next==null){fail("Пустой ответ");return;}
                if(!string.IsNullOrEmpty(next.halt)){fail(next.halt);return;}
                Snapshot=next;
                done();
            },fail);
        }
    }
}
