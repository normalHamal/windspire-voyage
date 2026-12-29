## A photo and a pressed letter both belong to the local album.
extends RefCounted
static func write_plate(dir:String,label:String,source:Image)->String:
 if dir.is_empty() or DirAccess.make_dir_recursive_absolute(dir)!=OK:return ""
 var file=dir.path_join(label+".png")
 var n=1
 while FileAccess.file_exists(file):
  file=dir.path_join(label+"_%02d.png"%n)
  n+=1
 var part=dir.path_join("."+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())+"_pending.png")
 var rc=source.save_png(part)
 if rc==OK and not FileAccess.file_exists(file) and DirAccess.rename_absolute(part,file)==OK:return file
 if FileAccess.file_exists(part):DirAccess.remove_absolute(part)
 return ""
