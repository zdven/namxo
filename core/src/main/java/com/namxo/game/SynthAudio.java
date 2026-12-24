package com.namxo.game;
import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.audio.AudioDevice;
public final class SynthAudio {
    private volatile boolean running;
    private volatile boolean paused;
    private volatile int effect=-1;
    private volatile int index=0;
    private Thread thread;
    public void start(){
        running=true;
        thread=new Thread(()->{
            AudioDevice device=null;
            try {
                device=Gdx.audio.newAudioDevice(22050,true);
                final float[] samples=new float[1024];
                long offset=0;
                while(running) {
                    for(int i=0;i<samples.length;i++){
                        double t=(offset+i)/22050.0;
                        double drone=Math.sin(t*110*2*Math.PI)*0.065+Math.sin(t*165*2*Math.PI)*0.035;
                        double melody=Math.sin(t*2*Math.PI*(220+55*Math.sin(t*0.11)))*0.022;
                        double shimmer=Math.sin(t*2*Math.PI*660)*Math.sin(t*0.32)*0.009;
                        double fx=0;
                        int k=index+i;
                        if(effect>=0 && k<9000){
                            double env=Math.max(0,1-k/9000.0);
                            if(effect==0)fx=(Math.random()*2-1)*0.12*env;
                            if(effect==1)fx=(Math.random()*2-1)*0.24*env+Math.sin((460-k*0.035)*t*2*Math.PI)*0.16*env;
                            if(effect==2)fx=Math.sin(220*t*2*Math.PI)*0.18*env;
                            if(effect==3)fx=Math.sin(720*t*2*Math.PI)*0.14*env;
                            if(effect==4)fx=(Math.sin((80+460*env*env)*t*2*Math.PI)*0.25+(Math.random()*2-1)*0.12)*env;
                        }
                        samples[i]=paused?0:(float)Math.max(-1,Math.min(1,drone+melody+shimmer+fx));
                    }
                    device.writeSamples(samples,0,samples.length);
                    offset+=samples.length;
                    if(effect>=0){index+=samples.length;if(index>=9000)effect=-1;}
                }
            } catch(Exception e){Gdx.app.error("NAMXO Audio","Audio device unavailable",e);}
            finally {if(device!=null)device.dispose();}
        },"namxo-audio");
        thread.setDaemon(true);
        thread.start();
    }
    public void effect(int which){effect=which;index=0;}
    public void setPaused(boolean b){paused=b;}
    public void stop(){running=false;}
}
