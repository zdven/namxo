package com.namxo.game;

import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.VertexAttributes;
import com.badlogic.gdx.graphics.g3d.Environment;
import com.badlogic.gdx.graphics.g3d.Material;
import com.badlogic.gdx.graphics.g3d.Model;
import com.badlogic.gdx.graphics.g3d.ModelBatch;
import com.badlogic.gdx.graphics.g3d.ModelInstance;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.math.MathUtils;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.utils.Array;

public final class BossEncounter {
    private final Vector3 location=new Vector3(-64,0,0);
    private final Array<Model> models=new Array<>();
    private final Array<ModelInstance> body=new Array<>();
    private final ModelInstance[] glyphs=new ModelInstance[18];
    private final ModelInstance[] spikes=new ModelInstance[8];
    private float health=900f;
    private float attackClock=0f;
    private float activeTime;
    private boolean active=false;
    private boolean struck=false;
    private boolean slain=false;
    private int stage=1;
    public BossEncounter(){
        ModelBuilder b=new ModelBuilder();
        long fmt=VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal;
        Model shell=b.createCylinder(1.65f,3.2f,1.05f,12,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("34233e"))),fmt);
        Model skull=b.createSphere(1.05f,1.25f,1.05f,12,12,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("b6a4ad"))),fmt);
        Model horns=b.createCone(.50f,1.5f,.55f,10,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("806c9a"))),fmt);
        Model sigil=b.createSphere(.32f,.32f,.32f,8,8,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("d88ad9"))),fmt);
        Model claws=b.createCone(.42f,1.15f,.38f,10,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("9c89b4"))),fmt);
        models.add(shell,skull,horns,sigil);
        models.add(claws);
        for(int i=0;i<5;i++)body.add(new ModelInstance(models.get(i)));
        for(int i=0;i<glyphs.length;i++)glyphs[i]=new ModelInstance(sigil);
        for(int i=0;i<spikes.length;i++)spikes[i]=new ModelInstance(claws);
    }
    public Vector3 position(){return location;}
    public boolean alive(){return !slain;}
    public void restoreDefeated(){slain=true;active=false;health=0;}
    public float health(){return health;}
    public float maxHealth(){return 900f;}
    public int phase(){return stage;}
    public boolean engaged(){return active&&!slain;}
    public boolean warning(){return engaged()&&attackClock>3.5f;}
    public boolean hurt(float damage){
        if(slain)return false;
        health=Math.max(0,health-damage);
        if(health<=450&&stage==1){stage=2;attackClock=0;struck=false;}
        if(health<=0){slain=true;active=false;return true;}
        return false;
    }
    public float update(Vector3 player,float dt){
        if(slain)return 0f;
        float range=location.dst2(player);
        if(range>550f){active=false;attackClock=0;struck=false;return 0f;}
        active=true;
        activeTime+=dt;
        attackClock+=dt*(stage==2?1.4f:1f);
        float distance=location.dst(player);
        float damage=0;
        if(attackClock>4.35f&&!struck){
            struck=true;
            if(distance<(stage==2?6.5f:5f))damage=stage==2?26f:17f;
        }
        if(attackClock>4.8f){attackClock=0;struck=false;}
        return damage;
    }
    public void render(ModelBatch batch,Environment lighting,float time){
        if(slain)return;
        float hover=MathUtils.sin(time*1.65f)*.16f;
        body.get(0).transform.idt().translate(location.x,2.05f+hover,location.z);
        body.get(1).transform.idt().translate(location.x,4.12f+hover,location.z);
        body.get(2).transform.idt().translate(location.x-.43f,5.02f+hover,location.z).rotate(Vector3.Z,-20f);
        body.get(3).transform.idt().translate(location.x,2.4f+hover,location.z-.65f).scale(2f,2f,2f);
        body.get(4).transform.idt().translate(location.x+.43f,5.02f+hover,location.z).rotate(Vector3.Z,20f);
        for(ModelInstance model:body)batch.render(model,lighting);
        for(int i=0;i<spikes.length;i++){
            float a=i*MathUtils.PI2/spikes.length+time*.7f;
            ModelInstance m=spikes[i];
            m.transform.idt().translate(location.x+MathUtils.sin(a)*2.1f,1.9f+MathUtils.sin(time+i)*.5f,location.z+MathUtils.cos(a)*2.1f)
                .rotate(Vector3.Z,180f);
            batch.render(m,lighting);
        }
        if(active){
            float intensity=warning()?1.8f:1f;
            for(int i=0;i<glyphs.length;i++){
                float a=i*MathUtils.PI2/glyphs.length+time*(stage==2?2.2f:1.2f);
                ModelInstance m=glyphs[i];
                m.transform.idt().translate(location.x+MathUtils.sin(a)*3.8f, .18f+MathUtils.sin(a*2f+time)*.18f, location.z+MathUtils.cos(a)*3.8f)
                    .scale(intensity,intensity,intensity);
                batch.render(m,lighting);
            }
        }
    }
    public void dispose(){for(Model m:models)m.dispose();}
}
