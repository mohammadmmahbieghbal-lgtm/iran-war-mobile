using UnityEngine;

namespace IranWar
{
    public sealed class DroneController : MonoBehaviour
    {
        [SerializeField] private float moveSpeed = 13f;
        [SerializeField] private float turnSpeed = 65f;
        [SerializeField] private float missileCooldown = 1.5f;
        private float nextMissileTime;
        private int lookFinger = -1;
        private Vector2 lookDelta;
        private float pitch;

        private void Update()
        {
            ReadTouch();
            float forward = Input.GetAxisRaw("Vertical");
            float sideways = Input.GetAxisRaw("Horizontal");
            float lift = 0f;

            if (Input.GetKey(KeyCode.Space)) lift = 1f;
            if (Input.GetKey(KeyCode.LeftControl)) lift = -1f;

            transform.Translate(new Vector3(sideways, lift, forward) * moveSpeed * Time.deltaTime, Space.Self);
            transform.Rotate(Vector3.up, lookDelta.x * 0.12f + Input.GetAxis("Mouse X") * turnSpeed * Time.deltaTime);
            pitch = Mathf.Clamp(pitch - lookDelta.y * 0.12f, -35f, 35f);
            transform.localRotation = Quaternion.Euler(pitch, transform.localEulerAngles.y, -sideways * 8f);
            lookDelta = Vector2.zero;

            if (Input.GetKeyDown(KeyCode.F)) LaunchMissile();
        }

        private void ReadTouch()
        {
            for (int i = 0; i < Input.touchCount; i++)
            {
                Touch t = Input.GetTouch(i);
                if (t.position.x < Screen.width * 0.38f) continue;
                if (t.phase == TouchPhase.Began && lookFinger == -1) lookFinger = t.fingerId;
                if (t.fingerId != lookFinger) continue;
                if (t.phase == TouchPhase.Moved) lookDelta += t.deltaPosition;
                if (t.phase == TouchPhase.Ended || t.phase == TouchPhase.Canceled) lookFinger = -1;
            }
        }

        public void LaunchMissile()
        {
            if (Time.time < nextMissileTime) return;
            nextMissileTime = Time.time + missileCooldown;

            var missile = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            missile.name = "Game_Missile";
            missile.transform.position = transform.position + transform.forward * 2f;
            missile.transform.localScale = Vector3.one * 0.35f;
            var rb = missile.AddComponent<Rigidbody>();
            rb.useGravity = false;
            rb.velocity = transform.forward * 32f;
            Destroy(missile, 5f);
        }
    }
}
