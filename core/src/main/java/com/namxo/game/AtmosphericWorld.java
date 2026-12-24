package com.namxo.game;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.VertexAttributes;
import com.badlogic.gdx.graphics.g3d.*;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.graphics.g3d.loader.ObjLoader;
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
    private Model imported(String filename,String colour){
        try{
            Model mesh=new ObjLoader().loadModel(Gdx.files.internal("models/"+filename));
            if(mesh==null)throw new IllegalStateException("Empty 3D geometry");
            for(Material material:mesh.materials)
                material.set(ColorAttribute.createDiffuse(Color.valueOf(colour)));
            models.add(mesh);
            return mesh;
        }catch(Exception error){
            Gdx.app.error("NAMXO world","Fallback for "+filename,error);
            return build(0,4f,.28f,3f,colour,8);
        }
    }
    private void gate(float x,float z,boolean large){
        Model columns=build(1,.42f,5.3f,.42f,"483a35",12);
        Model plinth=build(0,.83f,.58f,.83f,"8d8479",8);
        Model beam=build(0,8.1f,.42f,.70f,"5b4136",8);
        Model roof=imported("sect_roof.obj","353946");
        Model tileLines=imported("roof_tiles.obj","8e8d8a");
        Model bracket=build(0,.44f,.55f,.56f,"b29c71",8);
        Model ornament=build(3,.45f,.72f,.45f,"bb9d6d",12);
        Model slab=build(0,9f,.22f,3.5f,"827c75",8);
        float scale=large?1.2f:1f;
        place(slab,x,.06f,z+1f,scale,1,scale,0,0);
        for(int side=-1;side<=1;side+=2){
            place(plinth,x+side*3.4f,.28f,z,scale,1,scale,0,0);
            place(columns,x+side*3.4f,2.95f*scale,z,scale,scale,scale,0,0);
            place(bracket,x+side*3.4f,5.6f*scale,z,scale,scale,scale,0,0);
            place(ornament,x+side*4.5f,6.1f*scale,z,scale,1,scale,0,0);
        }
        place(beam,x,5.65f*scale,z,scale,scale,scale,0,0);
        place(roof,x,6.0f*scale,z,scale,scale,scale,0,0);
        place(tileLines,x,6.09f*scale,z,scale,scale,scale,0,0);
    }
    private void hall(float x,float z,float scale){
        Model foundation=build(0,17f,.58f,11.0f,"6b6660",8);
        Model foundationEdge=build(0,17.5f,.14f,11.4f,"b9a787",8);
        Model wall=build(0,15.2f,5.9f,8.5f,"51433e",8);
        Model face=build(0,3.0f,4.35f,.35f,"775c47",8);
        Model pillar=build(1,.52f,6.7f,.52f,"4e3832",12);
        Model foot=build(0,.94f,.42f,.95f,"a68e73",8);
        Model crossbeam=build(0,16.5f,.4f,.8f,"8c6f54",8);
        Model roof=imported("sect_roof.obj","303846");
        Model ribs=imported("roof_tiles.obj","a59a85");
        Model step=build(0,7.0f,.26f,.86f,"9a8d7a",8);
        place(foundation,x,.29f*scale,z,scale,scale,scale,0,0);
        place(foundationEdge,x,.64f*scale,z,scale,scale,scale,0,0);
        place(wall,x,3.6f*scale,z,scale,scale,scale,0,0);
        for(int column=-2;column<=2;column++){
            float px=x+column*3.25f*scale;
            place(foot,px,.89f*scale,z-4.6f*scale,scale,scale,scale,0,0);
            place(pillar,px,4.1f*scale,z-4.6f*scale,scale,scale,scale,0,0);
        }
        for(int col=-1;col<=1;col++){
            if(col==0)continue;
            place(face,x+col*5.1f*scale,3f*scale,z-4.34f*scale,scale,scale,scale,0,0);
        }
        place(crossbeam,x,7.05f*scale,z-4.6f*scale,scale,scale,scale,0,0);
        place(roof,x,7.85f*scale,z,scale*1.06f,scale*1.05f,scale*.94f,0,0);
        place(ribs,x,7.94f*scale,z,scale*1.06f,scale*1.05f,scale*.94f,0,0);
        for(int k=0;k<5;k++)
            place(step,x,(.12f+k*.13f)*scale,z-(6.4f+k*.79f)*scale,
                scale*(1.15f-k*.085f),scale,scale,0,0);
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
        Model cliff=imported("cliff_massif.obj","515962");
        Model distantCliff=imported("cliff_massif.obj","737a7e");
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
        hall(0,-32,1.05f);
        hall(64,-29,.92f);
        hall(-64,47,.8f);
        hall(64,47,.85f);
        for(int i=0;i<12;i++){
            float x=(i-5.5f)*14f;
            float z=-34f-(i%3)*8f;
            if(i==5||i==6)continue;
            place(i%3==0?distantCliff:cliff,x,1.7f,z,1.2f+random.nextFloat()*.7f,1f+random.nextFloat()*.7f,1,random.nextFloat()*360f,0);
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
