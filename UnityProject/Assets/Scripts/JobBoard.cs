using System;
using System.Collections.Generic;
using System.Linq;
namespace Perekupshchik {
[Serializable] public class JobBoard {
 public int n,pos,parcel,pick,lane=1;
 public bool got;
 public List<int> trees=new List<int>(),plan=new List<int>(),bricks=new List<int>(),laid=new List<int>(),boxes=new List<int>(),slots=new List<int>(),road=new List<int>(),angles=new List<int>();
 public static JobBoard Create(WorkState j,Random rng){
  var b=new JobBoard();int k=j.tier;
  switch(j.profession){
   case 0:
    b.n=4+k;int mid=1+rng.Next(b.n-2);b.parcel=mid*b.n+(j.stage%2==1?0:b.n-1);b.pos=(b.n-1)*b.n;
    for(int i=1;i<b.n-1;i++)if(i!=mid)b.trees.Add(i*b.n+1+rng.Next(b.n-2));break;
   case 1:
    b.n=6+k*2;int left=b.n;
    while(left>0){int w=Math.Min(left,1+rng.Next(4));b.plan.Add(w);left-=w;}
    if(b.plan.Distinct().Count()==1)b.plan=new List<int>{2,b.n-2};
    b.bricks=b.plan.OrderBy(x=>rng.Next()).ToList();break;
   case 2:
    b.n=2+k;for(int i=0;i<2*b.n;i++){b.boxes.Add(i*3+2+rng.Next(3));b.slots.Add(0);}
    b.boxes=b.boxes.OrderBy(x=>rng.Next()).ToList();break;
   case 3:
    int lane=1;for(int i=0;i<4+k*2;i++){var choices=Enumerable.Range(0,3).Where(x=>Math.Abs(x-lane)<=1).ToArray();lane=choices[rng.Next(choices.Length)];b.road.Add(lane);}break;
   case 4:
    b.n=4+k;for(int i=0;i<b.n;i++)b.angles.Add(rng.Next(2));b.angles[rng.Next(b.n)]=1;break;
  }return b;
 }
 // Returns -1 for a mistake, 0 for ongoing, 1 for a completed stage.
 public int Play(WorkState j,int i){
  if(!j.active||j.stage>=4||i<0)return 0;
  bool done=false,error=false;
  switch(j.profession){
   case 0:
    if(i>=n*n)return 0;
    if(Math.Abs(i%n-pos%n)+Math.Abs(i/n-pos/n)!=1||trees.Contains(i))error=true;
    else{pos=i;if(i==parcel)got=true;done=got&&i==n-1;}break;
   case 1:
    if(i>=bricks.Count||laid.Count>=plan.Count)return 0;
    if(bricks[i]!=plan[laid.Count])error=true;
    else{laid.Add(bricks[i]);bricks.RemoveAt(i);done=bricks.Count==0;}break;
   case 2:
    if(i>=2*n){if(i-2*n<boxes.Count)pick=boxes[i-2*n];}
    else if(pick!=0&&slots[i]==0){
     if((pick>3*n+1)!=(i>=n))error=true;
     else{slots[i]=pick;boxes.Remove(pick);pick=0;done=boxes.Count==0;}
    }break;
   case 3:
    if(i>2||road.Count==0)return 0;
    if(Math.Abs(i-lane)>1||i!=road[0])error=true;
    else{lane=i;road.RemoveAt(0);done=road.Count==0;}break;
   case 4:
    if(i>=angles.Count)return 0;angles[i]^=1;done=angles.All(x=>x==0);break;
  }
  if(error){j.mistakes++;return -1;}
  if(done){j.stage++;return 1;}return 0;
 }
}
}
