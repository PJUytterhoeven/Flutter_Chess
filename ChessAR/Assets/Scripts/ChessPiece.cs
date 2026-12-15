using UnityEngine;

// Info over een schaakstuk in de scène.
// Wordt automatisch toegevoegd door ChessBoardManager.
public class ChessPiece : MonoBehaviour
{
    // FEN-letter: hoofdletter = wit (K, Q, R, B, N, P), kleine letter = zwart
    public char pieceType;

    // Vak waarop het stuk staat, bv. "e2"
    public string square;
}
