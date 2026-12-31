using UnityEngine;
namespace IranWar {
 public sealed class LauncherVehicleController : MonoBehaviour {
  private Transform view; private bool driving,operating; private int sector;
  private readonly Vector3[] destinations={new Vector3(-55,1,42),new Vector3(0,1,48),new Vector3(55,1,42),new Vector3(-55,1,-5),new Vector3(55,1,-5)};
  public void Initialize(Transform cameraTransform){view=cameraTransform;view.position=transform.position+new Vector3(0,7,-12);}
  public void EnterDriverSeat(){driving=true;operating=false;}
  public void EnterOperatorSeat(){driving=false;operating=true;}
  public void ExitSeat(){driving=false;operating=false;}
  public void SelectSector(int i){sector=Mathf.Clamp(i,0,destinations.Length-1);}
  public bool IsDriving{get{return driving;}} public bool IsOperating{get{return operating;}} public int SelectedSector{get{return sector;}}
  private void Update(){
   if(driving){float f=Input.GetAxisRaw("Vertical"),t=Input.GetAxisRaw("Horizontal");transform.Rotate(0,t*65*Time.deltaTime,0);transform.position+=transform.forward*f*11*Time.deltaTime;}
   if(view!=null){view.position=Vector3.Lerp(view.position,transform.position+(operating?new Vector3(0,5,-7):new Vector3(0,7,-12)),Time.deltaTime*5);view.LookAt(transform.position+transform.forward*3);}
  }
  public void Launch(){if(!operating)return;var p=GameObject.CreatePrimitive(PrimitiveType.Sphere);p.name="Arcade_Projectile";p.transform.position=transform.position+transform.forward*3+Vector3.up*3;p.transform.localScale=Vector3.one*.65f;p.AddComponent<GameMissile>().SetDestination(destinations[sector]);}
 }
}