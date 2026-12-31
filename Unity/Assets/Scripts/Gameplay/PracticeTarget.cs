using UnityEngine;

namespace IranWar
{
    public sealed class PracticeTarget : MonoBehaviour
    {
        [SerializeField] private int hitPoints = 1;
        private Renderer targetRenderer;
        private Color originalColor;
        private bool destroyed;

        private void Awake()
        {
            targetRenderer = GetComponent<Renderer>();
            if (targetRenderer != null) originalColor = targetRenderer.material.color;
        }

        public void Hit()
        {
            if (destroyed) return;
            hitPoints--;
            if (hitPoints <= 0)
            {
                destroyed = true;
                if (targetRenderer != null) targetRenderer.material.color = Color.gray;
                gameObject.name = "Target_Destroyed";
                Destroy(gameObject, 1.5f);
            }
        }
    }
}
