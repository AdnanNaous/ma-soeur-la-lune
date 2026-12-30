package com.vc351.masoeurlalune.patchhelper;

import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import java.io.File;
import java.io.IOException;
import java.security.MessageDigest;

final class Identity {
    static final String GAME="com.vc351.masoeurlalune";
    static final byte[] CERT=Delta.hex("ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204");
    static final long BASE_CODE=136,TARGET_CODE=138;
    static final String BASE_NAME="4.2.0",TARGET_NAME="4.2.2";
    static void validate(PackageInfo p, long code, String name) throws IOException {
        Delta.check(p!=null && GAME.equals(p.packageName) && p.getLongVersionCode()==code &&
                name.equals(p.versionName) && p.signingInfo!=null && !p.signingInfo.hasMultipleSigners(),
                "Wrong game version or package identity.");
        Signature[] sigs=p.signingInfo.getApkContentsSigners();
        Delta.check(sigs!=null && sigs.length==1 &&
                MessageDigest.isEqual(Delta.sha().digest(sigs[0].toByteArray()),CERT),
                "Game active signing certificate mismatch.");
    }
    static File installed(PackageManager pm) throws IOException,PackageManager.NameNotFoundException {
        PackageInfo p=pm.getPackageInfo(GAME,PackageManager.GET_SIGNING_CERTIFICATES);
        validate(p,BASE_CODE,BASE_NAME);
        Delta.check(p.applicationInfo!=null && p.applicationInfo.sourceDir!=null,"Installed APK path unavailable.");
        Delta.check(p.applicationInfo.splitSourceDirs==null || p.applicationInfo.splitSourceDirs.length==0,
                "Split installation is not the exact Lite APK.");
        File f=new File(p.applicationInfo.sourceDir);
        Delta.check(f.isFile() && f.canRead() && f.length()==ReleasePins.BASE_BYTES,
                "Installed APK is inaccessible or not the exact Lite release.");
        return f;
    }
    static void target(PackageManager pm,File f) throws IOException {
        // Android 10 archive parser only collects certificates when GET_SIGNATURES is present.
        // This bit triggers verified collection; never consume deprecated signatures/history.
        // Require the actual active signingInfo certificate exactly as before.
        PackageInfo p=pm.getPackageArchiveInfo(f.getAbsolutePath(),PackageManager.GET_SIGNING_CERTIFICATES|PackageManager.GET_SIGNATURES);
        validate(p,TARGET_CODE,TARGET_NAME);
    }
}
