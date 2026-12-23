"""Writes Objects/House/Lights.tscn: the moon, every lamp, the reflection probes, and the boxes that keep the moon out.
Lamps are (name, scene in Objects/Lamps, position, turn in degrees), positions local to the Game node.
usage: python3 tools/prop_builders/makelights.py        (needs numpy; it overwrites changes made in the editor)"""
import math, os
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
def look(d):      # basis whose -Z points along d
    z=-np.array(d,float); z/=np.linalg.norm(z); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); y=np.cross(z,x); return x,y,z
def T(pos,yaw=0,basis=None,s=1):
    if basis is None:
        a=math.radians(yaw); x,y,z=np.array([math.cos(a),0,-math.sin(a)])*s,np.array([0,1,0])*s,np.array([math.sin(a),0,math.cos(a)])*s
    else: x,y,z=basis
    m=np.array([x,y,z]).T
    return 'Transform3D('+', '.join('%.6g'%v for v in list(m.flatten())+list(pos))+')'
L=[('LivingRoomLamp','TableLamp',(4.72,0.743,3.15),0),('DiningBulb','HangingBulb',(2.7,2.4,-3.75),0),('KitchenTube','Tube',(-2.7,2.4,-3.5),0),('StairsBulb','HangingBulb',(-0.9,4.87,0.55),0),
('LaundryCandles','Candles',(-4.55,0.0,-1.85),0),('BathroomCandles','Candles',(-4.6,0.0,0.75),40),('MasterLamp','TableLamp',(3.52,3.325,4.72),0),('KidsTelevision','Television',(-4.383,3.557,4.4106),166.1),
('OfficeLamp','TableLamp',(4.74,3.31,-4.52),0),('UpstairsBathroomCandle','Candles',(-4.74,3.392,-4.8),0),('LandingCandles','Candles',(0.3,2.5,-4.6),70),('WardrobeCandles','Candles',(-0.42,2.5,4.72),20),('NightLight','NightLight',(-1.785,2.86,-0.5),-90),('PorchLight','PorchLight',(1.0,1.95,5.02),0),('BackLight','PorchLight',(1.35,2.35,-5.03),180)]
kinds=list(dict.fromkeys(k for _,k,_,_ in L))
s=f'[gd_scene load_steps={len(kinds)+3} format=3]\n\n[ext_resource type="Script" path="res://Objects/House/Moon.gd" id="Moon"]\n'+''.join(f'[ext_resource type="PackedScene" path="res://Objects/Lamps/{k}.tscn" id="{k}"]\n' for k in kinds)
s+='\n[node name="Lights" type="Node3D"]\n'
s+=f'''
[node name="Moon" type="DirectionalLight3D" parent="."]
transform = {T((0,12,0),basis=look((-0.62,-0.62,-0.72)))}
light_color = Color(0.64, 0.76, 1, 1)
light_energy = 0.4
light_volumetric_fog_energy = 3.0
shadow_enabled = true
shadow_bias = 0.02
shadow_normal_bias = 1.0
shadow_blur = 2.2
directional_shadow_mode = 1
directional_shadow_split_1 = 0.35
directional_shadow_max_distance = 34.0
script = ExtResource("Moon")

[node name="Thunder" type="AudioStreamPlayer" parent="Moon"]
'''
for n,k,p,y in L: s+=f'\n[node name="{n}" parent="." instance=ExtResource("{k}")]\ntransform = {T(p,y)}\n'+('over_the_stairs = true\n' if n=='StairsBulb' else '')
# what mirrors, taps and polished wood reflect: one picture per room, taken when the house loads
PROBES=[('GroundFloor',(1.6,1.2,1.35),(6.7,2.5,7.2)),('Kitchen',(0,1.2,-3.6),(9.9,2.5,2.85)),('Laundry',(-3.3,1.2,-1.2),(3.2,2.5,2.1)),('BathroomDown',(-3.3,1.2,1.5),(3.2,2.5,3.4)),('Kids',(-3.3,3.7,1.5),(3.2,2.5,6.8)),('Master',(2.4,3.7,1.5),(5.1,2.5,6.9)),('Landing',(-0.9,3.7,-3.4),(3.0,2.5,3.0)),('Stairs',(-0.92,3.7,0.75),(1.5,2.5,5.2)),('Office',(2.8,3.7,-3.45),(4.4,2.5,3.1)),('BathroomUp',(-3.7,3.7,-3.4),(2.5,2.5,3.1))]
s+='\n[node name="Reflections" type="Node3D" parent="."]\n'
for n,c,z in PROBES: s+=f'''
[node name="{n}" type="ReflectionProbe" parent="Reflections"]
transform = {T(c)}
intensity = 0.8
max_distance = 16.0
size = Vector3({z[0]}, {z[1]}, {z[2]})
box_projection = true
interior = true
enable_shadows = true
ambient_mode = 0
'''
# the moon found the joint between the storeys: boxes that only cast a shadow, with a hole for the stairs
BLOCKERS=[((-3.35,2.455,0),(3.3,0.07,9.9)),((2.42,2.455,0),(5.15,0.07,9.9)),((-0.93,2.455,-3.05),(1.55,0.07,3.85)),((-0.93,2.455,4.2),(1.55,0.07,1.5)),((0,2.47,4.96),(10,0.3,0.07)),((0,2.47,-4.96),(10,0.3,0.07)),((4.96,2.47,0),(0.07,0.3,10)),((-4.96,2.47,0),(0.07,0.3,10)),((0,4.96,0),(10,0.08,10))]
i=s.index('\n[node name="Lights" type="Node3D"]'); s=s[:i]+'\n[sub_resource type="BoxMesh" id="Blocker"]\n'+s[i:]
s+='\n[node name="MoonBlockers" type="Node3D" parent="."]\n'
for k,(c,z) in enumerate(BLOCKERS): s+=f'\n[node name="Blocker{k+1}" type="MeshInstance3D" parent="MoonBlockers"]\ntransform = Transform3D({z[0]}, 0, 0, 0, {z[1]}, 0, 0, 0, {z[2]}, {c[0]}, {c[1]}, {c[2]})\ncast_shadow = 3\nmesh = SubResource("Blocker")\n'
open('Objects/House/Lights.tscn','w').write(s)
