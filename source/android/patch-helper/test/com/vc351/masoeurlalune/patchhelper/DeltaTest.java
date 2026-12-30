package com.vc351.masoeurlalune.patchhelper;
import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.Arrays;
import java.net.URL;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;

public final class DeltaTest {
    private static int checks=0;
    private static String hex(byte[] a){StringBuilder s=new StringBuilder();for(byte b:a)s.append(String.format("%02x",b&255));return s.toString();}
    private static String hash(File f)throws Exception{return hex(Delta.hash(f,f.length(),Delta.NEVER));}
    private static void ok(boolean p,String label){checks++;if(!p)throw new AssertionError(label);}
    private static void fail(File base,File patch,File out,Delta.Pins p,Delta.Check cancel,String label)throws Exception{
        boolean denied=false;try{Delta.apply(base,patch,out,p,cancel,Delta.QUIET);}catch(IOException|IllegalArgumentException e){denied=true;}
        ok(denied,label);ok(!out.exists()&&!new File(out.getPath()+".partial").exists(),label+" cleanup");
    }
    private static Delta.Pins pins(File b,File t,File p)throws Exception{
        return new Delta.Pins(b.length(),t.length(),p.length(),hash(b),hash(t),hash(p));
    }
    private static File write(Path dir,String name,byte[] bytes)throws Exception{
        Path p=dir.resolve(name);Files.write(p,bytes,StandardOpenOption.CREATE_NEW);return p.toFile();
    }
    private static void leLong(ByteArrayOutputStream out,long n)throws Exception{out.write(ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN).putLong(n).array());}
    private static void leInt(ByteArrayOutputStream out,int n)throws Exception{out.write(ByteBuffer.allocate(4).order(ByteOrder.LITTLE_ENDIAN).putInt(n).array());}
    private static ByteArrayOutputStream header(File b,File t,int ops)throws Exception{
        ByteArrayOutputStream r=new ByteArrayOutputStream();r.write(Delta.MAGIC);leLong(r,b.length());leLong(r,t.length());
        r.write(Delta.hex(hash(b)));r.write(Delta.hex(hash(t)));leInt(r,ops);return r;
    }
    public static void main(String[] a)throws Exception{
        if(a.length!=3)throw new IllegalArgumentException("base.apk target.apk patch.msld");
        File b=new File(a[0]),t=new File(a[1]),p=new File(a[2]);
        Path dir=Files.createTempDirectory("moon-helper-jvm-");
        File out=dir.resolve("out.apk").toFile();
        Delta.Pins good=pins(b,t,p);
        Delta.apply(b,p,out,good,Delta.NEVER,Delta.QUIET);
        ok(Arrays.equals(Files.readAllBytes(t.toPath()),Files.readAllBytes(out.toPath())),"independent Python producer, exact target");
        Files.delete(out.toPath());
        byte[] patch=Files.readAllBytes(p.toPath());
        byte[] changed=patch.clone();changed[0]^=1;
        File badPatch=write(dir,"wrongpatch",changed);fail(b,badPatch,out,good,Delta.NEVER,"untrusted patch hash");
        fail(b,badPatch,out,pins(b,t,badPatch),Delta.NEVER,"bad magic with pinned test hash");
        byte[] truncated=Arrays.copyOf(patch,patch.length-1);
        File trunc=write(dir,"truncated",truncated);fail(b,trunc,out,pins(b,t,trunc),Delta.NEVER,"truncation");
        byte[] trailing=Arrays.copyOf(patch,patch.length+1);
        File tail=write(dir,"trailing",trailing);fail(b,tail,out,pins(b,t,tail),Delta.NEVER,"trailing data");
        ByteArrayOutputStream malformed=header(b,t,1);malformed.write(0);leLong(malformed,b.length());leLong(malformed,1);
        File overflow=write(dir,"overflow",malformed.toByteArray());fail(b,overflow,out,pins(b,t,overflow),Delta.NEVER,"copy overrun");
        malformed=header(b,t,1);malformed.write(2);
        File op=write(dir,"badop",malformed.toByteArray());fail(b,op,out,pins(b,t,op),Delta.NEVER,"unknown operation");
        malformed=header(b,t,200001);malformed.write(0);leLong(malformed,0);leLong(malformed,1);
        File many=write(dir,"many",malformed.toByteArray());fail(b,many,out,pins(b,t,many),Delta.NEVER,"too many operations");
        byte[] wrong=Files.readAllBytes(b.toPath());wrong[0]^=1;
        File badBase=write(dir,"wrongbase",wrong);fail(badBase,p,out,good,Delta.NEVER,"same length wrong base");
        fail(b,p,out,good,()->{throw new InterruptedIOException("Cancelled");},"cancel before reconstruction");
        final int[] calls={0};
        fail(b,p,out,good,()->{if(++calls[0]>7)throw new InterruptedIOException("Cancelled");},"cancel during reconstruction");
        ok(PatchDownload.validURL(new URL("https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4.2.2-lite/example.msld"),true),"fixed initial URL");
        ok(!PatchDownload.validURL(new URL("http://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4.2.2-lite/example.msld"),true),"no HTTP");
        ok(!PatchDownload.validURL(new URL("https://github.com.evil.test/AdnanNaous/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4.2.2-lite/example.msld"),true),"no fake host");
        ok(!PatchDownload.validURL(new URL("https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4.2.2/example.msld"),true),"no full edition");
        ok(!PatchDownload.validURL(new URL("https://release-assets.githubusercontent.com.evil.test/foo"),false),"no fake redirect host");
        ok(PatchDownload.validURL(new URL("https://release-assets.githubusercontent.com/foo?sig=123"),false),"official asset redirect");
        ok(!PatchDownload.validURL(new URL("https://github.com:444/foo"),false),"no nonstandard port");
        System.out.println("MOON_HELPER_JVM_CHECKS="+checks+" FAILURES=0");
    }
}
