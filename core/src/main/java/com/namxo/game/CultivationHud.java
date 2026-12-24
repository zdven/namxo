package com.namxo.game;

import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.g2d.BitmapFont;
import com.badlogic.gdx.graphics.g2d.SpriteBatch;
import com.badlogic.gdx.graphics.glutils.ShapeRenderer;
import com.badlogic.gdx.math.MathUtils;
import com.badlogic.gdx.utils.Align;

public final class CultivationHud {
    public static final int MEDITATE=1,FIND=2,ROOT=3,RIFT=4,SWORD=5,ULTIMATE=6,
        JUMP=7,DODGE=8,TALK=9,ATTACK=10;
    private static final String[] LABELS={
        "","MEDIT","FIND","ROOT","RIFT","SWORD","ULT","JUMP","DODGE","TALK","ATTACK"
    };
    private static final Color BASE=new Color(.075f,.09f,.115f,.79f);
    private static final Color HIGHLIGHT=new Color(.29f,.36f,.39f,.72f);
    private static final Color BORDER=new Color(.52f,.55f,.55f,.42f);
    private static final Color TEXT=new Color(.94f,.91f,.84f,1f);
    private static final Color SECONDARY=new Color(.70f,.76f,.78f,1f);

    private float left(int control,float width){
        if(control<=3)return width*(.28f+(control-1)*.085f);
        if(control<=6)return width*(.55f+(control-4)*.085f);
        return width*(control%2==1?.83f:.915f);
    }
    private float bottom(int control,float height){
        return height*((control<=6||control<=8)?.10f:.215f);
    }
    private float buttonWidth(float width){return width*.075f;}
    private float buttonHeight(float height){return height*.09f;}

    public int hit(float x,float y,float w,float h){
        float width=buttonWidth(w),height=buttonHeight(h);
        for(int id=1;id<=10;id++){
            float l=left(id,w),b=bottom(id,h);
            float margin=Math.min(7f,h*.018f);
            if(x>=l-margin&&x<=l+width+margin&&y>=b-margin&&y<=b+height+margin)return id;
        }
        return 0;
    }
    private void rounded(ShapeRenderer shapes,float x,float y,float w,float h,float r){
        shapes.rect(x+r,y,w-2*r,h);
        shapes.rect(x,y+r,r,h-2*r);
        shapes.rect(x+w-r,y+r,r,h-2*r);
        shapes.circle(x+r,y+r,r,10);
        shapes.circle(x+w-r,y+r,r,10);
        shapes.circle(x+r,y+h-r,r,10);
        shapes.circle(x+w-r,y+h-r,r,10);
    }
    public void shapes(ShapeRenderer sh,float w,float h,float joyX,float joyY,
                       boolean meditating,float riftCooldown,float swordCooldown,float ultimateCooldown){
        float r=Math.min(56f,h*.105f);
        float centerX=w*.13f,centerY=h*.16f;
        sh.setColor(BASE);
        sh.circle(centerX,centerY,r,38);
        sh.setColor(BORDER);
        sh.circle(centerX,centerY,r*.72f,38);
        sh.setColor(BASE);
        sh.circle(centerX,centerY,r*.67f,38);
        sh.setColor(TEXT);
        sh.circle(centerX+joyX*r*.45f,centerY+joyY*r*.45f,r*.30f,26);
        for(int group=0;group<2;group++){
            float left=(group==0?.277f:.548f)*w;
            float width=w*.252f;
            sh.setColor(BASE);
            rounded(sh,left-5,h*.088f,width+10,h*.117f,8f);
            sh.setColor(BORDER);
            sh.rect(left,h*.194f,width,Math.max(1f,h*.002f));
        }
        float width=buttonWidth(w),height=buttonHeight(h);
        for(int id=1;id<=10;id++){
            float x=left(id,w),y=bottom(id,h);
            boolean active=(id==MEDITATE&&meditating)
                ||(id==RIFT&&riftCooldown<=0)
                ||(id==SWORD&&swordCooldown<=0)
                ||(id==ULTIMATE&&ultimateCooldown<=0);
            sh.setColor(active?HIGHLIGHT:BASE);
            rounded(sh,x,y,width,height,Math.min(9f,height*.20f));
            sh.setColor(BORDER);
            sh.rect(x+7f,y+4f,Math.max(0,width-14f),Math.max(1f,h*.002f));
        }
    }
    public void labels(BitmapFont font,SpriteBatch batch,float w,float h,
                       boolean meditating,float riftCooldown,float swordCooldown,float ultimateCooldown){
        Color old=font.getColor().cpy();
        float width=buttonWidth(w),height=buttonHeight(h);
        for(int id=1;id<=10;id++){
            String caption=id==MEDITATE&&meditating?"STOP":LABELS[id];
            if(id==RIFT&&riftCooldown>0)caption=""+MathUtils.ceil(riftCooldown)+"s";
            if(id==SWORD&&swordCooldown>0)caption=""+MathUtils.ceil(swordCooldown)+"s";
            if(id==ULTIMATE&&ultimateCooldown>0)caption=""+MathUtils.ceil(ultimateCooldown)+"s";
            float x=left(id,w),y=bottom(id,h);
            font.setColor(id==ATTACK?TEXT:SECONDARY);
            font.draw(batch,caption,x,y+height*.60f,width,Align.center,false);
        }
        font.setColor(old);
    }
}
