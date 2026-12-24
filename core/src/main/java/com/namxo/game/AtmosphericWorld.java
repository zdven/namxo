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

public final class AtmosphericWorld {
    private final Array<Model> models=new Array<>();
    private final Array<ModelInstance> props=new Array<>();
    private final Array<Vector3> positions=new Array<>();
    private final ModelBuilder builder=new ModelBuilder();
    private final Random random=new Random(8183L);
    private static final long FMT=VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal;

    private Model build(int type,float x,float y,float z,String hex,int detail){
        Material mat=new Material(ColorAttribute.createDiffuse(Color.valueOf(hex)));
        Model model;
        if(type==1)model=builder.createCylinder(x,y,z,detail,mat,FMT);
        else if(type==2)model=builder.createCone(x,y,z,detail,mat,FMT);
        else if(type==3)model=builder.createSphere(x,y,z,detail,6,mat,FMT);
        else model=builder.createBox(x,y,z,mat,FMT);
        models.add(model);
        return model;
    }
    private void place(Model model,float x,float y,float z,float sx,float sy,float sz,float yaw,float roll){
        ModelInstance instance=new ModelInstance(model);
        instance.transform.idt().translate(x,y,z)
            .rotate(Vector3.Y,yaw).rotate(Vector3.Z,roll).scale(sx,sy,sz);
        props.add(instance);
        positions.add(new Vector3(x,0,z));
    }
    private void gate(float x,float z,boolean large){
        Model post=build(0,.38f,4.8f,.38f,"38252c",8);
        Model lintel=build(0,7.2f,.34f,.55f,"47333b",8);
        Model roof=build(0,9.0f,.38f,2.9f,"343743",8);
        Model roofEdge=build(0,9.5f,.16f,3.1f,"b29b76",8);
        Model steps=build(0,7.5f,.24f,4.8f,"726b6c",8);
        Model gold=build(3,.5f,.65f,.5f,"ddb07e",10);
        float scale=large?1.5f:1f;
        place(steps,x,.02f,z+1.5f,scale,1,scale,0,0);
        for(int dir:new int[]{-1,1}){
            place(post,x+dir*3.15f,2.3f,z,scale,scale,scale,0,0);
            place(gold,x+dir*3.15f,4.25f*scale,z-.3f,1,1,1,0,0);
        }
        place(lintel,x,4.53f*scale,z,scale,scale,scale,0,0);
        place(roof,x,4.85f*scale,z,scale,scale,scale,0,0);
        place(roofEdge,x,5.06f*scale,z,scale,scale,scale,0,0);
        for(int dir:new int[]{-1,1}){
            Model slope=build(0,4.25f,.20f,2.7f,"292d35",8);
            place(slope,x+dir*2.0f,5.33f*scale,z,scale,scale,scale,0,dir*15);
        }
    }
    public AtmosphericWorld(){
        Model bark=build(1,.46f,4.7f,.47f,"4c3d3a",9);
        Model bark2=build(1,.29f,3.2f,.29f,"655044",9);
        Model cedar=build(2,3.8f,4.5f,3.8f,"304c45",8);
        Model evergreen=build(2,3.0f,4.2f,3.0f,"39564c",8);
        Model jade=build(2,4.3f,3.4f,4.3f,"446559",8);
        Model bamboo=build(1,.14f,5.4f,.14f,"647566",7);
        Model bambooLeaf=build(2,.46f,2.0f,.20f,"486955",7);
        Model boulder=build(3,2.4f,1.7f,1.8f,"686b71",9);
        Model boulderDark=build(3,3.0f,2.3f,2.4f,"555960",9);
        Model ridge=build(2,14f,17f,12f,"464b55",7);
        Model path=build(0,3.6f,.045f,34f,"777061",8);
        Model pathTrim=build(0,.22f,.09f,34f,"968a75",8);
        Model grass=build(2,.40f,.62f,.40f,"49624f",5);

        for(int region=0;region<6;region++){
            float cx=(region%3==0?0:region%3==1?64:-64);
            float cz=(region<3?0:64);
            place(path,cx,.035f,cz,1,1,1,0,0);
            place(pathTrim,cx-1.82f,.055f,cz,1,1,1,0,0);
            place(pathTrim,cx+1.82f,.055f,cz,1,1,1,0,0);
            for(int i=0;i<12;i++){
                float x=cx+random.nextFloat()*52f-26f;
                float z=cz+random.nextFloat()*52f-26f;
                if(Math.abs(x-cx)<5.4f||Math.abs(z-cz)<3.5f)continue;
                float scale=.80f+random.nextFloat()*.7f;
                if(region==1||region==4){
                    for(int stem=0;stem<3;stem++){
                        float xx=x+stem*.35f;
                        float zz=z+(stem%2)*.41f;
                        place(bamboo,xx,2.7f*scale,zz,scale,scale,scale,0,random.nextFloat()*5-2.5f);
                        for(int leaf=0;leaf<3;leaf++)
                            place(bambooLeaf,xx+(leaf-1)*.33f,3.4f*scale+leaf*.53f,zz,.8f,1,.9f,leaf*113,leaf%2==0?38:-40);
                    }
                }else{
                    place(bark,x,2.15f*scale,z,scale,scale,scale,random.nextFloat()*360,0);
                    place(bark2,x+.14f*scale,4.07f*scale,z,scale,scale,scale,0,5);
                    place(cedar,x,4.7f*scale,z,scale,scale,scale,0,0);
                    place(evergreen,x,6.38f*scale,z,scale*.8f,scale*.85f,scale*.8f,0,0);
                    place(jade,x,3.55f*scale,z,scale*.91f,scale*.84f,scale*.91f,0,0);
                }
            }
            for(int i=0;i<8;i++){
                float x=cx+random.nextFloat()*54f-27f;
                float z=cz+random.nextFloat()*54f-27f;
                if(Math.abs(x-cx)<4f)continue;
                float scale=.6f+random.nextFloat()*1.5f;
                place(i%2==0?boulder:boulderDark,x,.6f*scale,z,scale,scale*.85f,scale,random.nextFloat()*360,random.nextFloat()*9);
            }
            for(int i=0;i<20;i++){
                float x=cx+random.nextFloat()*54f-27f;
                float z=cz+random.nextFloat()*54f-27f;
                if(Math.abs(x-cx)<2.7f)continue;
                place(grass,x,.25f,z,.7f+random.nextFloat(),1,.65f+random.nextFloat(),random.nextFloat()*360,0);
            }
        }
        gate(0,-20,true);
        gate(64,-17,true);
        gate(-64,57,false);
        gate(64,56,false);
        for(int i=0;i<12;i++){
            float x=(i-5.5f)*14f;
            float z=-34f-(i%3)*8f;
            if(i==5||i==6)continue;
            place(ridge,x,7.9f,z,1.2f+random.nextFloat()*.7f,1.0f+random.nextFloat()*.6f,1,0,0);
        }
    }
    public void render(ModelBatch batch,Environment light,Vector3 player,float drawRange,float density){
        float cutoff=drawRange*drawRange;
        int skip=density<.5f?3:density<.8f?2:1;
        for(int i=0;i<props.size;i++){
            if(i%skip!=0)continue;
            if(positions.get(i).dst2(player)>cutoff)continue;
            batch.render(props.get(i),light);
        }
    }
    public void dispose(){for(Model model:models)model.dispose();}
}
