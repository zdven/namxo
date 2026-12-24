package com.namxo.desktop;
import com.badlogic.gdx.backends.lwjgl3.Lwjgl3Application;
import com.badlogic.gdx.backends.lwjgl3.Lwjgl3ApplicationConfiguration;
import com.namxo.game.NamxoGame;
public class DesktopLauncher {
    public static void main(String[] args) {
        Lwjgl3ApplicationConfiguration c = new Lwjgl3ApplicationConfiguration();
        c.setTitle("NAMXO | Xian Ni Fan Prototype");
        c.setWindowedMode(1280, 720);
        c.useVsync(true);
        new Lwjgl3Application(new NamxoGame(), c);
    }
}
