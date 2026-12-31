using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace IranWar.Editor
{
    // Ensures CI has a real scene in Build Settings before Android export.
    public sealed class PrepareAndroidBuild : IPreprocessBuildWithReport
    {
        public int callbackOrder => 0;

        public void OnPreprocessBuild(BuildReport report)
        {
            const string folder = "Assets/Scenes";
            const string scenePath = folder + "/GeneratedMain.unity";

            if (!AssetDatabase.IsValidFolder(folder))
                AssetDatabase.CreateFolder("Assets", "Scenes");

            var existing = AssetDatabase.LoadAssetAtPath<SceneAsset>(scenePath);
            if (existing == null)
            {
                var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
                var bootstrap = new GameObject("GameBootstrap");
                bootstrap.AddComponent<IranWar.GameBootstrap>();
                EditorSceneManager.SaveScene(scene, scenePath);
                AssetDatabase.SaveAssets();
            }

            EditorBuildSettings.scenes = new[]
            {
                new EditorBuildSettingsScene(scenePath, true)
            };
        }
    }
}
