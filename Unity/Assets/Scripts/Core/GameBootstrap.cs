using UnityEngine;

namespace IranWar
{
    public sealed class GameBootstrap : MonoBehaviour
    {
        private void Start()
        {
            Application.targetFrameRate = 60;
            QualitySettings.vSyncCount = 0;
            BuildIsland();
            BuildPlayerBase();
            BuildDrone();
            BuildLighting();
        }

        private void BuildIsland()
        {
            var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
            ground.name = "Open_War_Island";
            ground.transform.localScale = new Vector3(24f, 1f, 24f);
            ground.GetComponent<Renderer>().material = MakeMaterial(new Color(0.24f, 0.31f, 0.22f));

            for (int i = 0; i < 22; i++)
            {
                var terrain = GameObject.CreatePrimitive(i % 3 == 0 ? PrimitiveType.Cylinder : PrimitiveType.Cube);
                terrain.name = "Island_Structure_" + i;
                terrain.transform.position = new Vector3(Random.Range(-95, 95), Random.Range(2, 7), Random.Range(-95, 95));
                terrain.transform.localScale = new Vector3(Random.Range(5, 13), Random.Range(4, 12), Random.Range(5, 13));
                terrain.GetComponent<Renderer>().material = MakeMaterial(new Color(0.34f, 0.36f, 0.32f));
            }
        }

        private void BuildPlayerBase()
        {
            var baseRoot = new GameObject("Player_Base");
            CreateBlock(baseRoot.transform, "Base_Core", new Vector3(0, 2, -48), new Vector3(16, 4, 14), new Color(0.22f, 0.32f, 0.4f));
            CreateBlock(baseRoot.transform, "North_Wall", new Vector3(0, 2, -37), new Vector3(22, 4, 1.5f), new Color(0.3f, 0.34f, 0.36f));
            CreateBlock(baseRoot.transform, "South_Wall", new Vector3(0, 2, -59), new Vector3(22, 4, 1.5f), new Color(0.3f, 0.34f, 0.36f));
            CreateBlock(baseRoot.transform, "East_Wall", new Vector3(11, 2, -48), new Vector3(1.5f, 4, 22), new Color(0.3f, 0.34f, 0.36f));
            CreateBlock(baseRoot.transform, "West_Wall", new Vector3(-11, 2, -48), new Vector3(1.5f, 4, 22), new Color(0.3f, 0.34f, 0.36f));
            CreateBlock(baseRoot.transform, "Drone_Hangar", new Vector3(0, 1.5f, -72), new Vector3(18, 3, 12), new Color(0.38f, 0.4f, 0.38f));

            for (int i = 0; i < 4; i++)
            {
                float x = i < 2 ? -10f : 10f;
                float z = i % 2 == 0 ? -58f : -38f;
                CreateBlock(baseRoot.transform, "Watch_Tower_" + i, new Vector3(x, 5, z), new Vector3(3, 10, 3), new Color(0.28f, 0.31f, 0.33f));
            }
        }

        private void CreateBlock(Transform parent, string objectName, Vector3 position, Vector3 scale, Color color)
        {
            var block = GameObject.CreatePrimitive(PrimitiveType.Cube);
            block.name = objectName;
            block.transform.SetParent(parent);
            block.transform.position = position;
            block.transform.localScale = scale;
            block.GetComponent<Renderer>().material = MakeMaterial(color);
        }

        private void BuildDrone()
        {
            var drone = new GameObject("Player_Drone");
            drone.transform.position = new Vector3(0, 18, -25);
            var body = GameObject.CreatePrimitive(PrimitiveType.Cube);
            body.name = "Drone_Body";
            body.transform.SetParent(drone.transform);
            body.transform.localScale = new Vector3(1.5f, 0.35f, 2f);
            body.GetComponent<Renderer>().material = MakeMaterial(new Color(0.16f, 0.19f, 0.18f));

            for (int i = 0; i < 4; i++)
            {
                var rotor = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                rotor.name = "Rotor_" + i;
                rotor.transform.SetParent(drone.transform);
                rotor.transform.localPosition = new Vector3(i % 2 == 0 ? -1.1f : 1.1f, 0.1f, i < 2 ? -0.8f : 0.8f);
                rotor.transform.localScale = new Vector3(0.55f, 0.04f, 0.55f);
                rotor.GetComponent<Renderer>().material = MakeMaterial(new Color(0.08f, 0.08f, 0.08f));
            }

            var cameraObject = new GameObject("DroneCamera");
            cameraObject.transform.SetParent(drone.transform);
            cameraObject.transform.localPosition = new Vector3(0, 3.5f, -8f);
            cameraObject.transform.localRotation = Quaternion.Euler(12f, 0, 0);
            cameraObject.tag = "MainCamera";
            cameraObject.AddComponent<Camera>();
            cameraObject.AddComponent<AudioListener>();

            var controller = drone.AddComponent<DroneController>();
            var selectionUi = new GameObject("Drone_Selection_UI").AddComponent<DroneSelectionUI>();
            selectionUi.Initialize(controller);
        }

        private void BuildLighting()
        {
            var lightObject = new GameObject("Sun");
            var sun = lightObject.AddComponent<Light>();
            sun.type = LightType.Directional;
            sun.intensity = 1.2f;
            lightObject.transform.rotation = Quaternion.Euler(50f, -30f, 0);
            RenderSettings.ambientLight = new Color(0.48f, 0.49f, 0.46f);
        }

        private static Material MakeMaterial(Color color)
        {
            var material = new Material(Shader.Find("Standard"));
            material.color = color;
            return material;
        }
    }
}