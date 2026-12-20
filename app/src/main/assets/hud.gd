extends Control
var game
const GOLD=Color("ffdb88")
const NAVY=Color(0.035,0.075,0.14,0.88)
func center():
 return Vector2(102,size.y-118)
func button():
 return Rect2(size.x-176,size.y-147,157,62)
func pill(rect,color=NAVY):
 var st=StyleBoxFlat.new()
 st.bg_color=color
 st.set_corner_radius_all(20)
 st.set_border_width_all(1)
 st.border_color=Color(1,1,1,0.22)
 draw_style_box(st,rect)
func line_text(x,y,s,px=15,c=Color.WHITE):
 draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func _draw():
 if not game:return
 var g=game
 var h=size.y
 var w=size.x
 pill(Rect2(15,14,207,62))
 line_text(33,39,"КВАРТИРА" if g.indoor else "РЕЧНОЙ КВАРТАЛ",13,GOLD)
 line_text(33,62,g.balance,18)
 pill(Rect2(w-103,86,88,40))
 line_text(w-87,112,"%02d:%02d" % [int(g.clock),int(g.clock*60)%60],17,GOLD)
 pill(Rect2(15,86,212,40))
 line_text(32,112,str(int(abs(g.speed)*3.6))+" км/ч" if g.driving else g.focus_label,16)
 pill(Rect2(15,136,122,36))
 line_text(30,159,"К старту  ↺",14)
 if g.help_time>0:
  var tip="Слева движение   •   Справа обзор"
  if g.help_time<10:tip="Подойди к двери или машине"
  if g.help_time<5:tip="Коснись часов для смены дня и ночи"
  if g.indoor:tip="Кровать — отдых   •   Стол — заказы"
  if g.driving:tip="Поверни джойстик, чтобы рулить"
  pill(Rect2(23,h-235,w-46,45))
  draw_string(ThemeDB.fallback_font,Vector2(23,h-207),tip,HORIZONTAL_ALIGNMENT_CENTER,w-46,15,GOLD)
 var base=center()
 draw_circle(base,73,Color(0.035,0.07,0.12,0.58))
 draw_arc(base,72,0,TAU,50,Color(1,1,1,0.58),2,true)
 for i in 4:
  var dir=Vector2.UP.rotated(i*PI/2)
  draw_line(base+dir*56,base+dir*65,GOLD,3,true)
 draw_circle(base+g.stick*54,28,GOLD)
 if g.action!="":
  pill(button(),GOLD)
  draw_string(ThemeDB.fallback_font,button().position+Vector2(0,37),g.hint,HORIZONTAL_ALIGNMENT_CENTER,157,18,NAVY)
 elif not g.indoor:
  pill(button())
  line_text(w-158,h-109,"Объектов · "+str(g.owned),15)
 if g.driving:
  line_text(28,h-18,"Вверх — газ    •    Вниз — задний ход",14)
