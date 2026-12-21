using System;
namespace Perekupshchik {
    // Offline career only. Never used to authorize online server actions.
    [Serializable] public sealed class EstateEnergy {
        public double energy=100;
        public bool resting;
        public long lastEnergyAt;
        public void Update(long nowMilliseconds,int comfort) {
            double elapsed=lastEnergyAt>0?Math.Max(0,((double)nowMilliseconds-lastEnergyAt)/1000):0;
            energy=Math.Max(0,Math.Min(100,energy));
            if(resting){
                energy=Math.Min(100,energy+elapsed*(1+comfort/100.0));
                if(energy>=100){energy=100;resting=false;}
            }
            lastEnergyAt=nowMilliseconds;
        }
        public bool StartRest(long nowMilliseconds,int comfort,bool activeJob){
            Update(nowMilliseconds,comfort);
            if(activeJob||energy>=100)return false;
            resting=true;return true;
        }
        public void StopRest(long nowMilliseconds,int comfort){
            Update(nowMilliseconds,comfort);resting=false;
        }
        public bool TrySpend(int cost,long nowMilliseconds,int comfort){
            Update(nowMilliseconds,comfort);
            if(resting||cost<0||energy<cost)return false;
            resting=false;energy-=cost;return true;
        }
        public int DisplayEnergy=> (int)Math.Floor(energy);
        public double RecoveryPerTenSeconds(int comfort)=>10+comfort/10.0;
    }
}
