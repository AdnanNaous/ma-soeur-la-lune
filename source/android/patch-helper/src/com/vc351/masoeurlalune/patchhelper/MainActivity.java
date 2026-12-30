package com.vc351.masoeurlalune.patchhelper;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.os.StatFs;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.File;
import java.io.InterruptedIOException;
import java.net.URL;
import java.nio.file.Files;
import java.util.Locale;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class MainActivity extends Activity {
    private TextView status;
    private Button start,cancel,install;
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    private volatile boolean stopped=false;
    private boolean busy=false,ready=false;
    private long lastProgress=0;
    static final String PATCH="update.msld";
    static final long BUFFER=64L*1024*1024;
    static final Delta.Pins PINS=new Delta.Pins(ReleasePins.BASE_BYTES,ReleasePins.TARGET_BYTES,
            ReleasePins.PATCH_BYTES,ReleasePins.BASE_SHA,ReleasePins.TARGET_SHA,ReleasePins.PATCH_SHA);

    @Override public void onCreate(Bundle b){
        super.onCreate(b);
        ScrollView scroll=new ScrollView(this);
        LinearLayout box=new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER_HORIZONTAL);
        int padding=Math.round(24*getResources().getDisplayMetrics().density);
        box.setPadding(padding,padding,padding,padding);
        scroll.setOnApplyWindowInsetsListener((v,insets)->{
            box.setPadding(padding+insets.getSystemWindowInsetLeft(),padding+insets.getSystemWindowInsetTop(),
                padding+insets.getSystemWindowInsetRight(),padding+insets.getSystemWindowInsetBottom());
            return insets;
        });
        scroll.addView(box);setContentView(scroll);
        TextView title=new TextView(this);title.setTextSize(25);title.setText("Moon Update Helper");
        box.addView(title);
        TextView info=new TextView(this);info.setTextSize(17);
        info.setText("\nMa Sœur, la Lune • Lite\n4.2.0 → 4.2.1\n\nOne-time official patch: "+
            mb(PINS.patchBytes)+". No full game download.\n\nKeep the game installed. Android will ask you to allow installation and confirm the update. Your existing game and save data are not removed.\n");
        box.addView(info);
        status=new TextView(this);status.setTextSize(17);status.setText("Ready. No download has started.");box.addView(status);
        start=new Button(this);start.setAllCaps(false);start.setText("Verify & download patch");box.addView(start);
        cancel=new Button(this);cancel.setAllCaps(false);cancel.setText("Cancel");box.addView(cancel);
        install=new Button(this);install.setAllCaps(false);install.setText("Install verified update");box.addView(install);
        start.setOnClickListener(v->begin());
        cancel.setOnClickListener(v->{stopped=true;status.setText("Cancelling safely…");cancel.setEnabled(false);});
        install.setOnClickListener(v->requestInstall());
        buttons();
    }
    private File patch(){return new File(getFilesDir(),PATCH);}
    private File target(){return new File(getFilesDir(),VerifiedApkProvider.NAME);}
    private File partial(){return new File(target().getPath()+".partial");}
    private void buttons(){start.setEnabled(!busy&&!ready);cancel.setEnabled(busy);install.setEnabled(!busy&&ready);}
    private String mb(long n){return String.format(Locale.ROOT,"%.1f MB",n/1000000.0);}
    private void checkStopped() throws InterruptedIOException {
        if(stopped||Thread.currentThread().isInterrupted())throw new InterruptedIOException("Cancelled. No game files modified.");
    }
    private void say(String s){runOnUiThread(()->{if(!isDestroyed())status.setText(s);});}
    private void report(String stage,long done,long total){
        long now=android.os.SystemClock.elapsedRealtime();
        if(now-lastProgress<250 && done!=total)return;
        lastProgress=now;say(stage+" "+mb(done)+" / "+mb(total));
    }
    private void finishWork(boolean okay,String message){
        runOnUiThread(()->{if(!isDestroyed()){busy=false;ready=okay;status.setText(message);buttons();}});
    }
    private void begin(){
        if(busy)return;
        busy=true;ready=false;stopped=false;buttons();status.setText("Verifying installed Lite APK before downloading…");
        worker.submit(()->{
            boolean verified=false;
            try{
                File base=Identity.installed(getPackageManager());
                Delta.assertHash(base,PINS.baseBytes,PINS.baseHash,this::checkStopped,"Installed APK is not the exact 4.2.0 Lite release. No download started.");
                // If retained from a previous run, verify it anew; never pay twice for a valid reconstructed APK.
                if(target().exists()){
                    try{
                        Delta.assertHash(target(),PINS.targetBytes,PINS.targetHash,this::checkStopped,"Retained update hash mismatch.");
                        Identity.target(getPackageManager(),target());checkStopped();verified=true;
                        Files.deleteIfExists(patch().toPath());Files.deleteIfExists(partial().toPath());
                        finishWork(true,"Verified update retained. Tap Install verified update.");return;
                    }catch(InterruptedIOException e){throw e;}
                    catch(Exception e){Files.deleteIfExists(target().toPath());}
                }
                Files.deleteIfExists(partial().toPath());
                Files.deleteIfExists(patch().toPath());
                // Reserve room for the patch, rebuilt APK and Android's potential staging copy.
                long need=PINS.patchBytes+2*PINS.targetBytes+BUFFER;
                Delta.check(new StatFs(getFilesDir().getAbsolutePath()).getAvailableBytes()>=need,
                    "Not enough free space. Need approximately "+mb(need)+". No download started.");
                say("Downloading only the pinned patch ("+mb(PINS.patchBytes)+")…");
                PatchDownload.fetch(new URL(ReleasePins.PATCH_URL),patch(),PINS,this::checkStopped,
                    (n,total)->report("Downloading",n,total));
                say("Reconstructing the exact signed update locally…");
                Delta.apply(base,patch(),target(),PINS,this::checkStopped,
                    (n,total)->report("Rebuilding",n,total));
                checkStopped();
                Identity.target(getPackageManager(),target());checkStopped();
                verified=true;
                Files.deleteIfExists(patch().toPath());
                finishWork(true,"Verified 4.2.1 Lite is ready. Tap Install verified update. Android will ask you to confirm.");
            }catch(Exception e){
                String msg=e instanceof InterruptedIOException?"Cancelled. No game files modified.":e.getMessage();
                try{
                    Files.deleteIfExists(patch().toPath());
                    Files.deleteIfExists(partial().toPath());
                    if(!verified)Files.deleteIfExists(target().toPath());
                }catch(Exception ignored){}
                finishWork(false,(msg==null?"Update verification failed.":msg)+"\nYour installed game was not changed.");
            }
        });
    }
    private void requestInstall(){
        if(!ready||busy)return;
        if(!getPackageManager().canRequestPackageInstalls()){
            status.setText("Allow this helper to install unknown apps in Android settings, then return and tap Install verified update.");
            try{
                startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:"+getPackageName())));
            }catch(Exception e){status.setText("Android settings did not open. No game files modified.");}
            return;
        }
        busy=true;stopped=false;buttons();status.setText("Rechecking the verified update…");
        worker.submit(()->{
            try{
                // Recheck the source too, in case a normal game update occurred while this helper was open.
                File base=Identity.installed(getPackageManager());
                Delta.assertHash(base,PINS.baseBytes,PINS.baseHash,this::checkStopped,"Installed version changed; this patch no longer applies.");
                Delta.assertHash(target(),PINS.targetBytes,PINS.targetHash,this::checkStopped,"Verified update changed.");
                Identity.target(getPackageManager(),target());checkStopped();
                runOnUiThread(()->{
                    if(isDestroyed())return;
                    busy=false;ready=true;buttons();
                    if(stopped)return;
                    Intent i=new Intent(Intent.ACTION_VIEW);
                    i.setDataAndType(VerifiedApkProvider.URI,VerifiedApkProvider.MIME);
                    i.setClipData(ClipData.newRawUri("Verified update",VerifiedApkProvider.URI));
                    i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                    try{
                        startActivity(i);
                        status.setText("Confirm Update in Android package installer. Do not uninstall or clear the game. If Android rejects it, keep your old game.");
                    }catch(Exception e){status.setText("Android package installer did not open. The verified APK is retained; retry.");}
                });
            }catch(Exception e){finishWork(false,(e.getMessage()==null?"Installation verification failed.":e.getMessage())+"\nNo game files modified.");}
        });
    }
    @Override protected void onDestroy(){
        stopped=true;worker.shutdownNow();super.onDestroy();
    }
}
