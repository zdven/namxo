package com.namxo.game;

import com.badlogic.gdx.Preferences;
import com.badlogic.gdx.math.Vector3;
import java.util.Random;

public final class CultivationJourney {
    public static final class Reward {
        public int xp;
        public int gold;
        public int qi;
        public String name;
        Reward(int xp,int gold,int qi,String name){
            this.xp=xp;this.gold=gold;this.qi=qi;this.name=name;
        }
    }
    private static final float[][] LOCATIONS={
        {12,12},{76,12},{-52,12},{12,76},{76,76},{-52,76}
    };
    private static final String[] FINDS={
        "Ancient jade seal","Buried spirit herb","Forgotten sword scripture",
        "Crystal heart essence","Heavenly ice pearl","Demon realm inheritance"
    };
    private final Preferences storage;
    private final Random chance=new Random();
    private final boolean[] found=new boolean[LOCATIONS.length];
    private int discovered;
    private int luckyFinds;
    private float meditationTime;
    private boolean meditating;
    private int meditationCycles;
    private String lastEvent="";

    public CultivationJourney(Preferences storage){
        this.storage=storage;
        discovered=storage.getInteger("fortune_discovered",0);
        luckyFinds=storage.getInteger("lucky_finds",0);
        meditationCycles=storage.getInteger("meditation_cycles",0);
        for(int i=0;i<found.length;i++)found[i]=storage.getBoolean("fortune_"+i,false);
    }
    public int shrineCount(){return found.length;}
    public boolean shrineFound(int index){return found[index];}
    public Vector3 shrine(int index){return new Vector3(LOCATIONS[index][0],0,LOCATIONS[index][1]);}
    public int discovered(){return discovered;}
    public int luckyFinds(){return luckyFinds;}
    public int meditationCycles(){return meditationCycles;}
    public boolean meditating(){return meditating;}
    public float meditationProgress(){return Math.min(1f,meditationTime/6f);}
    public String lastEvent(){return lastEvent;}

    public boolean startMeditating(){
        if(meditating)return false;
        meditationTime=0;
        meditating=true;
        lastEvent="Meditating - breathe, gather Qi and focus.";
        return true;
    }
    public void stopMeditating(){
        meditating=false;
        meditationTime=0;
    }
    public Reward updateMeditation(float delta,Vector3 player){
        if(!meditating)return null;
        meditationTime+=delta;
        if(meditationTime<6f)return null;
        meditationTime=0;
        meditationCycles++;
        int near=nearestShrine(player,6f);
        int xp=near>=0?19:11;
        int qi=near>=0?38:24;
        int gold=0;
        String message="Meditation complete";
        if(chance.nextFloat()<.16f){
            xp+=18;
            gold=4;
            luckyFinds++;
            message="Fortunate insight during meditation";
        }
        lastEvent=message;
        storage.putInteger("meditation_cycles",meditationCycles)
            .putInteger("lucky_finds",luckyFinds).flush();
        return new Reward(xp,gold,qi,message);
    }
    public int nearestShrine(Vector3 pos,float distance){
        int nearest=-1;
        float limit=distance*distance;
        for(int i=0;i<LOCATIONS.length;i++){
            float dx=pos.x-LOCATIONS[i][0];
            float dz=pos.z-LOCATIONS[i][1];
            float d=dx*dx+dz*dz;
            if(d<limit){limit=d;nearest=i;}
        }
        return nearest;
    }
    public Reward discover(Vector3 player){
        int i=nearestShrine(player,3.6f);
        if(i<0||found[i])return null;
        found[i]=true;
        discovered++;
        boolean rare=chance.nextFloat()<.28f;
        int xp=rare?85:32;
        int gold=rare?110:25;
        int qi=rare?65:30;
        if(rare)luckyFinds++;
        String message=(rare?"RARE INHERITANCE: ":"DISCOVERY: ")+FINDS[i];
        lastEvent=message;
        storage.putBoolean("fortune_"+i,true)
            .putInteger("fortune_discovered",discovered)
            .putInteger("lucky_finds",luckyFinds).flush();
        return new Reward(xp,gold,qi,message);
    }
}
