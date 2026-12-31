using UnityEngine;

namespace IranWar
{
    public sealed class PracticeTarget : MonoBehaviour
    {
        [SerializeField] private int hitPoints = 1;
        private Renderer targetRenderer;
        private bool destroyed;

        private void Awake() { targetRenderer = GetComponent<Renderer>(); }

        public void Hit()
        {
            if (destroyed) return;
            hitPoints--;
            if (hitPoints <= 0)
            {
                destroyed = true;
                if (targetRenderer != null) targetRenderer.material.color = Color.gray;
                if (MissionManager.Instance != null) MissionManager.Instance.TargetDestroyed();
                gameObject.name = "Target_Destroyed";
                Destroy(gameObject, 1.5f);
            }
        }
    }
}