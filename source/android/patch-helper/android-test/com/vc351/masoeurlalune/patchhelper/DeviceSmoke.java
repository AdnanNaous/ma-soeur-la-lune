package com.vc351.masoeurlalune.patchhelper;
import android.app.Activity;
import android.app.Instrumentation;
import android.content.Context;
import android.net.Uri;
import android.os.Bundle;
import android.os.ParcelFileDescriptor;
import java.io.File;
import java.io.InputStream;
import java.io.FileOutputStream;
import java.net.URL;
import java.nio.file.Files;

/** Private instrumentation for a fresh Android emulator with exact old game installed.
 * Real PackageManager, base read, 51 MB download and reconstruction; no install bypass.
 */
public final class DeviceSmoke extends Instrumentation {
    int checks=0;
    boolean retain=false, success=false, privateFixture=false;
    @Override public void onCreate(Bundle arguments){super.onCreate(arguments);retain=arguments!=null && "true".equals(arguments.getString("retain"));privateFixture=arguments!=null && "true".equals(arguments.getString("private_fixture"));start();}
    void ok(boolean v,String why){if(!v)throw new AssertionError(why);checks++;}
    @Override public void onStart(){
        Context ctx=getTargetContext();
        Bundle result=new Bundle();
        File patch=new File(ctx.getFilesDir(),"device-test.msld");
        File apk=new File(ctx.getFilesDir(),VerifiedApkProvider.NAME);
        File partial=new File(apk.getPath()+".partial");
        try{
            // Never run against an existing person's helper; caller must use fresh test emulator.
            ok(!patch.exists()&&!apk.exists()&&!partial.exists(),"fresh helper state");
            Delta.Pins p=new Delta.Pins(ReleasePins.BASE_BYTES,ReleasePins.TARGET_BYTES,ReleasePins.PATCH_BYTES,
                    ReleasePins.BASE_SHA,ReleasePins.TARGET_SHA,ReleasePins.PATCH_SHA);
            File source=Identity.installed(ctx.getPackageManager());checks++;
            Delta.assertHash(source,p.baseBytes,p.baseHash,Delta.NEVER,"Actual installed APK hash mismatch.");checks++;
            if(privateFixture){
                // Disposable CI only: runner has authenticated immutable draft asset.
                // Shell input is deliberately fixed and the target app receives no token.
                ParcelFileDescriptor fd=getUiAutomation().executeShellCommand("cat /data/local/tmp/moon-helper-private-fixture.msld");
                Delta.check(fd!=null && patch.createNewFile(),"Private fixture stream unavailable.");
                try(InputStream in=new ParcelFileDescriptor.AutoCloseInputStream(fd);FileOutputStream out=new FileOutputStream(patch)){
                    long got=0;byte[] bytes=new byte[Delta.CHUNK];
                    for(int n;(n=in.read(bytes))!=-1;){got+=n;Delta.check(got<=p.patchBytes,"Private fixture overflow.");out.write(bytes,0,n);}
                    Delta.check(got==p.patchBytes,"Private fixture truncated.");out.getFD().sync();
                }
                Delta.assertHash(patch,p.patchBytes,p.patchHash,Delta.NEVER,"Private fixture digest mismatch.");
            }else PatchDownload.fetch(new URL(ReleasePins.PATCH_URL),patch,p,Delta.NEVER,Delta.QUIET);
            checks++;
            Delta.apply(source,patch,apk,p,Delta.NEVER,Delta.QUIET);checks++;
            Identity.target(ctx.getPackageManager(),apk);checks++;
            Delta.assertHash(apk,p.targetBytes,p.targetHash,Delta.NEVER,"Actual target APK hash mismatch.");checks++;
            ok(VerifiedApkProvider.MIME.equals(ctx.getContentResolver().getType(VerifiedApkProvider.URI)),"provider MIME");
            try(ParcelFileDescriptor fd=ctx.getContentResolver().openFileDescriptor(VerifiedApkProvider.URI,"r")){
                ok(fd!=null&&fd.getStatSize()==p.targetBytes,"read-only provider opens verified file");
            }
            boolean denied=false;
            try(ParcelFileDescriptor fd=ctx.getContentResolver().openFileDescriptor(VerifiedApkProvider.URI,"rw")){}
            catch(Exception e){denied=true;}
            ok(denied,"write access denied");
            denied=false;
            try(ParcelFileDescriptor fd=ctx.getContentResolver().openFileDescriptor(
                Uri.parse("content://com.vc351.masoeurlalune.patchhelper.verified/other.apk"),"r")){}
            catch(Exception e){denied=true;}
            ok(denied,"other file denied");
            result.putString("stream","\nMOON_HELPER_ANDROID_CHECKS="+checks+" FAILURES=0\n"+
                "Exact real installed APK, verified patch and target signer succeeded. No installation performed.\n");
            success=true;
            finish(Activity.RESULT_OK,result);
        }catch(Throwable e){
            result.putString("stream","\nMOON_HELPER_ANDROID_CHECKS="+checks+" FAILURES=1\n"+e+"\n");
            finish(Activity.RESULT_CANCELED,result);
        }finally{
            try{Files.deleteIfExists(patch.toPath());Files.deleteIfExists(partial.toPath());if(!success||!retain)Files.deleteIfExists(apk.toPath());}catch(Exception ignored){}
        }
    }
}
