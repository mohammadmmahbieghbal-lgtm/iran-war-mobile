using UnityEngine;
namespace IranWar {
 public sealed class OperatorConsole : MonoBehaviour {
  private LauncherVehicleController vehicle;
  private readonly string[] names={"SECTOR A","SECTOR B","SECTOR C","SECTOR D","SECTOR E"};
  private GUIStyle panel,label,button,small;
  public void Initialize(LauncherVehicleController v){vehicle=v;}
  private void EnsureStyles(){
   if(panel!=null)return;
   panel=new GUIStyle(GUI.skin.box);panel.normal.background=Texture2D.whiteTexture;panel.normal.textColor=new Color(.76f,.88f,.78f);panel.fontSize=16;panel.fontStyle=FontStyle.Bold;panel.alignment=TextAnchor.MiddleCenter;
   label=new GUIStyle(GUI.skin.label);label.normal.textColor=new Color(.72f,.83f,.75f);label.fontSize=13;
   button=new GUIStyle(GUI.skin.button);button.fontSize=14;button.fontStyle=FontStyle.Bold;button.normal.textColor=Color.white;
   small=new GUIStyle(button);small.fontSize=12;
  }
  private void OnGUI(){
   if(vehicle==null)return;EnsureStyles();
   float s=Mathf.Clamp(Screen.height/760f,.78f,1.3f),w=190*s,x=Screen.width-w-14*s,y=14*s;
   GUI.color=new Color(.08f,.13f,.11f,.92f);GUI.Box(new Rect(x,y,w,42*s),GUIContent.none,panel);GUI.color=Color.white;
   GUI.Label(new Rect(x,y,w,42*s),vehicle.IsDriving?"DRIVER STATION":vehicle.IsOperating?"FIRE CONTROL":"LAUNCHER SYSTEM",panel);
   if(!vehicle.IsDriving&&!vehicle.IsOperating){
    if(GUI.Button(new Rect(x,y+50*s,w,45*s),"DRIVER SEAT",button))vehicle.EnterDriverSeat();
    if(GUI.Button(new Rect(x,y+101*s,w,45*s),"OPERATOR SEAT",button))vehicle.EnterOperatorSeat();
   } else {
    if(GUI.Button(new Rect(x,y+50*s,w,38*s),"EXIT SEAT",button))vehicle.ExitSeat();
    if(vehicle.IsOperating){
     GUI.Label(new Rect(x,y+96*s,w,25*s),"SELECT DESTINATION",label);
     for(int i=0;i<names.Length;i++){int k=i;if(GUI.Button(new Rect(x,y+(122+i*38)*s,w,32*s),(vehicle.SelectedSector==i?"● ":"")+" "+names[i],small))vehicle.SelectSector(k);}
     if(GUI.Button(new Rect(x,y+318*s,w,48*s),"LAUNCH",button))vehicle.Launch();
    } else {
     GUI.Label(new Rect(14*s,Screen.height-72*s,220*s,22*s),"THROTTLE / STEERING",label);
     float bw=64*s,bh=48*s,by=Screen.height-48*s;
     float throttle=0,steer=0;
     if(GUI.RepeatButton(new Rect(14*s,by,bw,bh),"REV",button))throttle=-1;
     if(GUI.RepeatButton(new Rect(84*s,by,bw,bh),"FWD",button))throttle=1;
     if(GUI.RepeatButton(new Rect(158*s,by,bw,bh),"LEFT",button))steer=-1;
     if(GUI.RepeatButton(new Rect(228*s,by,bw,bh),"RIGHT",button))steer=1;
     vehicle.SetMobileInput(throttle,steer);
     GUI.Label(new Rect(x,y+98*s,w,26*s),"SPEED  "+Mathf.RoundToInt(vehicle.SpeedKph)+" KM/H",label);
    }
   }
  }
  private void OnDisable(){if(vehicle!=null)vehicle.SetMobileInput(0,0);}
 }
}