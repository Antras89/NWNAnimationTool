extends SceneTree
var rows:Array=[]
func scan(n:Node):
 if n is BaseButton:
  var connections=0
  for signal_name in ["pressed","toggled","item_selected"]:
   if n.has_signal(signal_name):connections+=n.get_signal_connection_list(signal_name).size()
  rows.append({"path":str(n.get_path()),"text":n.text,"disabled":n.disabled,"connections":connections,"class":n.get_class()})
 for c in n.get_children():scan(c)
func _initialize():call_deferred("run")
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 await process_frame
 scan(app)
 var f=FileAccess.open("user://button-inventory.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(rows,"  "));f.close()
 print("INVENTORY ",rows.size()," buttons")
 for row in rows:
  if row.connections==0 and row.text!="":print("CHECK ",row.path," ",row.text)
 quit()
