using System;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditor.Build.Reporting;
using UnityEngine;
using SnookerCareer.UnityMatch;

public static class MatchBuild
{
    const string ScenePath="Assets/Match/Practice.unity";
    [MenuItem("Snooker Career/Create Unity practice scene")]
    public static void PrepareScene()
    {
        var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
        new GameObject("Unity Match").AddComponent<MatchPractice>();
        EditorSceneManager.SaveScene(scene,ScenePath);
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(ScenePath,true)};
    }
    public static void Verify()
    {
        var t=new PlanarTable();t.Rack();
        if(t.Balls.Count!=22)throw new Exception("Rack count");
        var states=new[]{new BallState{value=0,x=-.5f,y=0},new BallState{value=1,x=0,y=0}};
        t.Load(states);
        var a=t.Aim(Vector2.right,2,1);var b=t.Aim(Vector2.right,2,-1);
        if(a.target!=1||a.whiteEnd.x<=a.contact.x||b.whiteEnd.x>=b.contact.x)throw new Exception("Spin guide regression");
        var req=new StrokeRequest{matchId="test",strokeId="1",balls=states,aimX=1,power=2,follow=-.8f};
        var result=PlanarTable.Resolve(req);
        if(result.firstHit!=1||result.balls[0].x>=-.0525f||result.ticks<=0)throw new Exception("Stroke physics regression");
        if(states[0].x!=-.5f)throw new Exception("Input mutated");
        Debug.Log("Unity shot-engine regression checks passed");
    }
    public static void BuildAndroid()
    {
        Verify();PrepareScene();
        PlayerSettings.companyName="Marios Kolonias";
        PlayerSettings.productName="Snooker Career Unity Practice";
        PlayerSettings.SetApplicationIdentifier(UnityEditor.Build.NamedBuildTarget.Android,"com.mkolonias.snookercareer.unitypractice");
        PlayerSettings.defaultInterfaceOrientation=UIOrientation.LandscapeLeft;
        PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64;
        PlayerSettings.SetScriptingBackend(UnityEditor.Build.NamedBuildTarget.Android,ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.minSdkVersion=AndroidSdkVersions.AndroidApiLevel26;
        EditorUserBuildSettings.buildAppBundle=false;
        Directory.CreateDirectory("Build");
        var report=BuildPipeline.BuildPlayer(new[]{ScenePath},"Build/snooker-unity-practice.apk",BuildTarget.Android,BuildOptions.Development);
        if(report.summary.result!=BuildResult.Succeeded)throw new Exception("Unity Android build failed");
    }
}
