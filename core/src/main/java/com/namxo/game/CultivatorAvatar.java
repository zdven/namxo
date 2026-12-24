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
    private boolean moving;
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
    private void part(int shape,float w,float h,float d,String color,float x,float y,float z,int mode,float phase){
        parts.add(new Part(model(w,h,d,color,shape),x,y,z,mode,phase));
    }
    public CultivatorAvatar(){
        part(2,.55f,.61f,.42f,ROBE,0,1.50f,0,STILL,0);
        part(3,.72f,.58f,.47f,ROBE,0,1.14f,.015f,COAT,0);
        part(3,1.08f,1.17f,.60f,BLACK,0,.72f,.045f,COAT,0);
        part(3,.72f,.78f,.50f,INDIGO,0,.69f,-.015f,COAT,1.5f);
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
        part(3,.18f,.88f,.16f,HAIR,-.28f,1.91f,.16f,HAIR_LEFT,0.8f);
        part(3,.18f,.84f,.16f,HAIR,.28f,1.90f,.16f,HAIR_RIGHT,1.4f);
        part(3,.15f,1.27f,.13f,HAIR,-.18f,1.50f,.29f,HAIR_LEFT,0.4f);
        part(3,.15f,1.25f,.13f,HAIR,.18f,1.49f,.29f,HAIR_RIGHT,1.2f);
        part(3,.25f,1.45f,.17f,HAIR,0,1.34f,.31f,TAIL,0);
        part(2,.24f,.58f,.26f,ROBE,-.40f,1.50f,0,ARM_LEFT,0);
        part(2,.24f,.58f,.26f,ROBE,.40f,1.50f,0,ARM_RIGHT,0);
        part(3,.43f,.48f,.36f,INDIGO,-.43f,1.22f,0,ARM_LEFT,0);
        part(3,.43f,.48f,.36f,INDIGO,.43f,1.22f,0,ARM_RIGHT,0);
        part(1,.17f,.22f,.17f,SKIN,-.45f,.99f,-.02f,ARM_LEFT,0);
        part(1,.17f,.22f,.17f,SKIN,.45f,.99f,-.02f,ARM_RIGHT,0);
        part(3,.28f,1.02f,.18f,INDIGO,-.38f,.82f,-.16f,COAT,.4f);
        part(3,.28f,1.04f,.18f,LAPEL,.38f,.82f,-.16f,COAT,1f);
        part(2,.13f,1.02f,.11f,STEEL,.66f,1.49f,-.12f,WEAPON,0);
        part(3,.17f,.42f,.14f,STEEL,.66f,2.20f,-.12f,WEAPON,0);
        part(2,.28f,.08f,.17f,GOLD,.66f,.98f,-.12f,WEAPON,0);
        part(2,.12f,.32f,.12f,BLACK,.66f,.78f,-.12f,WEAPON,0);
        part(1,.14f,.14f,.14f,GOLD,.66f,.59f,-.12f,WEAPON,0);
        part(1,.07f,.04f,.05f,BLACK,-.105f,2.17f,-.214f,STILL,0);
        part(1,.07f,.04f,.05f,BLACK,.105f,2.17f,-.214f,STILL,0);
        part(1,.07f,.04f,.03f,INDIGO,0,2.045f,-.230f,STILL,0);
        part(2,.05f,.40f,.05f,GOLD,-.18f,1.48f,-.32f,STILL,0);
        part(2,.05f,.40f,.05f,GOLD,.18f,1.48f,-.32f,STILL,0);
    }
    public void move(float direction,boolean walking){facing=direction;moving=walking;}
    public void render(ModelBatch batch,Environment light,Vector3 root,float elapsed,float attack){
        float step=moving?MathUtils.sin(elapsed*10f):0;
        float bob=moving?Math.abs(step)*.065f:MathUtils.sin(elapsed*2f)*.012f;
        float wind=MathUtils.sin(elapsed*2.5f)*5.5f;
        float strike=attack>0?MathUtils.sin((.35f-attack)*8.9f)*123f:0;
        for(Part p:parts){
            float tilt=0,weapon=0;
            switch(p.animation){
                case LEG_LEFT:tilt=step*16f;break;
                case LEG_RIGHT:tilt=-step*16f;break;
                case COAT:tilt=wind*.7f+step*3f;break;
                case HAIR_LEFT:tilt=wind*(1.2f+p.phase*.16f);break;
                case HAIR_RIGHT:tilt=-wind*(1.2f+p.phase*.16f);break;
                case ARM_LEFT:tilt=-step*10;break;
                case ARM_RIGHT:tilt=step*10;break;
                case TAIL:tilt=wind*.9f;break;
                case WEAPON:weapon=strike;break;
                default:break;
            }
            p.instance.transform.idt().translate(root.x,root.y+bob,root.z)
                .rotate(Vector3.Y,facing).translate(p.local)
                .rotate(Vector3.X,tilt).rotate(Vector3.Z,weapon);
            batch.render(p.instance,light);
        }
    }
    public void dispose(){for(Model m:models)m.dispose();}
}
