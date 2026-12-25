import zipfile,struct,os,sys
ATTR=int(sys.argv[1],16); SRC=os.path.expanduser('~/.local/share/godot/export_templates/4.6.3.stable/android_release.apk'); DST=sys.argv[2]
zi=zipfile.ZipFile(SRC); zo=zipfile.ZipFile(DST,'w'); n=0
for i in zi.infolist():
    d=zi.read(i)
    if i.filename=='resources.arsc':
        # ResTable_map: name u32, value{size u16=8,res0 u8,type u8,data u32}; windowSwipeToDismiss=false -> cutout mode = shortEdges(1)
        old=struct.pack('<IHBBI',0x010103f3,8,0,0x12,0); new=struct.pack('<IHBBI',ATTR,8,0,0x10,1); n=d.count(old); d=d.replace(old,new)
    if i.filename=='AndroidManifest.xml':
        # minSdkVersion 24 -> 30 (Android 11); the attribute value is a typed int that occurs once
        o=struct.pack('<HBBI',8,0,0x10,24); assert d.count(o)==1; d=d.replace(o,struct.pack('<HBBI',8,0,0x10,30))
    j=zipfile.ZipInfo(i.filename,i.date_time); j.compress_type=i.compress_type; j.external_attr=i.external_attr; zo.writestr(j,d)
zo.close(); print('patched entries',n)
