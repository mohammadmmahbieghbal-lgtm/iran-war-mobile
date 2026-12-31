using UnityEngine;
namespace IranWar {
 public sealed class GameMissile : MonoBehaviour {
  [SerializeField] private float travelSpeed=30f; private Vector3 destination; private bool launched;
  public void SetDestination(Vector3 point){destination=point;launched=true;}
  private void Update(){if(!launched)return;Vector3 d=destination-transform.position;if(d.magnitude<1.2f){Destroy(gameObject);return;}transform.position+=d.normalized*travelSpeed*Time.deltaTime;transform.rotation=Quaternion.LookRotation(d.normalized);}
 }
}