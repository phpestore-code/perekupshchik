using System;
using System.Collections;
using UnityEngine;
namespace Perekupshchik {
    public sealed class EstateBank {
        readonly EstateApi api;
        readonly EstateAuth auth;
        public EstateBank(EstateApi api,EstateAuth auth){this.api=api;this.auth=auth;}
        [Serializable] sealed class Args {
            public string token,by,target,num,due;
            public long id,amount,asset;
            public int kind,term,bp,filter,offset;
            public bool @lock;
        }
        public IEnumerator Find(string by,string target,Action<string> ok,Action<string> fail) => Call("find52",new Args{by=by,target=target},ok,fail);
        public IEnumerator Send(string by,string target,long id,long amount,Guid receipt,Action<string> ok,Action<string> fail) => Call("send52",new Args{by=by,target=target,id=id,amount=amount,token=receipt.ToString()},ok,fail);
        public IEnumerator Block(string num,bool locked,Guid receipt,Action<string> ok,Action<string> fail) => Call("block52",new Args{num=num,@lock=locked,token=receipt.ToString()},ok,fail);
        public IEnumerator Renew(string num,Guid receipt,Action<string> ok,Action<string> fail) => Call("renew52",new Args{num=num,token=receipt.ToString()},ok,fail);
        public IEnumerator History(int filter,int offset,Action<string> ok,Action<string> fail) => Call("page52",new Args{filter=filter,offset=offset},ok,fail);
        public IEnumerator Borrow(long asset,long amount,int kind,int term,int bp,Guid receipt,Action<string> ok,Action<string> fail) => Call("borrow52",new Args{asset=asset,amount=amount,kind=kind,term=term,bp=bp,token=receipt.ToString()},ok,fail);
        public IEnumerator Deposit(long amount,int kind,int term,Guid receipt,Action<string> ok,Action<string> fail) => Call("deposit52",new Args{amount=amount,kind=kind,term=term,token=receipt.ToString()},ok,fail);
        public IEnumerator CloseDeposit(string due,Guid receipt,Action<string> ok,Action<string> fail) => Call("close52",new Args{due=due,token=receipt.ToString()},ok,fail);
        IEnumerator Call(string op,Args args,Action<string> ok,Action<string> fail){
            if(auth.Session==null){fail("Войдите в аккаунт");yield break;}
            if(auth.Session.expires_at<=DateTimeOffset.UtcNow.ToUnixTimeSeconds()+60){
                bool refreshed=false;
                yield return auth.RefreshSession(()=>refreshed=true,fail);
                if(!refreshed)yield break;
            }
            yield return api.World(op,JsonUtility.ToJson(args),auth.Session.access_token,ok,fail);
        }
    }
}
