using UnityEngine;
namespace IranWar {
 public sealed class LauncherVehicleController : MonoBehaviour {
  private Transform view; private Camera viewCamera;
  private bool driving,operating;
  private float mobileThrottle,mobileSteer;
  private int sector;
  private float speed;
  private readonly Vector3[] destinations={new Vector3(-55,1,42),new Vector3(0,1,48),new Vector3(55,1,42),new Vector3(-55,1,-5),new Vector3(55,1,-5)};
  public float SpeedKph { get { return Mathf.Abs(speed)*3.6f; } }
  public void Initialize(Transform cameraTransform){view=cameraTransform;viewCamera=cameraTransform.GetComponent<Camera>();}
  public void EnterDriverSeat(){driving=true;operating=false;}
  public void EnterOperatorSeat(){driving=false;operating=true;mobileThrottle=mobileSteer=0;}
  public void ExitSeat(){driving=false;operating=false;mobileThrottle=mobileSteer=0;}
  public void SetMobileInput(float throttle,float steer){mobileThrottle=Mathf.Clamp(throttle,-1,1);mobileSteer=Mathf.Clamp(steer,-1,1);}
  public void SelectSector(int i){sector=Mathf.Clamp(i,0,destinations.Length-1);}
  public bool IsDriving{get{return driving;}} public bool IsOperating{get{return operating;}} public int SelectedSector{get{return sector;}}
  private void Update(){
   if(driving){
    float f=Mathf.Abs(mobileThrottle)>.01f?mobileThrottle:Input.GetAxisRaw("Vertical");
    float t=Mathf.Abs(mobileSteer)>.01f?mobileSteer:Input.GetAxisRaw("Horizontal");
    speed=Mathf.MoveTowards(speed,f*11f,7f*Time.deltaTime);
    transform.Rotate(0,t*65f*Time.deltaTime*Mathf.Clamp01(Mathf.Abs(speed)/3f),0);
    transform.position+=transform.forward*speed*Time.deltaTime;
   } else speed=Mathf.MoveTowards(speed,0,12f*Time.deltaTime);
   if(view!=null){
    Vector3 offset=operating?new Vector3(0,5.2f,-7.5f):new Vector3(0,7.2f,-12.5f);
    Vector3 desired=transform.TransformPoint(offset);
    view.position=Vector3.Lerp(view.position,desired,Time.deltaTime*5f);
    view.LookAt(transform.position+transform.forward*(operating?5f:3f));
    if(viewCamera!=null){float targetFov=driving?Mathf.Lerp(60f,70f,Mathf.Clamp01(Mathf.Abs(speed)/11f)):58f;viewCamera.fieldOfView=Mathf.Lerp(viewCamera.fieldOfView,targetFov,Time.deltaTime*2.5f);}
   }
  }
  public void Launch(){if(!operating)return;var p=GameObject.CreatePrimitive(PrimitiveType.Sphere);p.name="Arcade_Projectile";p.transform.position=transform.position+transform.forward*3+Vector3.up*3;p.transform.localScale=Vector3.one*.65f;p.GetComponent<Renderer>().material.color=new Color(.25f,.28f,.24f);p.AddComponent<GameMissile>().SetDestination(destinations[sector]);}
 }
}