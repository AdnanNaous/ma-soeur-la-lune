package com.vc351.masoeurlalune.patchhelper;
import android.app.Activity;
import android.app.Instrumentation;
import android.content.Context;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.os.Build;
import android.util.Base64;
import java.io.File;
import java.nio.file.Files;
import java.security.MessageDigest;
import java.util.Arrays;

/** Test-only API29 fixture. Uses no production pins and cannot install anything.
 * An independently built, signed fixture package is installed by the CI harness.
 */
public final class Api29FixtureSmoke extends Instrumentation {
    static final String FIXTURE="com.vc351.masoeurlalune.patchfixture";
    Bundle args;int checks=0;
    @Override public void onCreate(Bundle arguments){super.onCreate(arguments);args=arguments;start();}
    void ok(boolean x,String why){if(!x)throw new AssertionError(why);checks++;}
    @Override public void onStart(){
        Context ctx=getTargetContext();Bundle result=new Bundle();
        File patch=new File(ctx.getFilesDir(),"api29-fixture.msld"),target=new File(ctx.getFilesDir(),"api29-fixture.apk");
        try{
            ok(Build.VERSION.SDK_INT==29,"API29 required");
            ok(!patch.exists()&&!target.exists(),"fresh helper state");
            Delta.Pins p=new Delta.Pins(Long.parseLong(args.getString("base_bytes")),Long.parseLong(args.getString("target_bytes")),
                    Long.parseLong(args.getString("patch_bytes")),args.getString("base_hash"),args.getString("target_hash"),args.getString("patch_hash"));
            PackageManager pm=ctx.getPackageManager();
            PackageInfo old=pm.getPackageInfo(FIXTURE,PackageManager.GET_SIGNING_CERTIFICATES);
            ok(old.getLongVersionCode()==1 && FIXTURE.equals(old.packageName) && old.signingInfo!=null && !old.signingInfo.hasMultipleSigners(),"old identity");
            ok(old.applicationInfo.splitSourceDirs==null||old.applicationInfo.splitSourceDirs.length==0,"not a split APK");
            File source=new File(old.applicationInfo.sourceDir);
            Delta.assertHash(source,p.baseBytes,p.baseHash,Delta.NEVER,"Other app's installed APK not readable or exact.");checks++;
            byte[] payload=Base64.decode(args.getString("patch_b64"),Base64.DEFAULT);
            ok(payload.length==p.patchBytes,"exact patch length");
            Files.write(patch.toPath(),payload);
            Delta.apply(source,patch,target,p,Delta.NEVER,Delta.QUIET);checks++;
            PackageInfo newer=pm.getPackageArchiveInfo(target.getAbsolutePath(),PackageManager.GET_SIGNING_CERTIFICATES|PackageManager.GET_SIGNATURES);
            ok(newer!=null && FIXTURE.equals(newer.packageName) && newer.getLongVersionCode()==2,"target identity");
            ok(newer.signingInfo!=null&&!newer.signingInfo.hasMultipleSigners() &&
                old.signingInfo.getApkContentsSigners().length==1 && newer.signingInfo.getApkContentsSigners().length==1 &&
                MessageDigest.isEqual(old.signingInfo.getApkContentsSigners()[0].toByteArray(),
                    newer.signingInfo.getApkContentsSigners()[0].toByteArray()),"active signer matches");
            Delta.assertHash(target,p.targetBytes,p.targetHash,Delta.NEVER,"Fixture target hash mismatch.");checks++;
            result.putString("stream","\nMOON_HELPER_API29_FIXTURE_CHECKS="+checks+" FAILURES=0\n");
            finish(Activity.RESULT_OK,result);
        }catch(Throwable e){
            result.putString("stream","\nMOON_HELPER_API29_FIXTURE_CHECKS="+checks+" FAILURES=1\n"+e+"\n");
            finish(Activity.RESULT_CANCELED,result);
        }finally{
            try{Files.deleteIfExists(patch.toPath());Files.deleteIfExists(target.toPath());}catch(Exception ignored){}
        }
    }
}
