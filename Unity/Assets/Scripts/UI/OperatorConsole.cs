using UnityEngine;
namespace IranWar {
 public sealed class OperatorConsole : MonoBehaviour {
  private LauncherVehicleController vehicle;
  private readonly string[] names={"SECTOR A","SECTOR B","SECTOR C","SECTOR D","SECTOR E"};
  public void Initialize(LauncherVehicleController v){vehicle=v;}
  private void OnGUI(){
   if(vehicle==null)return;float s=Mathf.Clamp(Screen.height/720f,.8f,1.35f);GUI.skin.button.fontSize=Mathf.RoundToInt(18*s);
   float w=190*s,x=Screen.width-w-18*s,y=18*s;GUI.Box(new Rect(x,y,w,42*s),vehicle.IsDriving?"DRIVER SEAT":vehicle.IsOperating?"OPERATOR CONSOLE":"VEHICLE");
   if(!vehicle.IsDriving&&!vehicle.IsOperating){if(GUI.Button(new Rect(x,y+52*s,w,48*s),"DRIVER SEAT"))vehicle.EnterDriverSeat();if(GUI.Button(new Rect(x,y+108*s,w,48*s),"OPERATOR SEAT"))vehicle.EnterOperatorSeat();}
   else {if(GUI.Button(new Rect(x,y+52*s,w,42*s),"EXIT SEAT"))vehicle.ExitSeat();
    if(vehicle.IsOperating){GUI.Label(new Rect(x,y+104*s,w,28*s),"SELECT DESTINATION");for(int i=0;i<names.Length;i++){int k=i;if(GUI.Button(new Rect(x,y+(136+i*42)*s,w,36*s),(vehicle.SelectedSector==i?"> ":"")+names[i]))vehicle.SelectSector(k);}if(GUI.Button(new Rect(x,y+360*s,w,52*s),"LAUNCH"))vehicle.Launch();}
    else GUI.Label(new Rect(18,Screen.height-48*s,360,30),"W/S: DRIVE    A/D: STEER");
   }
  }
 }
}