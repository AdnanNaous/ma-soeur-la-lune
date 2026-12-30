package com.vc351.masoeurlalune.patchhelper;

import java.io.*;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.util.Arrays;

final class Delta {
    static final long LIMIT = 2147483647L, HEADER = 92;
    static final int MAX_OPS = 200000, CHUNK = 256 * 1024;
    static final byte[] MAGIC = {'M','S','L','L','D','1',0,0};
    interface Check { void run() throws IOException; }
    interface Progress { void update(long bytes, long total); }
    static final Check NEVER = () -> {};
    static final Progress QUIET = (a,b) -> {};

    static final class Pins {
        final long baseBytes, targetBytes, patchBytes;
        final byte[] baseHash, targetHash, patchHash;
        Pins(long b, long t, long p, String bh, String th, String ph) {
            require(b > 0 && b <= LIMIT && t > 0 && t <= LIMIT && p >= HEADER && p * 5 < t * 4,
                    "Patch must be smaller than 80% of target.");
            baseBytes = b; targetBytes = t; patchBytes = p;
            baseHash = hex(bh); targetHash = hex(th); patchHash = hex(ph);
        }
    }
    static void require(boolean ok, String msg) {
        if (!ok) throw new IllegalArgumentException(msg);
    }
    static void check(boolean ok, String msg) throws IOException {
        if (!ok) throw new IOException(msg);
    }
    static byte[] hex(String x) {
        require(x != null && x.matches("[0-9a-f]{64}"), "Invalid SHA-256 pin.");
        byte[] r = new byte[32];
        for (int i=0;i<r.length;i++) r[i]=(byte)Integer.parseInt(x.substring(i*2,i*2+2),16);
        return r;
    }
    static MessageDigest sha() {
        try { return MessageDigest.getInstance("SHA-256"); }
        catch (Exception e) { throw new AssertionError(e); }
    }
    static byte[] hash(File file, long expected, Check cancel) throws IOException {
        check(file.isFile() && file.length()==expected, "File length mismatch.");
        byte[] buf = new byte[CHUNK];
        MessageDigest h = sha();
        long total = 0;
        try (InputStream in = new BufferedInputStream(new FileInputStream(file))) {
            for (int n; (n=in.read(buf))!=-1;) {
                cancel.run(); total += n;
                check(total <= expected, "Unexpected file growth.");
                h.update(buf,0,n);
            }
        }
        check(total==expected, "Unexpected file truncation.");
        return h.digest();
    }
    static void assertHash(File f, long size, byte[] digest, Check cancel, String error) throws IOException {
        check(MessageDigest.isEqual(hash(f,size,cancel),digest),error);
    }
    static byte[] exact(RandomAccessFile f,int n) throws IOException {
        byte[] b=new byte[n];f.readFully(b);return b;
    }
    static long u64(RandomAccessFile f) throws IOException {
        long n=Long.reverseBytes(f.readLong());
        check(n >= 0 && n <= LIMIT, "Invalid unsigned length.");
        return n;
    }
    static void copy(RandomAccessFile source, OutputStream out, MessageDigest h, byte[] buf,
                     long offset, long length, long sourceSize, Check cancel, Progress progress,
                     long written, long total) throws IOException {
        check(offset >= 0 && offset <= sourceSize && length > 0 && length <= sourceSize-offset, "Copy range overflow.");
        source.seek(offset);
        long remaining=length;
        while (remaining>0) {
            cancel.run(); int n=(int)Math.min(buf.length,remaining);
            source.readFully(buf,0,n);out.write(buf,0,n);h.update(buf,0,n);
            remaining-=n;progress.update(written+length-remaining,total);
        }
    }
    static void apply(File base, File patch, File output, Pins pins, Check cancel, Progress progress) throws IOException {
        File tmp=new File(output.getPath()+".partial");
        check(!output.exists() && !tmp.exists(),"Output already exists.");
        assertHash(base,pins.baseBytes,pins.baseHash,cancel,"Installed APK SHA mismatch. No change made.");
        assertHash(patch,pins.patchBytes,pins.patchHash,cancel,"Patch SHA mismatch.");
        boolean owned=false;
        try (RandomAccessFile bf=new RandomAccessFile(base,"r"); RandomAccessFile pf=new RandomAccessFile(patch,"r")) {
            check(Arrays.equals(exact(pf,8),MAGIC),"Wrong patch format.");
            long baseSize=u64(pf),targetSize=u64(pf);
            byte[] bh=exact(pf,32),th=exact(pf,32);
            long ops=Integer.toUnsignedLong(Integer.reverseBytes(pf.readInt()));
            check(baseSize==pins.baseBytes && targetSize==pins.targetBytes &&
                MessageDigest.isEqual(bh,pins.baseHash) && MessageDigest.isEqual(th,pins.targetHash) &&
                ops>0 && ops<=MAX_OPS,"Patch header does not match trusted release.");
            check(tmp.createNewFile(),"Temporary output already exists.");owned=true;
            byte[] buf=new byte[CHUNK]; MessageDigest h=sha();
            long written=0;
            try (FileOutputStream fos=new FileOutputStream(tmp); BufferedOutputStream out=new BufferedOutputStream(fos,CHUNK)) {
                for (long i=0;i<ops;i++) {
                    cancel.run();
                    int op=pf.readUnsignedByte();
                    long off,n;
                    if(op==0){off=u64(pf);n=u64(pf);}
                    else if(op==1){n=u64(pf);off=pf.getFilePointer();}
                    else throw new IOException("Unsupported patch operation.");
                    check(n>0 && n<=targetSize-written,"Output range overflow.");
                    copy(op==0?bf:pf,out,h,buf,off,n,op==0?baseSize:pins.patchBytes,cancel,progress,written,targetSize);
                    written+=n;
                }
                check(written==targetSize && pf.getFilePointer()==pins.patchBytes &&
                        MessageDigest.isEqual(h.digest(),pins.targetHash),"Target hash/length mismatch or trailing bytes.");
                cancel.run();
                out.flush();fos.getFD().sync();
            }
            assertHash(tmp,pins.targetBytes,pins.targetHash,cancel,"Reconstructed APK failed verification.");
            cancel.run();
            // Output and temporary file reside in the same private directory.
            Files.move(tmp.toPath(),output.toPath(),StandardCopyOption.ATOMIC_MOVE);
            owned=false;
        } finally { if(owned) Files.deleteIfExists(tmp.toPath()); }
    }
}
