using System;
using UnityEngine;
namespace Perekupshchik {
    // Offline display cache only. Never authoritative for money or inventory.
    public static class EstatePreviewCache {
        const string Key = "estate.unity.preview.cache.v1";
        [Serializable] sealed class Record {
            public int version=1;
            public long account;
            public long savedAt;
            public GameState state;
        }
        public static void Save(long account,GameState state) {
            if(account<=0||state==null)return;
            PlayerPrefs.SetString(Key,JsonUtility.ToJson(new Record{account=account,savedAt=DateTimeOffset.UtcNow.ToUnixTimeSeconds(),state=state}));
            PlayerPrefs.Save();
        }
        public static bool TryLoad(long account,out GameState state) {
            state=null;
            if(account<=0||!PlayerPrefs.HasKey(Key))return false;
            try {
                var record=JsonUtility.FromJson<Record>(PlayerPrefs.GetString(Key));
                if(record==null||record.version!=1||record.account!=account||record.state==null)return false;
                state=record.state;return true;
            } catch(Exception){return false;}
        }
        public static void Clear(){PlayerPrefs.DeleteKey(Key);PlayerPrefs.Save();}
    }
}
