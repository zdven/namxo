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
        "Crystal heart essence","Heavenly ice pearl","Demon realm inheritance",
        "Immortal jade compass","Thunder essence core","Eternal sword soul",
        "Phoenix spirit feather","Five Elements scripture","Primordial star shard",
        "Dreamwalker relic","Celestial wood heart","Void path talisman",
        "Frozen moon technique","Nine Heavens medicine","Ancient demon sigil"
    };
    private static final String[] ROOTS={
        "Five Elements","Fire","Water","Wood","Metal","Earth",
        "Wind","Lightning","Ice","Dual Fire-Water","Heavenly","Void"
    };
    private static final int[] ROOT_WEIGHTS={19,13,13,12,12,12,7,5,3,2,1,1};
    private final Preferences storage;
    private final Random random=new Random();
    private final boolean[] found=new boolean[LOCATIONS.length];
    private final float[][] personalizedLocations=new float[LOCATIONS.length][2];
    private final long destinySeed;
    private final int rootIndex;
    private final int affinity;
    private final int fortune;
    private int evolvedRoot;
    private int evolutionLevel;
    private int spiritEssence;
    private final Vector3 secretEntrance=new Vector3();
    private boolean secretTrialCompleted;
    private int discovered;
    private int luckyFinds;
    private float meditationTime;
    private boolean meditating;
    private int meditationCycles;
    private String lastEvent="";

    public CultivationJourney(Preferences storage){
        this.storage=storage;
        long seed;
        if(storage.contains("destiny_seed")){
            seed=storage.getLong("destiny_seed");
        }else{
            seed=new Random().nextLong();
            storage.putLong("destiny_seed",seed).flush();
        }
        destinySeed=seed;
        Random geography=new Random(seed^0x6A09E667F3BCC909L);
        for(int i=0;i<LOCATIONS.length;i++){
            personalizedLocations[i][0]=LOCATIONS[i][0]+geography.nextFloat()*14f-7f;
            personalizedLocations[i][1]=LOCATIONS[i][1]+geography.nextFloat()*14f-7f;
        }
        Random destiny=new Random(seed);
        int ticket=destiny.nextInt(100);
        int chosen=ROOTS.length-1;
        for(int i=0;i<ROOT_WEIGHTS.length;i++){
            ticket-=ROOT_WEIGHTS[i];
            if(ticket<0){chosen=i;break;}
        }
        rootIndex=chosen;
        affinity=35+destiny.nextInt(61);
        fortune=1+destiny.nextInt(100);
        evolvedRoot=storage.getInteger("root_evolved_type",rootIndex);
        if(evolvedRoot<0||evolvedRoot>=ROOTS.length)evolvedRoot=rootIndex;
        evolutionLevel=storage.getInteger("root_evolution_level",0);
        spiritEssence=storage.getInteger("spirit_essence",0);
        secretTrialCompleted=storage.getBoolean("secret_trial_complete",false);
        int site=destiny.nextInt(LOCATIONS.length);
        float angle=destiny.nextFloat()*6.2831853f;
        secretEntrance.set(LOCATIONS[site][0]+(float)Math.cos(angle)*17f,0,
            LOCATIONS[site][1]+(float)Math.sin(angle)*17f);
        discovered=storage.getInteger("fortune_discovered",0);
        luckyFinds=storage.getInteger("lucky_finds",0);
        meditationCycles=storage.getInteger("meditation_cycles",0);
        for(int i=0;i<found.length;i++)found[i]=storage.getBoolean("fortune_"+i,false);
    }
    public String spiritRoot(){return ROOTS[evolvedRoot];}
    public int rootAffinity(){return Math.min(100,affinity+evolutionLevel*5);}
    public int evolutionLevel(){return evolutionLevel;}
    public int spiritEssence(){return spiritEssence;}
    public int evolutionCost(){return 3+evolutionLevel*3;}
    public boolean canEvolve(){return evolutionLevel<3&&spiritEssence>=evolutionCost();}
    public boolean evolve(){
        if(!canEvolve())return false;
        spiritEssence-=evolutionCost();
        evolutionLevel++;
        if(evolutionLevel==1&&evolvedRoot<6)evolvedRoot=6+(int)Math.floorMod(destinySeed,3L);
        if(evolutionLevel==2)evolvedRoot=9;
        if(evolutionLevel==3)evolvedRoot=Math.floorMod(destinySeed,2L)==0?10:11;
        storage.putInteger("root_evolution_level",evolutionLevel)
            .putInteger("root_evolved_type",evolvedRoot)
            .putInteger("spirit_essence",spiritEssence).flush();
        lastEvent="Spirit root awakened: "+spiritRoot();
        return true;
    }
    public Vector3 secretEntrance(){return new Vector3(secretEntrance);}
    public boolean secretTrialCompleted(){return secretTrialCompleted;}
    public boolean nearSecret(Vector3 p){return p.dst2(secretEntrance)<16f;}
    public Reward secretTrial(Vector3 p,int realm){
        if(secretTrialCompleted||!nearSecret(p)||realm<2)return null;
        secretTrialCompleted=true;
        spiritEssence+=3;
        luckyFinds++;
        lastEvent="SECRET REALM: Forgotten Immortal Trial";
        storage.putBoolean("secret_trial_complete",true)
            .putInteger("spirit_essence",spiritEssence)
            .putInteger("lucky_finds",luckyFinds).flush();
        return new Reward(90+realm*15,160,85,lastEvent);
    }
    public int fortuneScore(){return fortune;}
    public String destinyCode(){return Long.toHexString(destinySeed).toUpperCase();}
    public float cultivationMultiplier(){
        return (0.65f+rootAffinity()/100f)*(evolvedRoot>=10?1.22f:1f);
    }
    public int shrineCount(){return found.length;}
    public boolean shrineFound(int index){return found[index];}
    public Vector3 shrine(int index){return new Vector3(personalizedLocations[index][0],0,personalizedLocations[index][1]);}
    public int discovered(){return discovered;}
    public int luckyFinds(){return luckyFinds;}
    public int meditationCycles(){return meditationCycles;}
    public boolean meditating(){return meditating;}
    public float meditationProgress(){return Math.min(1f,meditationTime/6f);}
    public String lastEvent(){return lastEvent;}
    public String inheritanceAt(int index){
        Random roll=new Random(destinySeed^((long)(index+1)*0x9E3779B97F4A7C15L));
        return FINDS[roll.nextInt(FINDS.length)];
    }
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
        int xp=Math.max(1,Math.round((near>=0?19:11)*cultivationMultiplier()));
        int qi=Math.min(100,Math.round((near>=0?38:24)*cultivationMultiplier()));
        int gold=0;
        String message="Meditation complete ("+spiritRoot()+" root)";
        float luck=.06f+fortune*.0014f;
        if(random.nextFloat()<luck){
            xp+=Math.round(18*cultivationMultiplier());
            gold=4;
            luckyFinds++;
            if(random.nextFloat()<.42f)spiritEssence++;
            message="Fortunate insight during meditation";
        }
        lastEvent=message;
        storage.putInteger("meditation_cycles",meditationCycles)
            .putInteger("spirit_essence",spiritEssence)
            .putInteger("lucky_finds",luckyFinds).flush();
        return new Reward(xp,gold,qi,message);
    }
    public int nearestShrine(Vector3 pos,float distance){
        int nearest=-1;
        float limit=distance*distance;
        for(int i=0;i<LOCATIONS.length;i++){
            float dx=pos.x-personalizedLocations[i][0];
            float dz=pos.z-personalizedLocations[i][1];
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
        spiritEssence+=1;
        Random roll=new Random(destinySeed^((long)(i+1)*0xD1B54A32D192ED03L));
        boolean rare=roll.nextFloat()<(0.12f+fortune*.0027f);
        int xp=Math.round((rare?85:32)*cultivationMultiplier());
        int gold=rare?110:25;
        int qi=rare?65:30;
        if(rare)luckyFinds++;
        String message=(rare?"RARE INHERITANCE: ":"DISCOVERY: ")+inheritanceAt(i);
        lastEvent=message;
        storage.putBoolean("fortune_"+i,true)
            .putInteger("fortune_discovered",discovered)
            .putInteger("spirit_essence",spiritEssence)
            .putInteger("lucky_finds",luckyFinds).flush();
        return new Reward(xp,gold,qi,message);
    }
}
