using UnityEngine;

namespace IranWar
{
    [RequireComponent(typeof(Rigidbody))]
    public sealed class GameMissile : MonoBehaviour
    {
        [SerializeField] private float lifetime = 6f;
        private void Start() { Destroy(gameObject, lifetime); }

        private void OnCollisionEnter(Collision collision)
        {
            var target = collision.collider.GetComponentInParent<PracticeTarget>();
            if (target != null) target.Hit();
            Destroy(gameObject);
        }
    }
}
