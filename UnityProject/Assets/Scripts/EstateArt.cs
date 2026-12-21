using UnityEngine;
using UnityEngine.UIElements;
namespace Perekupshchik {
 public static class EstateArt {
  public static Texture2D Load(string name)=>Resources.Load<Texture2D>("OriginalArt/"+name);
  public static void Background(VisualElement element,string name){
   var texture=Load(name);if(texture!=null)element.style.backgroundImage=new StyleBackground(texture);
  }
  public static void Icon(VisualElement parent,int index){
   var texture=Load("app_"+index);if(texture==null)return;
   var image=new Image{image=texture,scaleMode=ScaleMode.ScaleToFit};
   image.style.width=64;image.style.height=64;image.style.alignSelf=Align.Center;
   image.pickingMode=PickingMode.Ignore;parent.Insert(0,image);
  }
 }
}
