using System;
using System.Collections;
using UnityEngine;
namespace Perekupshchik {
    [Serializable] public sealed class CareerAssignment {
        public int kind,a,b;
        public string due;
        public int answer;
    }
    [Serializable] public sealed class CareerStats { public int wins; public long earned; }
    [Serializable] public sealed class CareerSnapshot {
        public long cash;
        public int jobs,left;
        public CareerAssignment assignment;
        public CareerStats career;
        public string halt;
    }
    public sealed class EstateCareer {
        readonly EstateApi api;
        readonly EstateAuth auth;
        public CareerSnapshot Snapshot {get;private set;}
        public EstateCareer(EstateApi api,EstateAuth auth){this.api=api;this.auth=auth;}
        [Serializable] sealed class Contract {public int kind;}
        [Serializable] sealed class Answer {public int value;public string due;}
        public IEnumerator Refresh(Action ok,Action<string> fail)=>Call("state","{}",ok,fail);
        public IEnumerator StartJob(Action ok,Action<string> fail)=>Call("start","{}",ok,fail);
        public IEnumerator StartContract(int kind,Action ok,Action<string> fail)=>Call("contract",JsonUtility.ToJson(new Contract{kind=kind}),ok,fail);
        public IEnumerator SubmitAnswer(int value,string due,Action ok,Action<string> fail)=>Call("answer",JsonUtility.ToJson(new Answer{value=value,due=due}),ok,fail);
        public IEnumerator Finish(Action ok,Action<string> fail)=>Call("finish","{}",ok,fail);
        IEnumerator Call(string op,string args,Action ok,Action<string> fail){
            if(auth.Session==null){fail("Войдите в аккаунт");yield break;}
            if(auth.Session.expires_at<=DateTimeOffset.UtcNow.ToUnixTimeSeconds()+60){
                bool refreshed=false;
                yield return auth.RefreshSession(()=>refreshed=true,fail);
                if(!refreshed)yield break;
            }
            yield return api.World(op,args,auth.Session.access_token,raw=>{
                CareerSnapshot next;
                try{next=JsonUtility.FromJson<CareerSnapshot>(raw);}
                catch(Exception){fail("Некорректный ответ сервера");return;}
                if(next==null){fail("Пустой ответ");return;}
                if(!string.IsNullOrEmpty(next.halt)){fail(next.halt);return;}
                Snapshot=next;ok();
            },fail);
        }
    }
}
