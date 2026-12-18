using System.Collections.Generic;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

// Bouwt de 12 schaakstukken als prefabs uit Unity-primitives
// (cilinders, bollen en balken), net zoals je ze met de hand in de
// Hierarchy zou samenstellen.
//
// Menu: Chess AR > 3. Create Piece Prefabs
//
// Resultaat:
//   Assets/Prefabs/Pieces/White_King.prefab ... Black_Pawn.prefab
//   Assets/Materials/Piece_White.mat en Piece_Black.mat
// en de prefabs worden ingevuld bij ChessBoardManager (object "Board").
//
// Je kan de prefabs daarna gewoon openen en aanpassen in Unity
// (dubbelklik in de Project-view). Of vervang ze door modellen van Sketchfab.
//
// Maten: 1 eenheid = 1 vak. De root van de prefab wordt geschaald naar de
// echte grootte van een vak (boardSize / 8).
public static class ChessPieceBuilder
{
    private const string PrefabFolder = "Assets/Prefabs/Pieces";

    [MenuItem("Chess AR/3. Create Piece Prefabs")]
    public static void CreatePiecePrefabs()
    {
        ChessBoardManager manager = Object.FindFirstObjectByType<ChessBoardManager>();
        float squareSize = manager != null ? manager.boardSize / 8f : 0.025f;

        EnsureFolder("Assets/Prefabs");
        EnsureFolder(PrefabFolder);
        EnsureFolder("Assets/Materials");

        Material white = GetOrCreateMaterial("Assets/Materials/Piece_White.mat", new Color(0.95f, 0.92f, 0.85f));
        Material black = GetOrCreateMaterial("Assets/Materials/Piece_Black.mat", new Color(0.12f, 0.10f, 0.09f));

        var prefabs = new Dictionary<string, GameObject>();
        foreach (string type in new[] { "King", "Queen", "Rook", "Bishop", "Knight", "Pawn" })
        {
            prefabs["White_" + type] = BuildPrefab(type, "White", white, squareSize);
            prefabs["Black_" + type] = BuildPrefab(type, "Black", black, squareSize);
        }

        if (manager != null)
        {
            Undo.RecordObject(manager, "Assign piece prefabs");
            manager.whiteKing = prefabs["White_King"];
            manager.whiteQueen = prefabs["White_Queen"];
            manager.whiteRook = prefabs["White_Rook"];
            manager.whiteBishop = prefabs["White_Bishop"];
            manager.whiteKnight = prefabs["White_Knight"];
            manager.whitePawn = prefabs["White_Pawn"];
            manager.blackKing = prefabs["Black_King"];
            manager.blackQueen = prefabs["Black_Queen"];
            manager.blackRook = prefabs["Black_Rook"];
            manager.blackBishop = prefabs["Black_Bishop"];
            manager.blackKnight = prefabs["Black_Knight"];
            manager.blackPawn = prefabs["Black_Pawn"];
            manager.pieceScale = 1f;
            EditorUtility.SetDirty(manager);

            var scene = EditorSceneManager.GetActiveScene();
            EditorSceneManager.MarkSceneDirty(scene);
            EditorSceneManager.SaveScene(scene);
        }

        AssetDatabase.SaveAssets();
        EditorUtility.DisplayDialog("Chess AR",
            "12 prefabs gemaakt in " + PrefabFolder + "\n" +
            (manager != null ? "en ingevuld bij Board (ChessBoardManager)." : "Let op: geen ChessBoardManager gevonden in de scene, vul de prefabs zelf in.") +
            "\n\nDruk op Play om ze te bekijken, of dubbelklik een prefab om hem aan te passen.", "OK");
    }

    // ------------------------------------------------------------------
    // Opbouw van de stukken (1 eenheid = 1 vak, onderkant op y = 0)
    // ------------------------------------------------------------------

    private static GameObject BuildPrefab(string type, string color, Material material, float squareSize)
    {
        GameObject root = new GameObject(color + "_" + type);

        // Voet (zelfde voor elk stuk)
        Part(root, PrimitiveType.Cylinder, "Base", new Vector3(0, 0.06f, 0), new Vector3(0.70f, 0.06f, 0.70f));
        Part(root, PrimitiveType.Cylinder, "BaseRing", new Vector3(0, 0.15f, 0), new Vector3(0.56f, 0.03f, 0.56f));

        switch (type)
        {
            case "Pawn": BuildPawn(root); break;
            case "Rook": BuildRook(root); break;
            case "Knight": BuildKnight(root); break;
            case "Bishop": BuildBishop(root); break;
            case "Queen": BuildQueen(root); break;
            case "King": BuildKing(root); break;
        }

        // Kleur + schaal naar echte vakgrootte
        foreach (Renderer r in root.GetComponentsInChildren<Renderer>())
        {
            r.sharedMaterial = material;
        }
        root.transform.localScale = Vector3.one * squareSize;

        string path = PrefabFolder + "/" + root.name + ".prefab";
        GameObject prefab = PrefabUtility.SaveAsPrefabAsset(root, path);
        Object.DestroyImmediate(root);
        return prefab;
    }

    private static void BuildPawn(GameObject root)
    {
        Part(root, PrimitiveType.Cylinder, "Body", new Vector3(0, 0.36f, 0), new Vector3(0.30f, 0.18f, 0.30f));
        Part(root, PrimitiveType.Cylinder, "Collar", new Vector3(0, 0.56f, 0), new Vector3(0.42f, 0.03f, 0.42f));
        Part(root, PrimitiveType.Sphere, "Head", new Vector3(0, 0.74f, 0), new Vector3(0.36f, 0.36f, 0.36f));
    }

    private static void BuildRook(GameObject root)
    {
        Part(root, PrimitiveType.Cylinder, "Body", new Vector3(0, 0.50f, 0), new Vector3(0.42f, 0.32f, 0.42f));
        Part(root, PrimitiveType.Cylinder, "Top", new Vector3(0, 0.88f, 0), new Vector3(0.54f, 0.06f, 0.54f));
        // Kantelen
        Vector3 size = new Vector3(0.14f, 0.14f, 0.14f);
        Part(root, PrimitiveType.Cube, "Battlement1", new Vector3(0.18f, 1.01f, 0), size);
        Part(root, PrimitiveType.Cube, "Battlement2", new Vector3(-0.18f, 1.01f, 0), size);
        Part(root, PrimitiveType.Cube, "Battlement3", new Vector3(0, 1.01f, 0.18f), size);
        Part(root, PrimitiveType.Cube, "Battlement4", new Vector3(0, 1.01f, -0.18f), size);
    }

    private static void BuildKnight(GameObject root)
    {
        // Het paard kijkt naar +Z (richting de tegenstander)
        Part(root, PrimitiveType.Cylinder, "Body", new Vector3(0, 0.38f, 0), new Vector3(0.38f, 0.20f, 0.38f));
        Part(root, PrimitiveType.Cube, "Neck", new Vector3(0, 0.76f, -0.04f), new Vector3(0.26f, 0.50f, 0.26f), new Vector3(-15, 0, 0));
        Part(root, PrimitiveType.Cube, "Head", new Vector3(0, 0.98f, 0.12f), new Vector3(0.24f, 0.22f, 0.50f), new Vector3(20, 0, 0));
        Part(root, PrimitiveType.Cube, "Mane", new Vector3(0, 0.86f, -0.18f), new Vector3(0.10f, 0.46f, 0.08f), new Vector3(-15, 0, 0));
        Part(root, PrimitiveType.Cube, "EarLeft", new Vector3(-0.07f, 1.14f, -0.02f), new Vector3(0.06f, 0.12f, 0.06f));
        Part(root, PrimitiveType.Cube, "EarRight", new Vector3(0.07f, 1.14f, -0.02f), new Vector3(0.06f, 0.12f, 0.06f));
    }

    private static void BuildBishop(GameObject root)
    {
        Part(root, PrimitiveType.Cylinder, "Body", new Vector3(0, 0.50f, 0), new Vector3(0.32f, 0.32f, 0.32f));
        Part(root, PrimitiveType.Cylinder, "Collar", new Vector3(0, 0.84f, 0), new Vector3(0.44f, 0.03f, 0.44f));
        Part(root, PrimitiveType.Sphere, "Head", new Vector3(0, 1.06f, 0), new Vector3(0.34f, 0.46f, 0.34f));
        Part(root, PrimitiveType.Cube, "Slit", new Vector3(0, 1.12f, 0.14f), new Vector3(0.04f, 0.18f, 0.08f), new Vector3(0, 0, 30));
        Part(root, PrimitiveType.Sphere, "Tip", new Vector3(0, 1.34f, 0), new Vector3(0.10f, 0.10f, 0.10f));
    }

    private static void BuildQueen(GameObject root)
    {
        Part(root, PrimitiveType.Cylinder, "Body", new Vector3(0, 0.58f, 0), new Vector3(0.38f, 0.40f, 0.38f));
        Part(root, PrimitiveType.Cylinder, "Collar", new Vector3(0, 1.00f, 0), new Vector3(0.50f, 0.04f, 0.50f));
        Part(root, PrimitiveType.Sphere, "Head", new Vector3(0, 1.16f, 0), new Vector3(0.38f, 0.30f, 0.38f));
        // Kroon: bolletjes in een cirkel
        for (int i = 0; i < 6; i++)
        {
            float angle = i * Mathf.PI * 2f / 6f;
            Vector3 position = new Vector3(Mathf.Cos(angle) * 0.17f, 1.30f, Mathf.Sin(angle) * 0.17f);
            Part(root, PrimitiveType.Sphere, "Crown" + i, position, new Vector3(0.09f, 0.09f, 0.09f));
        }
        Part(root, PrimitiveType.Sphere, "Top", new Vector3(0, 1.36f, 0), new Vector3(0.13f, 0.13f, 0.13f));
    }

    private static void BuildKing(GameObject root)
    {
        Part(root, PrimitiveType.Cylinder, "Body", new Vector3(0, 0.62f, 0), new Vector3(0.40f, 0.44f, 0.40f));
        Part(root, PrimitiveType.Cylinder, "Collar", new Vector3(0, 1.08f, 0), new Vector3(0.52f, 0.04f, 0.52f));
        Part(root, PrimitiveType.Cylinder, "Head", new Vector3(0, 1.20f, 0), new Vector3(0.38f, 0.10f, 0.38f));
        // Kruis
        Part(root, PrimitiveType.Cube, "CrossVertical", new Vector3(0, 1.46f, 0), new Vector3(0.08f, 0.32f, 0.08f));
        Part(root, PrimitiveType.Cube, "CrossHorizontal", new Vector3(0, 1.50f, 0), new Vector3(0.24f, 0.08f, 0.08f));
    }

    // ------------------------------------------------------------------
    // Hulpfuncties
    // ------------------------------------------------------------------

    // Let op: een Unity-cilinder is 2 eenheden hoog, dus scale.y = halve hoogte.
    private static GameObject Part(GameObject parent, PrimitiveType shape, string name,
        Vector3 position, Vector3 scale, Vector3? rotation = null)
    {
        GameObject part = GameObject.CreatePrimitive(shape);
        part.name = name;
        part.transform.SetParent(parent.transform, false);
        part.transform.localPosition = position;
        part.transform.localScale = scale;
        part.transform.localRotation = Quaternion.Euler(rotation ?? Vector3.zero);
        return part;
    }

    private static Material GetOrCreateMaterial(string path, Color color)
    {
        Material material = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (material == null)
        {
            Shader shader = Shader.Find("Universal Render Pipeline/Lit");
            if (shader == null) shader = Shader.Find("Standard");
            material = new Material(shader);
            AssetDatabase.CreateAsset(material, path);
        }
        material.color = color;
        if (material.HasProperty("_BaseColor")) material.SetColor("_BaseColor", color);
        if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", 0.6f);
        EditorUtility.SetDirty(material);
        return material;
    }

    private static void EnsureFolder(string path)
    {
        if (AssetDatabase.IsValidFolder(path)) return;
        string parent = System.IO.Path.GetDirectoryName(path).Replace('\\', '/');
        string name = System.IO.Path.GetFileName(path);
        AssetDatabase.CreateFolder(parent, name);
    }
}
