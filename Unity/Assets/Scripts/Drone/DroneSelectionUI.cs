using UnityEngine;

namespace IranWar
{
    public sealed class DroneSelectionUI : MonoBehaviour
    {
        private DroneController controller;
        private int selected;

        private static readonly string[] Names = { "SCOUT", "RANGER", "HEAVY" };
        private static readonly string[] Details =
        {
            "Fast flight  |  agile turning",
            "Balanced speed  |  balanced turning",
            "Slower flight  |  steady handling"
        };
        private static readonly float[] Speeds = { 18f, 13f, 9f };
        private static readonly float[] Turns = { 125f, 90f, 65f };
        private static readonly float[] Cooldowns = { 2.2f, 1.5f, 1.0f };

        public void Initialize(DroneController target)
        {
            controller = target;
            Select(1);
        }

        private void Select(int index)
        {
            selected = index;
            if (controller != null)
                controller.ApplyProfile(Speeds[index], Turns[index], Cooldowns[index]);
        }

        private void OnGUI()
        {
            if (Screen.width < Screen.height) return;
            float scale = Mathf.Clamp(Screen.height / 720f, .75f, 1.35f);
            float width = 210f * scale;
            float height = 82f * scale;
            float x = Screen.width - width - 18f;
            float y = 18f;
            GUI.Box(new Rect(x, y, width, 30f * scale), "DRONE SELECT");
            for (int i = 0; i < Names.Length; i++)
            {
                int index = i;
                Rect button = new Rect(x, y + (35f + i * (height + 5f)) * scale, width, height);
                string label = (selected == i ? "> " : "") + Names[i] + "\n" + Details[i];
                if (GUI.Button(button, label)) Select(index);
            }
        }
    }
}