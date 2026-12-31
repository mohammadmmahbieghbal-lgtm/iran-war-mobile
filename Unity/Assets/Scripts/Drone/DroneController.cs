using UnityEngine;

namespace IranWar
{
    public sealed class DroneController : MonoBehaviour
    {
        [SerializeField] private float moveSpeed = 13f;
        [SerializeField] private float turnSpeed = 90f;
        [SerializeField] private float lookSensitivity = 0.12f;
        [SerializeField] private float missileCooldown = 1.5f;
        private float nextMissileTime;
        private int moveFinger = -1, lookFinger = -1;
        private Vector2 moveInput, lookDelta;
        private float liftInput, pitch, yaw;
        private Camera droneCamera;

        private void Awake()
        {
            droneCamera = GetComponentInChildren<Camera>();
            yaw = transform.eulerAngles.y;
        }

        public void ApplyProfile(float speed, float rotation, float cooldown)
        {
            moveSpeed = speed;
            turnSpeed = rotation;
            missileCooldown = cooldown;
        }

        private void Update()
        {
            ReadTouchInput();
            float forward = Mathf.Abs(moveInput.y) > .01f ? moveInput.y : Input.GetAxisRaw("Vertical");
            float sideways = Mathf.Abs(moveInput.x) > .01f ? moveInput.x : Input.GetAxisRaw("Horizontal");
            float lift = liftInput;
            if (Input.GetKey(KeyCode.Space)) lift = 1f;
            if (Input.GetKey(KeyCode.LeftControl)) lift = -1f;

            yaw += lookDelta.x * lookSensitivity + Input.GetAxis("Mouse X") * turnSpeed * Time.deltaTime;
            pitch = Mathf.Clamp(pitch - lookDelta.y * lookSensitivity, -45f, 45f);
            transform.rotation = Quaternion.Euler(pitch, yaw, -sideways * 8f);
            transform.Translate(new Vector3(sideways, lift, forward) * moveSpeed * Time.deltaTime, Space.Self);
            lookDelta = Vector2.zero;
            if (Input.GetKeyDown(KeyCode.F)) LaunchMissile();
        }

        private void ReadTouchInput()
        {
            for (int i = 0; i < Input.touchCount; i++)
            {
                Touch t = Input.GetTouch(i);
                if (t.position.x < Screen.width * .42f)
                {
                    if (t.phase == TouchPhase.Began && moveFinger == -1) moveFinger = t.fingerId;
                    if (t.fingerId == moveFinger)
                    {
                        Vector2 center = new Vector2(Screen.width * .19f, Screen.height * .18f);
                        moveInput = Vector2.ClampMagnitude((t.position - center) / (Screen.height * .12f), 1f);
                        if (t.phase == TouchPhase.Ended || t.phase == TouchPhase.Canceled)
                        { moveFinger = -1; moveInput = Vector2.zero; }
                    }
                }
                else if (t.position.x < Screen.width - 175f && t.position.y > 150f)
                {
                    if (t.phase == TouchPhase.Began && lookFinger == -1) lookFinger = t.fingerId;
                    if (t.fingerId == lookFinger)
                    {
                        if (t.phase == TouchPhase.Moved) lookDelta += t.deltaPosition;
                        if (t.phase == TouchPhase.Ended || t.phase == TouchPhase.Canceled) lookFinger = -1;
                    }
                }
            }
        }

        public void SetLift(float value) { liftInput = Mathf.Clamp(value, -1f, 1f); }

        public void LaunchMissile()
        {
            if (Time.time < nextMissileTime) return;
            nextMissileTime = Time.time + missileCooldown;
            Vector3 direction = droneCamera != null ? droneCamera.transform.forward : transform.forward;
            Vector3 origin = droneCamera != null ? droneCamera.transform.position + direction * 1.5f : transform.position + direction * 2f;
            var missile = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            missile.name = "Game_Missile";
            missile.transform.position = origin;
            missile.transform.localScale = Vector3.one * .35f;
            var rb = missile.AddComponent<Rigidbody>();
            rb.useGravity = false;
            rb.velocity = direction * 32f;
            missile.AddComponent<GameMissile>();
        }

        private void OnGUI()
        {
            if (Screen.width < Screen.height) return;
            float s = Mathf.Clamp(Screen.height / 720f, .75f, 1.5f);
            GUI.skin.button.fontSize = Mathf.RoundToInt(22 * s);
            GUI.skin.box.fontSize = Mathf.RoundToInt(16 * s);
            float x = Screen.width * .19f, y = Screen.height * .18f, radius = Screen.height * .12f;
            GUI.Box(new Rect(x - radius, y - radius, radius * 2, radius * 2), "MOVE");
            float bx = Screen.width - 155 * s, bw = 125 * s, bh = 55 * s;
            if (GUI.RepeatButton(new Rect(bx, Screen.height - 190 * s, bw, bh), "UP")) SetLift(1f);
            else if (GUI.RepeatButton(new Rect(bx, Screen.height - 125 * s, bw, bh), "DOWN")) SetLift(-1f);
            else SetLift(0f);
            if (GUI.Button(new Rect(bx, Screen.height - 65 * s, bw, bh), "MISSILE")) LaunchMissile();
            GUI.Label(new Rect(18, 12, 360, 35), "DRONE CONTROL  |  RIGHT SIDE: LOOK");
        }
    }
}