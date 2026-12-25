import zipfile,struct,os,sys
ATTR=int(sys.argv[1],16); SRC=os.path.expanduser('~/.local/share/godot/export_templates/4.6.3.stable/android_release.apk'); DST='/home/claude/pack/android_release_notch.apk'
zi=zipfile.ZipFile(SRC); zo=zipfile.ZipFile(DST,'w'); n=0
for i in zi.infolist():
    d=zi.read(i)
    if i.filename=='resources.arsc':
        # ResTable_map: name u32, value{size u16=8,res0 u8,type u8,data u32}; windowSwipeToDismiss=false -> cutout mode = shortEdges(1)
        old=struct.pack('<IHBBI',0x010103f3,8,0,0x12,0); new=struct.pack('<IHBBI',ATTR,8,0,0x10,1); n=d.count(old); d=d.replace(old,new)
    j=zipfile.ZipInfo(i.filename,i.date_time); j.compress_type=i.compress_type; j.external_attr=i.external_attr; zo.writestr(j,d)
zo.close(); print('patched entries',n)
