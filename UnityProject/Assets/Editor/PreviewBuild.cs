using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using System.IO;
namespace Perekupshchik.Editor {
 public static class PreviewBuild {
  [MenuItem("Perekupshchik/Build Android Preview")]
  public static void BuildAndroid(){
   if(EditorApplication.isPlayingOrWillChangePlaymode)throw new System.InvalidOperationException("Exit Play Mode first");
   const string scenePath="Assets/Scenes/Preview.unity";
   Directory.CreateDirectory("Assets/Scenes");
   if(!File.Exists(scenePath)){
    if(!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo())return;
    var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
    if(!EditorSceneManager.SaveScene(scene,scenePath))throw new System.Exception("Cannot save preview scene");
   }
   PlayerSettings.SetApplicationIdentifier(UnityEditor.Build.NamedBuildTarget.Android,"ru.perekupshchik.game.unitypreview");
   PlayerSettings.productName="Perekupshchik Unity Preview";
   PlayerSettings.defaultInterfaceOrientation=UIOrientation.Portrait;
   EditorUserBuildSettings.buildAppBundle=false;
   Directory.CreateDirectory("Builds");
   var report=BuildPipeline.BuildPlayer(new BuildPlayerOptions{
    scenes=new[]{scenePath},locationPathName="Builds/Perekupshchik-preview.apk",target=BuildTarget.Android,options=BuildOptions.Development
   });
   if(report.summary.result!=UnityEditor.Build.Reporting.BuildResult.Succeeded)throw new System.Exception("Preview build failed: "+report.summary.result);
   Debug.Log("Preview APK: "+report.summary.outputPath);
  }
 }
}
