using System.Collections.Generic;
using Newtonsoft.Json.Linq;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.EnhancedTouch;
using UnityEngine.Scripting;
using Touch = UnityEngine.InputSystem.EnhancedTouch.Touch;

// Brug tussen Flutter en Unity (zelfde opbouw als MatchMakerBridge in workshop 3).
// Zet dit script op een leeg GameObject met de naam "FlutterBridge".
//
// Flutter -> Unity (sendToUnity("FlutterBridge", methode, data)):
//   RequestReady(sessionId)
//   LoadGame({ sessionId, fen, myColor, lastMove, animate })
//   ShowMoves({ sessionId, from, targets: [...] })
//   ClearSession(sessionId)
//
// Unity -> Flutter (SendToFlutter.Send(json)), altijd met type + sessionId:
//   ready
//   tracking      { found }
//   squareTapped  { square }
//   error         { message }
//
// De schaakregels zitten in Flutter: Unity toont enkel het bord
// en geeft door op welk vak getikt werd.
[Preserve]
public class ChessBridge : MonoBehaviour
{
    [Header("References")]
    public ChessBoardManager board;
    [Tooltip("De Vuforia ARCamera. Leeg = Camera.main")]
    public Camera arCamera;

    private string sessionId = "";
    private bool boardTracked = false;
    private string currentFen = "";

    void OnEnable()
    {
        // Nodig om touches uit te lezen met het New Input System
        EnhancedTouchSupport.Enable();
    }

    void OnDisable()
    {
        EnhancedTouchSupport.Disable();
    }

    void Awake()
    {
        // Enkel tonen als Vuforia het bord echt ziet (TRACKED).
        // Standaard blijft de inhoud ook zichtbaar bij EXTENDED_TRACKED / LIMITED,
        // waardoor de stukken op je scherm blijven als je wegkijkt.
        foreach (DefaultObserverEventHandler handler in FindObjectsByType<DefaultObserverEventHandler>(FindObjectsSortMode.None))
        {
            handler.StatusFilter = DefaultObserverEventHandler.TrackingStatusFilter.Tracked;
        }
    }

    void Start()
    {
        if (arCamera == null)
        {
            arCamera = Camera.main;
        }

#if UNITY_EDITOR
        // Testen in de Editor (Play + webcam) zonder Flutter: beginstelling tonen
        board.SetPosition("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1");
#endif
    }

    // ------------------------------------------------------------------
    // Berichten van Flutter
    // ------------------------------------------------------------------

    [Preserve]
    public void RequestReady(string newSession)
    {
        if (newSession != sessionId)
        {
            // Nieuwe sessie (ander spel geopend): alles leegmaken
            sessionId = newSession;
            currentFen = "";
            board.ClearBoard();
        }
        Emit("ready");
        EmitTracking();
    }

    [Preserve]
    public void LoadGame(string json)
    {
        JObject data = JObject.Parse(json);
        if ((string)data["sessionId"] != sessionId) return;

        string fen = (string)data["fen"];
        string lastMove = (string)data["lastMove"];
        bool animate = (bool?)data["animate"] ?? false;

        try
        {
            if (animate && !string.IsNullOrEmpty(lastMove) && currentFen != "")
            {
                // Zet van de tegenstander (of jezelf) laten bewegen
                board.AnimateMove(lastMove, fen);
            }
            else
            {
                board.SetPosition(fen);
            }
            currentFen = fen;
            Emit("status", new JObject { ["message"] = "LoadGame ok" });
        }
        catch (System.Exception e)
        {
            // Fout doorsturen naar Flutter (zichtbaar in de flutter run-console)
            Emit("error", new JObject { ["message"] = "LoadGame: " + e.Message });
        }
    }

    [Preserve]
    public void ShowMoves(string json)
    {
        JObject data = JObject.Parse(json);
        if ((string)data["sessionId"] != sessionId) return;

        string from = (string)data["from"];
        List<string> targets = data["targets"]?.ToObject<List<string>>() ?? new List<string>();
        board.ShowHighlights(from, targets);
    }

    [Preserve]
    public void ClearSession(string oldSession)
    {
        if (oldSession != sessionId) return;
        sessionId = "";
        currentFen = "";
        board.ClearBoard();
    }

    // ------------------------------------------------------------------
    // Vuforia: koppel in de Inspector bij de ImageTarget
    // (DefaultObserverEventHandler > On Target Found / On Target Lost)
    // ------------------------------------------------------------------

    public void TargetFound()
    {
        boardTracked = true;
        board.SetVisible(true);
        board.RefreshHighlights();
        EmitTracking();

        // Debug-info: hoeveel stukken, hoe groot en hoe ver staat het bord
        Transform t = board.transform;
        ChessPiece firstPiece = board.GetComponentInChildren<ChessPiece>(true);
        Renderer first = firstPiece != null ? firstPiece.GetComponentInChildren<Renderer>(true) : null;
        string info = "pieces=" + board.PieceCount
            + " boardScale=" + t.lossyScale.x.ToString("F3")
            + " boardSize=" + board.boardSize.ToString("F3")
            + " dist=" + (arCamera != null ? Vector3.Distance(arCamera.transform.position, t.position).ToString("F2") : "?")
            + " firstRenderer=" + (first != null ? first.name + " enabled=" + first.enabled + " active=" + first.gameObject.activeInHierarchy + " size=" + first.bounds.size.y.ToString("F3") + " shader=" + (first.sharedMaterial != null ? first.sharedMaterial.shader.name : "null") : "none");
        Emit("status", new JObject { ["message"] = info });
    }

    public void TargetLost()
    {
        boardTracked = false;
        board.SetVisible(false);
        EmitTracking();
    }

    // ------------------------------------------------------------------
    // Tikken op het bord (raycast)
    // ------------------------------------------------------------------

    void Update()
    {
        if (sessionId == "" || !boardTracked || arCamera == null) return;

        if (!TryGetTap(out Vector2 point)) return;

        Ray ray = arCamera.ScreenPointToRay(point);
        if (Physics.Raycast(ray, out RaycastHit hit))
        {
            string square = null;

            // Tik op een stuk?
            ChessPiece piece = hit.transform.GetComponentInParent<ChessPiece>();
            if (piece != null)
            {
                square = piece.square;
            }
            else
            {
                // Tik op een vak?
                BoardSquare boardSquare = hit.transform.GetComponent<BoardSquare>();
                if (boardSquare != null)
                {
                    square = boardSquare.squareName;
                }
            }

            if (square != null)
            {
                Emit("squareTapped", new JObject { ["square"] = square });
            }
        }
    }

    private bool TryGetTap(out Vector2 point)
    {
        point = Vector2.zero;

#if UNITY_EDITOR
        // In de Editor: klikken met de muis
        if (Mouse.current != null && Mouse.current.leftButton.wasPressedThisFrame)
        {
            point = Mouse.current.position.ReadValue();
            return true;
        }
#endif
        foreach (Touch touch in Touch.activeTouches)
        {
            if (touch.phase == UnityEngine.InputSystem.TouchPhase.Began)
            {
                point = touch.screenPosition;
                return true;
            }
        }
        return false;
    }

    // ------------------------------------------------------------------
    // Berichten naar Flutter
    // ------------------------------------------------------------------

    private void EmitTracking()
    {
        Emit("tracking", new JObject { ["found"] = boardTracked });
    }

    private void Emit(string type, JObject extra = null)
    {
        JObject message = new JObject
        {
            ["type"] = type,
            ["sessionId"] = sessionId,
        };
        if (extra != null)
        {
            message.Merge(extra);
        }

        string json = message.ToString();
#if UNITY_EDITOR
        Debug.Log("To Flutter: " + json);
#else
        SendToFlutter.Send(json);
#endif
    }
}
