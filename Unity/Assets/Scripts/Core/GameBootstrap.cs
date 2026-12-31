using UnityEngine;
namespace IranWar {
 public sealed class GameBootstrap : MonoBehaviour {
  private void Start() {
   Application.targetFrameRate=60; QualitySettings.vSyncCount=0; QualitySettings.antiAliasing=2;
   RenderSettings.fog=true;RenderSettings.fogMode=FogMode.ExponentialSquared;RenderSettings.fogColor=new Color(.57f,.62f,.61f);RenderSettings.fogDensity=.0018f;
   RenderSettings.ambientMode=UnityEngine.Rendering.AmbientMode.Trilight;
   RenderSettings.ambientSkyColor=new Color(.52f,.59f,.64f);RenderSettings.ambientEquatorColor=new Color(.39f,.43f,.4f);RenderSettings.ambientGroundColor=new Color(.22f,.24f,.2f);
   CreateTerrain();
   Block("North_Boundary",new Vector3(0,5,90),new Vector3(180,10,2),new Color(.24f,.28f,.27f));
   Block("South_Boundary",new Vector3(0,5,-90),new Vector3(180,10,2),new Color(.24f,.28f,.27f));
   Block("East_Boundary",new Vector3(90,5,0),new Vector3(2,10,180),new Color(.24f,.28f,.27f));
   Block("West_Boundary",new Vector3(-90,5,0),new Vector3(2,10,180),new Color(.24f,.28f,.27f));
   for(int i=0;i<8;i++){
    Vector3 p=new Vector3((i%4)*38-57,4,(i/4)*72-36);
    Block("Fixed_Map_Building_"+i,p,new Vector3(12,8,14),new Color(.29f,.32f,.31f));
    Block("Building_Roof_"+i,p+new Vector3(0,4.15f,0),new Vector3(12.5f,.3f,14.5f),new Color(.19f,.22f,.22f));
    for(int w=0;w<3;w++)Block("Facade_Panel_"+i+"_"+w,p+new Vector3(-4+w*4,0,-7.12f),new Vector3(2.3f,3.2f,.12f),new Color(.18f,.24f,.24f));
   }
   Block("Launcher_Spawn_Pad",new Vector3(0,.1f,-62),new Vector3(24,.2f,18),new Color(.18f,.25f,.26f));
   for(int i=-2;i<=2;i++)Block("Pad_Marking_"+i,new Vector3(i*4,.22f,-62),new Vector3(.18f,.025f,15),new Color(.78f,.72f,.48f));
   var v=new GameObject("Player_Launcher_Vehicle");v.transform.position=new Vector3(0,1.2f,-62);
   Child(v.transform,"Launcher_Chassis",Vector3.zero,new Vector3(5,1.2f,8),new Color(.19f,.24f,.2f));
   Child(v.transform,"Armored_Cabin",new Vector3(0,1.25f,-2.1f),new Vector3(3.4f,2.4f,2.2f),new Color(.25f,.3f,.25f));
   Child(v.transform,"Launcher_Rack",new Vector3(0,2.2f,1.8f),new Vector3(2.8f,1.2f,3.8f),new Color(.16f,.2f,.17f));
   for(int i=0;i<4;i++){
    var w=GameObject.CreatePrimitive(PrimitiveType.Cylinder);w.name="Wheel_"+i;w.transform.SetParent(v.transform);w.transform.localPosition=new Vector3(i%2==0?-2.55f:2.55f,-.25f,i<2?-2.5f:2.5f);w.transform.localRotation=Quaternion.Euler(0,0,90);w.transform.localScale=new Vector3(1.2f,.55f,1.2f);w.GetComponent<Renderer>().material=Mat(new Color(.07f,.08f,.075f),.85f);
   }
   for(int i=0;i<4;i++)Child(v.transform,"Launcher_Tube_"+i,new Vector3(i%2==0?-.72f:.72f,3f,1.2f+(i/2)*1.2f),new Vector3(.48f,.48f,3.2f),new Color(.12f,.15f,.13f));
   var cam=new GameObject("Main Camera");cam.tag="MainCamera";var camera=cam.AddComponent<Camera>();camera.fieldOfView=62;camera.farClipPlane=260;cam.AddComponent<AudioListener>();
   var controller=v.AddComponent<LauncherVehicleController>();controller.Initialize(cam.transform);
   new GameObject("Operator_Interface").AddComponent<OperatorConsole>().Initialize(controller);
   var sun=new GameObject("Sun");var light=sun.AddComponent<Light>();light.type=LightType.Directional;light.intensity=1.25f;light.color=new Color(1f,.91f,.78f);light.shadows=LightShadows.Soft;light.shadowStrength=.75f;sun.transform.rotation=Quaternion.Euler(32,-28,0);
  }
  private void CreateTerrain(){
   int n=65;float size=180f;var mesh=new Mesh();mesh.name="Procedural_Combat_Terrain";
   var vertices=new Vector3[n*n];var uv=new Vector2[vertices.Length];var colors=new Color[vertices.Length];var triangles=new int[(n-1)*(n-1)*6];
   for(int z=0;z<n;z++)for(int x=0;x<n;x++){
    int i=z*n+x;float px=(x/(float)(n-1)-.5f)*size,pz=(z/(float)(n-1)-.5f)*size;
    float h=(Mathf.PerlinNoise((px+180)*.035f,(pz+180)*.035f)-.5f)*1.2f;
    vertices[i]=new Vector3(px,h,pz);uv[i]=new Vector2(x/(float)(n-1)*12,z/(float)(n-1)*12);
    float noise=Mathf.PerlinNoise(px*.12f+8,pz*.12f+8);colors[i]=Color.Lerp(new Color(.2f,.24f,.2f),new Color(.34f,.33f,.27f),noise);
   }
   int t=0;for(int z=0;z<n-1;z++)for(int x=0;x<n-1;x++){int i=z*n+x;triangles[t++]=i;triangles[t++]=i+n;triangles[t++]=i+1;triangles[t++]=i+1;triangles[t++]=i+n;triangles[t++]=i+n+1;}
   mesh.vertices=vertices;mesh.uv=uv;mesh.colors=colors;mesh.triangles=triangles;mesh.RecalculateNormals();
   var terrain=new GameObject("Procedural_Combat_Terrain");terrain.AddComponent<MeshFilter>().sharedMesh=mesh;
   var renderer=terrain.AddComponent<MeshRenderer>();var mat=Mat(Color.white,.94f);mat.EnableKeyword("_VERTEXCOLOR");renderer.sharedMaterial=mat;terrain.AddComponent<MeshCollider>().sharedMesh=mesh;
  }
  private void Block(string n,Vector3 p,Vector3 s,Color c){var o=GameObject.CreatePrimitive(PrimitiveType.Cube);o.name=n;o.transform.position=p;o.transform.localScale=s;o.GetComponent<Renderer>().material=Mat(c,.88f);}
  private void Child(Transform parent,string n,Vector3 p,Vector3 s,Color c){var o=GameObject.CreatePrimitive(PrimitiveType.Cube);o.name=n;o.transform.SetParent(parent);o.transform.localPosition=p;o.transform.localScale=s;o.GetComponent<Renderer>().material=Mat(c,.72f);}
  private Material Mat(Color c,float roughness){var m=new Material(Shader.Find("Standard"));m.color=c;m.SetFloat("_Glossiness",1f-roughness);m.EnableKeyword("_METALLICGLOSSMAP");return m;}
 }
}