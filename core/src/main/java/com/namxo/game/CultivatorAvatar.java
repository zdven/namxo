package com.namxo.game;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.VertexAttributes;
import com.badlogic.gdx.graphics.g3d.*;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.math.MathUtils;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.utils.Array;
public final class CultivatorAvatar {
    static final class Limb {
        ModelInstance instance;
        float x,y,z;
        int animation;
        Limb(Model model,float x,float y,float z,int animation){
            instance=new ModelInstance(model);
            this.x=x;this.y=y;this.z=z;this.animation=animation;
        }
    }
    private final Array<Model> models=new Array<>();
    private final Array<Limb> limbs=new Array<>();
    private final ModelBuilder builder=new ModelBuilder();
    private float facing;
    private boolean walking;
    private Model block(float w,float h,float d,String hex) {
        Model m=builder.createBox(w,h,d,new Material(ColorAttribute.createDiffuse(Color.valueOf(hex))),
            VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal);
        models.add(m);
        return m;
    }
    private Model oval(float w,float h,float d,String hex){
        Model m=builder.createSphere(w,h,d,16,12,new Material(ColorAttribute.createDiffuse(Color.valueOf(hex))),
            VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal);
        models.add(m);
        return m;
    }
    private void add(boolean sphere,float w,float h,float d,String color,float x,float y,float z,int anim){
        limbs.add(new Limb(sphere?oval(w,h,d,color):block(w,h,d,color),x,y,z,anim));
    }
    public CultivatorAvatar(){
        add(false,.63f,.68f,.45f,"333348",0,1.45f,0,0);
        add(false,.59f,.40f,.36f,"4b435f",0,1.10f,0,0);
        add(false,.77f,.75f,.48f,"272438",0,.72f,.02f,3);
        add(false,.74f,.54f,.46f,"37364c",0,.53f,.02f,3);
        add(false,.12f,.63f,.27f,"1d1c29",-.19f,.33f,0,1);
        add(false,.12f,.63f,.27f,"1d1c29",.19f,.33f,0,2);
        add(false,.22f,.16f,.41f,"191824",-.19f,.08f,-.06f,1);
        add(false,.22f,.16f,.41f,"191824",.19f,.08f,-.06f,2);
        add(false,.24f,.58f,.23f,"514665",-.24f,1.40f,-.06f,0);
        add(false,.24f,.58f,.23f,"adb0c1",.24f,1.40f,-.06f,0);
        add(false,.66f,.09f,.50f,"b6a07f",0,1.13f,0,0);
        add(false,.12f,.12f,.05f,"c7d4e2",0,1.14f,-.26f,0);
        add(true,.45f,.56f,.40f,"d2aa91",0,2.01f,-.04f,0);
        add(true,.53f,.34f,.47f,"171623",0,2.27f,.03f,0);
        add(false,.45f,.15f,.12f,"171623",0,2.26f,-.18f,0);
        add(false,.20f,.14f,.20f,"191824",0,2.45f,.03f,0);
        add(false,.23f,.07f,.09f,"c2aa80",0,2.48f,-.03f,0);
        add(false,.11f,.67f,.10f,"1a1826",-.28f,1.93f,.12f,4);
        add(false,.11f,.67f,.10f,"1a1826",.28f,1.93f,.12f,5);
        add(false,.40f,1.18f,.07f,"1a1927",0,1.25f,.28f,8);
        add(false,.24f,1.08f,.07f,"171622",-.26f,1.30f,.29f,4);
        add(false,.24f,1.08f,.07f,"171622",.26f,1.30f,.29f,5);
        add(false,.20f,.57f,.27f,"28263b",-.40f,1.42f,0,6);
        add(false,.20f,.57f,.27f,"28263b",.40f,1.42f,0,7);
        add(false,.32f,.43f,.32f,"51465f",-.45f,1.20f,-.01f,6);
        add(false,.32f,.43f,.32f,"51465f",.45f,1.20f,-.01f,7);
        add(true,.17f,.20f,.17f,"d2aa91",-.46f,.96f,-.04f,6);
        add(true,.17f,.20f,.17f,"d2aa91",.46f,.96f,-.04f,7);
        add(false,.10f,1.15f,.09f,"c2d2e5",.67f,1.38f,-.17f,9);
        add(false,.27f,.07f,.16f,"b9a080",.67f,.87f,-.17f,9);
        add(false,.12f,.28f,.13f,"252438",.67f,.63f,-.17f,9);
        add(false,.13f,.12f,.13f,"b9c7e0",.67f,1.99f,-.17f,9);
    }
    public void move(float yaw,boolean walking){facing=yaw;this.walking=walking;}
    public void render(ModelBatch batch,Environment lighting,Vector3 root,float elapsed,float attack){
        float step=walking?MathUtils.sin(elapsed*10f):0;
        float bob=walking?Math.abs(step)*.06f:0;
        float wind=MathUtils.sin(elapsed*2.4f)*7f;
        for(Limb p:limbs){
            float rotation=0,blade=0;
            switch(p.animation){
                case 1:rotation=step*17;break;
                case 2:rotation=-step*17;break;
                case 3:rotation=wind*.7f;break;
                case 4:rotation=wind*1.4f;break;
                case 5:rotation=-wind*1.4f;break;
                case 6:rotation=-step*11;break;
                case 7:rotation=step*11;break;
                case 8:rotation=wind*.8f;break;
                case 9:blade=attack>0?MathUtils.sin((.35f-attack)*8.9f)*125f:0;break;
                default:break;
            }
            p.instance.transform.setToTranslation(root.x,root.y+p.y+bob,root.z)
                .rotate(Vector3.Y,facing).translate(p.x,0,p.z)
                .rotate(Vector3.X,rotation).rotate(Vector3.Z,blade);
            batch.render(p.instance,lighting);
        }
    }
    public void dispose(){for(Model m:models)m.dispose();}
}
