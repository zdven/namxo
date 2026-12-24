package com.namxo.game;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.VertexAttributes;
import com.badlogic.gdx.graphics.g3d.Environment;
import com.badlogic.gdx.graphics.g3d.Material;
import com.badlogic.gdx.graphics.g3d.Model;
import com.badlogic.gdx.graphics.g3d.ModelBatch;
import com.badlogic.gdx.graphics.g3d.ModelInstance;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.graphics.g3d.loader.ObjLoader;
import com.badlogic.gdx.math.MathUtils;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.utils.Array;

public final class CultivatorAvatar {
    private static final int STILL=0,LEG_LEFT=1,LEG_RIGHT=2,COAT=3,HAIR_LEFT=4,HAIR_RIGHT=5,ARM_LEFT=6,ARM_RIGHT=7,TAIL=8,WEAPON=9;
    private static final long FORMAT=VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal;
    private static final class Part {
        final ModelInstance instance;
        final Vector3 local;
        final int animation;
        final float phase;
        Part(Model model,float x,float y,float z,int mode,float phase){
            instance=new ModelInstance(model);
            local=new Vector3(x,y,z);
            animation=mode;
            this.phase=phase;
        }
    }
    private final Array<Model> models=new Array<>();
    private final Array<Part> parts=new Array<>();
    private final ModelBuilder builder=new ModelBuilder();
    private float facing;
    private float targetFacing;
    private float locomotion;
    private float stridePhase;
    private float sway;
    private float lean;
    private float previousAttack;
    private boolean moving;
    private final Vector3 lastPosition=new Vector3();
    private boolean positionPrimed;
    private static final String BLACK="171826",HAIR="10121c",ROBE="292b42",LAPEL="53516c",SILVER="b9bfd0",SKIN="c9a38e",GOLD="bda67e",STEEL="c7d4e5",INDIGO="39374e";

    private Model model(float w,float h,float d,String color,int shape){
        Material material=new Material(ColorAttribute.createDiffuse(Color.valueOf(color)));
        Model m;
        if(shape==1)m=builder.createSphere(w,h,d,16,12,material,FORMAT);
        else if(shape==2)m=builder.createCylinder(w,h,d,14,material,FORMAT);
        else if(shape==3)m=builder.createCone(w,h,d,14,material,FORMAT);
        else m=builder.createBox(w,h,d,material,FORMAT);
        models.add(m);
        return m;
    }
    private Model imported(String filename,String color){
        try{
            Model m=new ObjLoader().loadModel(Gdx.files.internal("models/"+filename));
            if(m==null)throw new IllegalStateException("Mesh load returned null");
            for(Material mat:m.materials)mat.set(ColorAttribute.createDiffuse(Color.valueOf(color)));
            models.add(m);
            return m;
        }catch(Exception ex){
            Gdx.app.error("NAMXO", "Cannot load mesh "+filename+", fallback enabled",ex);
            return model(.54f,.77f,.48f,color,2);
        }
    }
    private void part(int shape,float w,float h,float d,String color,float x,float y,float z,int mode,float phase){
        parts.add(new Part(model(w,h,d,color,shape),x,y,z,mode,phase));
    }
    public CultivatorAvatar(){
        part(2,.55f,.61f,.42f,ROBE,0,1.50f,0,STILL,0);
        part(3,.72f,.58f,.47f,ROBE,0,1.14f,.015f,COAT,0);
        parts.add(new Part(imported("robe_skirt.obj",BLACK),0,1.13f,0,COAT,0));
        parts.add(new Part(imported("back_cape.obj",INDIGO),0,1.81f,0,TAIL,.7f));
        part(3,.28f,.85f,.28f,BLACK,-.20f,.46f,0,LEG_LEFT,0);
        part(3,.28f,.85f,.28f,BLACK,.20f,.46f,0,LEG_RIGHT,0);
        part(1,.23f,.17f,.43f,BLACK,-.20f,.12f,-.07f,LEG_LEFT,0);
        part(1,.23f,.17f,.43f,BLACK,.20f,.12f,-.07f,LEG_RIGHT,0);
        part(3,.24f,.86f,.27f,LAPEL,-.23f,1.46f,-.14f,STILL,0);
        part(3,.24f,.86f,.27f,SILVER,.23f,1.46f,-.14f,STILL,0);
        part(2,.70f,.10f,.52f,GOLD,0,1.16f,0,STILL,0);
        part(1,.19f,.15f,.08f,SILVER,0,1.16f,-.28f,STILL,0);
        part(2,.18f,.24f,.18f,SKIN,0,1.79f,0,STILL,0);
        part(1,.49f,.62f,.43f,SKIN,0,2.13f,-.01f,STILL,0);
        part(1,.55f,.33f,.48f,HAIR,0,2.41f,.06f,STILL,0);
        part(1,.52f,.16f,.24f,HAIR,0,2.36f,-.17f,STILL,0);
        part(3,.18f,.43f,.17f,HAIR,-.18f,2.21f,-.22f,HAIR_LEFT,0);
        part(3,.14f,.45f,.14f,HAIR,.17f,2.20f,-.22f,HAIR_RIGHT,0.7f);
        part(2,.23f,.11f,.22f,HAIR,0,2.57f,.08f,STILL,0);
        part(1,.25f,.09f,.15f,GOLD,0,2.61f,-.05f,STILL,0);
        parts.add(new Part(imported("long_hair.obj",HAIR),0,2.38f,0,TAIL,.3f));
        part(2,.24f,.58f,.26f,ROBE,-.40f,1.50f,0,ARM_LEFT,0);
        part(2,.24f,.58f,.26f,ROBE,.40f,1.50f,0,ARM_RIGHT,0);
        part(3,.43f,.48f,.36f,INDIGO,-.43f,1.22f,0,ARM_LEFT,0);
        part(3,.43f,.48f,.36f,INDIGO,.43f,1.22f,0,ARM_RIGHT,0);
        part(1,.17f,.22f,.17f,SKIN,-.45f,.99f,-.02f,ARM_LEFT,0);
        part(1,.17f,.22f,.17f,SKIN,.45f,.99f,-.02f,ARM_RIGHT,0);
        part(3,.28f,1.02f,.18f,INDIGO,-.38f,.82f,-.16f,COAT,.4f);
        part(3,.28f,1.04f,.18f,LAPEL,.38f,.82f,-.16f,COAT,1f);
        parts.add(new Part(imported("sword_blade.obj",STEEL),.66f,1.03f,-.12f,WEAPON,0));
        part(2,.28f,.08f,.17f,GOLD,.66f,.98f,-.12f,WEAPON,0);
        part(2,.12f,.32f,.12f,BLACK,.66f,.78f,-.12f,WEAPON,0);
        part(1,.14f,.14f,.14f,GOLD,.66f,.59f,-.12f,WEAPON,0);
        part(1,.07f,.04f,.05f,BLACK,-.105f,2.17f,-.214f,STILL,0);
        part(1,.07f,.04f,.05f,BLACK,.105f,2.17f,-.214f,STILL,0);
        part(1,.07f,.04f,.03f,INDIGO,0,2.045f,-.230f,STILL,0);
        part(2,.05f,.40f,.05f,GOLD,-.18f,1.48f,-.32f,STILL,0);
        part(2,.05f,.40f,.05f,GOLD,.18f,1.48f,-.32f,STILL,0);
    }
    public void move(float direction,boolean walking){
        targetFacing=direction;
        moving=walking;
    }
    private static float smooth(float value){
        float v=MathUtils.clamp(value,0f,1f);
        return v*v*(3f-2f*v);
    }
    public void render(ModelBatch batch,Environment light,Vector3 root,float elapsed,float attack,float dodge,float jump,float delta){
        float dt=MathUtils.clamp(delta,0f,.05f);
        float locomotionBlend=1f-(float)Math.exp(-dt*8.5f);
        locomotion=MathUtils.lerp(locomotion,moving?1f:0f,locomotionBlend);
        facing=MathUtils.lerpAngleDeg(facing,targetFacing,1f-(float)Math.exp(-dt*10f));
        stridePhase+=dt*(8.1f+locomotion*2.4f);
        float step=MathUtils.sin(stridePhase)*locomotion;
        float bob=(float)Math.abs(MathUtils.sin(stridePhase))*.055f*locomotion
            +MathUtils.sin(elapsed*1.7f)*.014f;
        float wind=MathUtils.sin(elapsed*2.1f)*3.2f+MathUtils.sin(elapsed*3.7f+1.8f)*2f;
        float targetLean=dodge>0?MathUtils.sin((.25f-dodge)*12.57f)*13f:0;
        lean=MathUtils.lerp(lean,targetLean,1f-(float)Math.exp(-dt*9f));
        sway=MathUtils.lerp(sway,step*3.2f,1f-(float)Math.exp(-dt*5.5f));
        float progress=attack>0?MathUtils.clamp(1f-attack/.35f,0f,1f):1f;
        float slash=0;
        if(attack>0){
            if(progress<.22f)slash=-33f*smooth(progress/.22f);
            else if(progress<.69f)slash=-33f+176f*smooth((progress-.22f)/.47f);
            else slash=143f*(1f-smooth((progress-.69f)/.31f));
        }
        previousAttack=attack;
        for(Part p:parts){
            float tilt=0,weapon=0,twist=0;
            float offset=0;
            switch(p.animation){
                case LEG_LEFT:
                    tilt=step*24f;
                    offset=Math.max(0f,step)*.075f;
                    break;
                case LEG_RIGHT:
                    tilt=-step*24f;
                    offset=Math.max(0f,-step)*.075f;
                    break;
                case COAT:
                    tilt=wind*.65f+step*5f+lean*.4f;
                    twist=sway*.55f;
                    break;
                case HAIR_LEFT:
                    tilt=(MathUtils.sin(elapsed*2.2f-p.phase*.5f)*4.3f+wind*.65f)*(.8f+p.phase*.08f)+lean*.24f;
                    break;
                case HAIR_RIGHT:
                    tilt=(MathUtils.sin(elapsed*2.2f-p.phase*.5f+1.3f)*4.1f-wind*.61f)*(.8f+p.phase*.08f)+lean*.24f;
                    break;
                case ARM_LEFT:
                    tilt=-step*14f-((attack>0)?slash*.11f:0);
                    break;
                case ARM_RIGHT:
                    tilt=step*12f+((attack>0)?slash*.18f:0);
                    twist=attack>0?slash*.12f:0f;
                    break;
                case TAIL:
                    tilt=wind*1.1f+MathUtils.sin(elapsed*3.5f-.7f)*3.2f+lean*.2f;
                    break;
                case WEAPON:
                    weapon=slash;
                    tilt=step*5f;
                    break;
                default:
                    tilt=MathUtils.sin(elapsed*1.7f+p.phase)*.35f;
                    break;
            }
            p.instance.transform.idt()
                .translate(root.x,root.y+bob+offset+(jump>0?MathUtils.sin(jump*9f)*.07f:0f),root.z)
                .rotate(Vector3.Y,facing)
                .rotate(Vector3.Z,lean*.35f);
            if(p.animation==WEAPON){
                p.instance.transform.translate(.66f,.96f,-.12f)
                    .rotate(Vector3.Z,weapon)
                    .translate(p.local.x-.66f,p.local.y-.96f,p.local.z+.12f)
                    .rotate(Vector3.X,tilt);
            }else{
                p.instance.transform.translate(p.local)
                    .rotate(Vector3.Y,twist)
                    .rotate(Vector3.X,tilt);
            }
            batch.render(p.instance,light);
        }
    }
    public void dispose(){for(Model m:models)m.dispose();}
}
