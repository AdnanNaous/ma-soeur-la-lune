package com.vc351.masoeurlalune.patchhelper;
import java.io.*;
import java.net.*;
import java.security.MessageDigest;
import java.util.Locale;
import javax.net.ssl.HttpsURLConnection;

final class PatchDownload {
    static boolean validURL(URL u,boolean initial) {
        if(!"https".equals(u.getProtocol()) || u.getUserInfo()!=null ||
                (u.getPort()!=-1 && u.getPort()!=443) || u.getRef()!=null) return false;
        String h=u.getHost().toLowerCase(Locale.ROOT);
        if(initial) return "github.com".equals(h) && u.getQuery()==null &&
                u.getPath().matches("/AdnanNaous/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4\\.2\\.2-lite/[A-Za-z0-9._-]+\\.msld");
        return "github.com".equals(h) || "release-assets.githubusercontent.com".equals(h) ||
                "objects.githubusercontent.com".equals(h) || "github-releases.githubusercontent.com".equals(h);
    }
    static void fetch(URL source, File out,Delta.Pins pins, Delta.Check cancel,Delta.Progress progress) throws IOException {
        Delta.check(validURL(source,true),"Untrusted initial patch URL.");
        Delta.check(!out.exists(),"Patch output already exists.");
        HttpsURLConnection conn=null;
        boolean own=false,good=false;
        try {
            URL u=source;
            for(int i=0;;i++) {
                cancel.run();
                Delta.check(i<=5 && validURL(u,i==0),"Untrusted patch redirect.");
                conn=(HttpsURLConnection)u.openConnection();
                conn.setInstanceFollowRedirects(false);conn.setConnectTimeout(15000);conn.setReadTimeout(15000);
                conn.setRequestProperty("Accept-Encoding","identity");
                conn.setRequestProperty("User-Agent","Moon-Update-Helper/1.0");
                int status=conn.getResponseCode();
                if(status==301||status==302||status==303||status==307||status==308) {
                    String to=conn.getHeaderField("Location");conn.disconnect();conn=null;
                    Delta.check(to!=null,"Missing patch redirect.");u=new URL(u,to);continue;
                }
                Delta.check(status==200,"Patch unavailable (HTTP "+status+").");
                long remote=conn.getContentLengthLong();
                Delta.check(remote<0 || remote==pins.patchBytes,"Patch server returned unexpected size.");
                String encoding=conn.getContentEncoding();
                Delta.check(encoding==null || "identity".equalsIgnoreCase(encoding),"Unexpected response encoding.");
                Delta.check(out.createNewFile(),"Patch output already exists.");own=true;
                byte[] b=new byte[Delta.CHUNK];MessageDigest h=Delta.sha();long got=0;
                try(InputStream in=conn.getInputStream();FileOutputStream fos=new FileOutputStream(out);BufferedOutputStream os=new BufferedOutputStream(fos,Delta.CHUNK)) {
                    for(int n;(n=in.read(b))!=-1;) {
                        cancel.run();got+=n;Delta.check(got<=pins.patchBytes,"Unexpected extra patch bytes.");
                        h.update(b,0,n);os.write(b,0,n);progress.update(got,pins.patchBytes);
                    }
                    cancel.run();
                    Delta.check(got==pins.patchBytes && MessageDigest.isEqual(h.digest(),pins.patchHash),"Patch size or SHA mismatch.");
                    os.flush();fos.getFD().sync();
                }
                good=true;return;
            }
        } finally {
            if(conn!=null)conn.disconnect();
            if(own&&!good)java.nio.file.Files.deleteIfExists(out.toPath());
        }
    }
}
