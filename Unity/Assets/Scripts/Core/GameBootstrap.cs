using UnityEngine;
namespace IranWar {
 public sealed class GameBootstrap : MonoBehaviour {
  private void Start() {
   Application.targetFrameRate=60; QualitySettings.vSyncCount=0;
   Block("Combat_Map_Floor",new Vector3(0,-.5f,0),new Vector3(180,1,180),new Color(.25f,.29f,.25f));
   Block("North_Boundary",new Vector3(0,5,90),new Vector3(180,10,2),Color.gray);
   Block("South_Boundary",new Vector3(0,5,-90),new Vector3(180,10,2),Color.gray);
   Block("East_Boundary",new Vector3(90,5,0),new Vector3(2,10,180),Color.gray);
   Block("West_Boundary",new Vector3(-90,5,0),new Vector3(2,10,180),Color.gray);
   for(int i=0;i<8;i++) Block("Fixed_Map_Building_"+i,new Vector3((i%4)*38-57,4,(i/4)*72-36),new Vector3(12,8,14),new Color(.34f,.35f,.34f));
   Block("Launcher_Spawn_Pad",new Vector3(0,.1f,-62),new Vector3(24,.2f,18),new Color(.22f,.3f,.34f));
   var v=new GameObject("Player_Launcher_Vehicle"); v.transform.position=new Vector3(0,1.2f,-62);
   Child(v.transform,"Launcher_Chassis",Vector3.zero,new Vector3(5,1.2f,8));
   Child(v.transform,"Launcher_Cabin",new Vector3(0,1.25f,-2.1f),new Vector3(3.4f,2.4f,2.2f));
   Child(v.transform,"Launcher_Rack",new Vector3(0,2.2f,1.8f),new Vector3(2.8f,1.2f,3.8f));
   for(int i=0;i<4;i++){var w=GameObject.CreatePrimitive(PrimitiveType.Cylinder);w.name="Wheel_"+i;w.transform.SetParent(v.transform);w.transform.localPosition=new Vector3(i%2==0?-2.55f:2.55f,-.25f,i<2?-2.5f:2.5f);w.transform.localRotation=Quaternion.Euler(0,0,90);w.transform.localScale=new Vector3(1.2f,.55f,1.2f);}
   var cam=new GameObject("Main Camera");cam.tag="MainCamera";cam.AddComponent<Camera>();cam.AddComponent<AudioListener>();
   var controller=v.AddComponent<LauncherVehicleController>();controller.Initialize(cam.transform);
   new GameObject("Operator_Interface").AddComponent<OperatorConsole>().Initialize(controller);
   var sun=new GameObject("Sun");var light=sun.AddComponent<Light>();light.type=LightType.Directional;light.intensity=1.15f;sun.transform.rotation=Quaternion.Euler(48,-30,0);RenderSettings.ambientLight=new Color(.48f,.49f,.46f);
  }
  private void Block(string n,Vector3 p,Vector3 s,Color c){var o=GameObject.CreatePrimitive(PrimitiveType.Cube);o.name=n;o.transform.position=p;o.transform.localScale=s;o.GetComponent<Renderer>().material=Mat(c);}
  private void Child(Transform parent,string n,Vector3 p,Vector3 s){var o=GameObject.CreatePrimitive(PrimitiveType.Cube);o.name=n;o.transform.SetParent(parent);o.transform.localPosition=p;o.transform.localScale=s;o.GetComponent<Renderer>().material=Mat(new Color(.2f,.24f,.22f));}
  private Material Mat(Color c){var m=new Material(Shader.Find("Standard"));m.color=c;return m;}
 }
}