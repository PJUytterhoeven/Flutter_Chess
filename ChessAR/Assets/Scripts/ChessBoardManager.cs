using System.Collections;
using System.Collections.Generic;
using UnityEngine;

// Beheert het 3D-schaakbord boven de Image Target:
// - maakt een raster van 8x8 vakken (BoardSquare) met een collider (voor raycasts)
// - zet de stukken volgens een FEN-string
// - laat een zet bewegen (sprongetje over het bord)
// - laat mogelijke zetten oplichten
//
// Zet dit script op een leeg GameObject "Board" als child van de ImageTarget.
// Coördinaten (lokaal t.o.v. de ImageTarget, in meter):
//   X = lijnen a..h (links -> rechts), Z = rijen 1..8 (onder -> boven)
//   a1 ligt linksonder als je de geprinte afbeelding rechtop bekijkt.
public class ChessBoardManager : MonoBehaviour
{
    [Header("Board Settings")]
    [Tooltip("Breedte van het 8x8-speelveld (zonder rand), in dezelfde eenheid als de Image Target (meter).")]
    public float boardSize = 0.24f;
    [Tooltip("Verschuiving van het midden van het speelveld t.o.v. het midden van de Image Target.")]
    public Vector3 boardCenter = Vector3.zero;

    [Header("Piece Prefabs (leeg = eenvoudige placeholder-vormen)")]
    public GameObject whiteKing;
    public GameObject whiteQueen;
    public GameObject whiteRook;
    public GameObject whiteBishop;
    public GameObject whiteKnight;
    public GameObject whitePawn;
    public GameObject blackKing;
    public GameObject blackQueen;
    public GameObject blackRook;
    public GameObject blackBishop;
    public GameObject blackKnight;
    public GameObject blackPawn;
    [Tooltip("Schaal van de stukken (pas aan aan je modellen).")]
    public float pieceScale = 1f;

    [Header("Material")]
    [Tooltip("Materiaal voor placeholder-stukken en vakken. Wordt ingevuld door Chess AR > 1. Setup Scene. Zo komt de shader zeker mee in de build.")]
    public Material pieceMaterial;

    [Header("Highlight Colors")]
    public Color selectedColor = new Color(0.2f, 0.8f, 0.2f);
    public Color targetColor = new Color(1f, 0.85f, 0.2f);

    [Header("Animation")]
    public float moveDuration = 0.6f;
    public float jumpHeight = 0.03f;

    private readonly Dictionary<string, BoardSquare> squares = new Dictionary<string, BoardSquare>();
    private readonly Dictionary<string, ChessPiece> pieces = new Dictionary<string, ChessPiece>();
    private readonly Dictionary<char, GameObject> prefabs = new Dictionary<char, GameObject>();
    private Coroutine moveRoutine;

    private const string Files = "abcdefgh";

    // Is het bord zichtbaar (door Vuforia herkend)?
    private bool isVisible = false;

    // Voor debug-info naar Flutter
    public int PieceCount => pieces.Count;

    void Awake()
    {
        prefabs.Add('K', whiteKing);
        prefabs.Add('Q', whiteQueen);
        prefabs.Add('R', whiteRook);
        prefabs.Add('B', whiteBishop);
        prefabs.Add('N', whiteKnight);
        prefabs.Add('P', whitePawn);
        prefabs.Add('k', blackKing);
        prefabs.Add('q', blackQueen);
        prefabs.Add('r', blackRook);
        prefabs.Add('b', blackBishop);
        prefabs.Add('n', blackKnight);
        prefabs.Add('p', blackPawn);

        CreateSquares();
    }

    // ------------------------------------------------------------------
    // Raster
    // ------------------------------------------------------------------

    private float SquareSize => boardSize / 8f;

    // "e4" -> lokale positie (midden van het vak)
    public Vector3 SquareToLocalPosition(string square)
    {
        int file = Files.IndexOf(square[0]);
        int rank = square[1] - '1';
        float x = -boardSize / 2f + SquareSize * (file + 0.5f);
        float z = -boardSize / 2f + SquareSize * (rank + 0.5f);
        return boardCenter + new Vector3(x, 0, z);
    }

    // Lokale positie -> "e4" (of null als je naast het bord tikt)
    public string LocalPositionToSquare(Vector3 localPosition)
    {
        Vector3 p = localPosition - boardCenter;
        int file = Mathf.FloorToInt((p.x + boardSize / 2f) / SquareSize);
        int rank = Mathf.FloorToInt((p.z + boardSize / 2f) / SquareSize);
        if (file < 0 || file > 7 || rank < 0 || rank > 7) return null;
        return Files[file].ToString() + (rank + 1);
    }

    private void CreateSquares()
    {
        for (int file = 0; file < 8; file++)
        {
            for (int rank = 0; rank < 8; rank++)
            {
                string name = Files[file].ToString() + (rank + 1);

                // Quad die plat op het bord ligt
                GameObject quad = GameObject.CreatePrimitive(PrimitiveType.Quad);
                quad.name = "Square_" + name;
                quad.transform.SetParent(transform, false);
                quad.transform.localPosition = SquareToLocalPosition(name) + new Vector3(0, 0.001f, 0);
                quad.transform.localRotation = Quaternion.Euler(90, 0, 0);
                quad.transform.localScale = new Vector3(SquareSize * 0.95f, SquareSize * 0.95f, 1);

                // MeshCollider van de quad vervangen door een dunne BoxCollider (betere raycast)
                Destroy(quad.GetComponent<MeshCollider>());
                BoxCollider box = quad.AddComponent<BoxCollider>();
                box.size = new Vector3(1, 1, 0.01f);

                if (pieceMaterial != null) quad.GetComponent<Renderer>().sharedMaterial = pieceMaterial;

                BoardSquare boardSquare = quad.AddComponent<BoardSquare>();
                boardSquare.squareName = name;
                squares.Add(name, boardSquare);
            }
        }
    }

    // ------------------------------------------------------------------
    // Stukken
    // ------------------------------------------------------------------

    // Zet alle stukken volgens de FEN. Stukken die al goed staan blijven staan.
    public void SetPosition(string fen)
    {
        StopMove();
        Dictionary<string, char> wanted = ParseFen(fen);

        // 1. Stukken weghalen die er niet (meer) horen
        List<string> toRemove = new List<string>();
        foreach (var pair in pieces)
        {
            if (!wanted.TryGetValue(pair.Key, out char type) || type != pair.Value.pieceType)
            {
                toRemove.Add(pair.Key);
            }
        }
        foreach (string square in toRemove)
        {
            Destroy(pieces[square].gameObject);
            pieces.Remove(square);
        }

        // 2. Ontbrekende stukken plaatsen
        foreach (var pair in wanted)
        {
            if (!pieces.ContainsKey(pair.Key))
            {
                pieces.Add(pair.Key, CreatePiece(pair.Value, pair.Key));
            }
        }
    }

    // Laat de zet (bv. "e2e4" of "e7e8q") bewegen en zet daarna alles volgens de FEN
    // (zo kloppen slaan, rokade, en-passant en promotie altijd).
    public void AnimateMove(string uci, string fen)
    {
        StopMove();
        string from = uci.Substring(0, 2);
        string to = uci.Substring(2, 2);

        if (!pieces.ContainsKey(from))
        {
            SetPosition(fen);
            return;
        }
        moveRoutine = StartCoroutine(MovePiece(from, to, fen));
    }

    private IEnumerator MovePiece(string from, string to, string fen)
    {
        ChessPiece piece = pieces[from];
        pieces.Remove(from);

        // Geslagen stuk weghalen
        if (pieces.TryGetValue(to, out ChessPiece captured))
        {
            Destroy(captured.gameObject);
            pieces.Remove(to);
        }

        Vector3 start = SquareToLocalPosition(from);
        Vector3 end = SquareToLocalPosition(to);
        float time = 0;

        while (time < moveDuration)
        {
            time += Time.deltaTime;
            float t = Mathf.Clamp01(time / moveDuration);
            // Rechte lijn + sinus voor een sprongetje
            Vector3 position = Vector3.Lerp(start, end, t);
            position.y += Mathf.Sin(t * Mathf.PI) * jumpHeight;
            piece.transform.localPosition = position;
            yield return null;
        }

        piece.transform.localPosition = end;
        piece.square = to;
        pieces[to] = piece;
        moveRoutine = null;

        SetPosition(fen);
    }

    private void StopMove()
    {
        if (moveRoutine != null)
        {
            StopCoroutine(moveRoutine);
            moveRoutine = null;
            // Stukken kunnen nu half verplaatst zijn: alles opnieuw opbouwen
            ClearPieces();
        }
    }

    private ChessPiece CreatePiece(char type, string square)
    {
        GameObject prefab = prefabs[type];
        GameObject go = prefab != null ? Instantiate(prefab) : CreatePlaceholder(type);

        go.name = type + "_" + square;
        go.transform.SetParent(transform, false);
        go.transform.localPosition = SquareToLocalPosition(square);
        // Zwarte stukken kijken naar wit
        go.transform.localRotation = char.IsUpper(type) ? Quaternion.identity : Quaternion.Euler(0, 180, 0);
        go.transform.localScale *= pieceScale;

        // Collider nodig voor de raycast (tik op een stuk)
        if (go.GetComponentInChildren<Collider>() == null)
        {
            go.AddComponent<BoxCollider>();
        }

        ChessPiece piece = go.AddComponent<ChessPiece>();
        piece.pieceType = type;
        piece.square = square;

        // Nieuw stuk terwijl het bord niet gezien wordt? Dan nog niet tonen.
        SetRenderersEnabled(go, isVisible);
        return piece;
    }

    // Eenvoudige vormen zolang je nog geen 3D-modellen hebt
    private GameObject CreatePlaceholder(char type)
    {
        float s = SquareSize;
        PrimitiveType shape;
        Vector3 size;

        switch (char.ToLower(type))
        {
            case 'k': shape = PrimitiveType.Capsule; size = new Vector3(0.6f, 0.9f, 0.6f); break;
            case 'q': shape = PrimitiveType.Capsule; size = new Vector3(0.6f, 0.8f, 0.6f); break;
            case 'r': shape = PrimitiveType.Cube; size = new Vector3(0.6f, 0.9f, 0.6f); break;
            case 'b': shape = PrimitiveType.Capsule; size = new Vector3(0.45f, 0.65f, 0.45f); break;
            case 'n': shape = PrimitiveType.Cube; size = new Vector3(0.4f, 1.1f, 0.7f); break;
            default: shape = PrimitiveType.Cylinder; size = new Vector3(0.45f, 0.3f, 0.45f); break;
        }

        GameObject root = new GameObject();
        GameObject body = GameObject.CreatePrimitive(shape);
        body.transform.SetParent(root.transform, false);
        body.transform.localScale = size * s;
        // Primitives hebben hun midden in het midden: optillen zodat ze op het bord staan
        float height = shape == PrimitiveType.Cube ? size.y : size.y * 2f;
        body.transform.localPosition = new Vector3(0, height * s / 2f, 0);
        Renderer bodyRenderer = body.GetComponent<Renderer>();
        if (pieceMaterial != null) bodyRenderer.sharedMaterial = pieceMaterial;
        bodyRenderer.material.color = char.IsUpper(type) ? new Color(0.95f, 0.92f, 0.85f) : new Color(0.15f, 0.12f, 0.1f);
        return root;
    }

    public void ClearPieces()
    {
        foreach (var piece in pieces.Values)
        {
            if (piece != null) Destroy(piece.gameObject);
        }
        pieces.Clear();
    }

    public void ClearBoard()
    {
        if (moveRoutine != null)
        {
            StopCoroutine(moveRoutine);
            moveRoutine = null;
        }
        ClearPieces();
        ShowHighlights(null, new List<string>());
    }

    // ------------------------------------------------------------------
    // Highlights
    // ------------------------------------------------------------------

    private string highlightFrom;
    private List<string> highlightTargets = new List<string>();

    public void ShowHighlights(string from, List<string> targets)
    {
        highlightFrom = from;
        highlightTargets = targets;
        foreach (var pair in squares)
        {
            if (!isVisible)
            {
                pair.Value.SetHighlight(false, Color.clear);
            }
            else if (pair.Key == from)
            {
                pair.Value.SetHighlight(true, selectedColor);
            }
            else if (targets.Contains(pair.Key))
            {
                pair.Value.SetHighlight(true, targetColor);
            }
            else
            {
                pair.Value.SetHighlight(false, Color.clear);
            }
        }
    }

    // Stukken tonen/verbergen (aangeroepen door ChessBridge bij Target Found/Lost)
    public void SetVisible(bool visible)
    {
        isVisible = visible;
        foreach (ChessPiece piece in pieces.Values)
        {
            if (piece != null) SetRenderersEnabled(piece.gameObject, visible);
        }
        if (!visible)
        {
            foreach (BoardSquare square in squares.Values)
            {
                square.SetHighlight(false, Color.clear);
            }
        }
    }

    private static void SetRenderersEnabled(GameObject go, bool enabled)
    {
        foreach (Renderer r in go.GetComponentsInChildren<Renderer>(true))
        {
            r.enabled = enabled;
        }
        foreach (Collider c in go.GetComponentsInChildren<Collider>(true))
        {
            c.enabled = enabled;
        }
    }

    // Vuforia zet bij "Target Found" ALLE renderers onder de ImageTarget aan
    // (ook de onzichtbare vakken). Daarom zetten we de highlights daarna opnieuw.
    public void RefreshHighlights()
    {
        ShowHighlights(highlightFrom, highlightTargets);
    }

    // ------------------------------------------------------------------
    // FEN
    // ------------------------------------------------------------------

    // "rnbqkbnr/pppppppp/8/..." -> { "a8": 'r', "b8": 'n', ... }
    public static Dictionary<string, char> ParseFen(string fen)
    {
        var result = new Dictionary<string, char>();
        string placement = fen.Split(' ')[0];
        string[] rows = placement.Split('/');

        for (int r = 0; r < 8 && r < rows.Length; r++)
        {
            int rank = 8 - r;
            int file = 0;
            foreach (char c in rows[r])
            {
                if (char.IsDigit(c))
                {
                    file += c - '0';
                }
                else
                {
                    result[Files[file].ToString() + rank] = c;
                    file++;
                }
            }
        }
        return result;
    }
}
