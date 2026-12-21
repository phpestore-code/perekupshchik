using System;
using System.Collections.Generic;
using System.Linq;
namespace Perekupshchik {
 [Serializable] public sealed class EstateJobBoard {
  public int profession,n,pos,parcel,pick,lane;
  public bool got;
  public List<int> trees=new List<int>(),plan=new List<int>(),bricks=new List<int>(),laid=new List<int>(),boxes=new List<int>(),slots=new List<int>(),road=new List<int>(),angles=new List<int>();
  public enum Move { Ignored, Accepted, Mistake, Complete }
  static void Shuffle(List<int> a,Random r){for(int i=a.Count-1;i>0;i--){int j=r.Next(i+1);int v=a[i];a[i]=a[j];a[j]=v;}}
  public static EstateJobBoard Create(int profession,int tier,int stage,Random r){
   if(profession<0||profession>4||tier<0||tier>2||stage<0||stage>3)throw new ArgumentOutOfRangeException();
   var b=new EstateJobBoard{profession=profession};
   switch(profession){
    case 0:
     b.n=4+tier;int mid=1+r.Next(b.n-2);b.parcel=mid*b.n+(stage%2==1?0:b.n-1);b.pos=(b.n-1)*b.n;
     for(int i=1;i<b.n-1;i++)if(i!=mid)b.trees.Add(i*b.n+1+r.Next(b.n-2));break;
    case 1:
     b.n=6+tier*2;int left=b.n;
     while(left>0){int w=Math.Min(left,1+r.Next(4));b.bricks.Add(w);left-=w;}
     if(b.bricks.Distinct().Count()==1){b.bricks.Clear();b.bricks.Add(2);b.bricks.Add(b.n-2);}
     b.plan.AddRange(b.bricks);Shuffle(b.bricks,r);break;
    case 2:
     b.n=2+tier;for(int i=0;i<2*b.n;i++){b.boxes.Add(i*3+2+r.Next(3));b.slots.Add(0);}Shuffle(b.boxes,r);break;
    case 3:
     b.lane=1;int lane=1;for(int i=0;i<4+tier*2;i++){lane=r.Next(Math.Max(0,lane-1),Math.Min(2,lane+1)+1);b.road.Add(lane);}break;
    case 4:
     b.n=4+tier;for(int i=0;i<b.n;i++)b.angles.Add(r.Next(2));b.angles[r.Next(b.n)]=1;break;
   }
   return b;
  }
  public Move Play(int i){
   if(i<0)return Move.Ignored;
   switch(profession){
    case 0:
     if(i>=n*n)return Move.Ignored;
     if(Math.Abs(i%n-pos%n)+Math.Abs(i/n-pos/n)!=1||trees.Contains(i))return Move.Mistake;
     pos=i;if(i==parcel)got=true;return got&&i==n-1?Move.Complete:Move.Accepted;
    case 1:
     if(i>=bricks.Count||laid.Count>=plan.Count)return Move.Ignored;
     int w=bricks[i];if(w!=plan[laid.Count])return Move.Mistake;
     bricks.RemoveAt(i);laid.Add(w);return bricks.Count==0?Move.Complete:Move.Accepted;
    case 2:
     if(i>=2*n){int index=i-2*n;if(index>=boxes.Count)return Move.Ignored;pick=boxes[index];return Move.Accepted;}
     if(pick==0||slots[i]!=0)return Move.Ignored;
     if((pick>3*n+1)!=(i>=n))return Move.Mistake;
     slots[i]=pick;boxes.Remove(pick);pick=0;return boxes.Count==0?Move.Complete:Move.Accepted;
    case 3:
     if(i>2||road.Count==0)return Move.Ignored;
     if(Math.Abs(i-lane)>1||i!=road[0])return Move.Mistake;
     lane=i;road.RemoveAt(0);return road.Count==0?Move.Complete:Move.Accepted;
    case 4:
     if(i>=angles.Count)return Move.Ignored;
     angles[i]^=1;return angles.All(a=>a==0)?Move.Complete:Move.Accepted;
    default:return Move.Ignored;
   }
  }
 }
}
