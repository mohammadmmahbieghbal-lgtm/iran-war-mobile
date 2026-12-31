using UnityEngine;

namespace IranWar
{
    public sealed class MissionManager : MonoBehaviour
    {
        public static MissionManager Instance { get; private set; }
        public int Score { get; private set; }
        public int TargetsRemaining { get; private set; }
        private string status = "MISSION: CLEAR THE PRACTICE RANGE";

        private void Awake()
        {
            if (Instance != null && Instance != this) { Destroy(gameObject); return; }
            Instance = this;
        }

        public void RegisterTarget() { TargetsRemaining++; }

        public void TargetDestroyed()
        {
            Score += 100;
            TargetsRemaining = Mathf.Max(0, TargetsRemaining - 1);
            status = TargetsRemaining == 0 ? "MISSION COMPLETE!" : "TARGET DESTROYED  +100";
        }

        private void OnGUI()
        {
            if (Screen.width < Screen.height) return;
            float scale = Mathf.Clamp(Screen.height / 720f, .75f, 1.4f);
            GUI.skin.box.fontSize = Mathf.RoundToInt(18 * scale);
            GUI.Box(new Rect(18, 52, 255 * scale, 82 * scale),
                "SCORE: " + Score + "\nTARGETS LEFT: " + TargetsRemaining);
            GUI.Label(new Rect(18, 140, 420 * scale, 32 * scale), status);
        }
    }
}