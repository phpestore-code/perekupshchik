using System;
using System.Collections;
using System.Collections.Generic;
namespace Perekupshchik {
    public sealed class EstateBusiness {
        readonly EstateApi api;
        readonly EstateAuth auth;
        static readonly HashSet<string> Operations = new HashSet<string>(StringComparer.Ordinal) {
            "state","land","design","publish","unit","repay","agency51","branch51","ads51","hire51","rentad51","request51","offer51","signjob51","signlease51","closejob51","closelease51","bonus51","advertise51","assign51"
        };
        public EstateBusiness(EstateApi api,EstateAuth auth){this.api=api;this.auth=auth;}
        // Arguments must follow the original SQL contract for each operation.
        public IEnumerator Execute(string operation,string argsJson,Action<string> ok,Action<string> fail){
            if(!Operations.Contains(operation)){fail("Неизвестная операция");yield break;}
            if(string.IsNullOrWhiteSpace(argsJson)||!argsJson.TrimStart().StartsWith("{")||!argsJson.TrimEnd().EndsWith("}")){fail("Ожидается объект JSON");yield break;}
            if(auth.Session==null){fail("Войдите в аккаунт");yield break;}
            if(auth.Session.expires_at<=DateTimeOffset.UtcNow.ToUnixTimeSeconds()+60){
                bool refreshed=false;
                yield return auth.RefreshSession(()=>refreshed=true,fail);
                if(!refreshed)yield break;
            }
            yield return api.World(operation,argsJson,auth.Session.access_token,ok,fail);
        }
    }
}
