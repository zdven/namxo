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

public final class FlyingSwordSkill {
    private final Model blade;
    private final Model guard;
    private final Model glow;
    private final ModelInstance[] swords=new ModelInstance[3];
    private final ModelInstance[] hilts=new ModelInstance[3];
    private final ModelInstance[] runes=new ModelInstance[16];
    private final Vector3 origin=new Vector3();
    private final Vector3 destination=new Vector3();
    private final Vector3 projectile=new Vector3();
    private float elapsed;
    private float total;
    private boolean active;
    private boolean impactReady;
    public FlyingSwordSkill(){
        ModelBuilder b=new ModelBuilder();
        long fmt=VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal;
        blade=b.createCone(.23f,1.55f,.15f,8,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("c7dcff"))),fmt);
        guard=b.createBox(.47f,.10f,.20f,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("bd9b70"))),fmt);
        glow=b.createSphere(.19f,.19f,.19f,8,7,
            new Material(ColorAttribute.createDiffuse(Color.valueOf("846bdf"))),fmt);
        for(int i=0;i<3;i++){
            swords[i]=new ModelInstance(blade);
            hilts[i]=new ModelInstance(guard);
        }
        for(int i=0;i<runes.length;i++)runes[i]=new ModelInstance(glow);
    }
    public boolean active(){return active;}
    public void cast(Vector3 from,Vector3 toward){
        origin.set(from);
        destination.set(toward);
        projectile.set(from);
        elapsed=0;
        total=1.35f;
        impactReady=false;
        active=true;
    }
    public boolean update(float dt){
        if(!active)return false;
        elapsed+=dt;
        float t=MathUtils.clamp(elapsed/total,0,1);
        if(t>.34f){
            float f=MathUtils.clamp((t-.34f)/.66f,0,1);
            f=f*f*(3f-2f*f);
            projectile.set(origin).lerp(destination,f);
        }
        if(t>=1){
            active=false;
            impactReady=true;
        }
        if(impactReady){
            impactReady=false;
            return true;
        }
        return false;
    }
    public void render(ModelBatch batch,Environment light,float time){
        if(!active)return;
        float phase=MathUtils.clamp(elapsed/.45f,0,1);
        float hover=MathUtils.sin(phase*MathUtils.PI*.5f);
        for(int i=0;i<swords.length;i++){
            float a=time*3.2f+i*MathUtils.PI2/3f;
            float spinRadius=(elapsed<.5f?1.0f:.4f);
            float x=(elapsed<.5f?origin.x:projectile.x)+MathUtils.cos(a)*spinRadius;
            float z=(elapsed<.5f?origin.z:projectile.z)+MathUtils.sin(a)*spinRadius;
            float y=1.1f+hover*1.25f+i*.25f;
            swords[i].transform.idt().translate(x,y,z)
                .rotate(Vector3.Y,a*MathUtils.radiansToDegrees)
                .rotate(Vector3.X,elapsed>.5f?78f:-10f);
            hilts[i].transform.idt().translate(x,y-.75f,z)
                .rotate(Vector3.Y,a*MathUtils.radiansToDegrees);
            batch.render(swords[i],light);
            batch.render(hilts[i],light);
        }
        for(int i=0;i<runes.length;i++){
            float a=time*2.2f+i*MathUtils.PI2/runes.length;
            float r=1.45f+MathUtils.sin(time*5f+i)*.08f;
            runes[i].transform.idt().translate(
                origin.x+MathUtils.cos(a)*r,
                .25f+hover*.5f,
                origin.z+MathUtils.sin(a)*r)
                .scale(.6f+hover,.6f+hover,.6f+hover);
            batch.render(runes[i],light);
        }
    }
    public void dispose(){
        blade.dispose();
        guard.dispose();
        glow.dispose();
    }
}
