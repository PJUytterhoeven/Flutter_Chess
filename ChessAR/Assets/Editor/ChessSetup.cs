using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Events;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

// Editor-hulp voor Schaak op Afstand.
// Menu bovenaan: "Chess AR"
//   1. Setup Scene              -> Board + FlutterBridge + events koppelen
//   2. Apply Android Settings   -> Player Settings zoals in de cursus
//
// Dit script doet enkel wat je anders met de hand in de Inspector doet
// (zie docs/UNITY_SETUP.md, stap 4 en 5).
public static class ChessSetup
{
    private const string DatabaseXml = "Assets/StreamingAssets/Vuforia/Chess.xml";

    [MenuItem("Chess AR/1. Setup Scene")]
    public static void SetupScene()
    {
        // --- ARCamera ---------------------------------------------------
        Camera arCamera = Object.FindObjectsByType<Camera>(FindObjectsSortMode.None)
            .FirstOrDefault(c => c.GetComponent("VuforiaBehaviour") != null);
        if (arCamera == null)
        {
            EditorUtility.DisplayDialog("Chess AR",
                "Geen Vuforia AR Camera gevonden.\n\nHierarchy > rechtsklik > Vuforia Engine > AR Camera, en probeer opnieuw.", "OK");
            return;
        }

        // Main Camera weg (de ARCamera vervangt ze)
        foreach (Camera cam in Object.FindObjectsByType<Camera>(FindObjectsSortMode.None))
        {
            if (cam != arCamera && cam.name == "Main Camera")
            {
                Undo.DestroyObjectImmediate(cam.gameObject);
            }
        }

        // --- ImageTarget ------------------------------------------------
        DefaultObserverEventHandler handler = Object.FindObjectsByType<DefaultObserverEventHandler>(FindObjectsSortMode.None)
            .FirstOrDefault(h => h.GetComponent("ImageTargetBehaviour") != null);
        if (handler == null)
        {
            EditorUtility.DisplayDialog("Chess AR",
                "Geen Image Target gevonden.\n\n" +
                "Hierarchy > rechtsklik > Vuforia Engine > Image Target.\n" +
                "Inspector: Type = From Database, Database = Chess, Image Target = chess_board_target.\n\n" +
                "Kies daarna opnieuw Chess AR > 1. Setup Scene.", "OK");
            return;
        }
        GameObject imageTarget = handler.gameObject;

        // --- Board (child van de ImageTarget) ---------------------------
        Transform boardTransform = imageTarget.transform.Find("Board");
        GameObject board = boardTransform != null ? boardTransform.gameObject : new GameObject("Board");
        if (boardTransform == null)
        {
            Undo.RegisterCreatedObjectUndo(board, "Create Board");
            board.transform.SetParent(imageTarget.transform, false);
        }
        board.transform.localPosition = Vector3.zero;
        board.transform.localRotation = Quaternion.identity;
        board.transform.localScale = Vector3.one;

        ChessBoardManager manager = board.GetComponent<ChessBoardManager>();
        if (manager == null) manager = Undo.AddComponent<ChessBoardManager>(board);

        // Het speelveld is 2/3 van de afbeelding (zie docs/chess_board_target.jpg)
        float targetWidth = ReadTargetWidth();
        manager.boardSize = targetWidth * 2f / 3f;
        manager.boardCenter = Vector3.zero;
        manager.pieceMaterial = GetOrCreatePieceMaterial();
        EditorUtility.SetDirty(manager);

        // --- FlutterBridge ---------------------------------------------
        GameObject bridgeObject = GameObject.Find("FlutterBridge");
        if (bridgeObject == null)
        {
            bridgeObject = new GameObject("FlutterBridge");
            Undo.RegisterCreatedObjectUndo(bridgeObject, "Create FlutterBridge");
        }
        ChessBridge bridge = bridgeObject.GetComponent<ChessBridge>();
        if (bridge == null) bridge = Undo.AddComponent<ChessBridge>(bridgeObject);
        bridge.board = manager;
        bridge.arCamera = arCamera;
        EditorUtility.SetDirty(bridge);

        // --- Events: On Target Found / Lost -> ChessBridge --------------
        Undo.RecordObject(handler, "Link tracking events");
        RemoveListeners(handler.OnTargetFound, bridge);
        RemoveListeners(handler.OnTargetLost, bridge);
        UnityEventTools.AddPersistentListener(handler.OnTargetFound, bridge.TargetFound);
        UnityEventTools.AddPersistentListener(handler.OnTargetLost, bridge.TargetLost);
        EditorUtility.SetDirty(handler);

        // --- Scene opslaan + in de build zetten -------------------------
        var scene = EditorSceneManager.GetActiveScene();
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene);
        if (!EditorBuildSettings.scenes.Any(s => s.path == scene.path))
        {
            EditorBuildSettings.scenes = EditorBuildSettings.scenes
                .Append(new EditorBuildSettingsScene(scene.path, true)).ToArray();
        }

        Debug.Log($"Chess AR: scene klaar. Target {targetWidth} m, speelveld {manager.boardSize:0.000} m.");
        EditorUtility.DisplayDialog("Chess AR",
            $"Scene klaar en opgeslagen.\n\nImage Target: {imageTarget.name}\nSpeelveld: {manager.boardSize:0.000} m\nFlutterBridge gekoppeld aan On Target Found / Lost.", "OK");
    }

    [MenuItem("Chess AR/2. Apply Android Settings")]
    public static void ApplyAndroidSettings()
    {
        if (EditorUserBuildSettings.activeBuildTarget != BuildTarget.Android)
        {
            if (!EditorUtility.DisplayDialog("Chess AR",
                "Het platform is nog niet Android. Nu omschakelen? (kan even duren)", "Ja", "Annuleren"))
            {
                return;
            }
            EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.Android, BuildTarget.Android);
        }

        // Instellingen uit de cursus (Flutter integration)
        PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android, ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel29;
        PlayerSettings.Android.targetSdkVersion = AndroidSdkVersions.AndroidApiLevelAuto;
        PlayerSettings.Android.applicationEntry = AndroidApplicationEntry.Activity;
        PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android, false);
        PlayerSettings.SetGraphicsAPIs(BuildTarget.Android, new[] { GraphicsDeviceType.OpenGLES3 });
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.Portrait;
        EditorUserBuildSettings.exportAsGoogleAndroidProject = true;

        AssetDatabase.SaveAssets();
        Debug.Log("Chess AR: Android-instellingen toegepast.");
        EditorUtility.DisplayDialog("Chess AR",
            "Android-instellingen toegepast:\n- IL2CPP, alleen ARM64\n- Min API 29, target Automatic\n- Entry point: Activity\n- Alleen OpenGLES3\n- Portrait\n- Export Project aan\n\nVolgende stap: Flutter Embed > Export project to Flutter app\n-> map chess/android/unityLibrary", "OK");
    }

    // Een echt materiaal-asset (URP Lit) dat in de scène gebruikt wordt,
    // zodat Unity de shader zeker meeneemt in de Android-build.
    private static Material GetOrCreatePieceMaterial()
    {
        const string path = "Assets/Materials/ChessPiece.mat";
        Material material = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (material != null) return material;

        if (!AssetDatabase.IsValidFolder("Assets/Materials"))
        {
            AssetDatabase.CreateFolder("Assets", "Materials");
        }
        Shader shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        material = new Material(shader);
        AssetDatabase.CreateAsset(material, path);
        AssetDatabase.SaveAssets();
        return material;
    }

    private static void RemoveListeners(UnityEngine.Events.UnityEvent unityEvent, Object target)
    {
        for (int i = unityEvent.GetPersistentEventCount() - 1; i >= 0; i--)
        {
            if (unityEvent.GetPersistentTarget(i) == target)
            {
                UnityEventTools.RemovePersistentListener(unityEvent, i);
            }
        }
    }

    // Breedte van de Image Target (meter) uit de Vuforia-database
    private static float ReadTargetWidth()
    {
        if (File.Exists(DatabaseXml))
        {
            Match match = Regex.Match(File.ReadAllText(DatabaseXml), "size=\"([0-9.]+)");
            if (match.Success && float.TryParse(match.Groups[1].Value,
                    System.Globalization.NumberStyles.Float,
                    System.Globalization.CultureInfo.InvariantCulture, out float width))
            {
                return width;
            }
        }
        Debug.LogWarning("Chess AR: Chess.xml niet gevonden, ik gebruik 0.30 m.");
        return 0.30f;
    }
}
