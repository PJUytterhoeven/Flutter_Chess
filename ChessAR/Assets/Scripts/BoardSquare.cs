using UnityEngine;

// Eén vak van het 8x8-raster boven de Image Target (bv. "e4").
// Wordt automatisch aangemaakt door ChessBoardManager.
public class BoardSquare : MonoBehaviour
{
    public string squareName;

    private Renderer squareRenderer;

    void Awake()
    {
        squareRenderer = GetComponent<Renderer>();
        SetHighlight(false, Color.clear);
    }

    // Vak oplichten (mogelijke zet) of weer onzichtbaar maken
    public void SetHighlight(bool on, Color color)
    {
        if (squareRenderer == null) return;

        squareRenderer.enabled = on;
        if (on)
        {
            squareRenderer.material.color = color;
        }
    }
}
