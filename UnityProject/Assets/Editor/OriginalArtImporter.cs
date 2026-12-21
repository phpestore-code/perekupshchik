using System;
using System.IO;
using System.Text.RegularExpressions;
using UnityEditor;
using UnityEngine;
namespace Perekupshchik.Editor {
 public static class OriginalArtImporter {
  [MenuItem("Perekupshchik/Import Original Artwork")]
  public static void Import(){
   string repo=Path.GetFullPath(Path.Combine(Application.dataPath,"../.."));
   string dest=Path.Combine(Application.dataPath,"OriginalArt");
   Directory.CreateDirectory(dest);
   int count=0;
   foreach(string file in new[]{"index.html","online.js"}){
    string source=Path.Combine(repo,"app/src/main/assets",file);
    if(!File.Exists(source))throw new FileNotFoundException(source);
    string html=File.ReadAllText(source);
    foreach(Match m in Regex.Matches(html,@"(?<name>--[\w-]+|\.art5\.[\w-]+)\s*(?:\{|:)\s*(?:background-image\s*:\s*)?url\(\s*[""']?data:image/webp;base64,(?<data>[A-Za-z0-9+/=]+)")){
     string name=m.Groups["name"].Value.TrimStart('-','.').Replace('.','_');
     string path=Path.Combine(dest,name+".webp");
     File.WriteAllBytes(path,Convert.FromBase64String(m.Groups["data"].Value));
     count++;
    }
   }
   AssetDatabase.Refresh();
   Debug.Log("Extracted "+count+" original WebP images. Convert to PNG before Unity texture import.");
  }
 }
}
