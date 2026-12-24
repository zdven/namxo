package com.namxo.game;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.VertexAttributes;
import com.badlogic.gdx.graphics.g3d.*;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.math.MathUtils;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.utils.Array;
import java.util.Random;

public final class CombatEffects {
    static final class Particle {
        final ModelInstance model;
        final Vector3 pos=new Vector3(),velocity=new Vector3();
        float age,life,scale;
        Particle(Model m,float x,float y,float z,float vx,float vy,float vz,float life,float scale){
            model=new ModelInstance(m);pos.set(x,y,z);velocity.set(vx,vy,vz);this.life=life;this.scale=scale;
        }
    }
    private final Random rand=new Random(93);
    private final Array<Particle> particles=new Array<>();
    private final Model[] models=new Model[3];
    private float slash,burst,shake,heading,riftTimer;
    private final Vector3 riftCenter=new Vector3();
    private final Vector3 at=new Vector3();
    public CombatEffects(){
        ModelBuilder b=new ModelBuilder();
        String[] colors={"a4bbfa","b479ef","ffd1a2"};
        for(int i=0;i<models.length;i++)
            models[i]=b.createSphere(.2f,.2f,.2f,8,8,new Material(ColorAttribute.createDiffuse(Color.valueOf(colors[i]))),VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal);
    }
    private void spawn(Vector3 p,int count,float speed){
        for(int i=0;i<count;i++){
            if(particles.size>130)particles.removeIndex(0);
            float a=rand.nextFloat()*MathUtils.PI2;
            float v=rand.nextFloat()*speed;
            particles.add(new Particle(models[i%3],p.x,1f+rand.nextFloat(),p.z,MathUtils.cos(a)*v,rand.nextFloat()*3f,MathUtils.sin(a)*v,.22f+rand.nextFloat()*.62f,.5f+rand.nextFloat()*2f));
        }
    }
    public void slash(Vector3 p,float degrees){
        at.set(p);heading=degrees;slash=.36f;shake=.19f;spawn(p,28,3.5f);
    }
    public void hit(Vector3 p,boolean killed){
        spawn(p,killed?42:18,killed?6f:3f);
        shake=killed?.28f:.12f;
    }
    public void ascend(Vector3 p){burst=2f;spawn(p,90,5.5f);}
    public void dodge(Vector3 p){spawn(p,14,1.5f);}
    public void rift(Vector3 p){riftCenter.set(p);riftTimer=1.6f;shake=.4f;spawn(p,88,6f);}
    public void update(float dt){
        slash=Math.max(0,slash-dt);
        riftTimer=Math.max(0,riftTimer-dt);
        burst=Math.max(0,burst-dt);
        shake=Math.max(0,shake-dt);
        for(int i=particles.size-1;i>=0;i--){
            Particle p=particles.get(i);
            p.age+=dt;
            if(p.age>=p.life){particles.removeIndex(i);continue;}
            p.pos.mulAdd(p.velocity,dt);
            p.velocity.scl(Math.max(0,1f-dt*2));
            p.velocity.y-=dt*2.7f;
        }
    }
    public float shake(){return shake>0?MathUtils.sin(shake*90f)*.08f:0;}
    public void render(ModelBatch batch,Environment env,Vector3 player,float time){
        for(Particle p:particles){
            float fade=1-p.age/p.life;
            p.model.transform.idt().translate(p.pos).scale(fade*p.scale,fade*p.scale,fade*p.scale);
            batch.render(p.model,env);
        }
        if(slash>0){
            float progress=1-slash/.36f;
            for(int i=0;i<12;i++){
                float a=heading*MathUtils.degreesToRadians-1.3f+i*.23f+progress*.65f;
                ModelInstance beam=new ModelInstance(models[i%2]);
                beam.transform.idt().translate(at.x+MathUtils.sin(a)*2.2f,1.1f+MathUtils.sin(a*2)*.45f,at.z-MathUtils.cos(a)*2.2f).scale(3.6f,1.2f,2.1f);
                batch.render(beam,env);
            }
        }
        if(riftTimer>0){
            float age=1f-riftTimer/1.6f;
            float power=MathUtils.sin(MathUtils.PI*age);
            for(int row=0;row<3;row++){
                float radius=(.5f+age*6.5f)*(1f+row*.1f);
                for(int i=0;i<18;i++){
                    float a=i*MathUtils.PI2/18f+time*(row%2==0?2f:-2f);
                    ModelInstance mark=new ModelInstance(models[(row+i)%2]);
                    mark.transform.idt().translate(
                        riftCenter.x+MathUtils.cos(a)*radius,
                        .25f+row*.6f+MathUtils.sin(a*3f+time)*.12f,
                        riftCenter.z+MathUtils.sin(a)*radius
                    ).scale(power*2f,power*2f,power*2f);
                    batch.render(mark,env);
                }
            }
        }
        if(burst>0){
            for(int i=0;i<12;i++){
                float angle=time*2.5f+i*MathUtils.PI2/12f;
                ModelInstance beam=new ModelInstance(models[i%3]);
                beam.transform.idt().translate(player.x+MathUtils.cos(angle)*1.4f,.25f,player.z+MathUtils.sin(angle)*1.4f).scale(2,1,2);
                batch.render(beam,env);
            }
        }
    }
    public void dispose(){for(Model m:models)m.dispose();}
}
