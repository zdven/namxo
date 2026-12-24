package com.namxo.game;

import com.badlogic.gdx.ApplicationAdapter;
import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.Input;
import com.badlogic.gdx.Preferences;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.GL20;
import com.badlogic.gdx.graphics.PerspectiveCamera;
import com.badlogic.gdx.graphics.VertexAttributes;
import com.badlogic.gdx.graphics.g2d.BitmapFont;
import com.badlogic.gdx.graphics.g2d.SpriteBatch;
import com.badlogic.gdx.graphics.glutils.ShapeRenderer;
import com.badlogic.gdx.graphics.g3d.*;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.environment.DirectionalLight;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.math.MathUtils;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.utils.Array;
import java.util.Random;

public final class NamxoGame extends ApplicationAdapter {
    static class Thing {
        ModelInstance model;
        Vector3 pos = new Vector3();
        int kind;
        float health;
        String name;
        Thing(Model model,float x,float z,int kind,String name) {
            this.model=new ModelInstance(model);
            this.pos.set(x,0,z);
            this.kind=kind;
            this.name=name;
            this.health=kind==2?70:100;
        }
    }
    private final Array<Model> models=new Array<>();
    private final Array<Thing> things=new Array<>();
    private final Random random=new Random(66);
    private ModelBatch batch;
    private Environment lights;
    private PerspectiveCamera camera;
    private ModelBuilder builder;
    private BitmapFont font;
    private SpriteBatch sprites;
    private ShapeRenderer shapes;
    private CultivatorAvatar avatar;
    private AtmosphericWorld atmosphericWorld;
    private float avatarFacing;
    private boolean avatarMoving;
    private ModelInstance ground;
    private ModelInstance[] regionTiles;
    private Model treeTrunk, treeTop, stone, demon, villager, crystal;
    private Vector3 pos=new Vector3(0,0,0);
    private float camYaw=0.2f, camPitch=0.32f, hp=100, qi=100, stamina=100, xp=0, time=0, attackTimer=0, dodgeTimer=0, hitTimer=0;
    private float riftCooldown, swordCooldown, ultimateCooldown, ultimateTimer;
    private BossEncounter boss;
    private boolean bossRewarded;
    private FlyingSwordSkill flyingSword;
    private Thing swordTarget;
    private int realm=1,gold=0,kills=0,chapter=1;
    private static final String[] QUALITY_NAMES={"LOW","MEDIUM","HIGH","ULTRA"};
    private static final int[] FPS_LEVELS={30,45,60,90,120,0};
    private int quality=2, fpsIndex=2;
    private boolean showFps=true;
    private float drawRange=65;
    private float objectDensity=0.76f;
    private String notice="Find the sect elder and begin your cultivation", panel="";
    private boolean touchedAttack,touchedJump,touchedDodge,touchedTalk,touchedRift,touchedSword,touchedUltimate;
    private int joystickPointer=-1,cameraPointer=-1;
    private float joyX,joyY,lastCamX,lastCamY;
    private boolean bossAwake=false;
    private float audioCooldown;
    private SynthAudio sound;
    private CombatEffects combatEffects;
    private CultivationJourney journey;
    private Model shrineModel;
    private final Array<ModelInstance> shrineVisuals=new Array<>();
    private boolean touchedMeditate,touchedDiscover;
    private float meditationPulse;
    private boolean inSecretRealm,touchedEvolve;
    private ModelInstance secretGround,secretAltar,secretEntrance;
    private final Vector3 returnLocation=new Vector3();
    private Preferences save;
    private final String[] zones={"MOONLIT FOREST","HEAVENLY SECT","CRIMSON CASTLE","ANCIENT CAVES","FROZEN PEAKS","DEMON REALM"};
    private final Color[] zoneColors={Color.valueOf("263a42"),Color.valueOf("566174"),Color.valueOf("544054"),Color.valueOf("353548"),Color.valueOf("657c8d"),Color.valueOf("4d253b")};
    private Model createBox(float x,float y,float z,Color color) {
        Model m=builder.createBox(x,y,z,new Material(ColorAttribute.createDiffuse(color)),VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal);
        models.add(m);
        return m;
    }
    private Model createSphere(float diameter,Color color) {
        Model m=builder.createSphere(diameter,diameter,diameter,10,8,new Material(ColorAttribute.createDiffuse(color)),VertexAttributes.Usage.Position|VertexAttributes.Usage.Normal);
        models.add(m);
        return m;
    }
    private void put(Model m,float x,float y,float z,float scale) {
        Thing t=new Thing(m,x,z,0,"scenery");
        t.model.transform.setToTranslation(x,y,z).scale(scale,scale,scale);
        things.add(t);
    }
    private void npc(Model m,float x,float z,int type,String name) {
        Thing t=new Thing(m,x,z,type,name);
        t.model.transform.setToTranslation(x,0.9f,z);
        things.add(t);
    }
    @Override public void create() {
        builder=new ModelBuilder();
        batch=new ModelBatch();
        lights=new Environment();
        lights.set(new ColorAttribute(ColorAttribute.AmbientLight,0.55f,0.52f,0.48f,1));
        lights.add(new DirectionalLight().set(1f,0.90f,0.77f,-0.52f,-0.84f,-0.38f));
        camera=new PerspectiveCamera(60,Gdx.graphics.getWidth(),Gdx.graphics.getHeight());
        camera.near=0.1f;
        camera.far=250;
        sprites=new SpriteBatch();
        font=new BitmapFont();
        font.getData().setScale(1.25f);
        shapes=new ShapeRenderer();
        save=Gdx.app.getPreferences("namxo-3d");
        quality=MathUtils.clamp(save.getInteger("quality",2),0,3);
        fpsIndex=MathUtils.clamp(save.getInteger("fps_index",2),0,FPS_LEVELS.length-1);
        showFps=save.getBoolean("show_fps",true);
        applyVideoSettings();
        realm=save.getInteger("realm",1);
        gold=save.getInteger("gold",0);
        kills=save.getInteger("kills",0);
        avatar=new CultivatorAvatar();
        atmosphericWorld=new AtmosphericWorld();
        treeTrunk=createBox(0.35f,2.8f,0.35f,Color.valueOf("403546"));
        treeTop=createSphere(3.4f,Color.valueOf("334f57"));
        stone=createBox(1.5f,2.4f,1.5f,Color.valueOf("626179"));
        demon=createSphere(1.3f,Color.valueOf("a94881"));
        villager=createBox(0.65f,1.7f,0.45f,Color.valueOf("d3b89a"));
        crystal=createSphere(0.9f,Color.valueOf("8ebde6"));
        regionTiles=new ModelInstance[6];
        for(int i=0;i<6;i++) {
            regionTiles[i]=new ModelInstance(createBox(64,0.6f,64,zoneColors[i]));
            float[] c=center(i);
            regionTiles[i].transform.setToTranslation(c[0],-0.35f,c[1]);
        }
        ground=new ModelInstance(createBox(10,0.03f,10,Color.valueOf("434651")));
        for(int i=0;i<6;i++) {
            float[] c=center(i);
            for(int n=0;n<26;n++) {
                float x=c[0]+random.nextFloat()*56-28;
                float z=c[1]+random.nextFloat()*56-28;
                if(Math.abs(x-c[0])<5 || Math.abs(z-c[1])<5)continue;
                put(treeTrunk,x,1.4f,z,1);
                put(treeTop,x,3.3f,z,0.9f+random.nextFloat()*0.35f);
            }
            for(int n=0;n<12;n++) {
                float x=c[0]+random.nextFloat()*54-27;
                float z=c[1]+random.nextFloat()*54-27;
                if(Math.abs(x-c[0])<6 || Math.abs(z-c[1])<6)continue;
                put(stone,x,0.95f,z,0.7f+random.nextFloat());
            }
            for(int n=0;n<7;n++){
                npc(demon,c[0]+random.nextFloat()*48-24,c[1]+random.nextFloat()*48-24,2,"Shadow Cultivator");
            }
            npc(crystal,c[0]+8,c[1]-5,3,"Spirit Stone");
        }
        npc(villager,4,-4,1,"Sect Elder");
        npc(villager,66,-4,1,"Cultivator Guide");
        npc(villager,-66,-5,1,"Wang Lin (placeholder)");
        npc(villager,0,63,1,"Li Muwan (placeholder)");
        npc(villager,64,63,1,"Ancient Guardian");
        npc(villager,-65,65,1,"Wukong Spirit Pet (placeholder)");
        combatEffects=new CombatEffects();
        flyingSword=new FlyingSwordSkill();
        boss=new BossEncounter();
        bossRewarded=save.getBoolean("boss_defeated",false);
        journey=new CultivationJourney(save);
        shrineModel=createSphere(1.15f,Color.valueOf("a1a6d9"));
        secretGround=new ModelInstance(createBox(52,.55f,52,Color.valueOf("28233e")));
        secretGround.transform.setToTranslation(0,-.34f,-75);
        secretAltar=new ModelInstance(createSphere(2.2f,Color.valueOf("9d75ce")));
        secretEntrance=new ModelInstance(createSphere(2.2f,Color.valueOf("8d6ac0")));
        npc(demon,-5,-81,2,"Ancient Trial Warden");
        npc(demon,5,-83,2,"Void Trial Warden");
        npc(demon,7,-73,2,"Immortal Trial Warden");
        for(int i=0;i<journey.shrineCount();i++){
            ModelInstance m=new ModelInstance(shrineModel);
            Vector3 location=journey.shrine(i);
            m.transform.setToTranslation(location.x,1.1f,location.z);
            shrineVisuals.add(m);
        }
        sound=new SynthAudio();
        sound.start();
        Gdx.input.setCatchKey(Input.Keys.BACK,true);
    }
    private float[] center(int n) {
        switch(n) {
            case 1:return new float[]{64,0};
            case 2:return new float[]{-64,0};
            case 3:return new float[]{0,64};
            case 4:return new float[]{64,64};
            case 5:return new float[]{-64,64};
            default:return new float[]{0,0};
        }
    }
    private int zone() {
        float best=Float.MAX_VALUE;
        int chosen=0;
        for(int i=0;i<6;i++) {
            float[] c=center(i);
            float d=(c[0]-pos.x)*(c[0]-pos.x)+(c[1]-pos.z)*(c[1]-pos.z);
            if(d<best){best=d;chosen=i;}
        }
        return chosen;
    }
    private void damageBoss(float damage,float reach){
        if(boss==null||!boss.alive()||pos.dst2(boss.position())>reach*reach)return;
        boolean defeated=boss.hurt(damage);
        combatEffects.hit(boss.position(),defeated);
        if(defeated&&!bossRewarded){
            bossRewarded=true;
            gold+=500;
            xp+=160;
            chapter=Math.max(chapter,3);
            qi=100;
            hp=100;
            combatEffects.ascend(pos);
            sound.effect(3);
            notice="ANCIENT GUARDIAN DEFEATED +500 gold +160 XP";
            save.putBoolean("boss_defeated",true).putInteger("gold",gold).flush();
        }else if(boss.phase()==2)notice="BOSS PHASE II - the guardian is enraged";
    }
    private void ultimate(){
        if(!panel.isEmpty()||ultimateCooldown>0||qi<60||realm<2)return;
        qi-=60;
        ultimateCooldown=35;
        ultimateTimer=2.2f;
        combatEffects.rift(pos);
        combatEffects.ascend(pos);
        sound.effect(4);
        for(Thing t:things){
            if(t.kind!=2||t.health<=0||t.pos.dst2(pos)>144f)continue;
            t.health-=165+realm*25;
            combatEffects.hit(t.pos,t.health<=0);
            if(t.health<=0){
                kills++;
                gold+=12;
                xp+=19;
            }
        }
        damageBoss(230+realm*35,12f);
        save.putInteger("gold",gold).putInteger("kills",kills).flush();
        notice="ULTIMATE - CELESTIAL DOMINION";
    }
    private void grantJourneyReward(CultivationJourney.Reward reward){
        if(reward==null)return;
        xp+=reward.xp;
        gold+=reward.gold;
        qi=Math.min(100,qi+reward.qi);
        notice=reward.name+" +"+reward.xp+" XP +"+reward.gold+" gold";
        if(xp>=realm*50){
            xp-=realm*50;
            realm++;
            hp=100;
            qi=100;
            combatEffects.ascend(pos);
            sound.effect(3);
            notice="BREAKTHROUGH! Realm "+realm+" - "+reward.name;
        }
        save.putInteger("gold",gold).putInteger("realm",realm).flush();
    }
    private void meditationToggle(){
        if(!panel.isEmpty())return;
        if(journey.meditating()){
            journey.stopMeditating();
            notice="Meditation ended";
            return;
        }
        if(boss.engaged()){
            notice="Cannot meditate while fighting the boss";
            return;
        }
        for(Thing t:things){
            if(t.kind==2&&t.health>0&&t.pos.dst2(pos)<25){
                notice="Find a safe location before meditating";
                return;
            }
        }
        journey.startMeditating();
        avatarMoving=false;
        notice="Meditating - gather spiritual Qi";
        sound.effect(3);
    }
    private void evolveRoot(){
        if(!panel.isEmpty()||journey.meditating()||inSecretRealm)return;
        if(!journey.canEvolve()){
            notice="ROOT EVOLUTION requires "+journey.evolutionCost()+" essence. Have "+journey.spiritEssence();
            return;
        }
        if(journey.evolve()){
            combatEffects.ascend(pos);
            sound.effect(3);
            notice="AWAKENING! Spirit root evolved to "+journey.spiritRoot()+" Lv."+journey.evolutionLevel();
        }
    }
    private void enterOrLeaveSecret(){
        if(inSecretRealm){
            if(pos.dst2(new Vector3(0,0,-75))>30.25f){
                notice="Return to the central trial altar";
                return;
            }
            boolean guardianAlive=false;
            for(Thing t:things){
                if(t.kind==2&&t.health>0&&t.pos.z< -48f){guardianAlive=true;break;}
            }
            if(guardianAlive){
                notice="Defeat the three Trial Wardens to complete the secret realm";
                return;
            }
            CultivationJourney.Reward reward=journey.secretTrial(journey.secretEntrance(),realm);
            if(reward!=null){grantJourneyReward(reward);combatEffects.ascend(pos);}
            pos.set(returnLocation);
            inSecretRealm=false;
            notice=reward!=null?"SECRET REALM COMPLETED - "+reward.name:"Returned from the secret realm";
            sound.effect(3);
            return;
        }
        if(journey.nearSecret(pos)&&!journey.secretTrialCompleted()){
            if(realm<2){notice="Secret Realm requires Realm 2 cultivation";return;}
            returnLocation.set(pos);
            pos.set(0,0,-75);
            inSecretRealm=true;
            notice="SECRET REALM - defeat the three Trial Wardens, then activate altar";
            combatEffects.rift(pos);
            sound.effect(4);
        }
    }
    private void discoverFortune(){
        if(!panel.isEmpty()||journey.meditating())return;
        if(inSecretRealm||journey.nearSecret(pos)){
            enterOrLeaveSecret();
            return;
        }
        CultivationJourney.Reward r=journey.discover(pos);
        if(r!=null){
            grantJourneyReward(r);
            combatEffects.ascend(pos);
            sound.effect(3);
        }else notice="Explore and search near ancient glowing shrines";
    }
    private void attack() {
        if(attackTimer>0.03f||qi<5||!panel.isEmpty())return;
        qi-=5;
        attackTimer=0.35f;
        combatEffects.slash(pos,avatarFacing);
        sound.effect(1);
        damageBoss(35+realm*7,3.7f);
        for(Thing t:things) {
            if(t.kind!=2||t.health<=0)continue;
            float distance=t.pos.dst(pos);
            if(distance<3.7f) {
                t.health-=35+realm*7;
                combatEffects.hit(t.pos,t.health<=0);
                if(t.health<=0) {
                    kills++;
                    gold+=12;
                    xp+=19;
                    notice="Enemy defeated  +12 gold  +19 cultivation";
                    if(xp>=realm*50) {
                        xp=0;
                        realm++;
                        hp=100;
                        qi=100;
                        notice="BREAKTHROUGH! Cultivation realm "+realm;
                        combatEffects.ascend(pos);
                        sound.effect(3);
                    }
                    save.putInteger("gold",gold).putInteger("realm",realm).putInteger("kills",kills).flush();
                }
            }
        }
    }
    private void castFlyingSword(){
        if(!panel.isEmpty()||swordCooldown>0||qi<20||flyingSword.active())return;
        Thing target=null;
        float nearest=256;
        for(Thing t:things){
            if(t.kind!=2||t.health<=0)continue;
            float d=t.pos.dst2(pos);
            if(d<nearest){nearest=d;target=t;}
        }
        qi-=20;
        swordCooldown=8;
        swordTarget=target;
        Vector3 destination=new Vector3();
        if(target!=null)destination.set(target.pos);
        else{
            float a=avatarFacing*MathUtils.degreesToRadians;
            destination.set(pos.x-MathUtils.sin(a)*12,0,pos.z-MathUtils.cos(a)*12);
        }
        flyingSword.cast(pos,destination);
        sound.effect(1);
        notice="FLYING SWORDS - Heavenly Blade Formation";
    }
    private void resolveSword(){
        if(swordTarget==null||swordTarget.health<=0)return;
        swordTarget.health-=85+realm*14;
        boolean defeated=swordTarget.health<=0;
        combatEffects.hit(swordTarget.pos,defeated);
        sound.effect(3);
        damageBoss(85+realm*14,16f);
        if(defeated){
            kills++;
            gold+=12;
            xp+=19;
            if(xp>=realm*50){
                xp=0;
                realm++;
                hp=100;
                qi=100;
                combatEffects.ascend(pos);
                notice="BREAKTHROUGH! Cultivation realm "+realm;
            }else notice="HEAVENLY BLADES - enemy defeated";
            save.putInteger("gold",gold).putInteger("realm",realm).putInteger("kills",kills).flush();
        }else notice="HEAVENLY BLADES - direct hit";
        swordTarget=null;
    }
    private void castRift(){
        if(!panel.isEmpty()||riftCooldown>0||qi<35)return;
        qi-=35;
        riftCooldown=12;
        combatEffects.rift(pos);
        sound.effect(4);
        damageBoss(65+realm*11,7.5f);
        int struck=0;
        for(Thing t:things){
            if(t.kind!=2||t.health<=0||t.pos.dst2(pos)>56.25f)continue;
            t.health-=65+realm*11;
            combatEffects.hit(t.pos,t.health<=0);
            struck++;
            if(t.health<=0){
                kills++;
                gold+=12;
                xp+=19;
                if(xp>=realm*50){
                    xp=0;
                    realm++;
                    hp=100;
                    qi=100;
                    combatEffects.ascend(pos);
                }
            }
        }
        save.putInteger("gold",gold).putInteger("realm",realm).putInteger("kills",kills).flush();
        notice="VOID RIFT - "+struck+" enemies struck";
    }
    private void interact() {
        if(!panel.isEmpty()){panel="";return;}
        for(Thing t:things) {
            if((t.kind==1||t.kind==3)&&t.pos.dst(pos)<4) {
                if(t.kind==3) {
                    gold+=5;
                    qi=Math.min(100,qi+25);
                    notice="Spirit essence gathered +5 gold";
                    sound.effect(3);
                    return;
                }
                panel=t.name.equals("Sect Elder")?"CHAPTER 1: AWAKENING\nCultivate Qi, defeat shadow beasts, uncover the lost sect.\nPress E / TALK to continue":t.name+"\nThe path to immortality begins with cultivation.\nPress E / TALK to close";
                chapter=Math.max(chapter,2);
                sound.effect(3);
                return;
            }
        }
        notice="Move closer to an NPC or spirit stone";
    }
    private boolean action(int key,boolean touch) {
        return Gdx.input.isKeyJustPressed(key)||touch;
    }
    private void input(float dt) {
        float x=joyX,y=joyY;
        if(Gdx.input.isKeyPressed(Input.Keys.A))x-=1;
        if(Gdx.input.isKeyPressed(Input.Keys.D))x+=1;
        if(Gdx.input.isKeyPressed(Input.Keys.W))y+=1;
        if(Gdx.input.isKeyPressed(Input.Keys.S))y-=1;
        float l=(float)Math.sqrt(x*x+y*y);
        if(l>1){x/=l;y/=l;}
        if(action(Input.Keys.V,touchedMeditate&&Gdx.input.justTouched()))meditationToggle();
        if(action(Input.Keys.F,touchedDiscover&&Gdx.input.justTouched()))discoverFortune();
        if(action(Input.Keys.B,touchedEvolve&&Gdx.input.justTouched()))evolveRoot();
        if(journey.meditating()){
            avatarMoving=false;
            joyX=joyY=0;
            qi=Math.min(100,qi+dt*2.8f);
            return;
        }
        if(action(Input.Keys.SPACE,touchedAttack))attack();
        if(action(Input.Keys.Q,touchedRift))castRift();
        if(action(Input.Keys.R,touchedSword))castFlyingSword();
        if(action(Input.Keys.T,touchedUltimate))ultimate();
        if(action(Input.Keys.E,touchedTalk))interact();
        if(action(Input.Keys.SHIFT_LEFT,touchedDodge)&&stamina>18){dodgeTimer=0.25f;stamina-=18;combatEffects.dodge(pos);sound.effect(2);}
        if(action(Input.Keys.J,touchedJump)&&qi>10){qi-=10;hitTimer=0.32f;sound.effect(3);}
        if(Gdx.input.isKeyJustPressed(Input.Keys.C))toggleCredits();
        if(Gdx.input.isKeyJustPressed(Input.Keys.F3)||Gdx.input.isKeyJustPressed(Input.Keys.O))toggleSettings();
        if(panel.startsWith("VIDEO SETTINGS")||panel.startsWith("CREDITS"))return;
        if(Gdx.input.isKeyJustPressed(Input.Keys.I))panel=panel.isEmpty()?"INVENTORY\nSpirit Stones: "+gold+"\nEquipment: Starter Sword\nSoul Essence: "+kills+"\nPress I to close":"";
        if(Gdx.input.isKeyJustPressed(Input.Keys.K))panel=panel.isEmpty()?"CULTIVATION\nSpirit root: "+journey.spiritRoot()+" Lv."+journey.evolutionLevel()+"\nRoot affinity: "+journey.rootAffinity()+"/100\nEssence: "+journey.spiritEssence()+" / "+journey.evolutionCost()+"\nInnate fortune: "+journey.fortuneScore()+"/100\nRealm: "+realm+"\nQi: "+(int)qi+"\nNext breakthrough: "+(int)xp+" / "+(realm*50)+"\nDestiny: "+journey.destinyCode()+"\nPress B to evolve":"";
        if(Gdx.input.isKeyJustPressed(Input.Keys.M))panel=panel.isEmpty()?"WORLD MAP\nMoonlit Forest | Heavenly Sect | Crimson Castle\nAncient Caves | Frozen Peaks | Demon Realm\nPress M to close":"";
        if(Gdx.input.isKeyJustPressed(Input.Keys.ESCAPE)||Gdx.input.isKeyJustPressed(Input.Keys.BACK))panel=panel.isEmpty()?"PAUSED\nPress ESC to resume":"";
        if(!panel.isEmpty())return;
        float speed=dodgeTimer>0?16:6;
        float dx=(x*MathUtils.cos(camYaw)+y*MathUtils.sin(camYaw))*speed*dt;
        float dz=(x*MathUtils.sin(camYaw)-y*MathUtils.cos(camYaw))*speed*dt;
        pos.x=MathUtils.clamp(pos.x+dx,-95,95);
        pos.z=MathUtils.clamp(pos.z+dz,inSecretRealm?-98:-32,inSecretRealm?-51:95);
        if(inSecretRealm)pos.x=MathUtils.clamp(pos.x,-24,24);
        avatarMoving=l>0.1f;
        if(avatarMoving)avatarFacing=(float)Math.toDegrees(Math.atan2(-dx,-dz));
        qi=Math.min(100,qi+dt*4);
        stamina=Math.min(100,stamina+dt*9);
        if(attackTimer>0)attackTimer-=dt;
        if(dodgeTimer>0)dodgeTimer-=dt;
        if(hitTimer>0)hitTimer-=dt;
        audioCooldown-=dt;
        if(l>0.25f&&audioCooldown<=0){sound.effect(0);audioCooldown=0.42f;}
    }
    private void applyVideoSettings(){
        drawRange=(new float[]{27,43,65,105})[quality];
        objectDensity=(new float[]{0.22f,0.46f,0.76f,1f})[quality];
        if(camera!=null){camera.far=Math.max(100,drawRange*1.8f);camera.update();}
        if(lights!=null){
            lights.set(new ColorAttribute(ColorAttribute.AmbientLight,
                0.31f+quality*0.035f,0.35f+quality*0.03f,0.49f+quality*0.04f,1));
        }
        Gdx.graphics.setForegroundFPS(FPS_LEVELS[fpsIndex]);
        Gdx.graphics.setVSync(false);
        save.putInteger("quality",quality).putInteger("fps_index",fpsIndex)
            .putBoolean("show_fps",showFps).flush();
    }
    private void toggleCredits(){
        if(panel.startsWith("CREDITS")){panel="";return;}
        panel="CREDITS\\nNAMXO — Fan Project\\nzaidev — Creator / Developer\\nreyy — Development collaborator\\nSource: Renegade Immortal / Xian Ni\\nOriginal novel: Er Gen\\nDonghua art, characters and music: respective rights holders\\nUnofficial personal, non-commercial fan prototype\\nNo endorsement or license implied\\nC / tap CREDITS to close";
    }
    private void toggleSettings(){
        if(panel.startsWith("VIDEO SETTINGS"))panel="";
        else panel=settingsText();
    }
    private String settingsText(){
        String fps=FPS_LEVELS[fpsIndex]==0?"UNLIMITED":FPS_LEVELS[fpsIndex]+" FPS";
        return "VIDEO SETTINGS\nFPS CAP       <   "+fps+"   >\nGRAPHICS   <   "+QUALITY_NAMES[quality]+
            "   >\nSHOW FPS     "+(showFps?"ON":"OFF")+"\nRENDER DISTANCE  "+(int)drawRange+
            "m\nTap a row to change | F3 to close";
    }
    private void nextFps(){
        fpsIndex=(fpsIndex+1)%FPS_LEVELS.length;
        applyVideoSettings();
        panel=settingsText();
    }
    private void nextQuality(){
        quality=(quality+1)%QUALITY_NAMES.length;
        applyVideoSettings();
        panel=settingsText();
    }
    private void touch() {
        touchedAttack=touchedDodge=touchedJump=touchedTalk=touchedRift=touchedSword=touchedUltimate=false;
        touchedMeditate=touchedDiscover=touchedEvolve=false;
        float w=Gdx.graphics.getWidth(),h=Gdx.graphics.getHeight();
        if(Gdx.input.justTouched()){
            float touchX=Gdx.input.getX(),touchY=Gdx.graphics.getHeight()-Gdx.input.getY();
            if(panel.startsWith("VIDEO SETTINGS")){
                float row=(h*0.69f-touchY)/32f;
                if(row>0.35f&&row<1.75f){nextFps();return;}
                if(row>=1.75f&&row<2.8f){nextQuality();return;}
                if(row>=2.8f&&row<4.25f){showFps=!showFps;applyVideoSettings();panel=settingsText();return;}
                if(touchX>w*0.76f||touchY<h*0.24f){panel="";return;}
            } else if(touchX>w-280&&touchX<w-120&&touchY>h-70){
                toggleCredits();
                return;
            } else if(touchX>w-112&&touchY>h-115){
                toggleSettings();
                return;
            }
        }
        int oldJoy=joystickPointer;
        joystickPointer=-1;
        for(int i=0;i<5;i++){
            if(!Gdx.input.isTouched(i))continue;
            float x=Gdx.input.getX(i),y=h-Gdx.input.getY(i);
            if(x<w*0.34f&&y<h*0.4f){
                joystickPointer=i;
                joyX=MathUtils.clamp((x-w*0.14f)/(w*0.095f),-1,1);
                joyY=MathUtils.clamp((y-h*0.18f)/(h*0.16f),-1,1);
            } else if(x>w*.49f&&x<w*.59f&&y>h*.21f&&y<h*.34f){
                touchedEvolve=true;
            } else if(x>w*.34f&&x<w*.48f&&y>h*.21f&&y<h*.34f){
                touchedMeditate=true;
            } else if(x>w*.28f&&x<w*.38f&&y>h*.06f&&y<h*.19f){
                touchedDiscover=true;
            } else if(x>w*.38f&&x<w*.49f&&y>h*.055f&&y<h*.19f){
                touchedUltimate=true;
            } else if(x>w*.50f&&x<w*.61f&&y>h*.055f&&y<h*.19f){
                touchedSword=true;
            } else if(x>w*.59f&&x<w*.71f&&y>h*.19f&&y<h*.39f){
                touchedRift=true;
            } else if(x>w*0.68f&&y<h*0.42f) {
                if(y>h*0.2f&&x>w*0.84f)touchedAttack=true;
                else if(x>w*0.85f)touchedDodge=true;
                else if(y<h*0.21f)touchedJump=true;
                else touchedTalk=true;
            }else if(x>w*0.38f&&x<w*0.7f) {
                if(cameraPointer==i){
                    camYaw+=(x-lastCamX)*0.006f;
                    camPitch=MathUtils.clamp(camPitch+(y-lastCamY)*0.003f,0.12f,0.85f);
                }
                cameraPointer=i;
                lastCamX=x;
                lastCamY=y;
            }
        }
        if(panel.startsWith("VIDEO SETTINGS")||panel.startsWith("CREDITS")){joyX=joyY=0;joystickPointer=-1;cameraPointer=-1;return;}
        if(joystickPointer==-1){joyX=joyY=0;}
        if(oldJoy!=-1&&joystickPointer==-1)audioCooldown=0;
    }
    @Override public void render(){
        float dt=Math.min(Gdx.graphics.getDeltaTime(),0.04f);
        time+=dt;
        riftCooldown=Math.max(0,riftCooldown-dt);
        swordCooldown=Math.max(0,swordCooldown-dt);
        ultimateCooldown=Math.max(0,ultimateCooldown-dt);
        ultimateTimer=Math.max(0,ultimateTimer-dt);
        if(flyingSword.update(dt))resolveSword();
        combatEffects.update(dt);
        CultivationJourney.Reward meditationReward=journey.updateMeditation(dt,pos);
        if(meditationReward!=null){grantJourneyReward(meditationReward);combatEffects.ascend(pos);sound.effect(3);}
        touch();
        input(dt);
        for(Thing t:things) {
            if(t.kind!=2||t.health<=0)continue;
            float d=t.pos.dst(pos);
            if(d<12&&d>1.3f)t.pos.lerp(pos,dt*0.07f);
            if(d<=1.3f){hp-=dt*5; if(hp<=0){hp=100;pos.set(0,0,0);notice="Reborn at the Moonlit Forest";sound.effect(3);}}
            t.model.transform.setToTranslation(t.pos.x,0.9f+MathUtils.sin(time*2+t.pos.x)*0.15f,t.pos.z);
        }
        if(boss.alive()){
            float bossDamage=boss.update(pos,dt);
            if(bossDamage>0){
                hp=Math.max(0,hp-bossDamage);
                combatEffects.hit(pos,false);
                sound.effect(2);
                notice="BOSS ATTACK - evade the marked area";
                if(hp<=0){hp=100;pos.set(0,0,0);notice="Defeated by the Ancient Guardian";}
            }
        }
        avatar.move(avatarFacing,avatarMoving);
        float distance=inSecretRealm?7.3f:6.8f;
        camera.position.set(pos.x+MathUtils.sin(camYaw)*distance+combatEffects.shake(),2.2f+camPitch*5.4f,pos.z+MathUtils.cos(camYaw)*distance);
        camera.lookAt(pos.x,1.15f,pos.z);
        camera.up.set(Vector3.Y);
        camera.update();
        Gdx.gl.glViewport(0,0,Gdx.graphics.getWidth(),Gdx.graphics.getHeight());
        Gdx.gl.glClearColor(0.33f,0.37f,0.40f,1);
        Gdx.gl.glClear(GL20.GL_COLOR_BUFFER_BIT|GL20.GL_DEPTH_BUFFER_BIT);
        batch.begin(camera);
        for(ModelInstance tile:regionTiles)batch.render(tile,lights);
        atmosphericWorld.render(batch,lights,pos,drawRange,objectDensity);
        if(inSecretRealm){
            batch.render(secretGround,lights);
            secretAltar.transform.idt().translate(0,1.4f+MathUtils.sin(time*2.5f)*.13f,-75).rotate(Vector3.Y,time*36f);
            batch.render(secretAltar,lights);
        }else if(!journey.secretTrialCompleted()){
            Vector3 entrance=journey.secretEntrance();
            if(entrance.dst2(pos)<drawRange*drawRange){
                secretEntrance.transform.idt().translate(entrance.x,1.5f+MathUtils.sin(time*2)*.2f,entrance.z).rotate(Vector3.Y,time*25f);
                batch.render(secretEntrance,lights);
            }
        }
        avatar.render(batch,lights,pos,time,attackTimer,dodgeTimer,hitTimer,dt);
        combatEffects.render(batch,lights,pos,time);
        flyingSword.render(batch,lights,time);
        boss.render(batch,lights,time);
        for(int i=0;i<shrineVisuals.size;i++){
            if(journey.shrineFound(i))continue;
            ModelInstance m=shrineVisuals.get(i);
            Vector3 location=journey.shrine(i);
            if(location.dst2(pos)>drawRange*drawRange)continue;
            m.transform.idt().translate(location.x,1.15f+MathUtils.sin(time*2+i)*.22f,location.z)
                .rotate(Vector3.Y,time*35f);
            batch.render(m,lights);
        }
        int sceneryIndex=0;
        for(Thing t:things){
            if(t.kind==2&&t.health<=0)continue;
            if(t.kind==0)continue;
            if(t.pos.dst2(pos)>drawRange*drawRange)continue;
            batch.render(t.model,lights);
        }
        batch.end();
        drawHud();
    }
    private void round(float x,float y,float r,Color c) {
        shapes.setColor(c);shapes.circle(x,y,r,20);
    }
    private void drawHud(){
        float w=Gdx.graphics.getWidth(),h=Gdx.graphics.getHeight();
        Gdx.gl.glEnable(GL20.GL_BLEND);
        shapes.begin(ShapeRenderer.ShapeType.Filled);
        shapes.setColor(0.045f,0.055f,0.12f,0.85f);
        shapes.rect(0,h-73,w,73);
        shapes.setColor(Color.valueOf("7d314c"));shapes.rect(20,h-40,170*hp/100f,8);
        shapes.setColor(Color.valueOf("5479b9"));shapes.rect(20,h-57,170*qi/100f,7);
        round(w*0.14f,h*0.18f,57,new Color(0.14f,0.15f,0.25f,0.6f));
        round(w*0.14f+joyX*30,h*0.18f+joyY*30,26,new Color(0.46f,0.45f,0.68f,0.72f));
        round(w*0.91f,h*0.28f,48,new Color(0.48f,0.24f,0.4f,0.78f));
        round(w*0.9f,h*0.105f,34,new Color(0.29f,0.32f,0.48f,0.78f));
        round(w*0.75f,h*0.11f,32,new Color(0.3f,0.34f,0.47f,0.78f));
        round(w*0.77f,h*0.29f,32,new Color(0.34f,0.36f,0.52f,0.75f));
        round(w*0.65f,h*0.29f,35,new Color(0.40f,0.22f,0.55f,0.85f));
        round(w*0.55f,h*0.12f,35,new Color(0.26f,0.37f,0.55f,0.83f));
        round(w*0.44f,h*0.12f,35,new Color(0.48f,0.24f,0.44f,0.83f));
        round(w*.40f,h*.28f,31,new Color(.23f,.40f,.48f,.82f));
        round(w*.54f,h*.28f,31,new Color(.31f,.39f,.29f,.84f));
        round(w*.32f,h*.115f,31,new Color(.42f,.37f,.25f,.82f));
        if(boss.engaged()){
            shapes.setColor(Color.DARK_GRAY);shapes.rect(w*.27f,h*.80f,w*.46f,16);
            shapes.setColor(boss.phase()==2?Color.valueOf("a43f85"):Color.valueOf("8f5075"));
            shapes.rect(w*.27f,h*.80f,w*.46f*boss.health()/boss.maxHealth(),16);
        }
        if(!panel.isEmpty()){shapes.setColor(0.03f,0.04f,0.1f,0.92f);shapes.rect(w*0.22f,h*0.24f,w*0.56f,h*0.51f);}
        shapes.end();
        sprites.begin();
        font.setColor(Color.WHITE);
        font.draw(sprites,"NAMXO  /  "+zones[zone()],20,h-13);
        font.draw(sprites,"SETTINGS [F3]",w-150,h-18);
        font.draw(sprites,"CREDITS [C]",w-290,h-18);
        if(showFps)font.draw(sprites,"FPS "+Gdx.graphics.getFramesPerSecond(),w-150,h-46);
        font.draw(sprites,"HP "+(int)hp,200,h-38);
        font.draw(sprites,"QI "+(int)qi,200,h-57);
        font.draw(sprites,"Realm "+realm+"  /  Gold "+gold+"  /  Souls "+kills,20,h-88);
        font.draw(sprites,"CHAPTER "+chapter+"  -  "+notice,20,h-108);
        font.draw(sprites,"ATTACK",w*0.877f,h*0.28f);
        font.draw(sprites,"DODGE",w*0.867f,h*0.105f);
        font.draw(sprites,"JUMP",w*0.735f,h*0.11f);
        font.draw(sprites,"TALK",w*0.745f,h*0.29f);
        font.draw(sprites,journey.meditating()?"STOP V":"MEDIT V",w*.367f,h*.28f);
        font.draw(sprites,"FIND F",w*.293f,h*.115f);
        font.draw(sprites,"ROOT B",w*.51f,h*.28f);
        font.draw(sprites,riftCooldown>0?"RIFT "+(int)Math.ceil(riftCooldown):"RIFT Q",w*0.616f,h*0.29f);
        font.draw(sprites,"QI 35 / CD 12s",w*0.60f,h*0.19f);
        font.draw(sprites,ultimateCooldown>0?"ULT "+(int)Math.ceil(ultimateCooldown):"ULT T",w*.417f,h*.12f);
        if(boss.engaged())font.draw(sprites,"ANCIENT GUARDIAN - PHASE "+boss.phase()+(boss.warning()?"  INCOMING ATTACK!":""),w*.3f,h*.86f);
        font.draw(sprites,swordCooldown>0?"SWORD "+(int)Math.ceil(swordCooldown):"SWORD R",w*0.518f,h*0.12f);
        if(Gdx.app.getType()!=com.badlogic.gdx.Application.ApplicationType.Android)font.draw(sprites,"WASD  /  V Meditate  /  F Explore  /  B Root  /  Q Rift  /  R Swords",20,20);
        font.draw(sprites,"Root "+journey.spiritRoot()+" Lv"+journey.evolutionLevel()+"  /  Fortune "+journey.fortuneScore()+"  /  Heritage "+journey.discovered()+"/"+journey.shrineCount(),w*.35f,h-88);
        if(inSecretRealm)font.draw(sprites,"SECRET REALM: Defeat wardens - return to altar and press F",w*.27f,h*.78f);
        if(journey.meditating())font.draw(sprites,"MEDITATION "+(int)(journey.meditationProgress()*100)+"% - Stay still",w*.32f,h*.73f);
        if(!panel.isEmpty()){
            String[] lines=panel.split("\\n");
            for(int i=0;i<lines.length;i++)font.draw(sprites,lines[i],w*0.26f,h*0.69f-i*32);
        }
        sprites.end();
        Gdx.gl.glDisable(GL20.GL_BLEND);
    }
    @Override public void resize(int width,int height){
        if(camera!=null){camera.viewportWidth=width;camera.viewportHeight=height;camera.update();}
        if(sprites!=null)sprites.getProjectionMatrix().setToOrtho2D(0,0,width,height);
        if(shapes!=null)shapes.getProjectionMatrix().setToOrtho2D(0,0,width,height);
    }
    @Override public void pause(){if(sound!=null)sound.setPaused(true);}
    @Override public void resume(){if(sound!=null)sound.setPaused(false);}
    @Override public void dispose(){
        if(sound!=null)sound.stop();
        if(combatEffects!=null)combatEffects.dispose();
        if(flyingSword!=null)flyingSword.dispose();
        if(boss!=null)boss.dispose();
        if(batch!=null)batch.dispose();
        if(font!=null)font.dispose();
        if(sprites!=null)sprites.dispose();
        if(shapes!=null)shapes.dispose();
        for(Model m:models)m.dispose();
        if(avatar!=null)avatar.dispose();
        if(atmosphericWorld!=null)atmosphericWorld.dispose();
    }
}
