extends Node3D
const HOME = Vector3(-8.8,0,6)
const ROOM = Vector3(250,0,0)
const START = Vector3(-6.85,0,8.05)
const PARK = Vector3(-3.2,0,4)
const PLACES = [
 [HOME,"Дом","door"],[Vector3(8.8,0,6),"Банк","bank"],
 [Vector3(-8.8,0,-6),"Работа","work"],[Vector3(8.8,0,-6),"Жильё","estate"],
 [Vector3(8.8,0,-26),"Офис","business"],[Vector3(-8.8,0,-26),"Гараж","lifestyle"]
]
var mats = {}
var batches = {}
var player = CharacterBody3D.new()
var auto = CharacterBody3D.new()
var avatar = Node3D.new()
var limbs = []
var wheels = []
var cam = Camera3D.new()
var sun = DirectionalLight3D.new()
var sky_env = Environment.new()
var sky_mat = ProceduralSkyMaterial.new()
var hud = preload("res://hud.gd").new()
var rng = RandomNumberGenerator.new()
var bridge
var balance = "100 000 ₽"
var owned = 0
var model = -1
var paint = StandardMaterial3D.new()
var indoor = false
var driving = false
var yaw = -0.37
var pitch = 0.21
var speed = 0.0
var walk = 0.0
var clock = 8.0
var idle = 0.0
var autosave = 0.0
var stick = Vector2.ZERO
var finger = -1
var look = -1
var action = ""
var hint = ""
var help_time = 15.0
var focus_point = Vector3.ZERO
var focus_label = ""
var last_street = START
var testing = false
var paused = false

func material(tone):
 if not mats.has(tone):
  var m = StandardMaterial3D.new()
  m.albedo_color = Color(tone)
  m.roughness = 0.78
  if tone in ["ffda89","ffe7ba","ef6345","6ee5ca"]:
   m.emission_enabled = true
   m.emission = Color(tone)
   m.emission_energy_multiplier = 0.62
  mats[tone] = m
 return mats[tone]

func block(pos, size, tone):
 if not batches.has(tone):
  batches[tone] = []
 batches[tone].append(Transform3D(Basis.from_scale(size),pos))

func bake():
 for tone in batches:
  var cube = BoxMesh.new()
  cube.material = material(tone)
  var mm = MultiMesh.new()
  mm.transform_format = MultiMesh.TRANSFORM_3D
  mm.mesh = cube
  mm.instance_count = batches[tone].size()
  for i in mm.instance_count:
   mm.set_instance_transform(i,batches[tone][i])
  var mesh = MultiMeshInstance3D.new()
  mesh.multimesh = mm
  add_child(mesh)
 batches.clear()

func solid(pos,size):
 var body = StaticBody3D.new()
 add_child(body)
 body.position = pos
 collision(body,size)

func collision(body,size):
 var hit = CollisionShape3D.new()
 var shape = BoxShape3D.new()
 shape.size = size
 hit.shape = shape
 body.add_child(hit)
 if body is CharacterBody3D:
  hit.position.y = size.y/2

func box(parent,pos,size,tone):
 var item = MeshInstance3D.new()
 var cube = BoxMesh.new()
 cube.size = size
 cube.material = material(tone)
 item.mesh = cube
 item.position = pos
 parent.add_child(item)
 return item

func label3(pos,title):
 var sign = Label3D.new()
 sign.text = title
 sign.font_size = 60
 sign.pixel_size = 0.0058
 sign.outline_size = 15
 sign.modulate = Color("ffe4a0")
 sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 sign.position = pos
 sign.visibility_range_end = 36
 add_child(sign)

func building(x,z,floors,shade):
 var h = 3.2*floors+0.4
 var side = 1 if x<0 else -1
 var front = x+5*side
 block(Vector3(x,h/2,z),Vector3(10,h,10.5),shade)
 solid(Vector3(x,h/2,z),Vector3(10,h,10.5))
 block(Vector3(x,h,z),Vector3(10.5,0.42,11),"3c4755")
 block(Vector3(x+1,h+0.65,z),Vector3(4,1.3,3),"67778a")
 block(Vector3(x,1.57,z),Vector3(10.12,3.15,10.6),"354357")
 for f in range(1,floors):
  var y = 1.65+3.2*f
  for k in [-3.6,-1.2,1.2,3.6]:
   var pane = "ffda89" if rng.randf()<0.26 else "365369"
   block(Vector3(front+0.03*side,y,z+k),Vector3(0.13,1.86,1.4),pane)
   block(Vector3(front+0.12*side,y,z+k),Vector3(0.08,1.86,0.07),"c4bcb0")
   for s in [-1,1]:
    block(Vector3(x+k,y,z+s*5.26),Vector3(1.45,1.85,0.12),pane)
  if f%2==1:
   block(Vector3(front+side*0.43,y-0.98,z),Vector3(1.05,0.15,5.1),"ddd6c9")
   block(Vector3(front+side*0.92,y-0.56,z),Vector3(0.12,0.79,5.1),"405367")
 for k in [-3.15,3.15]:
  block(Vector3(front+side*0.11,1.47,z+k),Vector3(0.1,2.4,3.6),"567383")
  for w in [-1,0,1]:
   block(Vector3(front+side*0.18,1.47,z+k+w),Vector3(0.1,2.5,0.065),"26394a")
 block(Vector3(front+side*0.13,1.25,z),Vector3(0.14,2.5,1.88),"192435")
 block(Vector3(front+side*0.24,1.36,z),Vector3(0.09,2.16,1.32),"a67b54")
 block(Vector3(front+side*0.78,2.86,z),Vector3(1.65,0.18,4.7),"c5714e" if side==1 else "357770")
 block(Vector3(front+side*1.52,2.76,z),Vector3(0.1,0.09,4.55),"ffe7ba")

func tree(x,z):
 block(Vector3(x,1.4,z),Vector3(0.33,2.8,0.33),"735038")
 solid(Vector3(x,1,z),Vector3(0.5,2,0.5))
 var color = ["537c52","44765a","8b9b4e","b98239"][rng.randi_range(0,3)]
 for v in [Vector3(0,3.84,0),Vector3(0.48,3.05,0.46),Vector3(-0.54,2.86,-0.43)]:
  block(Vector3(x,0,z)+v,Vector3(1.96,2.08,2),color)
 block(Vector3(x,0.14,z),Vector3(1.6,0.22,1.55),"778670")

func city():
 block(Vector3(-12,-0.27,0),Vector3(109,0.4,173),"a6a6a1")
 block(Vector3(61,-0.68,0),Vector3(37,0.22,186),"387a90")
 for x in [-36,0,36]:
  block(Vector3(x,-0.11,0),Vector3(9,0.18,160),"394454")
  for z in range(-78,80,5):
   block(Vector3(x,0,z),Vector3(0.12,0.02,2.6),"f2d69a")
  for s in [-1,1]:
   block(Vector3(x+4.57*s,-0.04,0),Vector3(0.19,0.13,156),"d6cfbf")
 for z in [-48,-16,16,48]:
  block(Vector3(-16,-0.045,z),Vector3(111,0.08,8.0),"394454")
  for x in range(-63,40,5):
   block(Vector3(x,0.012,z),Vector3(2.4,0.02,0.1),"f2d69a")
  for x in [-36,0,36]:
   for i in range(-5,6):
    block(Vector3(x+i*0.76,0.022,z+4.9),Vector3(0.38,0.02,1.55),"e4dfcd")
 var palette = ["dbc8ae","bb7660","97afbc","e8d8c0","bf9a76","8496a9"]
 for x in [-50,-22,-14,14,25]:
  if x==-22: continue
  for j in range(-2,3):
   for offset in [-6,6]:
    var z = j*32+offset
    building(x,z,rng.randi_range(3,8),palette[rng.randi_range(0,5)])
    if abs(x)==14:
     var sx = sign(x)*5.75
     if not (x==-14 and z==6):tree(sx,z+3.65)
     block(Vector3(sx,2.23,z-3),Vector3(0.13,4.46,0.13),"283a48")
     block(Vector3(sx,4.48,z-3),Vector3(0.45,0.54,0.45),"ffe7ba")
     solid(Vector3(sx,2,z-3),Vector3(0.2,4,0.2))
 for i in range(-18,19):
  var z = i*4
  block(Vector3(41.8,0.55,z),Vector3(0.13,1.1,0.13),"293d52")
  block(Vector3(41.8,1.08,z),Vector3(0.13,0.12,4.2),"293d52")
  var h = rng.randf_range(7,40)
  var bx = rng.randf_range(87,112)
  block(Vector3(bx,h/2,z*2),Vector3(10,h,6.65),"4e6d87")
  for f in range(2,int(h),4):
   block(Vector3(bx-5.04,f,z*2),Vector3(0.1,0.55,5.9),"ffda89" if f%3==0 else "8da9c0")
 for z in range(-64,67,7):
  tree(-25,z)
  tree(-29,z+2)
 block(Vector3(-26,-0.04,0),Vector3(11,0.05,140),"698858")
 for x in [-59,42]:
  solid(Vector3(x,2,0),Vector3(0.5,4,150))
 for z in [-74,74]:
  solid(Vector3(-8,2,z),Vector3(115,4,0.6))
  block(Vector3(-8,0.4,z),Vector3(112,0.8,0.7),"67778a")
 for p in PLACES:
  label3(p[0]+Vector3(-sign(p[0].x)*0.7,3.49,0),p[1])
  block(p[0]+Vector3(-sign(p[0].x)*0.8,0.03,0),Vector3(1.55,0.05,2.35),"6ee5ca")

func apartment():
 block(ROOM-Vector3.UP*0.15,Vector3(12,0.3,10),"b18865")
 for i in range(-5,6):
  block(ROOM+Vector3(i,0.004,0),Vector3(0.02,0.008,10),"886747")
 for s in [-1,1]:
  var pos = ROOM+Vector3(6*s,1.8,0)
  solid(pos,Vector3(0.2,3.6,10))
  block(pos,Vector3(0.2,3.6,10),"cfc1aa")
  pos = ROOM+Vector3(0,1.8,5*s)
  solid(pos,Vector3(12,3.6,0.2))
  block(pos,Vector3(12,3.6,0.2),"748e89" if s<0 else "e5d7c6")
 block(ROOM+Vector3(0,1.88,-4.82),Vector3(5,2.3,0.09),"ffe7ba")
 for i in [-2,0,2]:
  block(ROOM+Vector3(i,1.88,-4.74),Vector3(0.12,2.3,0.09),"564535")
 block(ROOM+Vector3(0,1.26,4.82),Vector3(1.8,2.52,0.1),"7c513e")
 label3(ROOM+Vector3(0,2.9,4.65),"На улицу")
 block(ROOM+Vector3(-3.8,0.43,-2),Vector3(3.1,0.86,4),"eee4cf")
 block(ROOM+Vector3(-3.8,0.92,-1.4),Vector3(3.1,0.2,2.9),"366c76")
 block(ROOM+Vector3(-3.8,1,-3.45),Vector3(2,0.32,0.77),"fff1d2")
 solid(ROOM+Vector3(-3.8,0.5,-2),Vector3(3.1,1,4))
 block(ROOM+Vector3(0,0.02,0),Vector3(3.6,0.04,4.5),"a85942")
 block(ROOM+Vector3(4,0.55,-2),Vector3(2.9,1.1,1.44),"855334")
 block(ROOM+Vector3(4,1.66,-2),Vector3(1.36,0.9,0.14),"293644")
 solid(ROOM+Vector3(4,0.55,-2),Vector3(2.9,1.1,1.44))
 label3(ROOM+Vector3(-3.8,2,-2),"Отдых")
 label3(ROOM+Vector3(4,2.6,-2),"Заказы")
 block(ROOM+Vector3(0,3.8,0),Vector3(12,0.22,10),"e9dec6")
 for s in [-1,1]:
  block(ROOM+Vector3(s*2.7,1.9,-4.55),Vector3(0.62,3.55,0.32),"d09762")
  block(ROOM+Vector3(s*5.87,0.09,0),Vector3(0.07,0.18,10),"735038")
  block(ROOM+Vector3(s*1.72,0.047,0),Vector3(0.06,0.01,4.36),"ffda89")
 block(ROOM+Vector3(1.7,0.31,-3.6),Vector3(0.56,0.62,0.56),"ba6149")
 for i in range(5):
  block(ROOM+Vector3(1.7+0.29*cos(i*2),0.94+i*0.09,-3.6+0.29*sin(i*2)),Vector3(0.34,0.75,0.34),"537c52" if i%2 else "44765a")
 block(ROOM+Vector3(0,3.48,-1.7),Vector3(0.05,0.56,0.05),"293644")
 block(ROOM+Vector3(0,3.15,-1.7),Vector3(0.99,0.16,0.99),"a67b54")
 block(ROOM+Vector3(0,3.05,-1.7),Vector3(0.82,0.1,0.82),"ffe7ba")
 var light = OmniLight3D.new()
 light.position = ROOM+Vector3(0,3,0)
 light.omni_range = 11
 light.light_color = Color("ffe1af")
 light.light_energy = 1.5
 add_child(light)
func actors():
 add_child(player)
 add_child(auto)
 collision(player,Vector3(0.58,1.8,0.58))
 collision(auto,Vector3(1.86,1.45,3.98))
 player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
 auto.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
 player.add_child(avatar)
 box(avatar,Vector3(0,1.11,0),Vector3(0.48,0.64,0.31),"233b5a")
 box(avatar,Vector3(0,1.58,0),Vector3(0.33,0.37,0.33),"d9976f")
 box(avatar,Vector3(0,1.75,0.01),Vector3(0.37,0.16,0.38),"402c26")
 box(avatar,Vector3(0,1.65,0.15),Vector3(0.34,0.18,0.09),"402c26")
 box(avatar,Vector3(0,1.12,0.19),Vector3(0.39,0.49,0.18),"965031")
 box(avatar,Vector3(0,1.18,0.29),Vector3(0.34,0.09,0.035),"c98652")
 for s in [-1,1]:
  var arm = Node3D.new()
  avatar.add_child(arm)
  arm.position = Vector3(s*0.32,1.36,0)
  box(arm,Vector3(0,-0.23,0),Vector3(0.155,0.56,0.24),"233b5a")
  box(arm,Vector3(0,-0.56,0),Vector3(0.136,0.16,0.165),"d9976f")
  var leg = Node3D.new()
  avatar.add_child(leg)
  leg.position = Vector3(s*0.13,0.82,0)
  box(leg,Vector3(0,-0.36,0),Vector3(0.203,0.73,0.25),"2b303d")
  box(leg,Vector3(0,-0.735,-0.05),Vector3(0.21,0.16,0.38),"f6f1dc")
  limbs.append(arm)
  limbs.append(leg)
  box(avatar,Vector3(s*0.085,1.59,-0.17),Vector3(0.04,0.035,0.02),"262438")
 paint.albedo_color=Color("df703a")
 paint.metallic=0.28
 paint.roughness=0.34
 box(auto,Vector3(0,0.63,0),Vector3(1.87,0.7,4.14),"ce572a").material_override=paint
 box(auto,Vector3(0,1.15,0.16),Vector3(1.66,0.62,2.4),"1e3549")
 box(auto,Vector3(0,1.5,0.16),Vector3(1.7,0.12,2.44),"ce572a").material_override=paint
 for s in [-1,1]:
  box(auto,Vector3(s*0.844,1.22,0.2),Vector3(0.06,0.6,0.14),"142633")
  box(auto,Vector3(s*0.61,0.74,2.08),Vector3(0.52,0.21,0.06),"ef6345")
  box(auto,Vector3(s*0.63,0.74,-2.08),Vector3(0.49,0.21,0.06),"ffe7ba")
  box(auto,Vector3(0,0.43,s*2.08),Vector3(1.77,0.14,0.08),"28333c")
  for z in [-1.34,1.34]:
   var wheel = Node3D.new()
   auto.add_child(wheel)
   wheel.position=Vector3(s*0.91,0.39,z)
   wheels.append(wheel)
   var tire=MeshInstance3D.new()
   var cyl=CylinderMesh.new()
   cyl.top_radius=0.39
   cyl.bottom_radius=0.39
   cyl.height=0.24
   cyl.radial_segments=16
   cyl.material=material("181b25")
   tire.mesh=cyl
   tire.rotation.z=PI/2
   wheel.add_child(tire)
   for a in range(3):
    box(wheel,Vector3(0.127*s,0,0),Vector3(0.03,0.47,0.075),"c5c6c7").rotation.x=PI*a/3
 box(auto,Vector3(0,0.65,2.09),Vector3(0.55,0.14,0.04),"f6f1dc")

func _ready():
 testing = "--smoke" in OS.get_cmdline_user_args()
 rng.seed=947
 if Engine.has_singleton("DistrictBridge"):
  bridge=Engine.get_singleton("DistrictBridge")
 city()
 apartment()
 bake()
 actors()
 var world=WorldEnvironment.new()
 sky_env.background_mode=Environment.BG_SKY
 sky_env.sky=Sky.new()
 sky_env.sky.sky_material=sky_mat
 sky_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky_env.fog_enabled=true
 sky_env.fog_density=0.0035
 world.environment=sky_env
 add_child(world)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=55
 add_child(sun)
 add_child(cam)
 cam.fov=64
 cam.near=0.08
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.game=self
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 if testing:rescue()
 else:restore()
 lighting()
 if testing: smoke()
 if "--photos" in OS.get_cmdline_user_args():photos()

func lighting():
 var f = smoothstep(-0.15,0.38,sin((clock-6)*TAU/24))
 var evening=sin(PI*f)
 sun.rotation=Vector3(-0.44-f*0.43,clock*0.26,0)
 sun.light_energy=0.08+f*0.79
 sun.light_color=Color("ffb07a").lerp(Color("ffedcf"),f)
 sky_mat.sky_top_color=Color("08152d").lerp(Color("3883c5"),f)
 sky_mat.sky_horizon_color=Color("334972").lerp(Color("a4ccea"),f).lerp(Color("ff9158"),evening*0.74)
 sky_env.ambient_light_color=Color("8da5d9").lerp(Color("e0edff"),f)
 sky_env.ambient_light_energy=0.49+0.14*f
 sky_env.fog_light_color=sky_mat.sky_horizon_color
 material("ffda89").emission_energy_multiplier=1.1-f*0.85

func save_name():
 return "user://test.save" if testing else "user://district.save"

func persist():
 if not is_node_ready() or not is_instance_valid(auto):return
 var file=FileAccess.open(save_name(),FileAccess.WRITE)
 if file:
  file.store_var([player.position,auto.position,auto.rotation.y,yaw,pitch,clock,driving,indoor,last_street])

func restore():
 player.position=START
 auto.position=PARK
 if not FileAccess.file_exists(save_name()):return
 var file=FileAccess.open(save_name(),FileAccess.READ)
 var data=file.get_var() if file else null
 if data is Array and data.size()==9:
  player.position=data[0]
  auto.position=data[1]
  auto.rotation.y=data[2]
  yaw=data[3]
  pitch=data[4]
  clock=data[5]
  driving=data[6]
  indoor=data[7]
  last_street=data[8]
  if driving: player.hide()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
  persist()
  release_touch()

func release_touch():
 stick=Vector2.ZERO
 finger=-1
 look=-1
 speed=0

func context():
 action=""
 hint=""
 var target=auto if driving else player
 var pt=target.position
 var nearest=INF
 var list=PLACES.duplicate()
 if indoor:
  list=[[ROOM+Vector3(0,0,4.65),"На улицу","door"],[ROOM+Vector3(-3.8,0,-2),"Отдых","residence"],[ROOM+Vector3(4,0,-2),"Работа","work"]]
 else:
  list.append([auto.position,"За руль","drive"])
 for p in list:
  var dist=pt.distance_to(p[0])
  if dist<nearest:
   nearest=dist
   focus_point=p[0]
   focus_label=p[1]+" · "+str(int(ceil(dist)))+" м"
   if dist<3.35 or (indoor and p[2]=="door" and dist<3.8):
    action=p[2]
    hint=p[1]
   else:
    action=""
    hint=""
 if driving:
  action="exit"
  hint="Выйти" if abs(speed)<0.6 else "Тормоз"

func interact():
 if action=="":return
 if action=="exit" and abs(speed)>=0.6:
  release_touch()
  return
 release_touch()
 match action:
  "drive":
   driving=true
   yaw=auto.rotation.y
   player.hide()
   player.position=Vector3(0,-25,0)
  "exit":
   for offset in [Vector3.LEFT*1.65,Vector3.RIGHT*1.65,Vector3.BACK*2.8,Vector3.FORWARD*2.8]:
    var point=auto.position+auto.basis*offset
    var query=PhysicsShapeQueryParameters3D.new()
    query.shape=player.get_child(0).shape
    query.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*0.9)
    query.exclude=[player.get_rid()]
    if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
     player.position=point
     player.show()
     driving=false
     break
  "door":
   indoor=not indoor
   if indoor:
    last_street=player.position
    player.position=ROOM+Vector3(0,0,1.05)
    yaw=0
   else:
    player.position=last_street
    yaw=-PI/2
  _:
   if bridge:bridge.visit(action)
 context()
 persist()

func _input(e):
 if not hud.game or paused:return
 if e is InputEventScreenTouch:
  if not e.pressed:
   if finger==e.index:
    stick=Vector2.ZERO
    finger=-1
   if look==e.index:look=-1
   return
  if e.position.distance_to(hud.center())<98 and finger<0:
   finger=e.index
   stick=((e.position-hud.center())/54).limit_length()
  elif hud.button().has_point(e.position) and action!="":
   interact()
  elif hud.clock_box().has_point(e.position):
   clock=21 if clock>=6 and clock<18 else 9
   lighting()
  elif hud.reset_box().has_point(e.position):
   rescue()
  elif look<0:look=e.index
 elif e is InputEventScreenDrag:
  if finger==e.index:stick=((e.position-hud.center())/54).limit_length()
  elif look==e.index:
   yaw-=e.relative.x*0.007
   pitch=clamp(pitch+e.relative.y*0.004,0.02,0.66)
 elif e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_E:interact()
  if e.keycode==KEY_R:rescue()

func rescue():
 release_touch()
 player.position=START
 player.show()
 auto.position=PARK
 auto.rotation.y=0
 yaw=-0.37
 pitch=0.21
 indoor=false
 driving=false
 help_time=8
 context()
 persist()

func _physics_process(dt):
 if not hud.game:return
 if bridge and bridge.visible():
  if not paused:release_touch()
  paused=true
  return
 paused=false
 idle+=dt
 autosave+=dt
 help_time-=dt
 clock=fmod(clock+dt/50,24)
 if idle>=0.25:
  idle=0
  lighting()
  if bridge:
   var parts=bridge.info().split("|")
   if parts.size()==3:
    balance=parts[0]
    owned=int(parts[1])
    model=int(parts[2])
    paint.albedo_color=Color(["e5733d","abc3cd","233853","bb263b"][clamp(model,0,3)])
 if autosave>5:
  autosave=0
  persist()
 var input=stick
 if finger<0:input=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 if driving:
  speed=move_toward(speed,-input.y*(15 if input.y<0 else 6),dt*(10 if abs(input.y)>0.1 else 7))
  var steering=-input.x*dt*clamp(speed/4.0,-1.0,1.0)*1.75
  var turn=Transform3D(Basis(Vector3.UP,auto.rotation.y+steering),auto.position)
  if not auto.test_move(turn,Vector3(0,0.001,0)):
   auto.rotation.y+=steering
  if look<0:yaw=lerp_angle(yaw,auto.rotation.y,dt*4)
  auto.velocity=-auto.basis.z*speed
  if auto.move_and_slide():speed*=0.35
  for wheel in wheels:wheel.rotation.x-=speed*dt/0.39
 else:
  var dir=Vector3(input.x,0,input.y).rotated(Vector3.UP,yaw)
  player.velocity=dir*(3.25 if indoor else 5.2)
  player.move_and_slide()
  if dir.length()>0.05:
   avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-dir.x,-dir.z),min(1.0,dt*14))
  walk+=dt*dir.length()*10
  for k in 4:limbs[k].rotation.x=sin(walk)*[0.55,-0.6,-0.55,0.6][k]*dir.length()
 var target=auto if driving else player
 var anchor=target.position+Vector3.UP*(1.55 if driving else 1.34)
 var arm=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
 var reach=7.6 if driving else (3.3 if indoor else 4.25)
 var ray=PhysicsRayQueryParameters3D.create(anchor,anchor+arm*reach)
 ray.exclude=[target.get_rid()]
 var hit=get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty():reach=max(0.15,anchor.distance_to(hit.position)-0.25)
 cam.position=anchor+arm*reach
 cam.look_at(anchor-Vector3.UP*(0.39 if indoor else 0.25))
 if not driving:avatar.visible=reach>0.72
 context()
 hud.queue_redraw()
func smoke():
 var width=int(ProjectSettings.get_setting("display/window/size/viewport_width"))
 var height=int(ProjectSettings.get_setting("display/window/size/viewport_height"))
 get_tree().root.size=Vector2i(width,height)
 await get_tree().physics_frame
 await get_tree().physics_frame
 print("LANDSCAPE ",hud.size," target ",width," x ",height)
 if width<=height or int(ProjectSettings.get_setting("display/window/handheld/orientation"))!=4:
  get_tree().quit(10)
  return
 for view_size in [Vector2(864,432),Vector2(960,432),Vector2(864,648)]:
  hud.size=view_size
  if hud.button().intersects(hud.clock_box()) or hud.reset_box().has_point(hud.center()) or not Rect2(Vector2.ZERO,view_size).encloses(hud.button()):
   get_tree().quit(11)
   return
 hud.size=Vector2(width,height)
 context()
 print("SPAWN ",player.position," ",action)
 if action!="door":get_tree().quit(4);return
 interact()
 if not indoor:get_tree().quit(5);return
 interact()
 player.position=PARK+Vector3.LEFT*1.7
 await get_tree().physics_frame
 context()
 interact()
 if not driving:get_tree().quit(6);return
 finger=1
 stick=Vector2.UP
 for i in range(45):await get_tree().physics_frame
 if auto.position.distance_to(PARK)<1.0:get_tree().quit(7);return
 release_touch()
 interact()
 if driving:get_tree().quit(8);return
 rescue()
 clock=21
 lighting()
 persist()
 player.position=Vector3.ZERO
 auto.position=Vector3.ZERO
 clock=6
 restore()
 if not player.position.is_equal_approx(START) or not auto.position.is_equal_approx(PARK) or clock!=21:get_tree().quit(9);return
 print("SAVE_RESTORE_OK")
 print("DISTRICT_SMOKE_OK")
 get_tree().quit()
func photos():
 for view in ["street","room","drive","river"]:
  if view=="room":interact()
  if view=="drive":
   rescue()
   player.position=PARK+Vector3.LEFT*1.7
   context()
   interact()
  if view=="river":
   rescue()
   player.position=Vector3(38,0,9)
   yaw=-1.24
   clock=18.4
   lighting()
  for i in range(4):await get_tree().physics_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(OS.get_environment("GITHUB_WORKSPACE")+"/"+view+".png")
 get_tree().quit()
