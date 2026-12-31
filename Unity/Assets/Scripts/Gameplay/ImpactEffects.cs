using UnityEngine;
namespace IranWar {
 public static class ImpactEffects {
  public static void Spawn(Vector3 position){
   CreateBurst(position,90,.32f,7f,.16f,new Color(1f,.72f,.28f),new Color(.35f,.12f,.04f),.85f);
   CreateBurst(position,34,.9f,3.2f,.12f,new Color(.45f,.43f,.39f),new Color(.12f,.13f,.13f),2.8f);
   var lightObject=new GameObject("Impact_Light");lightObject.transform.position=position;
   var light=lightObject.AddComponent<Light>();light.color=new Color(1f,.48f,.2f);light.intensity=6f;light.range=22f;
   Object.Destroy(lightObject,.4f);
  }
  private static void CreateBurst(Vector3 position,int count,float duration,float speed,float size,Color start,Color end,float lifetime){
   var go=new GameObject("Impact_Particles");go.transform.position=position;
   var ps=go.AddComponent<ParticleSystem>();
   var main=ps.main;main.loop=false;main.duration=duration;main.startLifetime=lifetime;main.startSpeed=speed;main.startSize=size;main.startColor=start;main.simulationSpace=ParticleSystemSimulationSpace.World;main.maxParticles=count*2;
   var emission=ps.emission;emission.rateOverTime=0;emission.SetBursts(new[]{new ParticleSystem.Burst(0,(short)count)});
   var shape=ps.shape;shape.shapeType=ParticleSystemShapeType.Sphere;shape.radius=.35f;
   var color=ps.colorOverLifetime;color.enabled=true;var gradient=new Gradient();gradient.SetKeys(new[]{new GradientColorKey(start,0),new GradientColorKey(end,1)},new[]{new GradientAlphaKey(.95f,0),new GradientAlphaKey(0,1)});color.color=new ParticleSystem.MinMaxGradient(gradient);
   var renderer=go.GetComponent<ParticleSystemRenderer>();renderer.material=new Material(Shader.Find("Particles/Standard Unlit"));renderer.renderMode=ParticleSystemRenderMode.Billboard;
   ps.Play();Object.Destroy(go,lifetime+duration+1f);
  }
 }
}