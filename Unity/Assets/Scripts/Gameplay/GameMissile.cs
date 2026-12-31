using UnityEngine;
namespace IranWar {
 public sealed class GameMissile : MonoBehaviour {
  [SerializeField] private float travelSpeed=30f;
  private Vector3 destination; private bool launched; private float life;
  private TrailRenderer trail;
  public void SetDestination(Vector3 point){
   destination=point;launched=true;
   trail=gameObject.AddComponent<TrailRenderer>();trail.time=1.4f;trail.startWidth=.35f;trail.endWidth=.03f;
   trail.material=new Material(Shader.Find("Sprites/Default"));trail.startColor=new Color(1f,.68f,.25f,.9f);trail.endColor=new Color(.18f,.18f,.18f,0);
  }
  private void Update(){
   if(!launched)return;life+=Time.deltaTime;
   Vector3 d=destination-transform.position;
   if(d.magnitude<1.2f||life>18f){Impact();return;}
   transform.position+=d.normalized*travelSpeed*Time.deltaTime;
   transform.rotation=Quaternion.LookRotation(d.normalized);
  }
  private void Impact(){ImpactEffects.Spawn(transform.position);Destroy(gameObject);}
 }
}