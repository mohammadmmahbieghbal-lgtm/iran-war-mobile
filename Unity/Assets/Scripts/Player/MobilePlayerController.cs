using UnityEngine;

namespace IranWar
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class MobilePlayerController : MonoBehaviour
    {
        [SerializeField] private float moveSpeed = 5f;
        [SerializeField] private float gravity = -20f;
        [SerializeField] private float lookSensitivity = 0.12f;
        private CharacterController body;
        private Transform view;
        private Vector3 velocity;
        private int lookFinger = -1;
        private Vector2 lookDelta;
        private float pitch;

        private void Awake()
        {
            body = GetComponent<CharacterController>();
            view = GetComponentInChildren<Camera>().transform;
        }

        private void Update()
        {
            ReadTouchLook();
            float x = Input.GetAxisRaw("Horizontal");
            float z = Input.GetAxisRaw("Vertical");
            Vector3 move = transform.right * x + transform.forward * z;
            body.Move(move.normalized * moveSpeed * Time.deltaTime);

            if (body.isGrounded && velocity.y < 0) velocity.y = -2f;
            velocity.y += gravity * Time.deltaTime;
            body.Move(velocity * Time.deltaTime);

            if (lookDelta.sqrMagnitude > 0.01f)
            {
                transform.Rotate(0, lookDelta.x * lookSensitivity, 0);
                pitch = Mathf.Clamp(pitch - lookDelta.y * lookSensitivity, -75f, 75f);
                view.localRotation = Quaternion.Euler(pitch, 0, 0);
            }
            lookDelta = Vector2.zero;
        }

        private void ReadTouchLook()
        {
            for (int i = 0; i < Input.touchCount; i++)
            {
                Touch touch = Input.GetTouch(i);
                if (touch.position.x < Screen.width * 0.38f) continue;
                if (touch.phase == TouchPhase.Began && lookFinger == -1) lookFinger = touch.fingerId;
                if (touch.fingerId != lookFinger) continue;
                if (touch.phase == TouchPhase.Moved) lookDelta += touch.deltaPosition;
                if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled) lookFinger = -1;
            }
        }
    }
}
