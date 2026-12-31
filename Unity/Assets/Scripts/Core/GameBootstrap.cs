using UnityEngine;

namespace IranWar
{
    public sealed class GameBootstrap : MonoBehaviour
    {
        private void Start()
        {
            Application.targetFrameRate = 60;
            QualitySettings.vSyncCount = 0;
            new GameObject("Mission_Manager").AddComponent<MissionManager>();
            BuildIsland();
            BuildPracticeRange();
            BuildDrone();
            BuildLighting();
        }

        private void BuildIsland()
        {
            var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
            ground.name = "Battle_Island";
            ground.transform.localScale = new Vector3(18f, 1f, 18f);
            ground.GetComponent<Renderer>().material = MakeMaterial(new Color(0.24f, 0.31f, 0.22f));

            for (int i = 0; i < 14; i++)
            {
                var building = GameObject.CreatePrimitive(PrimitiveType.Cube);
                building.name = "Base_Building_" + i;
                building.transform.position = new Vector3(Random.Range(-65, 65), Random.Range(2, 5), Random.Range(-65, 65));
                building.transform.localScale = new Vector3(Random.Range(5, 10), Random.Range(4, 10), Random.Range(5, 10));
                building.GetComponent<Renderer>().material = MakeMaterial(new Color(0.38f, 0.39f, 0.35f));
            }
        }

        private void BuildPracticeRange()
        {
            for (int i = 0; i < 5; i++)
            {
                var target = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                target.name = "Practice_Target_" + (i + 1);
                target.transform.position = new Vector3(-24f + i * 12f, 2f, 42f);
                target.transform.localScale = new Vector3(2f, 2f, 2f);
                target.GetComponent<Renderer>().material = MakeMaterial(new Color(0.72f, 0.32f, 0.16f));
                target.AddComponent<PracticeTarget>();
                if (MissionManager.Instance != null) MissionManager.Instance.RegisterTarget();
            }

            var baseMarker = GameObject.CreatePrimitive(PrimitiveType.Cube);
            baseMarker.name = "Drone_Base";
            baseMarker.transform.position = new Vector3(0f, 1f, -42f);
            baseMarker.transform.localScale = new Vector3(18f, 2f, 12f);
            baseMarker.GetComponent<Renderer>().material = MakeMaterial(new Color(0.25f, 0.35f, 0.42f));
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
            var controller = drone.AddComponent<DroneController>();
            var selectionUi = new GameObject("Drone_Selection_UI").AddComponent<DroneSelectionUI>();
            selectionUi.Initialize(controller);
            var cameraObject = new GameObject("DroneCamera");
            cameraObject.transform.SetParent(drone.transform);
            cameraObject.transform.localPosition = new Vector3(0, 3.5f, -8f);
            cameraObject.transform.localRotation = Quaternion.Euler(12f, 0, 0);
            cameraObject.tag = "MainCamera";
            cameraObject.AddComponent<Camera>();
            cameraObject.AddComponent<AudioListener>();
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
