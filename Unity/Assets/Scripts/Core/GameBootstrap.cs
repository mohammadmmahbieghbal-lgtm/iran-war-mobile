using UnityEngine;
using UnityEngine.Rendering;

namespace IranWar {
 public sealed class GameBootstrap : MonoBehaviour {
  private Material groundMat, concreteMat, darkConcreteMat, glassMat, metalMat, sandbagMat, roadMat;
  private void Start() {
   Application.targetFrameRate=60; QualitySettings.vSyncCount=0; QualitySettings.antiAliasing=2;
   QualitySettings.shadows=ShadowQuality.All; QualitySettings.shadowDistance=115f;
   RenderSettings.fog=true; RenderSettings.fogMode=FogMode.ExponentialSquared; RenderSettings.fogColor=new Color(.48f,.51f,.48f); RenderSettings.fogDensity=.0028f;
   RenderSettings.ambientMode=AmbientMode.Trilight;
   RenderSettings.ambientSkyColor=new Color(.49f,.56f,.61f); RenderSettings.ambientEquatorColor=new Color(.34f,.37f,.34f); RenderSettings.ambientGroundColor=new Color(.16f,.17f,.14f);
   groundMat=Mat(new Color(.72f,.68f,.55f),.98f); concreteMat=Mat(new Color(.43f,.44f,.4f),.92f);
   darkConcreteMat=Mat(new Color(.23f,.26f,.24f),.9f); glassMat=Mat(new Color(.075f,.13f,.15f),.25f);
   metalMat=Mat(new Color(.19f,.22f,.2f),.78f); sandbagMat=Mat(new Color(.48f,.43f,.32f),1f);
   roadMat=Mat(new Color(.19f,.2f,.19f),.98f);
   CreateTerrain(); CreateRoads(); CreatePerimeter();
   for(int i=0;i<10;i++) CreateBuilding(i);
   CreateCoverAndProps(); CreateLauncher();
   var cam=new GameObject("Main Camera");cam.tag="MainCamera";var camera=cam.AddComponent<Camera>();camera.fieldOfView=62;camera.farClipPlane=280;camera.nearClipPlane=.08f;cam.AddComponent<AudioListener>();
   var vehicle=GameObject.Find("Player_Launcher_Vehicle");
   var controller=vehicle.AddComponent<LauncherVehicleController>();controller.Initialize(cam.transform);
   new GameObject("Operator_Interface").AddComponent<OperatorConsole>().Initialize(controller);
   var sun=new GameObject("Sun");var light=sun.AddComponent<Light>();light.type=LightType.Directional;light.intensity=1.18f;light.color=new Color(1f,.9f,.76f);light.shadows=LightShadows.Soft;light.shadowStrength=.82f;sun.transform.rotation=Quaternion.Euler(37,-32,0);
   RenderSettings.sun=light;
  }
  private void CreateTerrain(){
   int n=81;float size=190f;var mesh=new Mesh();mesh.name="Detailed_Desert_Terrain";
   var vertices=new Vector3[n*n];var uv=new Vector2[vertices.Length];var triangles=new int[(n-1)*(n-1)*6];
   for(int z=0;z<n;z++)for(int x=0;x<n;x++){
    int i=z*n+x;float px=(x/(float)(n-1)-.5f)*size,pz=(z/(float)(n-1)-.5f)*size;
    float broad=(Mathf.PerlinNoise((px+240)*.018f,(pz+240)*.018f)-.5f)*3.2f;
    float detail=(Mathf.PerlinNoise((px+80)*.075f,(pz+80)*.075f)-.5f)*.55f;
    vertices[i]=new Vector3(px,broad+detail,pz);uv[i]=new Vector2(px*.12f,pz*.12f);
   }
   int t=0;for(int z=0;z<n-1;z++)for(int x=0;x<n-1;x++){int i=z*n+x;triangles[t++]=i;triangles[t++]=i+n;triangles[t++]=i+1;triangles[t++]=i+1;triangles[t++]=i+n;triangles[t++]=i+n+1;}
   mesh.vertices=vertices;mesh.uv=uv;mesh.triangles=triangles;mesh.RecalculateNormals();
   var terrain=new GameObject("Desert_Terrain");terrain.AddComponent<MeshFilter>().sharedMesh=mesh;
   terrain.AddComponent<MeshRenderer>().sharedMaterial=CreateGroundTexture();terrain.AddComponent<MeshCollider>().sharedMesh=mesh;
   // Distant low ridgelines add depth to the combat zone.
   for(int i=0;i<18;i++){float a=i*Mathf.PI*2/18f;var hill=GameObject.CreatePrimitive(PrimitiveType.Sphere);hill.name="Distant_Rock_Ridge";hill.transform.position=new Vector3(Mathf.Sin(a)*112f,-3f,Mathf.Cos(a)*112f);hill.transform.localScale=new Vector3(24f+Mathf.PerlinNoise(i,2)*18f,8f+Mathf.PerlinNoise(i,4)*12f,18f);hill.GetComponent<Renderer>().sharedMaterial=groundMat;Destroy(hill.GetComponent<Collider>());}
  }
  private Material CreateGroundTexture(){
   var tex=new Texture2D(256,256,TextureFormat.RGB24,false);tex.wrapMode=TextureWrapMode.Repeat;tex.filterMode=FilterMode.Bilinear;
   for(int y=0;y<256;y++)for(int x=0;x<256;x++){float n=Mathf.PerlinNoise(x*.075f,y*.075f)*.55f+Mathf.PerlinNoise(x*.018f+17,y*.018f+9)*.45f;float grain=Random.value*.045f;tex.SetPixel(x,y,new Color(.31f+n*.28f+grain,.29f+n*.25f+grain,.22f+n*.18f+grain));}
   tex.Apply();var m=new Material(Shader.Find("Standard"));m.mainTexture=tex;m.mainTextureScale=new Vector2(8,8);m.SetFloat("_Glossiness",.04f);return m;
  }
  private void CreateRoads(){
   Block("Main_Asphalt_Road",new Vector3(0,.03f,0),new Vector3(13,.08f,180),roadMat);
   Block("Road_Edge_Left",new Vector3(-6.8f,.08f,0),new Vector3(.22f,.12f,180),concreteMat);
   Block("Road_Edge_Right",new Vector3(6.8f,.08f,0),new Vector3(.22f,.12f,180),concreteMat);
   for(int z=-85;z<=85;z+=12)Block("Road_Center_Marking",new Vector3(0,.1f,z),new Vector3(.18f,.025f,5),Mat(new Color(.72f,.65f,.45f),.9f));
   Block("Launcher_Spawn_Pad",new Vector3(0,.12f,-62),new Vector3(27,.24f,22),darkConcreteMat);
   for(int i=-2;i<=2;i++)Block("Pad_Marking_"+i,new Vector3(i*4,.26f,-62),new Vector3(.14f,.025f,17),Mat(new Color(.77f,.68f,.43f),.8f));
  }
  private void CreatePerimeter(){
   for(int x=-84;x<=84;x+=12){Block("Perimeter_Wall_N",new Vector3(x,2,88),new Vector3(11,.9f,1.4f),concreteMat);Block("Perimeter_Wall_S",new Vector3(x,2,-88),new Vector3(11,.9f,1.4f),concreteMat);}
   for(int z=-78;z<=78;z+=12){Block("Perimeter_Wall_E",new Vector3(88,2,z),new Vector3(1.4f,.9f,11),concreteMat);Block("Perimeter_Wall_W",new Vector3(-88,2,z),new Vector3(1.4f,.9f,11),concreteMat);}
   for(int x=-80;x<=80;x+=20){var pole=Primitive(PrimitiveType.Cylinder,"Floodlight_Pole",new Vector3(x,5,85),new Vector3(.12f,5,.12f),metalMat);var lamp=Primitive(PrimitiveType.Cube,"Floodlight",new Vector3(x,10,85),new Vector3(.8f,.25f,.4f),Mat(new Color(.8f,.75f,.58f),.2f));}
  }
  private void CreateBuilding(int i){
   Vector3 p=new Vector3((i%5)*34-68,0,(i/5)*66-30);float w=13f+(i%3)*2f,d=14f+(i%2)*3f,h=7f+(i%3)*1.5f;
   Block("Concrete_Building_"+i,p+Vector3.up*h*.5f,new Vector3(w,h,d),concreteMat);
   Block("Roof_Parapet_"+i,p+new Vector3(0,h+.28f,0),new Vector3(w+.7f,.55f,d+.7f),darkConcreteMat);
   Block("Roof_Surface_"+i,p+new Vector3(0,h+.58f,0),new Vector3(w-.6f,.12f,d-.6f),concreteMat);
   for(int side=-1;side<=1;side+=2)for(int row=0;row<2;row++)for(int col=0;col<3;col++){
    float wx=-w*.32f+col*w*.32f,wy=1.8f+row*2.7f;
    Block("Window_Frame",p+new Vector3(wx,wy,side*(d*.5f+.07f)),new Vector3(1.7f,1.5f,.16f),darkConcreteMat);
    Block("Armored_Window_Glass",p+new Vector3(wx,wy,side*(d*.5f+.17f)),new Vector3(1.35f,1.15f,.035f),glassMat);
   }
   Block("Steel_Entry_Door",p+new Vector3(0,1.35f,-d*.5f-.12f),new Vector3(1.6f,2.7f,.18f),metalMat);
   for(int vent=0;vent<2;vent++){Block("Roof_Vent",p+new Vector3(-w*.25f+vent*w*.5f,h+.95f,0),new Vector3(1.5f,.65f,1.2f),metalMat);}
   for(int z=-1;z<=1;z++)Block("Facade_Concrete_Beam",p+new Vector3(w*.5f+.08f,2.2f,z*d*.3f),new Vector3(.18f,.25f,.18f),darkConcreteMat);
  }
  private void CreateCoverAndProps(){
   for(int i=0;i<24;i++){
    float x=Mathf.Sin(i*17.13f)*73f,z=Mathf.Cos(i*9.71f)*76f;
    if(Mathf.Abs(x)<17&&z<-48)continue;
    var rock=Primitive(PrimitiveType.Sphere,"Desert_Rock",new Vector3(x,.35f,z),new Vector3(1.2f+Mathf.Abs(Mathf.Sin(i))*2f,.5f+Mathf.Abs(Mathf.Cos(i))*1.1f,1.4f),groundMat);rock.transform.rotation=Quaternion.Euler(i*7,i*23,i*11);
   }
   for(int i=0;i<12;i++){
    Vector3 p=new Vector3((i%4)*8-12,.55f,22+(i/4)*5);
    var bag=Primitive(PrimitiveType.Capsule,"Sandbag_Barricade",p,new Vector3(2.4f,.65f,.8f),sandbagMat);bag.transform.rotation=Quaternion.Euler(0,(i%2)*90,0);
   }
   for(int i=0;i<6;i++){Block("Concrete_AntiVehicle_Barrier",new Vector3(-36+i*14,.65f,56),new Vector3(3.2f,1.3f,1.1f),concreteMat);}
  }
  private void CreateLauncher(){
   var v=new GameObject("Player_Launcher_Vehicle");v.transform.position=new Vector3(0,1.2f,-62);
   Child(v.transform,"Armored_Chassis",new Vector3(0,0,0),new Vector3(5.3f,1.15f,8.4f),metalMat);
   Child(v.transform,"Lower_Armor_Plate",new Vector3(0,-.55f,0),new Vector3(5.6f,.25f,8.1f),darkConcreteMat);
   Child(v.transform,"Armored_Cabin",new Vector3(0,1.15f,-2.35f),new Vector3(3.55f,2.35f,2.55f),groundMat);
   Child(v.transform,"Cabin_Windshield",new Vector3(0,1.55f,-1.04f),new Vector3(2.7f,1.05f,.08f),glassMat);
   Child(v.transform,"Cabin_Grille",new Vector3(0,.75f,-3.66f),new Vector3(1.8f,.65f,.08f),darkConcreteMat);
   Child(v.transform,"Launcher_Base",new Vector3(0,1.7f,1.65f),new Vector3(3.5f,.65f,4.7f),darkConcreteMat);
   Child(v.transform,"Launcher_Rack",new Vector3(0,2.25f,1.8f),new Vector3(3.05f,.55f,4.15f),metalMat);
   for(int i=0;i<6;i++){
    var wheel=Primitive(PrimitiveType.Cylinder,"Heavy_Tire_"+i,v.transform.TransformPoint(new Vector3(i%2==0?-2.65f:2.65f,-.25f,-2.9f+i*1.15f)),new Vector3(1.25f,.62f,1.25f),Mat(new Color(.055f,.06f,.055f),.95f));
    wheel.transform.SetParent(v.transform);wheel.transform.localPosition=new Vector3(i%2==0?-2.65f:2.65f,-.25f,-2.9f+i*1.15f);wheel.transform.localRotation=Quaternion.Euler(0,0,90);
    Child(v.transform,"Wheel_Hub_"+i,new Vector3(i%2==0?-2.98f:2.98f,-.25f,-2.9f+i*1.15f),new Vector3(.16f,.55f,.55f),metalMat);
   }
   for(int i=0;i<4;i++){
    float x=i%2==0?-.78f:.78f,z=i<2?.65f:2.1f;
    var tube=Primitive(PrimitiveType.Cylinder,"Missile_Launch_Tube_"+i,v.transform.TransformPoint(new Vector3(x,3f,z)),new Vector3(.68f,1.85f,.68f),darkConcreteMat);
    tube.transform.SetParent(v.transform);tube.transform.localPosition=new Vector3(x,3f,z);tube.transform.localRotation=Quaternion.Euler(90,0,0);
    Child(v.transform,"Tube_Front_Rim_"+i,new Vector3(x,3f,z+1.78f),new Vector3(.78f,.12f,.78f),metalMat);
   }
   for(int side=-1;side<=1;side+=2){Child(v.transform,"Side_Mirror_"+side,new Vector3(side*2.05f,2.15f,-2.55f),new Vector3(.18f,.5f,.55f),metalMat);Child(v.transform,"Headlamp_"+side,new Vector3(side*1.18f,.72f,-3.78f),new Vector3(.42f,.35f,.08f),Mat(new Color(.8f,.72f,.48f),.2f));}
  }
  private GameObject Primitive(PrimitiveType type,string n,Vector3 p,Vector3 s,Material m){var o=GameObject.CreatePrimitive(type);o.name=n;o.transform.position=p;o.transform.localScale=s;o.GetComponent<Renderer>().sharedMaterial=m;return o;}
  private void Block(string n,Vector3 p,Vector3 s,Material m){Primitive(PrimitiveType.Cube,n,p,s,m);}
  private void Child(Transform parent,string n,Vector3 p,Vector3 s,Material m){var o=Primitive(PrimitiveType.Cube,n,parent.TransformPoint(p),s,m);o.transform.SetParent(parent);o.transform.localPosition=p;}
  private Material Mat(Color c,float roughness){var m=new Material(Shader.Find("Standard"));m.color=c;m.SetFloat("_Glossiness",1f-roughness);return m;}
 }
}