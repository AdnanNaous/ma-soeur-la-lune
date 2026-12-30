package com.vc351.masoeurlalune.patchhelper;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileNotFoundException;

/** A minimal private FileProvider: exactly one app-private file, read-only.
 * Android's URI grant, not a world-readable file, authorizes the installer.
 */
public final class VerifiedApkProvider extends ContentProvider {
    static final String NAME = "verified-target.apk";
    static final Uri URI = Uri.parse("content://com.vc351.masoeurlalune.patchhelper.verified/"+NAME);
    static final String MIME = "application/vnd.android.package-archive";
    @Override public boolean onCreate(){return true;}
    private File file(Uri uri) {
        if(!URI.equals(uri)) throw new SecurityException("Unknown update URI.");
        return new File(getContext().getFilesDir(),NAME);
    }
    @Override public String getType(Uri uri){file(uri);return MIME;}
    @Override public ParcelFileDescriptor openFile(Uri uri,String mode) throws FileNotFoundException {
        if(!"r".equals(mode)) throw new FileNotFoundException("Read-only update.");
        File f=file(uri);
        if(!f.isFile() || f.length()!=ReleasePins.TARGET_BYTES) throw new FileNotFoundException("Verified target unavailable.");
        return ParcelFileDescriptor.open(f,ParcelFileDescriptor.MODE_READ_ONLY);
    }
    @Override public Cursor query(Uri uri,String[] projection,String selection,String[] selectionArgs,String sortOrder) {
        File f=file(uri);
        String[] columns=projection==null?new String[]{OpenableColumns.DISPLAY_NAME,OpenableColumns.SIZE}:projection;
        MatrixCursor c=new MatrixCursor(columns,1);
        Object[] values=new Object[columns.length];
        for(int i=0;i<columns.length;i++) {
            if(OpenableColumns.DISPLAY_NAME.equals(columns[i]))values[i]=NAME;
            if(OpenableColumns.SIZE.equals(columns[i]))values[i]=f.length();
        }
        c.addRow(values);return c;
    }
    @Override public Uri insert(Uri uri,ContentValues v){throw new UnsupportedOperationException();}
    @Override public int update(Uri uri,ContentValues v,String s,String[] a){throw new UnsupportedOperationException();}
    @Override public int delete(Uri uri,String s,String[] a){throw new UnsupportedOperationException();}
}
