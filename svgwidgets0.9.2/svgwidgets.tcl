#  Copyright (c) 2023-2025  Orlov Vladimir
#  
#  This file is distributed under BSD style license.
#
if {[catch {package require tkpath}]} {
    package require tko
}

if {[info command ::tkp::loupe] == ""} {
    package require treectrl
}

package require msgcat
namespace import ::msgcat::mc

namespace eval ::svgwidget {
    variable is_tko 0
    array set tfont [font actual systemSystemFont]
    set treemenu [list ]
    image create photo ::svgwidget::tpblank \
	-data {R0lGODlhFAAUAIAAAAAAAP///yH5BAkAAAAALAAAAAAUABQAAAIRhI+py+0Po5y02ouz3rz7rxUAOw==} \
	-gamma {1.0} -height {0}  -width {0}

    if {[catch {package present tko}]}  {
        set is_tko 0
	set matrix "::tkp::matrix"
	set tkpath "::tkp::canvas"
    } {
#Используется пакет tko
        set is_tko 1
	set matrix "::tko::matrix"
	set tkpath "::tko::path"
    }
variable gradcache
array set gradcache {}
# ::svgwidget::valkind w id
# Определяет, чем является идентификатор заливки id на холсте w.
# Возвращает: gradient | color | image | none | "" (не опознан)
#
# Порядок проб не случаён:
#  - градиент проверяем первым: tkp сам знает свои имена, ответ надёжный;
#    имя градиента цветом не разбирается, так что коллизий нет;
#  - photo - через image width (существующий image-объект отвечает);
#  - цвет - последним: winfo rgb разбирает и #rrggbb, и именованные
#    цвета, а на чужеродной строке честно кидает ошибку.
proc valkind {w id} {
    if {$id eq ""} {return ""}
#Спецзначения заливки: "нет заливки" и "наследовать у родителя"
    if {$id eq "none" || $id eq "parent"} {return none}
#Градиент: tkp-холст распознаёт свои имена (linear/radial)
    if {[catch {$w gradient type $id} gt] == 0 && $gt ne ""} {
	return gradient
    }
#Фото: существующий image-объект отвечает на width
    if {[catch {image width $id}] == 0} {return image}
#Цвет: последний шанс
    if {[catch {winfo rgb $w $id}]} {return ""}
    return color
}

proc grad {w name} {
    variable gradcache
    set key "$w,$name"
    if {[info exists gradcache($key)]} {
		set g $gradcache($key)
#Самозаживление: имя из кеша мертво (холст пересоздан, градиенты
#умерли вместе с ним) - сбрасываем запись и создаём градиент заново
		if {[catch {$w gradient type $g}] == 0} {return $g}
		unset gradcache($key)
    }
    switch $name {
	g3 {
	    set cmd [list $w gradient create linear -method pad -units bbox \
		-stops { { 0.00 "#dbdbdb" 1} { 1.00 "#bababa" 1}} \
		-lineartransition {0.00 0.00 0.00 1.00}]
	}
	g4 {
	    set cmd [list $w gradient create linear -method pad -units bbox \
		-stops { { 0.00 "#ffffff" 1} { 1.00 "#dbdbdb" 1}} \
		-lineartransition {0.00 0.00 0.00 1.00}]
	}
	gradCloud {
		set cmd [list $w gradient create linear \
		-stops { { 0.05 "#87ceeb" 1.00} { 0.17 "#ffffff" 1.00} { 0.29 skyblue 1.00} \
		{ 0.87 "#ffffff" 1.00} { 1.00 skyblue 1.00}} \
		-lineartransition {1.00 0.00 0.75 1.00} ]
	}
	
    }
    set g [{*}$cmd]
    set gradcache($key) $g
    return $g
}
# =====================================================================
# Клон градиентной заливки (замена loupe/fon для градиентных фонов)
# =====================================================================

# Приведение матрицы к плоскому списку {a b c d e f}
proc mtx2list {m} {
    if {[llength $m] == 6} {return $m}
    lassign $m p1 p2 p3
    return [list {*}$p1 {*}$p2 {*}$p3]
}

# Приведение матрицы к формату холста
# (tko - плоский список, tkp - вложенные пары)
proc list2mtx {m} {
    variable is_tko
    if {[info exists is_tko] && $is_tko} {return $m}
    lassign $m a b c d e f
    return [list [list $a $b] [list $c $d] [list $e $f]]
}

# Матрица по умолчанию (пустая -matrix означает единичную)
proc normMtx {m} {
    if {$m eq ""} {return [list 1.0 0.0 0.0 1.0 0.0 0.0]}
    return [::svgwidget::mtx2list $m]
}

# Композиция: M = M2 * M1 (сначала применяется M1, затем M2)
proc mulMtx {m1 m2} {
    set m1 [::svgwidget::mtx2list $m1]
    set m2 [::svgwidget::mtx2list $m2]
    lassign $m1 a1 b1 c1 d1 e1 f1
    lassign $m2 a2 b2 c2 d2 e2 f2
    return [list \
	[expr {$a2*$a1 + $c2*$b1}] [expr {$b2*$a1 + $d2*$b1}] \
	[expr {$a2*$c1 + $c2*$d1}] [expr {$b2*$c1 + $d2*$d1}] \
	[expr {$a2*$e1 + $c2*$f1 + $e2}] [expr {$b2*$e1 + $d2*$f1 + $f2}]]
}

# Пересчёт точки из системы координат холста cA в координаты холста cB
proc mapPoint {cA cB tx ty} {
    set sxA [expr {$tx - [$cA canvasx 0]}]
    set syA [expr {$ty - [$cA canvasy 0]}]
    set scrX [expr {$sxA + [winfo rootx $cA]}]
    set scrY [expr {$syA + [winfo rooty $cA]}]
    return [list \
	[expr {$scrX - [winfo rootx $cB] + [$cB canvasx 0]}] \
	[expr {$scrY - [winfo rooty $cB] + [$cB canvasy 0]}]]
}

# Удалить токен клона градиента (при смене фона на цвет)
proc delGradBg {wcanC tok} {
    if {$tok ne "" && [string first "gradient" $tok] != -1
	&& [catch {$wcanC gradient type $tok}] == 0} {
	catch {$wcanC gradient delete $tok}
    }
}

# Клон градиентной заливки объекта ooA на слой background объекта oo.
# Возвращает 1 - клон применён, 0 - нужен скриншот ($oo fon).
# Radial: переход пересчитывается ЧИСЛОВО (центр, фокус, радиус) в доли
# bbox потомка; матрица клона - единичная. Числово - потому что в
# bbox-единицах радиус привязан пакетом к bbox элемента, и матрица
# его корректно перенести не может. Конфигурация клона повторяет
# проверенный круг b1 (radial, -units bbox, -method pad).
# Клон градиентной заливки объекта ooA на слой background объекта oo.
# Возвращает 1 - клон применён, 0 - нужен скриншот ($oo fon).
#
# Клон - в userspace-единицах с матрицей mP*mtx: она переводит пиксели
# холста потомка в систему координат градиента родителя, поэтому переход
# (центр, фокус, радиус) переносится КАК ЕСТЬ. Радиус масштабируется
# матрицей по осям (rx = r*w, ry = r*h) - точно как у родителя.
#
# Референсный bbox родителя - элемент с -fill == $gA (у фрейма это idr,
# без полосы заголовка): пакет масштабирует переход по bbox именно
# закрашиваемого элемента, а не всего тега.
#
# При fillopacity != 1 клон неприменим: однослойный градиент не кодирует
# наложение на подложку. Возврат 0 - фон берётся скриншотом ($oo fon).
proc fonGrad {ooA oo} {
    set wcanP [$ooA canvas]
    set gA [$ooA config -fillnormal]
    if {$gA eq "" || [string first "gradient" $gA] == -1} {return 0}
    set opaA 1.0
    catch {set opaA [$ooA config -fillopacity]}
    if {$opaA eq ""} {set opaA 1.0}
#Полупрозрачная заливка: клон не воспроизводит наложение на подложку
    if {[catch {expr {abs(double($opaA) - 1.0)}} d] == 0 && $d > 1.0e-9} {
	return 0
    }

    set wcanC [$oo canvas]
#Референсный bbox родителя: элемент с -fill == $gA; запасной путь - тег
    set pbbox ""
    catch {
	foreach idP [$wcanP find withtag [$ooA tag]] {
	    if {[$wcanP itemcget $idP -fill] eq $gA} {
		set pbbox [$wcanP bbox $idP]
		break
	    }
	}
    }
    if {[llength $pbbox] < 4} {
	catch {set pbbox [$wcanP bbox [$ooA tag]]}
    }
    if {[llength $pbbox] < 4} {
	set idbgP [lindex [$wcanP find withtag "swgbg"] 0]
	if {$idbgP ne ""} {set pbbox [$wcanP bbox $idbgP]}
    }
    if {[llength $pbbox] < 4} {return 0}
    lassign $pbbox X0 Y0 X1 Y1
    lassign [::svgwidget::mapPoint $wcanP $wcanC $X0 $Y0] bx0 by0
    lassign [::svgwidget::mapPoint $wcanP $wcanC $X1 $Y1] bx1 by1
    set w [expr {double($bx1 - $bx0)}]
    set h [expr {double($by1 - $by0)}]
    if {$w == 0.0 || $h == 0.0} {return 0}

    set type [$wcanP gradient type $gA]
    set key [expr {$type eq "linear" ? "lineartransition" : "radialtransition"}]

#Опции родителя читаем через configure: имена опций даёт сам пакет
    set trans "" ; set stops "" ; set punits "" ; set pmatrix ""
    foreach opt [$wcanP gradient configure $gA] {
	switch -- [lindex $opt 0] {
	    "-$key" {set trans [lindex $opt 4]}
	    "-stops" {set stops [lindex $opt 4]}
	    "-units" {set punits [lindex $opt 4]}
	    "-matrix" {set pmatrix [lindex $opt 4]}
	}
    }
    if {$trans eq ""} {catch {set trans [$wcanP gradient cget $gA -$key]}}
    if {$stops eq ""} {catch {set stops [$wcanP gradient cget $gA -stops]}}
    if {$trans eq "" || $stops eq ""} {return 0}

    if {$punits eq "userspace"} {
#Родитель в userspace: переход уже в пикселях, матрица - только перенос
	set fullMtx [::svgwidget::mulMtx \
	    [list 1.0 0.0 0.0 1.0 [expr {$X0 - $bx0}] [expr {$Y0 - $by0}]] \
	    [::svgwidget::normMtx $pmatrix]]
    } else {
#Родитель в bbox-единицах: нормализация пикселей потомка по области
#родителя + матрица родителя (тот же путь, что и для linear)
	set mtx [list [expr {1.0/$w}] 0.0 0.0 [expr {1.0/$h}] \
	    [expr {-1.0*$bx0/$w}] [expr {-1.0*$by0/$h}]]
	set fullMtx [::svgwidget::mulMtx $mtx [::svgwidget::normMtx $pmatrix]]
    }

    lassign [::svgwidget::mtx2list $fullMtx] a b c d e f
    if {abs($a*$d - $b*$c) < 1.0e-9} {return 0}

#Уже есть клон? Linear обновляем через config, radial пересоздаём
#(config радиальных опций - второй подозреваемый на segfault)
    set old ""
    catch {set old [$oo config -bg]}
    set haveold 0
    if {$old ne "" && [string first "gradient" $old] != -1
	&& [catch {$wcanC gradient type $old}] == 0} {set haveold 1}

    if {$type eq "linear" && $haveold && [catch {
	$wcanC gradient config $old -matrix [::svgwidget::list2mtx $fullMtx] \
	    -$key $trans -stops $stops
    }] == 0} {
	catch {$oo config -bgopacity $opaA}
	return 1
    }

#Создаём клон: опции из configure родителя, переопределяем -units и -matrix
    set cmd [list $wcanC gradient create $type]
    foreach opt [$wcanP gradient configure $gA] {
	set oname [lindex $opt 0]
	set ov [lindex $opt 4]
	if {$ov eq ""} {continue}
	if {$oname eq "-units" || $oname eq "-matrix"} {continue}
	lappend cmd $oname $ov
    }
    lappend cmd -units userspace -matrix [::svgwidget::list2mtx $fullMtx]
    if {[catch {set gB [{*}$cmd]}]} {return 0}

#Переключаем fill на новый клон (старый при этом остаётся живым)
    set assigned 0
    if {[catch {$oo config -bg $gB -bgopacity $opaA}] == 0} {
	set assigned 1
    } elseif {[catch {$oo config -background $gB -bgopacity $opaA}] == 0} {
	set assigned 1
    } else {
	set idbg [lindex [$wcanC find withtag "swgbg"] 0]
	if {$idbg ne "" && [catch {$wcanC itemconfigure $idbg -fill $gB}] == 0} {
	    set assigned 1
	}
    }
    if {!$assigned} {
	catch {$wcanC gradient delete $gB}
	return 0
    }

#Удаляем старый клон только ПОСЛЕ переключения fill на новый:
#удаление градиента, на который ещё ссылается элемент, оставляет
#висячую ссылку в C-коде tkp/tko (segfault)
    if {$haveold && $old ne $gB} {
	catch {$wcanC gradient delete $old}
    }
    return 1
}
proc clearclass {{wsclass "cbutton ibutton mbutton cmenu cframe"}}  {
    foreach {wdclass} $wsclass {
	set listoo -1
	catch {set listoo [info class instances $wdclass]}
	if {$listoo == -1} {
    	    error "svgwidget::clearclass: Unknown class=$wdclass: must be \"\[cbutton\] \[ibutton\] \[mbutton\] \[cmenu\] \[cframe\]\""
    	    return
	}
	foreach {oo} $listoo {
	    $oo destroy
	}
    }
}
proc destroyclass {{wsclass "cbutton ibutton mbutton cmenu cframe"}}  {
    foreach {wdclass} $wsclass {
	if {[catch {$wdclass destroy}] == 1} {
    		error "svgwidget::destroyclass: Unknown class=$wdclass: must be \"\[cbutton\] \[ibutton\] \[mbutton\] \[cmenu\] \[cframe\]\""
    		return
	}
    }
}

#Контроль изменения переменной в radio-кнопке
proc trace_rb {var ind op} {
    global $var

    if {$ind != ""} {
	set var1 "[set var]([set ind])"
    } else {
	set var1 $var
	global $var1
    }
    
#puts "trace_rb: var1=$var1 value1=[set  $var1] ind=$ind op=$op"
    foreach b [info class instances cbutton] {
	set tpv [$b type]
	if {$tpv != "radio" && $tpv != "check"} {continue}
#Проверяем, что виджет отображается
	set cvt [$b canvas]
	if {![winfo exist $cvt]} {
	    $b destroy
	    continue
	}
	if {[winfo viewable [$b canvas]] == 0} {continue}
	if {[$b config -variable] != $var1} {continue}
#puts "trace_rb for radio: var=$var ind=\"$ind\" op=$op obj=$b var1=$var1"
	if {$tpv == "radio"} {
	    if {[$b config -value] != [set $var1]} {continue}
	    set trc 0
	} else { 
	    if {[$b config -vlast] == [set $var1]} {
		continue
	    }
	    set trc 1
	}

	$b press
	$b release [winfo rootx $cvt] [winfo rooty $cvt] $trc

#puts "trace_rb: var=$var  type=$tpv b=$b"
    }
}
#Вернуть объект в исходное (угол поворота 0)
proc id2angleZero {w id } {
    if { [set [namespace current]::matrix] == "::tkp::matrix"} {
	set m [list {1.0 0.0} {-0.0 1.0} {0.0 0.0}]
    } else {
	set m [list 1.0 0.0 -0.0 1.0 0.0 0.0]
    }
    $w itemconfigure $id -m $m
}

#Центр описывающего прямоугольника
proc id2center {w id} {
#Координаты прямоугольника вокруг объекта
    if { [$w bbox $id] == ""} {
	return ""
    }
    foreach {x0 y0 x1 y1} [$w bbox $id] {break}
#точка вращения - центр
    set xc [expr {($x1 - $x0) / 2.0 + $x0 }]
    set yc [expr {($y1 - $y0) / 2.0 + $y0 }]
    return [list $xc $yc]
}

#Повернуть id на угол с учетом существующего угла
proc idrotateAddAngle {w id deg {retm 0}} {
    set pi [expr 2*asin(1)]
    set phi [expr {$deg * $pi / 180.0}]
#puts "rotateid2angle id=$id deg=$deg phi=$phi"
    foreach {xr yr} [::svgwidget::id2center $w $id] {break}
#С КООРДИНАТАМИ ЛЕВОООГО ВЕРХНЕГО УГЛА
#    set m1 [::tkp::matrix rotate $phi $xr $yr]
    set m1 [[set [namespace current]::matrix] rotate $phi $xr $yr]
	if {$retm != 0} {
	    return $m1
	}
#Читаем что было
    set mOrig [$w itemcget $id -m]
    if {$mOrig != ""} {
#	    set m1 [::tkp::matrix mult $mOrig $m1]
	    set m1 [[set [namespace current]::matrix] mult $mOrig $m1]
    }
    $w itemconfigure $id -m $m1
    return
}
#Повернуть id на угол от вертикали (прежнее значение не учитывается)
proc idrotate2angle {w id deg {retm 0}} {
    set pi [expr 2*asin(1)]
    set phi [expr {$deg * $pi / 180.0}]
#puts "rotateid2angle id=$id deg=$deg phi=$phi"
    if {[::svgwidget::id2center $w $id] == ""} {
	return
    }
    foreach {xr yr} [::svgwidget::id2center $w $id] {break}
#С КООРДИНАТАМИ ЛЕВОООГО ВЕРХНЕГО УГЛА
#    set m1 [::tkp::matrix rotate $phi $xr $yr]
    if {$::svgwidget::tkpath == "::tkp::canvas"} {
	set m1 [[set [namespace current]::matrix] rotate $phi $xr $yr]
    } else {
	set m1 [[set [namespace current]::matrix] rotate $deg $xr $yr]    
    }
	if {$retm != 0} {
	    return $m1
	}
    $w itemconfigure $id -m $m1
    return
}
#move id - переместить по оси x и y на dx и dy
proc moveid2dxdy {w id dx dy } {
#Читаем что было
    set mOrig [$w itemcget $id -m]
    if {$mOrig == ""} {
#	return
	::svgwidget::id2angleZero $w $id
	set mOrig [$w itemcget $id -m]
    }
    foreach {x y} [lindex $mOrig 2] {break}
    set xnew [expr {$x + $dx}]
    set ynew [expr {$y + $dy}]
    set co3 "$xnew $ynew"
    set mnew [list "[lindex $mOrig 0]" "[lindex $mOrig 1]" "$co3"]
    $w itemconfigure $id -m $mnew
    return
}
#--- Оптимизация: кэш winfo fpixels -------------------------------
#Конверсия величин вида "25m" в пиксели кэшируется по паре
#"холст, значение". Одинаковые конверсии больше не повторяются.
#Кэш сбрасывается на <Configure> toplevel (смена размера/DPI),
#либо вручную: ::svgwidget::fpixflush
variable fpixcache
variable fpixbound
array set fpixcache {}
array set fpixbound {}

proc fpix {w val} {
    variable fpixcache
    variable fpixbound
    set key "$w,$val"
    if {[info exists fpixcache($key)]} {
	return $fpixcache($key)
    }
#При первом обращении к холсту вешаем сброс кэша на <Configure> его toplevel
    set topw [winfo toplevel $w]
    if {![info exists fpixbound($topw)]} {
	catch {bind $topw <Configure> +::svgwidget::fpixflush}
	set fpixbound($topw) 1
    }
    set fpixcache($key) [winfo fpixels $w $val]
    return $fpixcache($key)
}

proc fpixflush {} {
    variable fpixcache
    array unset fpixcache
}
#--- Конец блока кэша fpixels --------------------------------------

#Запуск команды кнопки без eval: координаты передаются аргументами,
#команда пользователя исполняется в глобальной области (как раньше через after).
proc runcmd {x y cmd} {
    set ::x $x
    set ::y $y
    uplevel #0 $cmd
}
proc runmbut {self var val {objs {}} {cmd {}}} {
    foreach obj $objs {
        if {$obj ne "" && [info command $obj] ne ""} {
            $obj destroy
        }
    }
    if {$self ne "" && [info command $self] ne ""} {
        $self destroy
    }
    if {$cmd ne ""} {
        uplevel #0 $cmd
    }
    if {$var ne ""} {
        uplevel #0 [list set $var $val]
    }
}

proc cloneGrad {canv grad wcan} {
#Клонируем градиент 
    set type [$canv gradient type $grad]
    set cmd [list $wcan gradient create $type]
    foreach option [$canv gradient configure $grad] {
	set optval [lindex $option 4]
	if {$optval != {}} {
	    lappend cmd [lindex $option 0] $optval
	} 
    }
#    puts "cloneGrad: cmd=$cmd"
    return [{*}$cmd]
}
proc flushgrad {wcan} {
    variable gradcache
    foreach dgrad [array names gradcache -glob "$wcan,*"] {
        unset gradcache($dgrad)
    }
}

proc delfon {wcan} {
    if {[winfo exists $wcan] && [winfo class $wcan] in {PathCanvas TkoPath}} {
        foreach item [$wcan find withtag "fon"] {
            set oldimg [$wcan itemcget $item -image]
            if {$oldimg ne "" && [catch {image type $oldimg}] == 0} {
                image delete $oldimg
            }
        }
        $wcan delete fon
    }
}


}
#Проверка загруженности класса
if {[info class instances ::oo::class ::cbutton] != ""} {
    cbutton destroy
}

oo::class create cbutton {
  variable tkpath
  variable ptext
  variable pline
  variable prect
  variable ppolygon
  variable pimage
  variable matrix
  variable Canv
#idt - текст
#idr - прямоугольник вокруг кнопки
#idm - маркер radio/check button
#idbg - прямоугольник для эмуляции -background у холста
#idg - группв, объединяющая idr,idt и $idm
#Переменные для check и radio должны быть глобальными, т.е. начинаться с ::  !!!!!!
  variable wcan
  variable idr
  variable idor
  variable idi
  variable idm
  variable idt
  variable tbut
  variable idbg
  variable nexttag
  variable onemm2px
  variable canvasb
  variable btag
  variable Options
  variable wclass
  variable lmenu
  variable tclicks 
#fr = 0 кнопки создаются на внешнем холсте
#fr - 1 кнопки создаются на внутреннем холсте для внешнего фрейма
  variable fr
  constructor {w {args "-text cbutton"}} {
    if {[catch {package present tko}]}  {
#Используется пакет tkpath
	set tkpath "::tkp::canvas"
	set ptext "ptext"
	set pline "pline"
	set prect "prect"
	set ppolygon "ppolygon"
	set pimage "pimage"
	set matrix "::tkp::matrix"
    } else {
#Используется пакет tko
	set tkpath "::tko::path"
	set ptext "text"
	set pline "line"
	set prect "rect"
	set ppolygon "polygon"
	set pimage "image"
	set matrix "::tko::matrix"
    }
    set wcan $w
    set lmenu [list ]
    set type "rect"
    set ind [lsearch $args "-type"]
    if {$ind > -1} {
	incr ind
	set type [lindex $args $ind]
    }
    set tclicks [clock clicks -milliseconds]
    set tbut $type
    set nexttag 0
    set wclass "cbutton"
    catch {unset Options}
    set Options(-relcom) 0
    set  Options(-state) "normal"
#    set  Options(-width) 25m
    set Options(-displaymenu) "release"
    set Options(-width) 7m
    set Options(-height) 7m
    set Options(-rotate) 0
#    set  Options(-compound) "left"
    set Options(-compound) "none"
# Отступ слева, ширина, отступ сверху, отступ снизу
    set Options(-ipad) [list 1m 1m 1m 1m]
    set Options(-strokewidth) 1
#    set Options(-strokeopacity) 1.0
    set fr 0
    set Options(-x) 0
    set Options(-y) 0
    set Options(-filloverstroke) 0
    set canvasb "canvasb"
    set ind [lsearch $args "-strokewidth"]
    if {$ind > -1} {
	incr ind
	set Options(-strokewidth) [lindex $args $ind]
    }
    
    if {![winfo exists $wcan]} {
	[set tkpath] $wcan -bd 0 -highlightthickness 0
#	tkp::canvas $wcan -bd 0 -highlightthickness 0

	set cwidth [::svgwidget::fpix $wcan $Options(-width)]
	set cheight [::svgwidget::fpix $wcan $Options(-height)] 
	set clw [winfo class [winfo parent $wcan]]

	if { [catch {[winfo parent $wcan] cget -background} xcolor] == 0 } {
    	    $wcan configure -background $xcolor
    	    set Options(-background) $xcolor
        } else {
	    set stylepar [[winfo parent $wcan] cget -style]
	    if {$stylepar == ""} {
		set bgc [ttk::style configure $clw -background]
	    } else {
		set bgc [ttk::style configure $stylepar -background]
	    }
	    if {$bgc != ""} {
    		$wcan configure -background $bgc
    		set Options(-background) $bgc
	    }
        }
        set fr 1

        append canvasb "fr"
    }
    set defx [::svgwidget::fpix $w 25m]
    set defy [::svgwidget::fpix $w 7m]
    set defrx [::svgwidget::fpix $w 3.5m]
    set defry [::svgwidget::fpix $w 12.5m]
    set tremm2px [::svgwidget::fpix $w 3m]
    set twomm2px [::svgwidget::fpix $w 2m]
    set onemm2px [::svgwidget::fpix $w 1m]
    set Options(-image) ""
    set Options(-isvg) ""
    set Options(-fontfamily) $::svgwidget::tfont(-family)
    set Options(-fontsize) $tremm2px
    set Options(-fontweight) "normal"
    set Options(-fillnormal) white
    set Options(-fillopacity) 1.0
    set Options(-bgopacity) 1.0
    set Options(-textfill) black
#    set Options(-fillnormal) "#e9eeef"
    set Options(press) 0
    set Options(-fillenter) skyblue

    set Options(-fillpress) green

#    set Options(-stroke) gray40
    set Options(-stroke) #00bcd4
#    set Options(-strokenormal) #00bcd4
    set Options(-strokenormal) #00bcd4
    set Options(-strokeenter) #d3d7db
    set Options(-strokepress) #00bcd4
    if {$type in {rect round ellipse}} {
		set g3 [::svgwidget::grad $wcan g3]
		set g4 [::svgwidget::grad $wcan g4]
	}

    set  Options(-rx) 0
    set  Options(-ry) 0

    switch $type {
	check {
	    set Options(-width) $Options(-height)
	    set Options(-fillenter) #cccccc
	    set Options(-fillnormal) #eeeeee
	    set Options(-fillok) #2196f3
	    set Options(-text) checkbutton
	    set Options(-vlast) 0

	}
	radio {
	    set Options(-width) $Options(-height)
	    set Options(-fillenter) #cccccc
	    set Options(-fillnormal) #eeeeee
	    set Options(-fillok) #2196f3
	    set Options(-text) radiobutton
	    set Options(-value) ""
	
	}
	circle {
	    set Options(-width) $Options(-height)
	    set Options(-text) ccbutton
	    set  Options(-rx) [expr {[::svgwidget::fpix $wcan $Options(-height)] / 2.0}]
    	    set g2 [$wcan gradient create radial -method pad -units bbox -stops { { 0.00 #ffff00 0.50} { 1.00 #d42b11 0.80}} -radialtransition {0.50 0.46 0.50 0.25 0.25} ]
	    set Options(-fillnormal) $g2
	}
	square {
	    set  Options(-ipad) [list 1m 5m 1m 5m]
	    set Options(-tintamount) 0.0
	    set Options(-tintcolor) chocolate
	    set Options(-width) $Options(-height)
	    set Options(-text) csbutton
	    set Options(-fillnormal) chocolate
	    set  Options(-ipad) "1m 1m 1m 1m"
	}
	ellipse {
	    set g1 [$wcan gradient create linear -stops {{0 "#bababa"} {1 "#454545"}} -lineartransition {0 0 0 1}]
	    set Options(-text) cebutton
	    set Options(-fillnormal) $g4
	    set Options(-fillenter) $g3
	    set Options(-fillpress) "cyan"
	    set Options(-strokenormal) #d3d7db
	    set Options(-strokeenter) "cyan"
	    set Options(-strokepress) #dadada
	    set  Options(-rx) [expr {[::svgwidget::fpix $wcan $Options(-width)] / 2.0}]
	    set  Options(-ry) [expr {[::svgwidget::fpix $wcan $Options(-height)] / 2.0}]
	    set Options(-width) 20m
	}
	round {
	    set Options(-text) crbutton
	    set  Options(-rx) $defrx
#	    set Options(-fillnormal) tan
#	    set g3 [$wcan gradient create linear -method pad -units bbox -stops { { 0.00 #dbdbdb 0.50} { 1.00 #bababa 0.80}} -lineartransition {0.00 0.00 0.00 1.00} ]
#	    set g4 [$wcan gradient create linear -method pad -units bbox -stops { { 0.00 #ffffff 0.50} { 1.00 #dbdbdb 0.80}} -lineartransition {0.00 0.00 0.00 1.00} ]
#	    set g3 [$wcan gradient create linear -method pad -units bbox -stops { { 0.00 #dbdbdb 1} { 1.00 #bababa 1}} -lineartransition {0.00 0.00 0.00 1.00} ]
#	    set g4 [$wcan gradient create linear -method pad -units bbox -stops { { 0.00 #ffffff 1} { 1.00 #dbdbdb 1}} -lineartransition {0.00 0.00 0.00 1.00} ]
	    set Options(-fillnormal) $g4
	    set Options(-stroke) #dadada
	    set Options(-strokenormal) #dadada
	    set Options(-strokeenter) "cyan"
	    set Options(-strokepress) #dadada
	    set Options(-width) 20m
	}
	rect {
# отступ слева (или справа), ширина картинки, отступ сверху (или/и снизу), высота картинки
	    set  Options(-ipad) [list 1m 5m 1m 5m]

	    set Options(-tintamount) 0.0
#	    set Options(-tintcolor) skyblue
	    set Options(-tintcolor) chocolate
	#Градиентная заливка
    	    set g_norm [$wcan gradient create linear -stops {{0 "#c0faff"} {1 "#00bcd4"}} -lineartransition {0 0.50 1 0.501}]
    	    set g_ent  [$wcan gradient create linear -stops {{0 "#00bcd4"} {1 "#c0faff"}} -lineartransition {0 0.50 1 0.501}]
    	    set g_press [$wcan gradient create radial -stops {{0 "#00bcd4"} {1 "#c0faff"}} -radialtransition {0.50 0.50 0.50 0.5 0.5}]
	
	    set g1_1 [$wcan gradient create linear -stops {{0 "#55ffff"} {1 "#00aaff"}} -lineartransition {0 0 0 1}]
	    set Options(-fillnormal) $g_norm
	    set Options(-fillenter) $g_ent
	    set Options(-fillpress) $g_press
#########GGGGGGGGGA###############
	    set Options(-fillnormal) $g4
	    set Options(-fillenter) $g3
	    set Options(-fillpress) "cyan"
	    set Options(-stroke) #dadada
#	    set Options(-strokenormal) #dadada
	    set Options(-strokenormal) #d3d7db
	    set Options(-strokeenter) "cyan"
	    set Options(-strokepress) #dadada
	    
	    set Options(-text) cbutton
	    set Options(-width) 20m
	}
	frame {
	    set  Options(-rx) 2m
	    set Options(-fillnormal) snow
	    set Options(-stroke) gray85
	    set Options(-strokewidth) 0.5m
	    set Options(-width)		10m
	    set Options(-height)	7m
	    
	    set Options(-text) ""
	    set Options(-command) ""
	    set Options(-fillenter) "##"
	    set Options(-fillpress) "##"

	}
	default {
	    if {$fr == 1} {
		destroy $wcan
	    }
    	    error "Unknown type=$type: must be rect, round. ellipse, square, circle, check, radio, frame"
	}
    
    } 

    set Options(-command) {}
    my config $args
    if {$Options(-text) != ""} {
	set w25 [::svgwidget::fpix $w 25m]
	set h7 [::svgwidget::fpix $w 7m]
	foreach {pxl pxr pyl pyr} $Options(-ipad) {break}
	set pxl [::svgwidget::fpix $wcan $pxl]
	set pxr [::svgwidget::fpix $wcan $pxr]
	set pyl [::svgwidget::fpix $wcan $pyl]
	set pyr [::svgwidget::fpix $wcan $pyr]

	switch $type {
	    rect -
	    round -
	    ellipse {
		set fontsize [::svgwidget::fpix $wcan $Options(-fontsize)]
		set idt [$w create [set ptext] 3 3 -text "$Options(-text)" -fontfamily $Options(-fontfamily) -fontsize $fontsize -fill $Options(-textfill) -fontweight $Options(-fontweight)]
		set ww [::svgwidget::fpix $wcan $Options(-width)]
		set hw [::svgwidget::fpix $wcan $Options(-height)]

		if {[info exists idt] && $Options(-text) != ""} {
		    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
		}

		foreach {xt1 yt1 xt2 yt2} "0 0 0 0" {break}
		foreach {xt1 yt1 xt2 yt2} [$wcan bbox $idt] {break} 
		set wt [expr {$xt2 - $xt1}]
		set ht [expr {$yt2 - $yt1}]
		$wcan delete $idt
		switch $Options(-compound)  {
		    right -
		    left {
			if {[expr {$wt + $pxr + $pxl * 2}] > $ww} {
			    set Options(-width) [expr {$wt + $pxr + $pxl * 2}]
			    if {[expr {$wt + $pxr + $pxl * 2}] < $w25} {
				set Options(-width) $w25
			    }
			}
			if {$ht > $hw} {
			    set Options(-height) $ht
			    if {$ht < $h7} {
				set Options(-width) $h7
			    }
			}
		    }
		    bottom -
		    top {
			if {[expr {$ht + $pyr + $pyl * 2}] > $hw} {
			    set Options(-height) [expr {$ht + $pyr + $pyl * 2}]
			    if {[expr {$ht + $pyr + $pyl * 2}] < $h7} {
				set Options(-height) $h7
			    }
			}
			if {$wt > $ww} {
			    set Options(-width) $wt
			    if {$wt < $w25} {
				set Options(-width) $w25
			    }
			}
		    }
		    none {
			if {$wt > $ww} {
			    set Options(-width) $wt
			    if {$wt < $w25} {
				set Options(-width) $w25
			    }
			}
			if {$ht > $hw} {
			    set Options(-height) $ht
			    if {$ht < $h7} {
				set Options(-width) $h7
			    }
			}
		    }
		}
	    }
	}
    }

    set x1 [::svgwidget::fpix $wcan $Options(-x)]
    set y1 [::svgwidget::fpix $wcan $Options(-y)]
    unset Options(-x)
    unset Options(-y)
    set x2 [expr {$x1 + [::svgwidget::fpix $wcan $Options(-width)]}]
    set y2 [expr {$y1 + [::svgwidget::fpix $wcan $Options(-height)]}]
    if {$tbut == "circle" || $type == "radio"} {
	set Options(-rx) [expr {[::svgwidget::fpix $wcan $Options(-height)] / 2.0}]
    } else {
	set Options(-rx) [expr {[::svgwidget::fpix $wcan $Options(-rx)]}]
    }
    set strwidth1 [::svgwidget::fpix $wcan $Options(-strokewidth)]
    if {$fr == 1} {
	set entwidth [::svgwidget::fpix $wcan $Options(-width)]
	$wcan configure -width $entwidth
	set entwidth [::svgwidget::fpix $wcan $Options(-height)]
	$wcan configure -height $entwidth
    }

    set btag "canvasb[string range [self] [expr {[string last "::" [self]] + 2}] end]"
    if {$fr} {    
	set ch [$wcan cget -height]
	set cw [$wcan cget -width]	
#Эмуляция background для холста
	set idbg [$wcan create [set prect] $x1 $y1 [expr {$x1 + $cw}] [expr {$y1 + $ch}] -stroke {} -strokewidth 0 -fill chocolate -tags [list Background obj $canvasb $btag [linsert $btag end swgbg]]] 
    } else {
	set ch [::svgwidget::fpix $wcan $Options(-height)]
	set cw [::svgwidget::fpix $wcan $Options(-width)]
    }
#puts "ch=$ch cw=$cw ycoords=$ycoords xc0=$xc0 yc0=$yc0 strwidth=$strwidth"
    set idr [$wcan create [set prect] $x1 $y1 [expr {$x1 + $cw}] [expr {$y1 + $ch}] -stroke {} -strokewidth 0] 
    my changestrwidth
    foreach {xr1 yr1 wrr hrr} [$wcan coords $idr] {break}
    set xr2 [expr {$x1 + $wrr}]
    set yr2 [expr {$y1 + $hrr}]

#puts "cbutton type=$type x1=$x1 y1=$y1"

    set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]

#    $wcan itemconfigure $idr -fill $Options(-fillnormal) -stroke $Options(-stroke) -strokewidth $strwidth -rx $Options(-rx) -tags [list Rectangle obj $canvasb $btag [linsert $btag end rect] utag$idr]
    $wcan itemconfigure $idr -fill $Options(-fillnormal) -stroke $Options(-stroke) -rx $Options(-rx) -tags [list Rectangle obj $canvasb $btag [linsert $btag end rect] utag$idr]
    
    set idr "utag$idr"
    if {$type == "check"} {
	set mm1 [expr {$wrr / 7.0}]
	set idm [$wcan create polyline \
	    [expr {$xr1 + $mm1 * 1.5}] [expr {$yr1 + $mm1 * 3.2}] \
	    [expr {$xr1 + $mm1 * 3.0}] [expr {$yr1 + $mm1 * 5.0}] \
	    [expr {$xr1 + $mm1 * 5.5}] [expr {$yr1 + $mm1 * 2.0}]]

	$wcan itemconfigure $idm -strokewidth [expr {$mm1 * 0.85}] -stroke {} 
	$wcan itemconfigure $idm -tags [list mark obj $canvasb $btag [linsert $btag end mark] utag$idm]
	set idm "utag$idm"
    }

    if {$type == "radio"} {
	set idm [$wcan create [set prect] [expr {$xr1 + $wrr / 4}] [expr {$yr1 + $wrr / 4}] [expr {$xr2 - $wrr / 4}] [expr {$yr2 - $wrr / 4}]  -strokewidth 0 -stroke ""]
	$wcan itemconfigure $idm -rx [expr {$wrr / 4}] 
	$wcan itemconfigure $idm -tags [list mark obj $canvasb $btag [linsert $btag end mark] utag$idm]
    }
#Метка кнопки
    set testfont "sans-serif 12 normal"
    if {$type != "circle" && $type != "square" && $type != "radio" && $type != "check"} {
	set x [expr { ($x1 + $x2) / 2.0 }]
	set y [expr { ($y1 + $y2) / 2.0 }]
	set anc c
    } else {
	set x [expr {$x2 + $onemm2px}]
	set y [expr { ($y1 + $y2) / 2.0}]
	set anc w 
    }
    set fontsize [::svgwidget::fpix $wcan $Options(-fontsize)]
    set idt [$w create [set ptext] $x $y -textanchor $anc -text "$Options(-text)" -fontfamily $Options(-fontfamily) -fontsize $fontsize -fill $Options(-textfill) -fontweight $Options(-fontweight)]
    $wcan itemconfigure $idt -tags [list text obj $canvasb $btag [linsert $btag end text] utag$idt]

    set idt utag$idt

    set idor [$wcan create [set prect] {*}[$wcan coords $idr] -strokewidth 0 -stroke {} -rx $Options(-rx) -fillopacity 0 -strokeopacity 0 -fill red -tags [list idor obj $canvasb $btag [linsert $btag end idor]]]

    $wcan bind $idor <Enter> [list [self] enter %X %Y]
    $wcan bind $idor <Leave> [list [self] leave]
    $wcan bind $idor <ButtonPress-1> [list [self] press]
    $wcan bind $idor <ButtonRelease-1> [list [self] release %X %Y]

    if {$tbut == "square" || $tbut == "circle" || $tbut == "check" || $tbut == "radio"} {
	$wcan bind $idt <Enter> [list [self] enter %X %Y]
	$wcan bind $idt <Leave> [list [self] leave]
    }
    $wcan itemconfigure $idr -fill $Options(-fillnormal) -stroke $Options(-stroke) -strokewidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
    if {$tbut == "ellipse"} {
	set ry [expr {[::svgwidget::fpix $wcan $Options(-height)] / 2.0}]
	$wcan itemconfigure $idr -ry $ry
    }
#    puts "[self]"
#puts "COORDS 0: idr=$idr [$wcan coords $idr]  strokewidth=[$wcan itemcget $idr -strokewidth]"
set coordsidr [$wcan coords $idr]
    my config [array get Options]
    if {$tbut == "check"} {
	if {[info exists Options(-variable)] && [info exists $Options(-variable)]} {
	    set $Options(-variable) [set $Options(-variable)]
if {0} {	}

		if {[info exists Options(-variable)]} {
			set val [set $Options(-variable)]
			if {$val != $Options(-vlast)} {
				$wcan itemconfigure $idr -fill $Options(-fillok)
				$wcan itemconfigure $idm -stroke white
				$wcan itemconfigure $idr -stroke {}
				set Options(-vlast) 1
			}
		}
}
    }
    if {$fr == 1} {
	lassign [$wcan coords $idbg] x0 y0 x1 y1
	$wcan coords $idbg $x0 $y0 [my config -width] [my config -height]
	$wcan lower $idbg $idr
    
	if {$tbut == "frame"} {
	    bind $wcan <Configure> [list [self] onConfigure %w %h]
	} else {
	    bind $wcan <Configure> [list [self] resize %w %h 0]
	}
    }
    $wcan coords $idr "$coordsidr"
#puts "COORDS 1: SELF=[self]: idr=$idr= [$wcan coords $idr] strokewidth=[$wcan itemcget $idr -strokewidth]"
  }

  method canvas {} {
    return $wcan
  }

  method type {} {
    return $tbut
  }

  method mcoords {} {
#Добавляем 0.5 для сохранения позиции???
    set crds {}
#puts "cbutton: idr=$idr wcan=$wcan coords=[$wcan coords $idr]"
    foreach {x0 y0 x1 y1} [$wcan coords $idr] {
	lappend crds "[expr {int(($x0 + 0.5) / $onemm2px)}]m"
	lappend crds "[expr {int(($y0 + 0.5) / $onemm2px)}]m"
    }
    set Options(-width) "[expr {($x1 - $x0) / $onemm2px}]m"
    set Options(-height) "[expr {($y1 - $y0) / $onemm2px}]m"
#puts $crds
    return $crds
  }
  
  method state {stat} {
#stat - normal|disabled|hidden
    if {![info exists idr] || ![info exists idor]} {
	return
    }
    switch $stat {
	normal -
	disabled -
	hidden {
	    $wcan itemconfigure $btag -state $stat
	}
	default {
	    error "Bad state=$stat: must be normal, disabled, hidden"
	}
    }
  }

  
  method move {dx dy} {
	if {$fr == 1} {
	    return $btag
	}
#puts "cbutton move canvasb=$btag"
	$wcan move $btag  $dx $dy
	return $btag
  }
  method options {} {
    if {[info exists Options(-rx)]} {
	    set Options(-rx) [$wcan itemcget $idr -rx]
    }
    if {[info exists Options(-ry)]} {
	    set Options(-ry) [$wcan itemcget $idr -ry]
    }
    if {$tbut != "check" && $tbut != "radio"} {
	set Options(-strokewidth) [$wcan itemcget $idr -strokewidth]
    }
    set Options(-fontfamily) [$wcan itemcget $idt -fontfamily]
    set Options(-fontsize) "[string range [expr {[$wcan itemcget $idt -fontsize] / $onemm2px } ] 0 4]m"

    return [array get Options]
  }

  method enter {x y} {
    if {$tbut == "frame"} { return}
    variable Options
    if {$tbut == "check" || $tbut == "radio"} {
	set fok [$wcan itemcget $idr -fill] 
	if {$fok == $Options(-fillok)} {
	    return
	}
    } elseif {[info exist Options(-menu)] && $Options(-menu) != ""} {
	if {$Options(-displaymenu) != "enter" } {
	    return
	}
	if  {[my config -state] != "disabled"} {
	    if {[expr {[clock clicks -milliseconds] - $tclicks}] < 750} {
		return
	    }
	    set tclicks [clock clicks -milliseconds]
	    my release 0 0 "enter"
	}

    } 
    if {$Options(-fillenter) == "##"} {
	return
    }
    set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
    my changestrwidth [expr {$strwidth + $strwidth / 2.0}]

    catch {$wcan itemconfigure $idr -fill $Options(-fillenter) -stroke $Options(-strokeenter)}
  }
  
  method leave {} {
    variable Options
	if {$tbut == "frame"} { return}
	if {$tbut == "check" || $tbut == "radio"} {
	    set fok [$wcan itemcget $idr -fill] 
	    if {$fok == $Options(-fillok)} {
		return
	    }
	    if {$tbut == "radio"} {
		$wcan itemconfigure $idm -fill $Options(-fillnormal)
	    }
	}
    if {!$Options(press)} {
	set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
	$wcan itemconfigure $idr -stroke $Options(-strokenormal)  -fill $Options(-fillnormal)
	my changestrwidth $strwidth

    }
#    set Options(press) 0
  }
  method press {} {
    variable Options
    if {$tbut == "frame"} { return}
    set Options(press) 1
    if {$tbut != "check" && $tbut != "radio" && $Options(-fillpress) != "##"} {
	$wcan itemconfigure $idr -fill $Options(-fillpress) -stroke $Options(-strokepress)
    }
  }
  

  method release {x y {trc 0}} {
    variable Options
#puts "RELEASE cbutton wcan=$wcan x=$x y=$y"
    if {$tbut == "frame"} { return}
    set tfr 1
    if {$fr || !$fr} {
	set x1 [winfo rootx $wcan]
	set x2 [expr {$x1 + [winfo width $wcan]}] 
	set y1 [winfo rooty $wcan]
	set y2 [expr {$y1 + [winfo height $wcan]}] 
	if {$x < $x1 || $x > $x2 || $y < $y1 || $y > $y2} {
	    if {$tbut == "check" || $tbut == "radio"} { 
		set tfr 0
		set Options(press) 0
		return
	    }
	    if {$Options(-relcom) == 0} {
		set tfr 0
		set Options(press) 0
	    }
	}
    }
    if {[info exist Options(-menu)] && $Options(-menu) != ""} {
	if {$Options(-displaymenu) != "release"} {
	    if {$trc != "enter"} {
		return
	    }
	}
	if {[[my config -menu] canvastype] == "unique"} {
	    set objm [my config -menu]
	    set teks [$objm config -state]
	    if {$teks == "normal"} {
		$objm menuhide
	    } else {
		foreach {xm ym } [my showmenu] {break}
		if {$xm == -1 && $ym == -1} {
		    catch {$wcan itemconfigure $idr -fill $Options(-fillenter) -stroke $Options(-strokeenter)}
		    return
		}
		raise $wcan 
	    }
#puts "RELEASE unique: SELF=[self] wcan=$wcan canvastype=[[my config -menu] canvastype] place=[[my config -menu] config -place] trc=$trc"
	} else {
		set objm [my config -menu]
		set teks [$objm config -state]
		if {$teks == "normal"} {
		    foreach {xm ym } [my showmenu] {break}
		    $objm config -state hidden
		} elseif {$teks == "hidden"} {
		    $objm config -state normal
		    update
		    foreach {xm ym } [my showmenu] {break}
		    set tag0 [[lindex [$objm menulist] 0] tag]
		    lassign  [[$objm canvas] bbox $tag0] xf1 yf1  xf2 yf2
		    lassign [[my canvas] bbox [my tag]] wx0 hy0 wx1 hy1
		    if {$xm != $xf1 || $ym != $yf1} {
			$objm move [expr {$xm - $xf1}] [expr {$ym - $yf1}]
		    }
		}
	}
#	puts "Method release -> sgowmenu: Кнопка=[self] xm=$xm ym=$ym Options(-menu)=$Options(-menu)"
    }
    
    if {!($Options(press) && $tfr)} {
	$wcan itemconfigure $idr -fill $Options(-fillnormal)  -stroke $Options(-strokenormal)
	return
    }
	set Options(press) 0
	if {$tbut == "check" || $tbut == "radio"} {
	    if {[info exists Options(-variable)]} {
		set value $Options(-variable)
		set ind1 [string first "(" $value]
		set ind2 [string last ")" $value]
		if {$ind1 == -1 || $ind2 == -1 || $ind1 > $ind2} {
		    global $value
		} else {
		    global [string range $value 0 $ind1-1]
		}
	    }
	    set fok [$wcan itemcget $idr -fill] 
	    if {$fok == $Options(-fillok)} {
		if {$tbut == "check"} {
		    if {$trc == 0} {
			set $Options(-variable) 0
			return
		    }
		    $wcan itemconfigure $idr -fill $Options(-fillenter)
		    $wcan itemconfigure $idm -stroke {}
		    my changestrwidth 

		    set Options(-vlast) 0
		}
	    } else {
		if {$tbut == "check" && $trc == 0 } {
		    set $Options(-variable) 1
		    return
		}
		$wcan itemconfigure $idr -fill $Options(-fillok)
		$wcan itemconfigure $idm -stroke white 
		$wcan itemconfigure $idr  -stroke {}
		my changestrwidth 0

		if {$tbut == "radio"} {
		    $wcan itemconfigure $idm -fill white
#Сбрасываем другие radio кнопки
		    set lrb {}
		    foreach b [info class instances cbutton] {
			if {[self] == $b} {continue}
			if {[$b type] != "radio" } {continue}
			if {[$b config -variable] != "$Options(-variable)"} {continue}
			$b config -fill $Options(-fillnormal)
			$b leave
		    }
		    set $Options(-variable) $Options(-value)
		} else {
		    set Options(-vlast) 1
		}
	    }
	}
	if {$tbut != "check" && $tbut != "radio" } {
	    catch {$wcan itemconfigure $idr -fill $Options(-fillenter) -stroke $Options(-strokeenter)}
	}
	if {$Options(-command) != ""} {
#puts "CBUTTON x=$x y=$y"
	    after 0 [list ::svgwidget::runcmd $x $y [my config -command]]
	}
  }
  
  method invoke {} {
    if {$tbut == "frame"} { return}
    set xi [expr {[winfo rootx $wcan] + 2}]
    set yi [expr {[winfo rooty $wcan] + 2}]
    my enter $xi $yi
    my press
    my release $xi $yi 
    my leave
  }
  method resize {wx hy {from 1}} {
#from = 1 resize делает пользователь
#from = 0 resize вызывается событием Configure
#puts "SELF=[self] TBUT=$tbut wx=$wx hy=$hy W=[winfo width $wcan] H=[winfo height $wcan]"
    if {$tbut == "frame"} {
	if {$fr == 1} {
	    set wx1 [winfo width $wcan]
	    set hy1 [winfo height $wcan]
	} else {
	    set wx1 [::svgwidget::fpix $wcan $Options(-width)]
	    set hy1 [::svgwidget::fpix $wcan $Options(-height)]
	}
#puts "cframe resize: fr=$fr wx=$wx hy=$hy wx1=$wx1 hy1=$hy1  idr=$idr"

	foreach {x0 y0 x1 y1} [$wcan coords $idr] {break}
#puts "x0=$x0 y0=$y0 x1=$x1 y1=$y1"
	set swidth [$wcan itemcget $idr -strokewidth]
	if {$fr == 1} {
	    if {$hy1 <= [expr {$swidth * 2.0}] || $wx1 <= [expr {$swidth * 2.0}]} {
		return
	    }
	    set x1 [expr {$wx - $swidth}]
	    set y1 [expr {$hy - $swidth}]
	} else {
	    set x1 [expr {$x0 + $wx - $swidth * 0}]
	    set y1 [expr {$y0 + $hy - $swidth * 0}]
	}
	$wcan coords $idr $x0 $y0 $x1 $y1
    }

    if {$fr == 0} {
	return
    }
    set wx [winfo width $wcan]
    set hy [winfo height $wcan]

set swidth [::svgwidget::fpix $wcan [my config -strokewidth]]
if {$hy <= [expr {$swidth * 2.0}] || $wx <= [expr {$swidth * 2.0}]} {
	    return
}

    if {![info exist Canv(W)]} {
	set Canv(W) [winfo pixels $wcan [my config -width]]
	set Canv(H) [winfo pixels $wcan [my config -height]]
	set Canv(X) [winfo rootx $wcan]
	set Canv(Y) [winfo rooty $wcan]
	set Canv(X1) [expr {$Canv(X) + $Canv(W)}]
	set Canv(Y1) [expr {$Canv(Y) + $Canv(H)}]
	set Canv(xscale) 1
    }
    if {$Options(-text) != ""} {
      if {[catch {$wcan itemcget $idt -fontsize} result] == 0} {
	    set u $idt
            set FontS($u,fontsize) $result
      }
    }
#Ловим перемещение
    if {$Canv(X) != [winfo rootx $wcan] && $Canv(Y) != [winfo rooty $wcan] && $Canv(X1) != [expr {[winfo rootx $wcan] + [winfo width $wcan]}] && $Canv(Y1) != [expr {[winfo rooty $wcan] + [winfo height $wcan]}]} {
	if {$Canv(H) == $hy && $Canv(W) == $wx} {
	    set Canv(X) [winfo rootx $wcan]
	    set Canv(Y) [winfo rooty $wcan]
	    set Canv(W) [winfo width $wcan]
	    set Canv(H) [winfo height $wcan]
	    set Canv(X1) [expr {$Canv(X) + $Canv(W)}]
	    set Canv(Y1) [expr {$Canv(Y) + $Canv(H)}]
	    return
	}
    }
    if {$fr } {
	set bbox [$wcan bbox "canvasbfr"]
    } else {
	set bbox [$wcan bbox "canvasb"]
    }

    set BBox(x1) [lindex $bbox 0]
    set BBox(y1) [lindex $bbox 1]
    set BBox(x2) [lindex $bbox 2]
    set BBox(y2) [lindex $bbox 3]
#Scale через canvasb
    set dw [expr {$wx - $Canv(W)}]
    set dh [expr {$hy - $Canv(H)}]
    set xScale [expr {($BBox(x2) - $BBox(x1) + $dw) * 1.0 / ($BBox(x2) - $BBox(x1))}]
    set yScale [expr {($BBox(y2) - $BBox(y1) + $dh) * 1.0 / ($BBox(y2) - $BBox(y1))}]

    set Canv(H) $hy
    set Canv(W) $wx
    set Canv(X) [winfo rootx $wcan]
    set Canv(Y) [winfo rooty $wcan]
    set Canv(X1) [expr {$Canv(X) + $Canv(W)}]
    set Canv(Y1) [expr {$Canv(Y) + $Canv(H)}]

    set Canv(xscale) $xScale

##########################
    set wx [::svgwidget::fpix $wcan $wx]
    set hy [::svgwidget::fpix $wcan $hy]
    if {$wx < $onemm2px || $hy < $onemm2px} {
	return
    }
    set wold 1
    if {$tbut == "radio" || $tbut == "circle" || $tbut == "check" || $tbut == "square" } {
	set yold [expr {[::svgwidget::fpix $wcan $hy] / [::svgwidget::fpix $wcan [my config -height]]}]
	set wold [expr {([::svgwidget::fpix $wcan $wx] - [::svgwidget::fpix $wcan $hy]) / [::svgwidget::fpix $wcan [my config -width]]}]
	if {$hy < $wx} {
	    set wx $hy
	}
    } else {
	set wold [expr {[::svgwidget::fpix $wcan $wx] / [::svgwidget::fpix $wcan [my config -width]]}]
	set yold [expr {[::svgwidget::fpix $wcan $hy] / [::svgwidget::fpix $wcan [my config -height]]}]
    }
    set strwidth [::svgwidget::fpix $wcan [my config -strokewidth]]
    my config -width $wx  -height $hy

    if {$tbut == "frame"} {
	return
    }
    if {$tbut == "round"} {
	if {$wx > $hy} {
	    set rx [expr {$hy / 2.0}]
	} else {
	    set rx [expr {$wx / 2.0}]
	}
	my config -rx $rx
    }
    lassign [my config -ipad] x1 xh y1 y2
    if {$tbut == "square" } {
	set wold $yold
	set ipad [expr {[::svgwidget::fpix $wcan $x1] * $wold}]
    } else {
	set ipad [expr {[::svgwidget::fpix $wcan $x1]}]
    }

    set ipad [expr {[::svgwidget::fpix $wcan $x1] * $wold}]
    append ipad " [expr {[::svgwidget::fpix $wcan $xh] * $wold }]"
    append ipad " [expr {[::svgwidget::fpix $wcan $y1] * $yold}]"
    append ipad " [expr {[::svgwidget::fpix $wcan $y2] * $yold}]"
#puts "cbutton resize: fr=$fr wold=$wold yold=$yold ipad=$ipad"

    my config -ipad "[set ipad]"
    if {$from && $fr} {
	foreach {x1 y1 x2 y2} [$wcan bbox 0] {break}
	set cw [expr {$x2 + $x1}]
	set ch [expr {$y2 + $y1}]
	my config -width $cw -height $ch 
	$wcan configure -width $cw -height $ch
    }
#Пока отложим масштабирование шрифта
if {0} {
    if {$fr} {
#Масштабирования шрифта
	if {$Options(-text) != ""} {
    	    if {[catch {$wcan itemcget $idt -fontsize} result]==0} {
		set u $idt
    		set fsize [expr {$result * $Canv(xscale)}]
    		if {$fsize != $result} {
        	    $wcan itemconfigure $idt -fontsize $fsize
    		}
    	    }
	    catch {unset FontS}
	}
    }
}
    if {[info exists idbg] && $fr == 1} {
	lassign [$wcan coords $idbg] x1 y1 x2 y2
	$wcan coords $idbg $x1 $y1 [winfo width $wcan] [winfo height $wcan]
    } 


  }

  method config args {
    if {$tkpath == "::tkp::canvas"} {
	set svgtype [list circle ellipse group path pline polyline ppolygon prect ptext]
    } else {
	set svgtype [list circle ellipse group path line polyline polygon rect text]    
    }

#pimage - это делается отдельно
    if {[llength $args] == 1} {
	set args [lindex "$args" 0]
    }
    if {[llength $args] == 0} {
	return [array get Options]
    }

    if {[llength $args] % 2 != 0} {
#Чтение значения аттрибута
	if {[llength $args] == 1} {
#puts "config $args : $Options($args)"
	    if {$args == "-bg"} {
		return $Options(-background)
	    } else {
		return $Options($args)
	    }
	}
#puts "Error args length: $args"
      error "use is: <object> config ?-option value?...\nargs=$args" 
    }
    foreach {option value} "$args" {
        switch $option \
        {
	    -background -
	    -bg {
		if {$fr} {
		    set  Options(-background) $value
    		    if {[info exists idr]} {
			set oldfill ""
			catch {set oldfill [$wcan itemcget $idbg -fill]}
			$wcan itemconfigure $idbg -fill $value
			::svgwidget::delGradBg $wcan $oldfill
		    }
		}
	    }
	    -bgopacity {
		if {$fr} {
		    set  Options(-bgopacity) $value
    		    if {[info exists idr]} {
			$wcan itemconfigure $idbg -fillopacity $value
		    }
		}
	    }
	    -frommenu -
    	    -menu {
		if { $tbut != "check" &&  $tbut != "radio"} {
		    set  Options($option) $value
		    if {$value != ""} {
			$value config -bmenu [self]
		    }
		}
    	    }
    	    -displaymenu {
    		if {[lsearch [list "release" "enter" ] $value] == -1} {
    		    error "Error for displaymenu ($value): -displaymenu \[ release | enter \]"
		    continue
    		}
		set  Options($option) $value
    	    }
    	    -relcom {
    		if {$value == 0 || $value == 1} {
		    set  Options($option) $value
		}
    	    }
    	    -compound {
    		if {[lsearch [list "top" "bottom" "left" "right" "none"] $value] == -1} {
    		    error "Error for side ($value): -compound \[ top | bottom | left | right | none \]"
		    continue
    		}
		set  Options($option) $value
		
    		if {[info exists idr]} {
		    if { $tbut == "rect" && $Options(-isvg) == "" &&  $Options(-image) == "" && $Options(-text) != ""} {
    			my config -text $Options(-text)
    		    }
		    if {$Options(-isvg) != ""} {
    			my config -image "$wcan $Options(-isvg)"
		    } elseif {[info exists idi]} {
    			my config -image $Options(-image)
		    }
    		}
    	    }
	    -rotate {
		set  Options($option) $value
		if {[info exists idt] && $Options(-text) != ""} {
		    ::svgwidget::idrotate2angle $wcan $idt $value
		}
	    }
	    -x -
	    -y {
    		if {[info exists idr] || $fr} {
    		    continue
    		}
		set  Options($option) $value
	    }
	    -type {
    		if {[info exists idr]} {
    		    continue
    		}
		set  Options($option) $value
	    }
	    -ipad {
    		if {![info exists idr]} {
		    set  Options($option) $value
		    continue
    		}

		set lpad [llength $value]
# 1 - Отступ везде одинаков - сверху, снизу, слева, справа; ширина == высоте кнопки
# 2 - Отступ по x слева и справа первый параметр, отступ - сверху и снизу второй параметр; ширина == высоте
# 3 - Отступ по x слева и справа первый параметр и ширина картинки - второй параметр, отступ - сверху и снизу третий параметр
# 4 - Отступ по x слева и справа первый и ширина картинки - второй параметр, отступ - сверху и снизу третий и четвертый параметры
# Чтобы не было проблем задавайте все четыре числа
		switch $lpad {
		    1 {
if {1} {
    			if {$tbut != "square"} {
			    set Options(-ipad) [list 1m $value 1m $value]
			} else {
			    set Options(-ipad) [list $value $value $value $value]
			}
}
#			    set Options(-ipad) [list $value $value $value $value]
		    }
		    2 {
			foreach {l1 l2} $value {break}
if {1} {
    			if {$tbut != "square"} {
			    set Options(-ipad) [list 1m $l1 1m $l2]
			} else {
			    set Options(-ipad) [list $l1 $l1 $l2 $l2]
			}
}
#			    set Options(-ipad) [list $l1 $l1 $l2 $l2]
		    }
		    3 {
			foreach {l1 l2 l3} $value {break}
    			if {$tbut != "square"} {
			    set Options(-ipad) [list $l1 $l2 $l1 $l3]
			} else {
			    set Options(-ipad) [list $l1 $l2 $l3 $l3]
			}
		    }
		    4 {
			set Options(-ipad) $value
		    }
		    default {
    			puts "Bad value option -ipad: $option=$value"
    			continue
		    }
		}
		if {$Options(-isvg) != ""} {
    		    my config -image "$wcan $Options(-isvg)"
		} elseif {[info exists idi]} {
    		    my config -image $Options(-image)
		}
	    }
	    -image {
    		if {$tbut != "rect" && $tbut != "square"} {
#    		    puts "-image not rect"
    		    continue
    		}
		if {![info exists idr] } {
    		    set Options($option) "$value"
    		    continue
		}
		if {[llength $value] == 2} {
    		    my config -isvg "$value"
    		    return
		}
    		if {[info exists Options(-isvg)] && $Options(-isvg) != ""} {
			$wcan delete $Options(-isvg)
			set Options(-isvg) ""
		}
		    foreach {pxl pxr pyl pyr} $Options(-ipad) {break}
		    set pxl [::svgwidget::fpix $wcan $pxl]
		    set pxr [::svgwidget::fpix $wcan $pxr]
		    set pwidth $pxr
		    set pyl [::svgwidget::fpix $wcan $pyl]
		    set pyr [::svgwidget::fpix $wcan $pyr]
		    set pheight $pyr

    		if {$value == ""} {
    		    set Options($option) "$value"
		    if {[info exists idi]} {
			foreach {xi1 yi1 xi2 yi2} [$wcan bbox $idi] {break}
    			$wcan delete $idi
    			unset idi    
			if {$tbut != "square" && $tbut != "circle"} {
			    foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
			    set x [expr { ($x1 + $x2) / 2.0}]
			    set y [expr { ($y1 + $y2) / 2.0}]
			    $wcan coords $idt "$x $y "
			    $wcan itemconfigure  $idt -textanchor c
			}
		    }
    		    continue
    		}
		if {![info exists idr] } {
    		    set Options($option) "$value"
    		    continue
		}
		set itype [catch {image type $value}]
		if {$itype == 0} {
    		    set Options($option) $value
    		    if {[info exists Options(-isvg)]} {
			$wcan delete $Options(-isvg)
			set Options(-isvg) ""
    		    }
#		    foreach {xt1 yt1 xt2 yt2} [$wcan bbox $idt] {break}
		    
    		    if {[info exists idr] && ![info exists idi]} {
#Учесть координаты для compound - left и т.д.
    			foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
    			set x2 [expr {$x1 + $x2}]
    			set y2 [expr {$y1 + $y2}]

#Создаём image!!!
			if {$tbut != "square"} {
			    set idi [$wcan create [set pimage] [expr {$x1 + $pxl}] [expr {$y1 + $pyl}] -image $Options(-image) -tintcolor $Options(-tintcolor) -tintamount 0.0  \
				-width $pwidth -height $pheight -anchor nw]
			} else {
			    set idi [$wcan create [set pimage] [expr {$x1 + $pxl}] [expr {$y1 + $pyl}] -image $Options(-image) -tintcolor $Options(-tintcolor) -tintamount 0.0  \
				-width [expr {($x2 - $x1) - ($pxl + $pxr)}] -height [expr {($y2 - $y1) - ($pyl + $pyr)}] -anchor nw]
			}

			$wcan itemconfigure $idi -tags [list pimage obj $canvasb $btag [linsert $btag end pimage] utag$idt]

    		    }
		    if {[info exists idi]} {
    			foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
    			set x2 [expr {$x1 + $x2}]
    			set y2 [expr {$y1 + $y2}]
#Посчитать с учётом -ipad
			set w [image width $value]
			set h [image height $value]
			if {$tbut != "square"} {
			    $wcan itemconfigure $idi $option $value -width $pwidth -height $pheight  -srcregion [list 0 0 $w $h] -state normal
			} else {
			    $wcan itemconfigure $idi $option $value -width [expr {($x2 - $x1) - ($pxl + $pxr)}]  -height [expr {($y2 - $y1) - ($pyl + $pyr)}]  -srcregion [list 0 0 $w $h] -state normal
			}
			foreach {cxi cyi} [$wcan coords $idi] {break}
			$wcan coords $idi [expr {$x1 + $pxl}] [expr {$y1 + $pyl}]
			if {$tbut != "square"} {
			    foreach {xi1 yi1 xi2 yi2} [$wcan bbox $idi] {break}
			} else {
    			    foreach {xi1 yi1 xi2 yi2} [$wcan bbox $idr] {break}
    			    set xi2 [expr {$xi1 + $xi2}]
    			    set yi2 [expr {$yi1 + $yi2}]
			}
			if {$tbut != "square" && $tbut != "circle"} {
			    set x [expr {$xi2 + $pxl}]
			    set y [expr { ($y1 + $y2) / 2.0}]
			    set tanchor  "w"
			    switch $Options(-compound)  {
				left {
				    set x [expr {$xi2 + $pxl}]
#				    set y [expr { ($y1 + $y2) / 2.0}]
				    set y [expr { $y2 / 2.0}]
				    set tanchor  "w"
				}
				right {
#				    set y [expr { ($y1 + $y2) / 2.0}]
				    set y [expr { $y2 / 2.0}]
				    set tanchor  "w"
#				    puts "right"
				
				}
				top {
#				    set x [expr {$xi2 + $pxl}]
				    set x [expr { ($x1 + $x2) / 2.0}]
				    set y [expr { $yi2 + $pyl * 0 }]
				    set tanchor  "n"
				}
				bottom {
				    set x [expr { ($x1 + $x2) / 2.0}]
				    set y [expr { 0 + $pyl * 1.0 }]
				    set tanchor  "n"
#				    puts "bottom"
				}
				none {
				    foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
				    set x [expr { ($x1 + $x2) / 2.0}]
				    set y [expr { ($y1 + $y2) / 2.0}]
				    $wcan coords $idt "$x $y "
				    $wcan itemconfigure  $idt -textanchor c
				    $wcan raise $idt $idr
    				    $wcan raise $idor
				}
			    }
#puts "Options(-compound)=$Options(-compound) X=$x Y=$y tanchor=$tanchor"
			    if {[info exist idt] && $Options(-text) != "" && $Options(-compound) != "none" } {
				::svgwidget::id2angleZero $wcan $idt
				$wcan itemconfigure  $idt -textanchor $tanchor
				$wcan coords $idt "$x $y "
				if {$Options(-rotate) != 0} {
				    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
				    foreach {xt1 yt1 xt2 yt2} [$wcan bbox $idt] {break}
				    ::svgwidget::id2angleZero $wcan $idt
				    set dx 0
				    set dy [expr {$yi2 + $pyl - $yt1}]
				    $wcan move $idt $dx $dy
				    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
				}
				foreach {ix iy} [$wcan coords $idi] {break}
				foreach {tx1 ty1 tx2 ty2} "0 0 0 0" {break}
				foreach {tx1 ty1 tx2 ty2} [$wcan bbox $idt] {break}
				if {$Options(-compound) == "bottom"} {
				    set iy [expr {$ty2 + $pyl}]
				    $wcan coords $idi $ix $iy
				} elseif {$Options(-compound) == "right"} {
				    foreach {bix1 biy1 bix2 biy2} [$wcan bbox $idi] {break}
				    foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
				    set ix [expr {$x2 - ($bix2 - $bix1 + $pxl * 2)}]
				    $wcan coords $idi $ix $iy
				}

    				$wcan raise $idt $idr

			    }
			}
    			$wcan raise $idor
		    }
		    continue 
		} else {
    			puts "Bad value option -image: $option=$value"
    			continue
		}
	    }
    	    -isvg {
    		if {$tbut != "rect" && $tbut != "square"} {
#    		    puts "-isvg not rect"
    		    continue
    		}
    		if {$value == ""} {
    		    if {[info exists Options(-isvg)]} {
			if {$Options(-isvg) != ""} {
    			    $wcan delete $Options(-isvg)
    			    set Options(-isvg) ""
#    			    unset Options(-isvg)
			}
    		    }
    		    continue
    		}
####################
#Проверяем, что это картинка SVG
		if {[llength $value] == 3} {
		    set value [lrange $value 1 2]
		}
		if {[llength $value] != 2} {
    		    error "for svg image ($value): -isvg \"<canvas> <tagORidItem>\""
		}
		if {![info exists idr] } {
    		    set Options($option) "$value"
    		    continue
		}
		foreach {canv item} $value {break}
#puts "ISVG: canv=$canv item=$item"
		if {$canv == "$wcan" && $item == $Options(-isvg)} {
		    set value $item
    		    set isvg $Options(-isvg)
		    set isvgold ""
#    $wcan scale $isvg 0 0 1 1
		} else {
    		    foreach {rx1 ry1 rx2 ry2} [$wcan coords $idr] {break}
#		    set value [my copyItem $canv $item 0 0]
		    set value [my copyItem $canv $item $rx1 $ry1]

#puts "ISVG: canv=$canv item=$item value=$value"
    		    set itype [$wcan type $value]
    		    if {$itype == ""} {
			error "cbutton: Bad svg image=$itype, value=$value"
    		    }
    		    if {[lsearch $svgtype $itype] == -1} {
			error "cbutton: Bad1 svg image=$itype, value=$value"
    		    }
    		    set isvgold ""
    		    if {[info exists Options(-isvg)]} {
    			set isvgold $Options(-isvg)
    			$wcan itemconfigure $isvgold -state normal
    		    }
		    set  Options(-isvg) $value
		    if {![info exists idr]} {
			continue
		    }
#puts "cbutton: -isvg ok"
    		    set isvg $Options(-isvg)
#		    $wcan itemconfigure $isvg -tags [list isvg obj $canvasb $btag [linsert $btag end isvg] utag$idt]
		    $wcan itemconfigure $isvg -tags [list isvg obj $canvasb [set btag]Group [linsert $btag end isvg] utag$idt]
		}
if {[$wcan bbox $isvg] != ""} {
    		foreach {sx1 sy1 sx2 sy2} [$wcan bbox $isvg] {break}
    		if {$tbut == "rect" } {
    		    foreach {rx1 ry1 rx2 ry2} [$wcan bbox $idr] {break}
    		    set rx2 [expr {$rx1 + $rx2}]
    		    set ry2 [expr {$ry1 + $ry2}]
    		} else {
    		    foreach {rx1 ry1 rx2 ry2} [$wcan bbox "$btag rect"] {break}
if {$fr == 1} {
    		    set rx2 [expr {$rx1 + $rx2}]
    		    set ry2 [expr {$ry1 + $ry2}]    		    
}
    		}
    		
		foreach {pxl pxr pyl pyr} [my config -ipad] {break}
		set pxl [::svgwidget::fpix $wcan $pxl]
		set pxr [::svgwidget::fpix $wcan $pxr]
		set pwidth $pxr
		set pyl [::svgwidget::fpix $wcan $pyl]
    		set pyr [::svgwidget::fpix $wcan $pyr]
		set pheight $pyr
if {[$wcan bbox $isvg] != ""} {
    		if {$tbut == "rect" } {
    		    set scalex [expr {$pwidth  / ($sx2 - $sx1 )}]
    		    set scaley [expr {$pheight / ($sy2 - $sy1 )}]
		} else {
    			set scalex [expr {($rx2 - $rx1 - ($pxr + $pxl)) / ($sx2 - $sx1 )}]
    			set scaley [expr {($ry2 - $ry1 - ($pyr + $pyl)) / ($sy2 - $sy1 )}]
		}
}
#puts "scalex=$scalex scaley=$scaley"
#Изменение размеров - ширины и высоты
		if {[$wcan itemcget $isvg -matrix] == ""} {
		    if {$tkpath == "::tkp::canvas"} {
			$wcan itemconfigure $isvg -matrix "{1 0} {0 1} {0 0}"
		    } else {
			$wcan itemconfigure $isvg -matrix "1 0 0 1 0 0"
		    }
		}
		lassign [$wcan itemcget $isvg -matrix]  w1 w0 h0 h1 x y
		set typec 0
		if {$h1 == ""} {
		    lassign "$h0" x y 
		    lassign "$w0" h0 h1 
		    lassign "$w1" w1 w0 
    		    set typec 1
		} 
		set w1 [expr {$w1 * $scalex}]
		set h1 [expr {$h1 * $scaley}]
		if {$typec == 1} {
		    $wcan itemconfigure $isvg -matrix [list "$w1 $w0" "$h0 $h1" "$x $y"]
		} else {
		    $wcan itemconfigure $isvg -matrix "$w1 $w0 $h0 $h1 $x $y"		
		}
if {[$wcan bbox $isvg] != ""} {
    		foreach {snx1 sny1 snx2 sny2} [$wcan bbox $isvg] {break}

#Перемещение по x и y
		if {[$wcan itemcget $isvg -matrix] == ""} {
		    if {$tkpath == "::tkp::canvas"} {
			$wcan itemconfigure $isvg -matrix "{1 0} {0 1} {0 0}"
		    } else {
			$wcan itemconfigure $isvg -matrix "1 0 0 1 0 0"
		    }
		}
		lassign [$wcan itemcget $isvg -matrix]  w1 w0 h0 h1 x y
		set typec 0
		if {$h1 == ""} {
		    lassign "$h0" x y 
		    lassign "$w0" h0 h1 
		    lassign "$w1" w1 w0 
    		    set typec 1
		} 
		set x [expr {$x + $rx1 - $snx1 + $pxl }]
		set y [expr {$y + $ry1 - $sny1 + $pyl}]
		if {$typec == 1} {
		    $wcan itemconfigure $isvg -matrix [list "$w1 $w0" "$h0 $h1" "$x $y"]
		} else {
		    $wcan itemconfigure $isvg -matrix "$w1 $w0 $h0 $h1 $x $y"		
		}

}
}
    		if {$isvgold != "" } {
    		    $wcan delete $isvgold
    		}
    		$wcan raise $isvg $idr
    		$wcan raise $idor
    		if {$tbut == "rect" } {
		    foreach {ix1 iy1 ix2 iy2} [$wcan bbox $Options(-isvg)] {break}
    		} else {
    		    foreach {ix1 iy1 ix2 iy2} [$wcan bbox "$btag rect"] {break}
    		}
		if {$tbut == "square" || $tbut == "rect"} {
		    $wcan delete "$btag pimage"
		    if { [info exists idi] } {
			unset idi
		    }
		}
			if {$tbut != "square" && $tbut != "circle"} {

			    set x [expr {$ix2 + $pxl}]
			    set y [expr { ($ry1 + $ry2) / 2.0}]
			    set tanchor  "w"
			    switch $Options(-compound)  {
				left {
				    foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
				    lassign [$wcan itemcget $isvg -matrix]  w1 w0 h0 h1 dxi dyi
				    set typec 0
				    if {$h1 == ""} {
					lassign "$h0" dxi dyi
					lassign "$w0" h0 h1 
					lassign "$w1" w1 w0 
    					set typec 1
				    } 
				    set dxi [expr {$x1 + $pxl + 2}]

				    if {$typec == 1} {
					$wcan itemconfigure $isvg -matrix [list "$w1 $w0" "$h0 $h1" "$dxi $dyi"]
				    } else {
					$wcan itemconfigure $isvg -matrix "$w1 $w0 $h0 $h1 $dxi $dyi"		
				    }

				    set x [expr {$ix2 + $pxl}]
				    set y [expr { ($y1 + $y2) / 2.0}]

				    set tanchor  "w"
				    set dy 0
				    set dx 0
				}
				right {
				    lassign [$wcan itemcget $isvg -matrix]  w1 w0 h0 h1 dxi dyi
				    set typec 0
				    if {$h1 == ""} {
					lassign "$h0" dxi dyi
					lassign "$w0" h0 h1 
					lassign "$w1" w1 w0 
    					set typec 1
				    } 

				    foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
				    set dxi [expr {$x2 - $x1 - ($pxl + $pxr)}]
				    if {$typec == 1} {
					$wcan itemconfigure $isvg -matrix [list "$w1 $w0" "$h0 $h1" "$dxi $dyi"]
				    } else {
					$wcan itemconfigure $isvg -matrix "$w1 $w0 $h0 $h1 $dxi $dyi"		
				    }

				    foreach {ix1 iy1 ix2 iy2} [$wcan bbox $Options(-isvg)] {break}
				    set x [expr {$ix1 - $pxl}]
				    set y [expr { ($y1 + $y2) / 2.0}]
				    set tanchor  "e"
				    set dy 0
				    set dx 0
				}
				top {
				    set x [expr { ($rx1 + $rx2) / 2.0}]
				    set y [expr { $iy2 + $pyl * 0  }]
				    set tanchor  "n"
				    set dx 0 
				}
				bottom {
				    set x [expr { ($rx1 + $rx2) / 2.0}]
				    set y [expr { 0 + $pyl * 1.0 }]
				    set tanchor  "n"
				}
				none {
				    foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
				    set x [expr { ($x1 + $x2) / 2.0}]
				    set y [expr { ($y1 + $y2) / 2.0}]
				    $wcan coords $idt "$x $y "
				    $wcan itemconfigure  $idt -textanchor c
				    $wcan raise $idt
				    $wcan raise $idor
#    				    $wcan raise $idt $idr
				}
			    }
#puts "Options(-compound)=$Options(-compound) X=$x Y=$y tanchor=$tanchor"
			    if {[info exist idt] && $Options(-text) != "" && $Options(-compound) != "none"} {
				::svgwidget::id2angleZero $wcan $idt
				$wcan itemconfigure  $idt -textanchor $tanchor
				$wcan coords $idt "$x $y "
				if {$Options(-rotate) != 0} {
				    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
				    foreach {xt1 yt1 xt2 yt2} "0 0 0 0" {break}
				    foreach {xt1 yt1 xt2 yt2} [$wcan bbox $idt] {break}
				    ::svgwidget::id2angleZero $wcan $idt
				    set dx 0
				    set dy [expr {$iy2 + $pyl - $yt1}]
				    $wcan move $idt $dx $dy
				    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
				}
				if {$Options(-compound) == "bottom"} {
				    lassign [$wcan bbox $idr] x1 y1 x2 y2
				    set dxi [expr {$x2 - $x1 - ($pxl + $pxr)}]
				    lassign   [$wcan bbox $idt] xt1 yt1 xt2 yt2				    
				    set dyi [expr {$yt2 - $yt1 + $pyl}]
				    if {$typec == 1} {
					$wcan itemconfigure $isvg -matrix [list "$w1 $w0" "$h0 $h1" "$dxi $dyi"]
				    } else {
					$wcan itemconfigure $isvg -matrix "$w1 $w0 $h0 $h1 $dxi $dyi"		
				    }
				}
    				    $wcan raise $idt $idr
			    }
			}

    	    }
	    -state {
		switch $value {
		    normal -
		    disabled -
		    hidden {
			set  Options($option) $value
			if {[info exists idr]} {
			    $wcan itemconfigure $btag -state $value
			}
		    }
		    default {
			error "Bad state=$value: must be normal, disabled, hidden"
		    }
		}
	    }
	    -width {
#puts "width fr=$fr"
		set valold [::svgwidget::fpix $wcan $Options($option)]
		set  Options($option) $value
		set val [::svgwidget::fpix $wcan $value]
		set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
			if {[info exists idbg] && $fr == 1} {
			    lassign [$wcan coords $idbg] x1 y1 x2 y2
			    set x2 [expr {$x1 + $val}]
			    $wcan coords $idbg $x1 $y1 $x2 $y2
			} 
		if { $tbut == "frame"} {
		    if {[info exists idr]} {
    			set Options($option) $value
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x2 [expr {$x1 + $val}]
			$wcan coords $idr $x1 $y1 [expr {$x2 - $strwidth / 2}]  [expr {$y2 - $strwidth }]
		    }
    		    continue
		} 
		if { $tbut == "rect" || $tbut == "round" || $tbut == "ellipse"} {
		    if {[info exists idr]} {
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x2 [expr {$x1 + $val}]
#			$wcan coords $idr "$x1 $y1 [expr {$x2 - $strwidth / 2}]  [expr {$y2 - $strwidth}]"
			$wcan coords $idr $x1 $y1  [expr {$x2 - $strwidth / 2}]  [expr {$y2 - $strwidth }]
			if {$tbut == "ellipse"} {
			    set rx [expr {$val / 2.0}]
			    $wcan itemconfigure $idr -rx $rx
			}
			if { $tbut == "rect" && $Options(-isvg) != ""} {
    			    my config [list -isvg "$wcan $Options(-isvg)"]
			} else {
			    set x2 [expr {$x1 + $val / 2.0}]
			    foreach {x1 y1} [$wcan coords $idt] {break}
			    $wcan coords $idt "$x2 $y1"
			    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
			}
			$wcan itemconfigure $idt -text $Options(-text)
			my config -compound $Options(-compound)
		    } else {
			if { $tbut == "rect" && $Options(-isvg) != ""} {
    			    my config [list -isvg "$wcan $Options(-isvg)"]
			}
		    }
		} elseif { $tbut == "square" ||  $tbut == "circle"} {
		    set  Options(-height) $Options($option)
		    if {[info exists idr]} {
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x2 [expr {$x1 + $val}]
			set y2n [expr {$y1 + $val}]
			$wcan coords $idr "$x1 $y1 $x2 [expr {$y2n - $strwidth * 0}]"
			if {$tbut == "circle"} {
			    set rx [expr {$val  / 2.0}]
			    $wcan itemconfigure $idr -rx $rx
			}
			if { $tbut == "square" && $Options(-isvg) != ""} {
    			    my config [list -isvg "$wcan $Options(-isvg)"]
			}
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x [expr {$x2 + $onemm2px}]
			set y [expr { ($y1 + $y2) / 2.0}]
			$wcan coords $idt "$x $y"
		    }
		} elseif { $tbut == "check" ||  $tbut == "radio"} {
		    set  Options(-height) $Options($option)
		    if {[info exists idr]} {
#puts "WIDTH - COORDS 0: idr=$idr [$wcan coords $idr]  strokewidth=[$wcan itemcget $idr -strokewidth]"
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x2 [expr {$x1 + $val}]
			set y2n [expr {$y1 + $val}]
			$wcan coords $idr "$x1 $y1 [expr {$x2 - $strwidth}] [expr {$y2n - $strwidth}]"
#puts "WIDTH 1 - COORDS 0: idr=$idr [$wcan coords $idr]  strokewidth=[$wcan itemcget $idr -strokewidth]"
			if {$tbut == "radio"} {
			    set rx [expr {$val  / 2.0}]
			    $wcan itemconfigure $idr -rx $rx
			    set xr1 $x1
			    set yr1 $y1
			    set xr2 $x2
			    set yr2 [expr {$y2n - $strwidth * 0}]
			    set wrr [expr {$xr2 - $xr1}]
			    set hrr [expr {$yr2 - $yr1}]
			    $wcan coords $idm [expr {$xr1 + $wrr / 4}] [expr {$yr1 + $wrr / 4}] [expr {$xr2 - $wrr / 4}] [expr {$yr2 - $wrr / 4}]
			    $wcan itemconfigure $idm -rx [expr {$wrr / 4}] 
			}
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x [expr {$x2 + $onemm2px}]
			set y [expr { ($y1 + $y2) / 2.0}]
			$wcan coords $idt "$x $y"
if {0} {
			if {$tbut == "check"} {
#Размер масштабирования
			    set scalexy [expr {$val / $valold}]
#puts "scalexy=$scalexy"
			    $wcan scale $idm 0 0 $scalexy $scalexy
			    foreach {rx1 ry1 rx2 ry2} [$wcan coords $idr] {break}
			    set rx2 [expr {$rx1 + $rx2}]
			    set ry2 [expr {$ry1 + $ry2}]
			    foreach {mx1 my1 mx2 my2} [$wcan bbox $idm] {break}

		    	    set dx [expr {(($rx2 + $rx1) - ($mx2 + $mx1)) / 2.0}]
			    set dy [expr {(($ry2 + $ry1) - ($my2 + $my1)) / 2.0}]
#puts "DX=$dx DY=$dy"
			    $wcan move $idm $dx $dy
			}
}
			if {$tbut == "check"} {
			    lassign [$wcan bbox $idr] rx1 ry1 rx2 ry2
			    set wrr [expr {$rx2 - $rx1}]
			    set mm1 [expr {$wrr / 7.0}]
			    $wcan coords $idm \
				[expr {$rx1 + $mm1 * 1.5}] [expr {$ry1 + $mm1 * 3.2}] \
				[expr {$rx1 + $mm1 * 3.0}] [expr {$ry1 + $mm1 * 5.0}] \
				[expr {$rx1 + $mm1 * 5.5}] [expr {$ry1 + $mm1 * 2.0}]
			    $wcan itemconfigure $idm -strokewidth [expr {$mm1 * 0.85}]
			}


		    }
		}
		if {[info exists idr] && [info exists idor]} {
			$wcan coords $idor [$wcan coords $idr]
			$wcan itemconfigure $idor -rx [$wcan itemcget $idr -rx]
		}
	    }
	    -height {
#puts "height fr=$fr"
		set valold [::svgwidget::fpix $wcan $Options($option)]
		set  Options($option) $value
		set val [::svgwidget::fpix $wcan $value]
		set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
#Размер масштабирования
			if {[info exists idr] && $fr == 1} {
			    lassign [$wcan coords $idbg] x1 y1 x2 y2
			    set y2 [expr {$y1 + $val}]
			    $wcan coords $idbg $x1 $y1 $x2 $y2
			} 
		if {$tbut == "frame"} {
		    if {[info exists idr]} {
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set y2 [expr {$y1 + $val}]
			$wcan coords $idr $x1 $y1 [expr {$x2 - $strwidth / 2.0}]  [expr {$y2 - $strwidth}]
		    }
		    continue
		} 
		set scalexy [expr {$val / $valold}]
		if { $tbut == "rect" || $tbut == "ellipse" ||  $tbut == "round" } {
		    if {[info exists idr]} {
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set y2 [expr {$y1 + $val}]
#			$wcan coords $idr "$x1 $y1 [expr {$x2 - $strwidth / 2}]  [expr {$y2 - $strwidth}]"
			$wcan coords $idr $x1 $y1  [expr {$x2 - $strwidth / 2.0}]  [expr {$y2 - $strwidth}]
			set y2 [expr {$y1 + $val / 2.0}]
			foreach {x1 y1} [$wcan coords $idt] {break}
			if { $tbut == "rect" && $Options(-isvg) != ""} {
    			    my config -isvg "$wcan $Options(-isvg)"
			} elseif { $tbut == "rect" && [info exists idi]} {
    			    my config -image "$Options(-image)"
			} else {
			    ::svgwidget::id2angleZero $wcan $idt
			    $wcan coords $idt "$x1 $y2"
			    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
			}
			if {$tbut == "ellipse"} {
			    set ry [expr {$val / 2.0}]
			    $wcan itemconfigure $idr -ry $ry
			}
			if {[info exists idt]} {
			    $wcan itemconfigure $idt -text $Options(-text)
			    my config -compound $Options(-compound)
			    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
			}
		    } else {
			if { $tbut == "rect" && $Options(-isvg) != ""} {
    			    my config -isvg "$wcan $Options(-isvg)"
			}
		    }
		} elseif { $tbut == "square" ||  $tbut == "circle"} {
		    set  Options(-width) $Options($option)
		    if {[info exists idr]} {
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x2 [expr {$x1 + $val}]
			set y2n [expr {$y1 + $val}]
			$wcan coords $idr "$x1 $y1 $x2 [expr {$y2n - $strwidth * 1}]"
			if {$tbut == "circle"} {
			    set rx [expr {$val  / 2.0}]
			    $wcan itemconfigure $idr -rx $rx
			}
			if { $tbut == "square" && $Options(-isvg) != ""} {
    			    my config [list -isvg "$wcan $Options(-isvg)"]
			} 
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x [expr {$x2 + $onemm2px}]
			set y [expr { ($y1 + $y2) / 2.0}]
			$wcan coords $idt "$x $y"
		    }
		} elseif { $tbut == "check" ||  $tbut == "radio"} {
		    set  Options(-width) $Options($option)
		    if {[info exists idr]} {

			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
#puts "HEIGHT - COORDS 0: idr=$idr [$wcan coords $idr]  strokewidth=[$wcan itemcget $idr -strokewidth]"
			set x2 [expr {$x1 + $val}]
			set y2n [expr {$y1 + $val}]
			$wcan coords $idr "$x1 $y1 [expr {$x2 - $strwidth}] [expr {$y2n - $strwidth}]"
#puts "HEIGHT 1 - COORDS 0: idr=$idr [$wcan coords $idr]  strokewidth=[$wcan itemcget $idr -strokewidth]"
			if {$tbut == "radio"} {
			    set rx [expr {$val  / 2.0}]
			    $wcan itemconfigure $idr -rx $rx
			    set xr1 $x1
			    set yr1 $y1
			    set xr2 $x2
			    set yr2 [expr {$y2n - $strwidth}]
			    set wrr [expr {$xr2 - $xr1}]
			    set hrr [expr {$yr2 - $yr1}]
			    $wcan coords $idm [expr {$xr1 + $wrr / 4}] [expr {$yr1 + $wrr / 4}] [expr {$xr2 - $wrr / 4}] [expr {$yr2 - $wrr / 4}]
			    $wcan itemconfigure $idm -rx [expr {$wrr / 4}] 
			}
			foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
			set x [expr {$x2 + $onemm2px}]
			set y [expr { ($y1 + $y2) / 2.0}]
			$wcan coords $idt "$x $y"
if {0} {
			if {$tbut == "check"} {
			    $wcan scale $idm 0 0 $scalexy $scalexy
			    foreach {rx1 ry1 rx2 ry2} [$wcan bbox $idr] {break}
			    foreach {mx1 my1 mx2 my2} [$wcan bbox $idm] {break}

			    set dx [expr {(($rx2 + $rx1) - ($mx2 + $mx1)) / 2.0}]
			    set dy [expr {(($ry2 + $ry1) - ($my2 + $my1)) / 2.0}]
#puts "DX=$dx DY=$dy"
			    $wcan move $idm $dx $dy
			}
}
			if {$tbut == "check"} {
			    lassign [$wcan bbox $idr] rx1 ry1 rx2 ry2
			    set wrr [expr {$rx2 - $rx1}]
			    set mm1 [expr {$wrr / 7.0}]
			    $wcan coords $idm \
				[expr {$rx1 + $mm1 * 1.5}] [expr {$ry1 + $mm1 * 3.2}] \
				[expr {$rx1 + $mm1 * 3.0}] [expr {$ry1 + $mm1 * 5.0}] \
				[expr {$rx1 + $mm1 * 5.5}] [expr {$ry1 + $mm1 * 2.0}]
			    $wcan itemconfigure $idm -strokewidth [expr {$mm1 * 0.85}]
			}


		    }
		}
		if {[info exists idr] && [info exists idor]} {
			$wcan coords $idor [$wcan coords $idr]
			$wcan itemconfigure $idor -rx [$wcan itemcget $idr -rx]
		}
	    }
	    -deselect {
		if { $tbut != "check" && $tbut != "radio"} {
    		    error "Bad option $option for cbutton type=$tbut" 
		    return
		}
	    }
	    -select {
		if { $tbut != "check" && $tbut != "radio"} {
    		    error "Bad option $option for cbutton type=$tbut" 
		    return
		}
	    }
	    -variable {
		if {$value == ""} {
    		    error "Bad option $option (value=\"$value\") for cbutton type=$tbut" 
		}
		set ind1 [string first "(" $value]
		set ind2 [string last ")" $value]
		if {$ind1 == -1 || $ind2 == -1 || $ind1 > $ind2} {
		    global $value
		} else {
		    global [string range $value 0 $ind1-1]
		}
		if {[trace info variable $value] == ""} {
		    trace add variable $value write ::svgwidget::trace_rb
		}

    		set Options($option) $value
    		if {![info exists $value]} {
    		    set $value 0
    		}
#puts "VALUE ($value) -variable: [subst $$value]"
	    }
	    -tintcolor -
	    -tintamount -
	    -value -
	    -command -
	    -strokeenter -
	    -strokepress -
    	    -fillenter -
    	    -fillok -
    	    -fillpress {
    		set Options($option) $value
    	    }
    	    -fillnormal {
    		set Options($option) $value
		if {[info exists idr] && $tbut != "check" && $tbut != "radio" } {
		    $wcan itemconfigure $idr -fill $value
		    my fonGradAll
		}
    	    }
		-fillopacity {
			if {[info exists idr]} {
				set Options($option) $value
				if { $tbut != "check" && $tbut != "radio"} {
					$wcan itemconfigure $idr $option $value
#update не нужен: fonGradAll без update, перерисовка планируется
					my fonGradAll
				}
			}
		}
	    -strokewidth {
    		set Options($option) $value
			if {[info exists idr]} {
				my changestrwidth
			}
		}
		-strokenormal {
    		set Options($option) $value
			if {[info exists idr]} {
				if { $tbut != "check" && $tbut != "radio"} {
					$wcan itemconfigure $idr -stroke $value
    		    }
			}
		}
		-strokeopacity {
    		set Options($option) $value
			if {[info exists idr]} {
				if { $tbut != "check" && $tbut != "radio"} {
					$wcan itemconfigure $idr $option $value
    		    }
			}
		}
	    -ry -
	    -rx {
		if {$tbut == "round" || $tbut == "rect" || $tbut == "frame"} {
		    set Options($option) $value
		    if {[info exists idr]} {
			$wcan itemconfigure $idr $option [::svgwidget::fpix $wcan $value]
			$wcan itemconfigure $idor $option [::svgwidget::fpix $wcan $value]
		    }
		}
	    }
	    -filloverstroke -
    	    -fill {
		if {[info exists idr]} {
		    $wcan itemconfigure $idr $option $value
		}
	    }        
	    -textfill -
    	    -textstrokeopacity -
	    -textfillopacity -
	    -textstroke -
	    -textstrokewidth {
		if {$tbut != "frame"} {		
    		    set Options($option) $value
		    if {[info exists idt]} {
			set opt [string range $option 5 end]
#puts "option=$option opt=$opt"
			$wcan itemconfigure $idt "-$opt" $value
    			$wcan raise $idt $idr
		    } 
		}
	    }
	    -fontslant -
	    -fontweight -
	    -fontfamily -
	    -text {
		if {$tbut != "frame"} {		
    		    set Options($option) $value
		    if {[info exists idt]} {
#$wcan itemconfigure  $idt -text $value
			foreach {xe0 ye0 xe1 ye1} "0 0 0 0" {break}
			foreach {xe0 ye0 xe1 ye1} [$wcan bbox $idt] {break}
			$wcan itemconfigure $idt $option $value
    			$wcan raise $idt $idr
			set xx [winfo pixels $wcan $Options(-width)]
			if {[$wcan bbox $idt] == ""} {
			    continue
			}
			foreach {xt0 yt0 xt1 yt1} "0 0 0 0" {break}
			foreach {xt0 yt0 xt1 yt1} [$wcan bbox $idt] { break}
		    
			if {$fr && $tbut != "round" && $tbut != "rect" && $tbut != "ellipse"} {
			    set xx [expr {$xx + ($xt1 - $xt0)}]
			    $wcan configure -width $xx
			} else {
			    set xx1 [expr {$xt1 - $xt0}]
			    if {$xx1 > $xx}  {
			    }
			}
###  COMPOUND ###########
			if { $tbut == "rect" && $Options(-isvg) == "" &&  $Options(-image) == "" } {
			    foreach {pxl pxr pyl pyr} $Options(-ipad) {break}
			    set pxl [::svgwidget::fpix $wcan $pxl]
			    set pxr [::svgwidget::fpix $wcan $pxr]
			    set pyl [::svgwidget::fpix $wcan $pyl]
			    set pyr [::svgwidget::fpix $wcan $pyr]
    			    foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
    			    set x2 [expr {$x1 + $x2}]
    			    set y2 [expr {$y1 + $y2}]
#Посчитать с учётом -ipad
#    			    foreach {xi1 yi1 xi2 yi2} [$wcan bbox $idr] {break}
    			    foreach {xi1 yi1 xi2 yi2} [$wcan coords $idr] {break}
#puts "COORDS IDR: xi1=$xi1 yi1=$yi1 xi2=$xi2 yi2=$xi2"
			    set x [expr {$xi2 + $pxl}]
			    set y [expr { ($y1 + $y2) / 2.0}]
			    set tanchor  "w"
			    switch $Options(-compound)  {
				left {
				    set x [expr {$xi1 + $pxl}]
				    set y [expr { $y2 / 2.0}]
				    set tanchor  "w"
				}
				right {
#				    set x [expr {$xi2 - $pxr - ($xt1 - $xt0) / 2}]
				    set x [expr {$xi2 - $pxl}]
				    set y [expr { $y2 / 2.0}]
				    set tanchor  "e"
#puts "COORDS IDR Right: x=$x y=$y tanchor=$tanchor pxl=$pxl xi2=$xi2"
				
				}
				top {
				    set x [expr { $x2 / 2.0}]
				    set y [expr { $yi1 + $pyl * 1 }]
				    set tanchor  "n"
				}
				bottom {
				    set x [expr { $x2 / 2.0}]
#				    set y [expr { $yi2 - $pyl - ($yt1 - $yt0)}]
#				    set tanchor  "n"
				    set y [expr { $yi2 - $pyl}]
				    set tanchor  "s"
#				    puts "bottom"
				}
				none {
				    foreach {x1 y1 x2 y2} [$wcan bbox $idr] {break}
				    set x [expr { ($x1 + $x2) / 2.0}]
				    set y [expr { ($y1 + $y2) / 2.0}]
				    $wcan coords $idt "$x $y "
				    $wcan itemconfigure  $idt -textanchor c
				    $wcan raise $idt
				}
			    }
#puts "Options(-compound)=$Options(-compound) X=$x Y=$y tanchor=$tanchor"
			    if {[info exist idt] && $Options(-text) != "" && $Options(-compound) != "none" } {
				::svgwidget::id2angleZero $wcan $idt
				$wcan itemconfigure  $idt -textanchor $tanchor
				$wcan coords $idt "$x $y "
				if {$Options(-rotate) != 0} {
				    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
				    foreach {xt1 yt1 xt2 yt2} [$wcan bbox $idt] {break}
				    ::svgwidget::id2angleZero $wcan $idt
				    set dx 0
				    set dy [expr {$yi1 + $pyl - $yt1}]
				    $wcan move $idt $dx $dy
				    ::svgwidget::idrotate2angle $wcan $idt $Options(-rotate)
				}
    				$wcan raise $idt $idr
			    }
    			    $wcan raise $idor
			}
################
		    } 
		}
	    }
	    -fontsize {
		if {$tbut != "frame"} {		
    		    set Options($option) $value
		    if {[info exists idt]} {
			$wcan itemconfigure $idt $option [::svgwidget::fpix $wcan $value]
			if { $tbut == "square" ||  $tbut == "circle" || $tbut == "check" ||  $tbut == "radio"} {
			    foreach {x1 y1 x2 y2} [$wcan bbox $canvasb] {break}
#puts "FONTSIZE canvasb=$canvasb x1=\"$x1\" y1=\"$y1\" x2=\"$x2\" y2=\"$y2\""
			    $wcan configure -width [expr {$x2 + $x1}] -height [expr {$y2 + $y1}]
			}
		    } 
		}
	    }
	    -stroke {
    		set Options($option) $value
    		set Options(-strokenormal) $value
		if {[info exists idr]} {
		    $wcan itemconfigure $idr $option $value
		}
	    }
	    -vlast {
		if {$tbut == "check"} {
    		    set Options($option) $value
    		}
	    }
	    press {
		;
	    }
    	    default {
    		puts "cbutton: Bad option $option for type=$tbut"
    	    }
        }
    }
  }

  destructor {
#Кеш градиентов чистим всегда, даже если холст уже уничтожен
#вместе с toplevel: flushgrad работает только с массивом
    if {[info exists fr] && $fr == 1} {
		::svgwidget::flushgrad $wcan
    }

    if {[winfo exists $wcan]} { 
	foreach it "idt idr idor idm idi Options(-isvg)" {
	    if {[info exist $it]} {
    		$wcan delete [set [set it]]
	    }
	}
	if {$fr} {
		bind $wcan  <Configure> {}
	    destroy $wcan
	}
    }
  }
}

oo::class create ibutton {
  variable tkpath
  variable ptext
  variable pline
  variable prect
  variable ppolygon
  variable pimage
  variable matrix

#i------------------------idt - текст
#idr - прямоугольник вокруг картинки
#idor - прозрачный прямоугольник вокруг картинки
#idi - картинка
#idh - подсказка
#idbg - прямоугольник для эмуляции -background у холста
  variable wcan
  variable Canv
  variable idr
  variable idor
  variable idt
  variable idi
  variable idh
  variable idbg
  variable nexttag
  variable onemm2px
  variable canvasb
  variable btag
  variable fr
  variable wclass
  variable Options
  variable wlast
  variable hlast
  variable wpad
  variable tclicks 

  constructor {w args} {
    if {[catch {package present tko}]}  {
#Используется пакет tkpath
	set tkpath "::tkp::canvas"
	set ptext "ptext"
	set pline "pline"
	set prect "prect"
	set ppolygon "ppolygon"
	set pimage "pimage"
	set matrix "::tkp::matrix"
    } else {
#Используется пакет tko
	set tkpath "::tko::path"
	set ptext "text"
	set pline "line"
	set prect "rect"
	set ppolygon "polygon"
	set pimage "image"
	set matrix "::tko::matrix"
    }

    catch {unset Options}
    set tclicks [clock clicks -milliseconds]
    set wpad 0
    set x0 0
    set y0 0
    set idor -1
    set nexttag 0
    set wclass "ibutton"
    set wcan $w
#Для стандартного прямоуголника - 25ь
#    set  Options(-width) 25m
    set Options(-relcom) 0
    set Options(-strokelinejoin) miter
    set Options(-state) "normal"
    set Options(-displaymenu) "release"
    set Options(-width) 7m
    set Options(-height) 7m
    set Options(-pad) "0 0 0 0"
    set Options(-strokewidth) 1
    set Options(-filloverstroke) 0
    set Options(-bgopacity) 1.0
    set fr 0
    set canvasb "canvasb"
    set ind [lsearch $args "-strokewidth"]
    if {$ind > -1} {
	incr ind
	set Options(-strokewidth) [lindex $args $ind]
    }
    set ind [lsearch $args "-width"]
    if {$ind > -1} {
	incr ind
	set Options(-width) [lindex $args $ind]
    }
    set ind [lsearch $args "-height"]
    if {$ind > -1} {
	incr ind
	set Options(-height) [lindex $args $ind]
    }
    if {![winfo exists $wcan]} {
#	tkp::canvas $wcan -bd 0 -highlightthickness 0 
	[set tkpath] $wcan -bd 0 -highlightthickness 0 

	set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
	set cwidth [::svgwidget::fpix $wcan $Options(-width)]
	set cheight [::svgwidget::fpix $wcan $Options(-height)] 
#	$wcan configure -width [expr {$strwidth * 2.0 + $cwidth}] -height [expr {$strwidth * 2.0 + $cheight}]
	$wcan configure -width $cwidth -height $cheight
	set clw [winfo class [winfo parent $wcan]]
	if { [catch {[winfo parent $wcan] cget -background} xcolor] == 0 } {
    	    $wcan configure -background $xcolor
        } else {
	    set stylepar [[winfo parent $wcan] cget -style]
	    if {$stylepar == ""} {
		set bgc [ttk::style configure $clw -background]
	    } else {
		set bgc [ttk::style configure $stylepar -background]
	    }
	    if {$bgc != ""} {
    		$wcan configure -background $bgc
	    }
        }
        set x0 0
        set y0 0

        set fr 1
        append canvasb "fr"
    } else {
	set ind [lsearch $args "-x"]
	if {$ind > -1} {
	    incr ind
	    set x0 [::svgwidget::fpix $wcan [lindex $args $ind]]
	}
	set ind [lsearch $args "-y"]
	if {$ind > -1} {
	    incr ind
	    set y0 [::svgwidget::fpix $wcan [lindex $args $ind]]
	}
    }
    set onemm2px [winfo pixels $wcan 1m]
    set Options(-fontfamily) $::svgwidget::tfont(-family)
    set tremm2px [::svgwidget::fpix $w 3m]
    set Options(-fontsize) $tremm2px
#puts "costructor: w=\"$w\""
    set Options(-tintamount) 0.0
#    set Options(-tintcolor) skyblue
    set Options(-tintcolor) chocolate
#puts "[self] mcoords x0=$x0 y0=$y0"
#puts "[self] 1 mcoords x0=$x0 y0=$y0"

    set defx [winfo pixels $w 5m]
    set defy [winfo pixels $w 5m]
    set defrx [winfo pixels $w 1m]
    set twomm2px [winfo pixels $w 2m]
    set  Options(-rx) 0
    set  Options(-ry) 0
    set  Options(-image) "::svgwidget::tpblank"
    set  Options(-text) "ibutton"
    set  Options(-help) ""

    set x1 [::svgwidget::fpix $wcan $x0]
    set y1 [::svgwidget::fpix $wcan $y0]

    set Options(press) 0
    set Options(-fillenter) skyblue

    set Options(-fillnormal) white
#    set Options(-fillnormal) "#e9eeef"

    set Options(-fillpress) green

#    set Options(-stroke) gray40
    set Options(-stroke) cyan
#    set Options(-stroke) "#e9eeef"

    set Options(-command) {}

#puts "costructor 0: Options(-width)=$Options(-width) Options(-height)=$Options(-height)"
    my config $args
    foreach {pxl pxr pyl pyr} $Options(-pad) {break}
    set pxl [::svgwidget::fpix $wcan $pxl]
    set pxr [::svgwidget::fpix $wcan $pxr]
    set pyl [::svgwidget::fpix $wcan $pyl]
    set pyr [::svgwidget::fpix $wcan $pyr]

    
    set sw [::svgwidget::fpix $wcan $Options(-strokewidth)]
    set wr [::svgwidget::fpix $wcan $Options(-width)]
    set hr [::svgwidget::fpix $wcan $Options(-height)]

    set x2 [expr {$x1 + $wr }]
    set y2 [expr {$y1 + $hr }]

    set btag "canvasb[string range [self] [expr {[string last "::" [self]] + 2}] end]"
    if {$fr == 1} {
	set idbg [$wcan create [set prect] $x1 $y1 [expr {$x1 + $wr}] [expr {$y1 + $hr}] -stroke {} -strokewidth 0 -fill chocolate -tags [list Background obj $canvasb $btag [linsert $btag end swgbg]]]
    }
    set idr [$wcan create [set prect] $x1 $y1 $x2 $y2 -strokelinecap butt -stroke {} -strokewidth 0]
    my changestrwidth

    foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}

    $wcan itemconfigure $idr -fill $Options(-fillnormal) -strokelinejoin $Options(-strokelinejoin) -stroke $Options(-stroke)  -rx $Options(-rx) -tags [list Rectangle obj $canvasb $btag [linsert $btag end rect] utag$idr] -fill {}
    

    set idr "utag$idr"
#Метка кнопки
    set x [expr {$x2 + $onemm2px}]
    set y [expr { ($y1 + $y2) / 2.0}]
    set anc w 

    set imageOrig $Options(-image)
    set idi [$wcan create [set pimage] [expr {$x1 + $pxl }] [expr {$y1 + $pyl }] -image "::svgwidget::tpblank" -tintcolor $Options(-tintcolor) -tintamount 0.0  \
	-width [expr {$wr - ($pxl + $pxr) }] -height [expr {$hr - ($pyl + $pyr) }] -anchor nw]

    $wcan itemconfigure $idi -tags [list image obj canvasi $btag [linsert $btag end image] utag$idi]
    set idi "utag$idi"

    set ibox [$wcan bbox $idi]
#Если не менять размеры и координаты прямоугольника, то закомментировать
#    $wcan coords $idr $ibox
    
#    foreach {x1 y1 x2 y2} $ibox {break}
    foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
    set x [expr {$x2 + $onemm2px}]
    set y [expr { ($y1 + $y2) / 2.0}]

    
    set idt [$w create [set ptext] $x $y -textanchor $anc -text $Options(-text) -fontfamily $Options(-fontfamily) -fontsize [::svgwidget::fpix $wcan $Options(-fontsize)]]
    $wcan itemconfigure $idt -tags [list text obj $canvasb $btag [linsert $btag end text] utag$idt]
    set idt utag$idt

    $wcan bind $idt <Enter> [list [self] enter]
    $wcan bind $idt <Leave> [list [self] leave]
    $wcan bind $idt <ButtonPress-1> [list [self] press]
    $wcan bind $idt <ButtonRelease-1> [list [self] release %X %Y]
    $wcan bind $idr <Enter> [list [self] enter]
    $wcan bind $idr <Leave> [list [self] leave]
    $wcan bind $idi <Enter> [list [self] enter]
    $wcan bind $idi <Leave> [list [self] leave]
    $wcan bind $idr <ButtonPress-1> [list [self] press]
    $wcan bind $idr <ButtonRelease-1> [list [self] release %X %Y]
    $wcan bind $idi <ButtonPress-1> [list [self] press]
    $wcan bind $idi <ButtonRelease-1> [list [self] release %X %Y]
    $wcan itemconfigure $idr -fill $Options(-fillnormal) -stroke $Options(-stroke) -rx $Options(-rx)
    if {[info exists Options(-ry)]} {
	if {$Options(-ry) == -1} {
	    set Options(-ry) $defry
	}
	$wcan itemconfigure $idr -rx $Options(-ry)
    }
    if {[info exists Options(-text)]} {
	$wcan itemconfigure $idt -text $Options(-text)
    }

    my config [array get Options]

    if {$fr == 1} {
	set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
	foreach {x1 y1 x2 y2} [$wcan bbox $btag] {break}
	set wlast [expr {$x2 + $x1 * 1.5}]
	set hlast [expr {$y2 + $y1 * 1.5}]

	bind $wcan <Configure> [list [self] resize %w %h 0]
	lassign [$wcan coords $idbg] x0 y0 x1 y1
	$wcan coords $idbg $x0 $y0 [my config -width] [my config -height]
	$wcan lower $idbg $idr
    }
  }

  method canvas {} {
    return $wcan
  }

  method type {} {
    return "ibutton"
  }

  method move {dx dy} {
	if {$fr == 1} {
	    return $btag
	}
#puts "iutton move btag=$btag"
	$wcan move $btag  $dx $dy
	return $btag
  }

  method mcoords {} {
#Добавляем 0.5 для сохранения позиции???
    set crds {}
    foreach {x0 y0 x1 y1} [$wcan coords $idr] {
#Почему-то onemm2px имеет неверное значение!!!!
	set onemm2px [winfo pixels $wcan 1m]

	lappend crds "[expr {int(($x0 + 0.5) / [::svgwidget::fpix $wcan 1m])}]m"
	lappend crds "[expr {int(($y0 + 0.5) / [::svgwidget::fpix $wcan 1m])}]m"
    }
#puts "[self] $crds"
    return $crds
  }

  method options {} {
    return [array get Options]
  }
 
  method enter {} {
    variable Options
    if {[info exists idh]} {
	$wcan delete $idh
	unset idh
    }
    if {[my config -state] == "disabled"} {
	return
    }
    if {[info exist Options(-menu)] && $Options(-menu) != ""} {
	if {$Options(-displaymenu) != "enter" } {
	    return
	}
	if  {[my config -state] != "disabled"} {
	    if {[expr {[clock clicks -milliseconds] - $tclicks}] < 750} {
		return
	    }
	    set tclicks [clock clicks -milliseconds]
	    my release 0 0 "enter"
	}

    }

    if {$Options(-fillenter) == "##"} {
	    return
    }
    set sw [::svgwidget::fpix $wcan $Options(-strokewidth)]
#    $wcan itemconfigure $idr -strokewidth [expr {$sw + 1}]


    $wcan itemconfigure $idr -fill $Options(-fillenter) -stroke $Options(-stroke)
    if {[info exists idi]} {
	$wcan itemconfigure $idi -tintamount 0.5
    }
#    $Options(-tintamount)
    if {$Options(-help) != "" && $fr == 0} {
	    set twomm2px [winfo pixels $wcan 2m]
	    foreach {x0r y0r x1r y1r} [$wcan coords $idr] {break}
	    set idh [$wcan create [set ptext] $x0r [expr {$y0r - $twomm2px * 2}] -textanchor nw -text $Options(-help)]
	    update
    }
  }
  method leave {} {
    variable Options
    if {[info exists idh]} {
	$wcan delete $idh
	update
	unset idh
    }
    if {[my config -state] == "disabled"} {
	return
    }
    if {!$Options(press)} {
	set sw [::svgwidget::fpix $wcan $Options(-strokewidth)]
	$wcan itemconfigure $idr -stroke $Options(-stroke)  -fill $Options(-fillnormal)
	my changestrwidth $sw 
    }
#    set Options(press) 0
    if {[info exists idi]} {
	$wcan itemconfigure $idi -tintamount 0.0
    }
  }
  method resize {wx hy {from 1}} {
    set onemm2px [winfo pixels $wcan 1m]
    if {$fr == 0} {
	return
    }
#puts "RESIZE WIDTH=[winfo width $wcan] wx=$wx hy=$hy -width=$Options(-width)"
    set wxc [::svgwidget::fpix $wcan $wx]
    set hyc [::svgwidget::fpix $wcan $hy]
    if {$wxc < $onemm2px || $hyc < $onemm2px} {
	return
    }

    set strwidth [::svgwidget::fpix $wcan [my config -strokewidth]]

    set wold [expr {$wxc / $wlast}]
#puts "WXC=$wxc WLAST=$wlast HYC=$hyc"
    set wlast $wxc
    set nfont [expr {[::svgwidget::fpix $wcan $Options(-fontsize)] * $wold}]

    foreach {x1t y1t x2t y2t} [$wcan bbox "$btag text"] {break}
    if {![info exists x1t]} {
	foreach {x1t y1t x2t y2t} "0 0 0 0" {break}
    }
    if {[expr {$wxc - ($x2t - $x1t) }] < [expr {$strwidth * 2.0}] || $hyc < [expr {$strwidth * 2.0}] } {
	return
    }
    set yold [expr {$hyc / $hlast}] 
    set hlast $hyc
    set nwidth [expr {[::svgwidget::fpix $wcan $wx] - ($x2t - $x1t)}]

    set nheight [::svgwidget::fpix $wcan $hy]

#puts "my config -height $nheight -width $nwidth"
    my config -width $nwidth  -height $nheight
#    my config -height $nheight -width [my config -width]
    if {[info exists idbg] && $fr == 1} {
	lassign [$wcan coords $idbg] x1 y1 x2 y2
	$wcan coords $idbg $x1 $y1 [winfo width $wcan] [winfo height $wcan]
    } 

  }

  method press {} {
    variable Options
    if {[my config -state] == "disabled"} {
	return
    }
    set Options(press) 1
    if {$Options(-fillpress) == "##"} {
	    return
    }
    $wcan itemconfigure $idr -fill $Options(-fillpress)
  }
  method release {x y {trc 0}} {
    variable Options
    if {[my config -state] == "disabled" } {
	return
    }
    if {[info exist Options(-menu)] && $Options(-menu) != ""} {
	if {$Options(-displaymenu) != "release"} {
	    if {$trc != "enter"} {
		return
	    }
	}
	if {[[my config -menu] canvastype] == "unique"} {
	    set objm [my config -menu]
	    set teks [$objm config -state]
	    if {$teks == "normal"} {
		$objm menuhide
	    } else {
		foreach {xm ym } [my showmenu] {break}
		if {$xm == -1 && $ym == -1} {
		    catch {$wcan itemconfigure $idr -fill $Options(-fillenter) -stroke $Options(-strokeenter)}
		    return
		}
		raise $wcan 
	    }
#puts "RELEASE unique: SELF=[self] wcan=$wcan canvastype=[[my config -menu] canvastype] place=[[my config -menu] config -place] trc=$trc"
	} else {
		set objm [my config -menu]
		set teks [$objm config -state]
		if {$teks == "normal"} {
		    foreach {xm ym } [my showmenu] {break}
		    $objm config -state hidden
		} elseif {$teks == "hidden"} {
		    $objm config -state normal
		    update
		    foreach {xm ym } [my showmenu] {break}
		    set tag0 [[lindex [$objm menulist] 0] tag]
		    lassign  [[$objm canvas] bbox $tag0] xf1 yf1  xf2 yf2
		    lassign [[my canvas] bbox [my tag]] wx0 hy0 wx1 hy1
		    if {$xm != $xf1 || $ym != $yf1} {
			$objm move [expr {$xm - $xf1}] [expr {$ym - $yf1}]
		    }
		}
	}
#	puts "Method release -> sgowmenu: Кнопка=[self] xm=$xm ym=$ym Options(-menu)=$Options(-menu)"
    }
    
#puts "RELEASE ibutton wcan=$wcan  X=$x Y=$y"
    set tfr 1
    if {$fr && $Options(-relcom) == 0 } {
	set x1 [winfo rootx $wcan]
	set x2 [expr {$x1 + [winfo width $wcan]}] 
	set y1 [winfo rooty $wcan]
	set y2 [expr {$y1 + [winfo height $wcan]}] 
    
	if {$x < $x1 || $x > $x2 || $y < $y1 || $y > $y2} {
	    set tfr 0
	    set Options(press) 0
	}
    }

    if {$Options(press) && $tfr} {
	set Options(press) 0
	if {$Options(-fillenter) != "##"} {
	    $wcan itemconfigure $idr -fill $Options(-fillenter)
	}
	if {$Options(-command) != ""} {
	    after 0 [list ::svgwidget::runcmd $x $y [my config -command]]
	}
    } else {
	$wcan itemconfigure $idr -fill $Options(-fillnormal)
    }
  }

  method invoke {} {
    set xi [expr {[winfo rootx $wcan] + 2}]
    set yi [expr {[winfo rooty $wcan] + 2}]
    my enter
    my press
    my release $xi $yi 
    my leave

	my press
	my release 0 0
  }
  method config args {
    if {$tkpath == "::tkp::canvas"} {
	set svgtype [list circle ellipse group path pline polyline ppolygon prect ptext]
    } else {
	set svgtype [list circle ellipse group path line polyline polygon rect text]    
    }

    variable Options
    if {[llength $args] == 1} {
	set args [lindex "$args" 0]
    }
    if {[llength $args] == 0} {
	return [array get Options]
    }

    if {[llength $args] % 2 != 0} {
#Чтение значения аттрибута
	if {[llength $args] == 1} {
#puts "config $args : $Options($args)"
	    if {$args == "-bg"} {
		return $Options(-background)
	    } else {
		return $Options($args)
	    }
	}
#puts "Error args length: $args"
      error "use is: <object> config ?-option value?...\nargs=$args" 
    }
    foreach {option value} $args {
        switch $option {
	    -background -
	    -bg {
		if {$fr} {
		    set  Options(-background) $value
    		    if {[info exists idbg]} {
			set oldfill ""
			catch {set oldfill [$wcan itemcget $idbg -fill]}
			$wcan itemconfigure $idbg -fill $value
			::svgwidget::delGradBg $wcan $oldfill
		    }
		}
	    }
	    -bgopacity {
		if {$fr} {
		    set  Options(-bgopacity) $value
    		    if {[info exists idbg]} {
			$wcan itemconfigure $idbg -fillopacity $value
		    }
		}
	    }

	    -frommenu -
    	    -menu {
		set  Options($option) $value
		if {$value != ""} {
		    $value config -bmenu [self]
		}
    	    }
    	    -displaymenu {
    		if {[lsearch [list "release" "enter"] $value] == -1} {
    		    error "Error for ibutton displaymenu ($value): -displaymenu \[ release | enter \]"
		    continue
    		}
		set  Options($option) $value
    	    }
    	    -x -
    	    -y 	{
    		    continue
    		}
    	    -relcom {
    		if {$value == 0 || $value == 1} {
		    set  Options($option) $value
		}
    	    }
	    -strokelinejoin {
    		set Options($option) $value
		if {[info exists idr]} {
			$wcan itemconfigure $idr $option $value
		}
	    }
	    -tintcolor -
	    -tintamount {
    		set Options($option) $value
		if {[info exists idi]} {
			$wcan itemconfigure $idi $option $value
		}
    	    }
	    -command -
	    -stroke -
    	    -fillenter -
    	    -fillpress -
    	    -help -
	    -tintcolor1 -
	    -tintamount1 -
    	    -fillopacity -
    	    -fillnormal {
    		set Options($option) $value
    	    }
	    -strokewidth {
    		set Options($option) $value
		if {[info exists idr]} {
		    my changestrwidth [::svgwidget::fpix $wcan $value]
		}
    	    }
	    -ry -
	    -rx {
		if {$value == -2} {
#Какой-то анахронизм
    		    set Options($option) $value
		}
		if {[info exists idr]} {
		    $wcan itemconfigure $idr $option [::svgwidget::fpix $wcan $value]
		}
	    }
	    -filloverstroke -
    	    -fill {
		if {[info exists idr]} {
		    $wcan itemconfigure $idr $option $value
		}
	    }        
	    -fontfamily -
	    -text {
    		set Options($option) $value
		if {[info exists idt]} {
		    $wcan itemconfigure $idt $option $value
		    if {$fr} {
			foreach {x1 y1 x2 y2} [$wcan bbox $btag] {break}
			$wcan configure -width [expr {$x2 + $x1}] -height [expr {$y2 + $y1}]
		    }
		} 
	    }        
	    -fontsize {
    		set Options($option) $value
		if {[info exists idt]} {
		    $wcan itemconfigure $idt $option [::svgwidget::fpix $wcan $value]
		    if {$fr == 1} {
			foreach {x1 y1 x2 y2} [$wcan bbox $btag] {break}
#			$wcan configure -width [expr {$x2 + $x1}] -height [expr {$y2 + $y1}]
		    }
		} 
	    }
	    -state {
		switch $value {
		    normal -
		    disabled -
		    hidden {
			set  Options($option) $value
			if {[info exists idr]} {
				$wcan itemconfigure $btag -state $value
			}
		    }
		    default {
			error "Bad value=$value: must be normal, disabled, hidden"
		    }
		}
	    }
	    -isvg -
	    -image {
    		if {$value == ""} {
		    set value "::svgwidget::tpblank"
    		}
		set itype [catch {image type $value}]
		if {$itype == 0} {
    		    set Options($option) $value
    		    if {[info exists Options(-isvg)]} {
			$wcan delete $Options(-isvg)
    			set Options(-isvg) ""
#			catch {unset Options(-isvg)}
    		    }
		    if {[info exists idi]} {
#Посчитать с учётом -ipad
			set w [image width $value]
			set h [image height $value]
			$wcan itemconfigure $idi $option $value -srcregion [list 0 0 $w $h] -state normal
			set pd [my config -pad]
			my config -pad "$pd"
		    }
#puts "IMAGE START: value=$$value END"
		    continue 
		} 
#Проверяем, что это картинка SVG
		if {[llength $value] != 2} {
    		    error "for svg image ($value): -image \"<canvas> <tagORidItem>\""
		}
		set Options(-image) "$value"
		if {![info exists idr]} {
    		    set Options($option) "$value"
		    continue
		}
		foreach {canv item} $value {break}
    		foreach {rx1 ry1 rx2 ry2} [$wcan coords $idr] {break}
#		set value [my copyItem $canv $item 0 0]
		set value [my copyItem $canv $item $rx1 $ry1]
		
    		set itype [$wcan type $value]
    		if {[lsearch $svgtype $itype] == -1} {
			error "ibutton: Bad svg image=$itype, value=$value"
    		}
    		set isvgold ""
    		if {[info exists Options(-isvg)]} {
    		    set isvgold $Options(-isvg)
    		    $wcan delete $isvgold 
    		}
		set  Options(-isvg) $value
    		set isvg $Options(-isvg)
#		$wcan itemconfigure $isvg -tags [list isvg obj $canvasb $btag [linsert $btag end isvg]]
		$wcan itemconfigure $isvg -tags [list isvg obj $canvasb [set btag]Group [linsert $btag end isvg]]

		my config -pad "$Options(-pad)"
		if {$idor > 0} {
		    $wcan delete $idor
		}
#Плюха в винде: тодщина строки в svg и обрамления вместо нуля остается фактически равной одному, поэтому далается пустая заливка
#		set idor [$wcan create prect [$wcan bbox $value] -strokewidth 0 -stroke {} -fillopacity 0 -strokeopacity 0 -fill red -tags [list isvg obj $canvasb $btag [linsert $btag end isvg]]]
		set idor [$wcan create [set prect] [$wcan coords $idr] -strokewidth 0 -stroke {} -fillopacity 0 -strokeopacity 0 -fill red -tags [list isvg obj $canvasb $btag [linsert $btag end isvg]]]
		$wcan bind $idor <Enter> [list [self] enter]
		$wcan bind $idor <Leave> [list [self] leave]
		$wcan bind $idor <ButtonPress-1> [list [self] press]
		$wcan bind $idor <ButtonRelease-1> [list [self] release %X %Y]

    		$wcan itemconfigure $idi -state hidden
#    		$wcan raise $isvg $idr
    		$wcan raise $idor
    		$wcan lower $isvg $idor

	    }
	    -pad {
		set lpad [llength $value]
		set padold $Options(-pad)
# 1 - Отступ везде одинаков - сверху, снизу, слева, справа
# 2 - Отступ по x слева и справа первый параметр, отступ - сверху и снизу второй параметр
# 3 - Отступ по x слева и справа первый и второй параметр, отступ - сверху и снизу третий параметр
# 4 - Отступ по x слева и справа первый и второй параметр, отступ - сверху и снизу третий и четвертый параметры
		switch $lpad {
		    1 {
			set Options(-pad) [list $value $value $value $value]
		    }
		    2 {
			foreach {l1 l2} $value {break}
			set Options(-pad) [list $l1 $l1 $l2 $l2]
		    }
		    3 {
			foreach {l1 l2 l3} $value {break}
			set Options(-pad) [list $l1 $l2 $l3 $l3]
		    }
		    4 {
			set Options(-pad) $value
		    }
		    default {
    			puts "Bad value option -pad: $option=$value"
    			continue
		    }
		}
		if {[info exists idi]} {
		    if {[info exists Options(-isvg)]} {
			set isvg $Options(-isvg)
			if {[$wcan bbox $isvg] != ""} {
			    set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
    			    set isvg $Options(-isvg)
#puts "ibutton: -isvg ok isvg=$isvg idr=$idr"
    			    foreach {sx1 sy1 sx2 sy2} [$wcan bbox $isvg] {break}
    			    foreach {rx1 ry1 rx2 ry2} [$wcan bbox "$btag rect"] {break}
			    foreach {pxl pxr pyl pyr} $Options(-pad) {break}
			    set pxl [::svgwidget::fpix $wcan $pxl]
			    set pxr [::svgwidget::fpix $wcan $pxr]
			    set pyl [::svgwidget::fpix $wcan $pyl]
    			    set pyr [::svgwidget::fpix $wcan $pyr]

    			    set scalex [expr {($rx2 - $rx1 - ($pxr + $pxl) ) / ($sx2 - $sx1)}]
    			    set scaley [expr {($ry2 - $ry1 - ($pyr + $pyl) ) / ($sy2 - $sy1)}]
#Изменение размеров - ширины и высоты
#    			$wcan scale $isvg 0 0 $scalex $scaley
			    if {[$wcan itemcget $isvg -matrix] == ""} {
				if {$tkpath == "::tkp::canvas"} {
				    $wcan itemconfigure $isvg -matrix "{1 0} {0 1} {0 0}"
				} else {
				    $wcan itemconfigure $isvg -matrix "1 0 0 1 0 0"
				}
			    }
			    lassign [$wcan itemcget $isvg -matrix]  w1 w0 h0 h1 x y
			    set typec 0
			    if {$h1 == ""} {
				lassign "$h0" x y 
				lassign "$w0" h0 h1 
				lassign "$w1" w1 w0 
    				set typec 1
			    } 
			    set w1 [expr {$w1 * $scalex}]
			    set h1 [expr {$h1 * $scaley}]
			    if {$typec == 1} {
				$wcan itemconfigure $isvg -matrix [list "$w1 $w0" "$h0 $h1" "$x $y"]
			    } else {
				$wcan itemconfigure $isvg -matrix "$w1 $w0 $h0 $h1 $x $y"		
			    }
			    if {[$wcan bbox $isvg] != ""} {
    				foreach {snx1 sny1 snx2 sny2} [$wcan bbox $isvg] {break}
#Перемещение по x и y
				if {[$wcan itemcget $isvg -matrix] == ""} {
				    if {$tkpath == "::tkp::canvas"} {
					$wcan itemconfigure $isvg -matrix "{1 0} {0 1} {0 0}"
				    } else {
					$wcan itemconfigure $isvg -matrix "1 0 0 1 0 0"
				    }
				}
				lassign [$wcan itemcget $isvg -matrix]  w1 w0 h0 h1 x y
				set typec 0
				if {$h1 == ""} {
				    lassign "$h0" x y 
				    lassign "$w0" h0 h1 
				    lassign "$w1" w1 w0 
    				    set typec 1
				} 
				set x [expr {$x + $rx1 - $snx1 + $pxl }]
				set y [expr {$y + $ry1 - $sny1 + $pyl }]
				if {$typec == 1} {
				    $wcan itemconfigure $isvg -matrix [list "$w1 $w0" "$h0 $h1" "$x $y"]
				} else {
				    $wcan itemconfigure $isvg -matrix "$w1 $w0 $h0 $h1 $x $y"		
				}
			    }
			}
		    } else {
#Старое pad
			foreach {opxl opxr opyl opyr} $padold {break}
			set opxl [::svgwidget::fpix $wcan $opxl]
			set opxr [::svgwidget::fpix $wcan $opxr]
			set opyl [::svgwidget::fpix $wcan $opyl]
			set opyr [::svgwidget::fpix $wcan $opyr]
			set wim [$wcan itemcget $idi -width]
			set him [$wcan itemcget $idi -height]
			set wim [expr {$wim + $opxl + $opxr}]
			set him [expr {$him + $opyl + $opyr}]

			foreach {x1 y1} [$wcan coords $idi] {break}
			foreach {pxl pxr pyl pyr} $Options(-pad) {break}
			set pxl [::svgwidget::fpix $wcan $pxl]
			set pxr [::svgwidget::fpix $wcan $pxr]
			set pyl [::svgwidget::fpix $wcan $pyl]
			set pyr [::svgwidget::fpix $wcan $pyr]
			$wcan coords $idi [expr {$x1 + $pxl - $opxl}] [expr {$y1 + $pyl - $opyl}]
			$wcan itemconfigure $idi -width [expr {$wim - ($pxl + $pxr)}]
			$wcan itemconfigure $idi -height [expr {$him - ($pyl + $pyr)}]
    		    }
		}
	    }
	    -width {

    		set Options($option) $value
		set val [::svgwidget::fpix $wcan $value]
		set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
		if {[info exists idi]} {
			if {[info exists idbg] && $fr == 1} {
			    lassign [$wcan coords $idbg] x1 y1 x2 y2
			    set x2 [expr {$x1 + $val}]
			    $wcan coords $idbg $x1 $y1 $x2 $y2
			} 
		    foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
		    set x2 [expr {$x1 + $val}]
		    $wcan coords $idr $x1 $y1 [expr {$x2 - $strwidth / 2}] $y2
    		    if {[info exists Options(-isvg)]} {
    			set old $Options(-isvg)
    			my config -image "$wcan $Options(-isvg)"
    			$wcan delete $old
    		    } else {
################### с учётом -pad #############################
			foreach {pxl pxr pyl pyr} $Options(-pad) {break}
			set pxl [::svgwidget::fpix $wcan $pxl]
			set pxr [::svgwidget::fpix $wcan $pxr]
			set pyl [::svgwidget::fpix $wcan $pyl]
			set pyr [::svgwidget::fpix $wcan $pyr]
			$wcan itemconfigure $idi $option [expr {$val - ($pxl + $pxr)}]
			my config -pad $Options(-pad)
		    }
		    set x [expr {$x2 + $onemm2px}]
		    set y [expr { ($y1 + $y2) / 2.0}]
		    $wcan coords $idt "$x $y"
		}
	    }
	    -height {

    		set Options($option) $value
		set val [::svgwidget::fpix $wcan $value]
		set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
		if {[info exists idi]} {
			if {[info exists idbg] && $fr == 1} {
			    lassign [$wcan coords $idbg] x1 y1 x2 y2
			    set y2 [expr {$y1 + $val}]
			    $wcan coords $idbg $x1 $y1 $x2 $y2
			} 
		    foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
		    set y2 [expr {$y1 + $val}]
		    $wcan coords $idr $x1 $y1 $x2 [expr {$y2 - $strwidth / 2}]
    		    if {[info exists Options(-isvg)]} {
    			set old $Options(-isvg)
    			my config [list -image "$wcan $Options(-isvg)"]
    			$wcan delete $old
    		    } else {
################### с учётом -pad #############################
			foreach {pxl pxr pyl pyr} $Options(-pad) {break}
			set pxl [::svgwidget::fpix $wcan $pxl]
			set pxr [::svgwidget::fpix $wcan $pxr]
			set pyl [::svgwidget::fpix $wcan $pyl]
			set pyr [::svgwidget::fpix $wcan $pyr]
			$wcan itemconfigure $idi $option [expr {$val - ($pyl + $pyr)}]
			my config -pad $Options(-pad)
		    }
		    foreach {x1 y1 x2 y2} [$wcan coords $idr] {break}
		    set x [expr {$x2 + $onemm2px}]
		    set y [expr { ($y1 + $y2) / 2.0}]
		    $wcan coords $idt "$x $y"
		}
	    }
	    press {
		;
	    }
    	    default {
    		puts "ibutton:Bad option $option"
    	    }
        }
    }
  }

  destructor {
    if {[winfo exists $wcan]} { 
	foreach it "idt idr idor idm idi Options(-isvg)" {
	    if {[info exist $it]} {
    		$wcan delete [set [set it]]
	    }
	}

	if {$fr} {
	    ::svgwidget::flushgrad $wcan
	    destroy $wcan
	}
    }
  }
}
#################### Подмешиваемые классы
set ::copycanitem {
  method copyItem {canv item x0 y0} {
    set command ""
    lappend command $wcan create
    set type [$canv type $item]
    if {$type == ""} {
	error "copycanitem: Bad svg image=$type, value=\"$canv $item\""
    }
    if {$type == "group"} {
	return [my copyGroup $canv $item $x0 $y0]
    }
    set grnew [$wcan create group]
    lappend command $type
    lappend command [$canv coords $item]
#Читаем аттрибуты
    set options [list]
    foreach conf [$canv itemconfigure $item] {
	if {[lindex $conf 0] == "-matrix"} {continue}
	if {[lindex $conf 0] == "-parent"} {continue}
	if {[lindex $conf 0] == "-tags"} {continue}
	set default [lindex $conf 3]
	set value [lindex $conf 4]
	if {[lindex $conf 0] == "-fill" && [string first "gradient" $value] == 0} {
	    set value [::svgwidget::cloneGrad $canv $value $wcan]
    	    lappend options [lindex $conf 0] $value
	} elseif {[string compare $default $value] != 0} {
    	    lappend options [lindex $conf 0] $value
	}
    }
#  return $options
############
#    eval lappend command [getObjectOptions $utagORid $flag]
#puts "options=$options"
#    lappend command "[lindex $options 0]"
    lappend command {*}$options
#puts "COMMAND=$command"
    set copytag [{*}$command]
#Создаем объект и ставим в нужное место
    if {$copytag == ""} {return -1}
#Добавить tags
    set btag "canvasb[string range [self] [expr {[string last "::" [self]] + 2}] end]"

    $wcan itemconfigure $copytag -tags [list $type obj $canvasb $btag [linsert $btag end frame] utag$copytag]
    $wcan itemconfigure $copytag -parent $grnew
    foreach {x1 y1 x2 y2} [$wcan bbox $grnew] {break}
    
    set dx [expr { [::svgwidget::fpix $wcan $x0] - $x1}] 
    set dy [expr { [::svgwidget::fpix $wcan $y0] - $y1}]

    $wcan move $copytag $dx $dy

    foreach {x1 y1 x2 y2} [$wcan bbox $grnew] {break}
    set dx0 [expr {$x0 - $x1 }]
    set dy0 [expr {$y0 - $y1 }]
    if {$tkpath == "::tkp::canvas"} {
	$wcan itemconfigure $copytag -m [list {1 0} {0 1} "[set dx0] [set dy0]"]
    } else {
	$wcan itemconfigure $copytag -m "1 0 0 1 [set dx0] [set dy0]"
    }


#    $wcan itemconfigure $copytag -m [list {1 0} {0 1} "[set dx0] [set dy0]"]
#    $wcan move $copytag $dx0 $dy0

    return $grnew

  }
  method copyGroup {canv group x0 y0} {
    if {[$canv type $group] != "group"} {
	return -1
    }
    set grnew [$wcan create group]
    foreach item [$canv children $group] {

	set command ""
	lappend command $wcan create
	set type [$canv type $item]
	if {$type == ""} {
	    puts "copyGroup: Bad svg group=$group item=$item canv=$canv wcan=$wcan"
	    continue
	}
	lappend command $type
	lappend command [$canv coords $item]
#Читаем аттрибуты
	set options [list]
	foreach conf [$canv itemconfigure $item] {
#	    if {[lindex $conf 0] == "-matrix"} {continue}
	    if {[lindex $conf 0] == "-tags"} {continue}
	    if {[lindex $conf 0] == "-parent"} {continue}
	    set default [lindex $conf 3]
	    set value [lindex $conf 4]
	    if {[lindex $conf 0] == "-fill" && [string first "gradient" $value] == 0} {
		set value [::svgwidget::cloneGrad $canv $value $wcan]
    		lappend options [lindex $conf 0] $value
	    } elseif {[string compare $default $value] != 0} {
    		lappend options [lindex $conf 0] $value
	    }
	}
	lappend command {*}$options -parent $grnew
#Создаем объект
	set copytag [{*}$command]
	if {$copytag == ""} {return -1}
#Добавить tags
	set btag "canvasb[string range [self] [expr {[string last "::" [self]] + 2}] end]"

	$wcan itemconfigure $copytag -tags [list $type obj $canvasb $btag [linsert $btag end frame] utag$copytag]
    }
#Ставим группу в нужное место
    foreach {x1 y1 x2 y2} [$wcan bbox $grnew] {break}
    set dx [expr { [::svgwidget::fpix $wcan $x0] - $x1}] 
    set dy [expr { [::svgwidget::fpix $wcan $y0] - $y1}]

    foreach {x1 y1 x2 y2} [$wcan bbox $grnew] {break}
    set dx0 [expr {$x0 - $x1 }]
    set dy0 [expr {$y0 - $y1 }]
    if {$tkpath == "::tkp::canvas"} {
	$wcan itemconfigure $grnew -m [list {1 0} {0 1} "[set dx0] [set dy0]"]
    } else {
	$wcan itemconfigure $grnew -m "1 0 0 1 [set dx0] [set dy0]"
    }

    return $grnew
  }

}
oo::define ibutton {
    eval $::copycanitem
}
oo::define cbutton {
    eval $::copycanitem
}

set ::methfonGradAll {
  method fonGradAll {} {
#Пересчёт фона потомков: клон градиента (fonGrad) или fon (скриншот).
#Вызывается из onConfigure, -fillnormal, -fillopacity и manager.
#Защита gradlock от повторного входа (реентерабельность через update/события).
    variable gradlock
    if {[info exists gradlock] && $gradlock} {return}
    if {![info exists idr] || $fr != 1 || ($tbut != "frame" && $tbut != "clframe")} {return}
    set gradlock 1
    if {[catch {
	set value [my config -fillnormal]
	set opac [my config -fillopacity]
	if {[string first "gradient" $value] != -1} {
	    foreach z2 [my slavesoo] {
		if {[info command $z2] == ""} {continue}
		if {![::svgwidget::fonGrad [self] $z2]} {
		    $z2 fon
		} else {
#Клон применён: убираем leftover fon-слои (остались от opacity<1)
		    ::svgwidget::delfon [$z2 canvas]
		    [$z2 canvas] delete fon
		}
		if {[$z2 type] == "frame" || [$z2 type] == "clframe"} {
		    $z2 fonGradAll
		}
	    }
	} elseif {$value == "" || ($opac >= 0.0 && $opac < 1.0)} {
#Окно на передний план!!!
	    foreach z2 [my slavesoo] {
		if {[info command $z2] == ""} {continue}
#		$z2 fon
		$z2 config -bgopacity $opac
		if {[$z2 type] == "frame" || [$z2 type] == "clframe"} {
		    $z2 fonGradAll
		}
	    }
	} else {
	    foreach z2 [my slavesoo] {
		if {[info command $z2] == ""} {continue}
		::svgwidget::delfon [$z2 canvas]
		[$z2 canvas] delete fon
		if {$value != ""} {
		    $z2 config -background $value
		}
	    }
	}
    } err]} {
	set gradlock 0
	error $err
    }
    set gradlock 0
  }
}


set ::methodman {
  method changestrwidth {{strw -1}} {
    if {![info exist idr]} {
	return
    }
#Текущая толшина строки
    set tsw [$wcan itemcget $idr -strokewidth]
#Требуемая толшина строки
    if {$strw == -1} {
	set nst [::svgwidget::fpix $wcan $Options(-strokewidth)]
    } else {
	set nst [::svgwidget::fpix $wcan $strw]
    }
    if {$wclass == "mbutton"} {
	return
    }
#puts "changestrwidth tsw=$tsw nst=$nst"
    if {$tsw == $nst} {
	return
    }
#Восстанавливаем начальные координаты прямоугольника
    foreach {x0 y0 x1 y1} [$wcan coords $idr] {break}
    set wtstr [$wcan itemcget $idr -strokewidth]
#puts "changestrwidth nst=$nst x0=$x0 y0=$y0 x1=$x1 y1=$y1 wtstr=$wtstr"
    set wtstr [expr {$wtstr / 2.0}]

    set x0 [expr {$x0 - $wtstr}]
    set y0 [expr {$y0 - $wtstr}]
    set x1 [expr {$x1 + $wtstr}]
    set y1 [expr {$y1 + $wtstr}]
#Вычисляем новые координаты
    set nst1 [expr {$nst / 2.0}]
    set x0 [expr {$x0 + $nst1}]
    set y0 [expr {$y0 + $nst1}]
    set x1 [expr {$x1 - $nst1}]
    set y1 [expr {$y1 - $nst1}]
#Выставляем прямоугольник
    $wcan coords $idr $x0 $y0 $x1 $y1
    if {[winfo manager $wcan] != "UXTY"} {
	if {!$Options(press)} {
	    $wcan itemconfigure $idr -strokewidth $nst
	}
    }
  }
 
  method manager {type args} {
#puts "MANAGER wcan=$wcan fr=$fr type=$type args=$args"
    if {$fr == 0} {
	return
    }
    if {$wclass == "mbutton"} {
	lassign [$wcan bbox [my tag]] xm0 ym0 xm1 ym1
	$wcan configure -width [expr {$xm1}] -height [expr {$ym1 - abs($ym0)}]
    }
    if {$wclass == "cmenu"} {
	lassign [$wcan bbox [[lindex [my menulist] 0] tag]] xm0 ym0 xm1 ym1
	$wcan configure -width [expr {$xm1}] -height [expr {$ym1 - abs($ym0)}]
	    set Options(-state) "normal"
    }
    if {[winfo manager $wcan] == ""} {
	    $type $wcan {*}[lindex $args 0]
	    lower $wcan
	    update
    }
    ::svgwidget::delfon $wcan
    if { $type == "place"} {
	my fon
    }
    set tbut [my type]
    if {[my type] != "cmenu" && ($tbut == "clframe" || $tbut == "frame" ) && $fr == 1} {
	set value [my config -fillnormal]
	if {[string first "gradient" $value] != -1} {
	    my fonGradAll
	} else {
	    if {$type != "place"} {
		foreach z2 [my slaves] {
#puts "MANAGER: z2=$z2 delete"
		    $z2 delete fon
		    $z2 configure -background $value
		}
	    }
	}
	raise $wcan 
    }
    update
    if {$tbut == "clframe" || $tbut == "frame" || $tbut == "cmenu"} {
	if {$tbut == "cmenu"} {
	    set sloo [my menulist]
	} else {
	    set sloo [my slavesoo]
	}
	foreach zxz $sloo {
	    if {[info command $zxz] == ""} {
		continue
	    }
	    set tbut1 [$zxz type]
	    if {$tbut1 == "radio" || $tbut1 == "check"} {
		if {![catch {$zxz config -variable} bvar]} {
		    set ind1 [string first "(" $bvar]
		    set ind2 [string last ")" $bvar]
		    if {$ind1 == -1 || $ind2 == -1 || $ind1 > $ind2} {
			global $bvar
		    } else {
			global [string range $bvar 0 $ind1-1]
		    }
		    set [set bvar] [set [set bvar]]
		}
	    }
	}
    }
    if {$fr == 1 && ($tbut == "radio" || $tbut == "check")} {
	if {![catch {my config -variable} bvar]} {
	    set ind1 [string first "(" $bvar]
	    set ind2 [string last ")" $bvar]
	    if {$ind1 == -1 || $ind2 == -1 || $ind1 > $ind2} {
		global $bvar
	    } else {
		global [string range $bvar 0 $ind1-1]
	    }
	    set [set bvar] [set [set bvar]]
	}
    }
  }
#Какие svg-щбъекты размещены в окне текущего svg-щбъекта
  method slavesoo {} {
    set man [winfo manager $wcan]
    if { $man == ""} {
	return ""
    }
#    return [$man slaves $wcan]
#Возврат дочерних объектов
#Дочерние окна
    set slaves [pack slaves $wcan]
    append slaves " [grid slaves $wcan]"
    append slaves " [place slaves $wcan]"

#Все svg-объекты
    set allobj ""
    foreach {wdclass} "cbutton ibutton mbutton cmenu cframe" {
	set listoo -1
	set listoo [info class instances $wdclass]
	foreach {oo} $listoo {
	    foreach ww $slaves {
		if {[$oo canvas] == $ww } {
		    lappend allobj $oo
		}
	    }
	}
    }
    return $allobj
  }

#Какие окна размещены в этом окне
  method slaves {} {
    set man [winfo manager $wcan]
    if { $man == ""} {
	return ""
    }
    set slaves [pack slaves $wcan]
    append slaves " [grid slaves $wcan]"
    append slaves " [place slaves $wcan]"
    return $slaves
  }
#В каком окне размешено текущее окно
  method islocate {} {
    set man [winfo manager $wcan]
    if { $man == ""} {
	return ""
    }
    set pars [$man info $wcan]
    set lwin ""
    set ind [lsearch $pars "-in"]
    if {$ind > -1} {
	incr ind
	set lwin [lindex $pars $ind]
    }
    return $lwin
  }

 method fon {} {
    ::svgwidget::delfon $wcan
    update
    set rx [winfo rootx $wcan]
    set ry [winfo rooty $wcan]

    set wb [winfo width $wcan]
    set hb [winfo height $wcan]

#puts "MANAGER COORDS type=$type rx=$rx ry=$ry wb=$wb hb=$hb args=$args"
    set mm [winfo manager $wcan]
    if {$mm == ""} {
	return
    }
    array unset ii
    array set ii [$mm info $wcan]
    if {$ii(-in) == [winfo parent $wcan] && $mm != "place"} {
#puts "FON: окно дочернее. Прозразность невозможна"
	return
    }

    set rwin [winfo toplevel $wcan]
    if {[tk windowingsystem] != "win32"} {
	set most [wm attributes $rwin -topmost]
	if {$most == 0} {
	    wm attributes $rwin -topmost 1
    	    update
	}
    }
    lower $wcan
    set cc [my slaves]
    if {$cc != ""} {
	foreach slave "$cc" {
	    if {[winfo parent $slave] != $wcan} {
	        lower $slave $wcan
		update
	    }
	}
    }
    update
#Окно на передний план!!!
    after 30
#Скриншот без кнопки
    set screencan [image create photo -width $wb -height $hb]
#Делаем скриншот нужного widget
#Создаём картинку виджета $y - 2 ???
    if {[info command ::tkp::loupe] == ""} {
	loupe $screencan [expr {$rx + $wb / 2}] [expr {$ry + $hb / 2}] $wb $hb
    } else {
	::tkp::loupe $screencan [expr {$rx + $wb / 2}] [expr {$ry + $hb / 2}] $wb $hb
    }

#Сождаём фон из картинки
    ::svgwidget::delfon $wcan
    set fon [$wcan create [set pimage] 0 0 -image $screencan -anchor nw  -tags {fon} ]
    $wcan lower $fon
    if {[info exist idbg]} {
	$wcan lower $idbg
    }

    if {[tk windowingsystem] != "win32"} {
	if {$most == 0} {
	    wm attributes $rwin -topmost 0
    	    update
	}	
    }
    update
    raise $wcan 
    update
#puts "islocate $cc"
    if {$cc != ""} {
	foreach slave "$cc" {
	    if {[winfo parent $slave] != $wcan} {
	        raise $slave $wcan
		update
	    }
	}
	update
    }
 }

  method place {args} {
    append args " -bordermode outside"
#ДОДЕЛАТЬ!!! my config methodplace может не работать - не всегда есть
    if {([my class] == "cmenu" && [my methodplace] == "window") || ([my class] == "mbutton" && [my methodplace] == "window")} {
set Options(-state) "normal"
	set ind [lsearch $args "-x"]
	if {$ind > -1} {
	    incr ind
	    set rx [winfo pixels $wcan [lindex $args $ind]]
	}
	set ind [lsearch $args "-y"]
	if {$ind > -1} {
	    incr ind
	    set ry [winfo pixels $wcan [lindex $args $ind]]
	}

	set mtop [winfo toplevel [my canvas]]
	pack [my canvas] -side top -anchor nw
	wm geometry $mtop +$rx+$ry
	if {[my class] == "cmenu"} {
	    set mtag [[lindex [my menulist] 0] tag]
	} else {
	    set mtag [my tag]
	}
	lassign [[my canvas] bbox $mtag] x1 y1 x2 y2
	set wid [expr {$x2 - $x1}]
	set hei [expr {$y2 - $y1}]
#Скриншот под меню
	set screenwin [image create photo -width $wid -height $hei]
	if {[info command ::tkp::loupe] == ""} {
	    loupe $screenwin [expr {$rx + $wid / 2}] [expr {$ry + $hei / 2}] $wid $hei
	} else {
	    ::tkp::loupe $screenwin [expr {$rx + $wid / 2}] [expr {$ry + $hei / 2}] $wid $hei
	}
	set wc [my canvas]
	::svgwidget::delfon $wc
	set wfon [$wc create [set pimage] 0 0 -image $screenwin -anchor nw  -tags {fon} ]

	wm state $mtop normal
	if {[tk windowingsystem] == "win32"} {
	    wm geometry $mtop +$rx+$ry
	}
	raise $mtop
	if {[my class] == "cmenu"} {
	    $wc lower fon $mtag
	    set  Options(-state) "normal"
	} else {
	    $wc raise fon "$mtag swgbg"
	}
#	bind $mtop <FocusOut> "[self] forget"
#	focus -force $mtop
    } else {
	my manager place $args
	raise $wcan
    }

    if {$wclass == "mbutton" && [info exist Options(-variable)]} {
	vwait $Options(-variable)
	return [set $Options(-variable)]
    }
  }
  method pack {args} {
#puts "MANAGER PACK args=$args"
    my manager pack $args
  }
  method grid {args} {
    my manager grid $args
  }
  method forget { } {
    if {([my class] == "cmenu" && [my methodplace] == "window") || ([my class] == "mbutton" && [my methodplace] == "window") } {
	set mtop [winfo toplevel [my canvas]]
	wm state $mtop withdraw
	if {[my class] == "cmenu"} {
	    set  Options(-state) "hidden"
	}

    } else {
	set man [winfo manager $wcan]
	if {$man != ""} {
	    $man forget $wcan
	}
    }
    if {[my class] == "cmenu"} {
	set  Options(-state) "hidden"
    }

  }
  method class {} {
    return $wclass
  }
  method refresh {} {
    set man [winfo manager  $wcan]
    if {$man == ""} { return}
    set args [[set man] info $wcan]
    [self] $man {*}$args
  }
  method tag {} {
#Replace method   move 0 0
    return $btag
  }
  method canvastype {} {
    if {$fr == 1} {
	return "unique"
    } else {
	return "shared"
    }
  }
}
oo::define ibutton {
    eval $::methodman
}
oo::define cbutton {
    eval $::methodman
}

set ::methshowmenu {

  method showmenu {} {
#puts "SHOWMENU self=[self] START tag=[my tag]"
#Виджет кнопки меню
    set tlb [winfo toplevel [[self] canvas]]
#Виджет собстаенно  меню 
    set tlm [winfo toplevel [[my config -menu] canvas]]
    set rootx [winfo rootx $wcan]
    set rooty [winfo rooty $wcan]
    set rootxtlb [winfo rootx $tlb]
    set rootytlb [winfo rooty $tlb]
    set btag [my tag]
    set twin [[my config -menu] methodplace]
    update
#    lassign [$wcan bbox $btag] x1m y1m x2m y2m
    lassign [$wcan coords "$btag rect"] x1m y1m x2m y2m

#foreach {x1m y1m x2m y2m} [$wcan bbox $btag] {break}
    set ybut $y1m
#puts "rootx=$rootx rootxtlb=$rootxtlb x1m$x1m"
    set x [expr {int($rootx - $rootxtlb + $x1m)}]
    set y [expr {int($rooty - $rootytlb + $y1m)}]
#puts "SHOWMENU: x=$x y=$y rootx=$rootx rootxtlb=$rootxtlb rooty=$rooty rootytlb=$rootytlb x1m=$x1m y1m=$y1m"
    set wb [expr {int($x2m - $x1m)}]
    set hb [expr {int($y2m - $y1m)}]
#puts "SHOWMEN: btag=$btag wb=$wb hb=$hb"
    set mtag [[lindex [[my config -menu] menulist] 0] tag]
    foreach {x1m y1m x2m y2m} [[[my config -menu] canvas] bbox $mtag] {break}
    set wm [expr {$x2m - $x1m}]
    set hm [expr {$y2m - $y1m}]
#puts "Method showmenu: x1m=$x1m y1m=$y1m x2m=$x2m y2m=$y2m wm=$wm hm=$hm tlb=$tlb tlm=$tlm"
    set direct [[my config -menu] config -direction]
#puts "Method showmenu: self=[self] Options(-menu)=$Options(-menu) menu=[my config -menu] tlb=$tlb tlm=$tlm direct=$direct wb=$wb hb=$hb rootx=$rootx rooty=$rooty twin=$twin"
    if {$tlb == $tlm} {
	set mtype 0
    } else {
	set mtype 1
    }
    set tmen [my config -menu]
    foreach {p1x p2x p3x theight } [$tmen config -tongue] {break}
    set htongue [::svgwidget::fpix [$tmen canvas] $theight]
    set strm [::svgwidget::fpix [$tmen canvas] [$tmen config -strokewidth]]

	switch $direct {
	    up {
		if {$mtype} {
		    set rootx [expr {$rootx - $wm / 2 + $wb / 2}]
		    set rooty [expr {$rooty + $hb}]
		} else {
		    set x [expr {$x - $wm / 2 + $wb / 2}]
		    set y [expr {$y + $hb}]
		}
	    }
	    down {
		if {$mtype} {
		    set rootx [expr {$rootx - $wm / 2 + $wb / 2}]
		    set rooty [expr {$rooty - $hm + $htongue}]
		} else {
		    set x [expr {$x - $wm / 2 + $wb / 2}]
		    if {[[my config -menu] canvastype] != "shared"} {
			set y [expr {$y - $hm + $htongue - $strm}]
		    } else {
			set y [expr {$y - $hm}]
		    }
		}
	    }
	    left {
		if {$mtype} {
		    set rootx [expr {$rootx + $wb}]
		    if {$twin == "window"} {
			set rooty [expr {$rooty + $ybut  + $hb / 2 - 1 * $hm / 2}]
		    } else {
			set rooty [expr {$rooty + $hb}]
		    }
		} else {
		    set x [expr {$x + $wb}]
		    set y [expr {$y + $hb / 2 - $hm / 2}]
		}
	    }
	    right {
		if {$mtype} {
		    set rootx [expr {$rootx - $wm + $htongue}]
		    if {$twin == "window"} {
			set rooty [expr {$rooty + $ybut +  $hb / 2 -  $hm / 2}]
		    } else {
			set rooty [expr {$rooty + $hb}]
		    }
		} else {
		    if {[[my config -menu] canvastype] != "shared"} {
			set x [expr {$x - $wm + $htongue - $strm}]
		    } else {
			set x [expr {$x - $wm}]
		    }
		    set y [expr {$y + $hb / 2 - $hm / 2}]
		}
	    }
	    default {
			error "Method showmenu: Bad direction=$direct"
	    }
	}
	set sttlb 0
	
	if {$mtype} {
	  set rootx [expr {int($rootx)}]
	  set rooty [expr {int($rooty)}]
#puts "Method showmenu  1: mtype=$mtype tlm=$tlm STATE $tlm=[wm state $tlm] SELF=[self]"
	  if {[wm state $tlm] != "normal"} {
	    [my config -menu] place -x $rootx -y $rooty
	    set wmenu [winfo toplevel [[my config -menu] canvas]]
	    set bbb [[my config -menu] menuhide 0]
	    set tlb [winfo toplevel $wcan]

		bind $wmenu <FocusOut> [list apply {{win tlb menu} {
			if {$win ne $tlb && [info command $menu] ne ""} {
				$menu menuhide
			}
		}} %W $tlb [$bbb config -menu]]

#	    focus -force [winfo toplevel [[$bbb config -menu] canvas]]

	    place forget [[my config -menu] canvas]
	    pack [[my config -menu] canvas] -side top -anchor nw
	    wm geometry $tlm +$rootx+$rooty
	    set tlb [winfo toplevel $wcan]

	    set ptlb [winfo toplevel $tlb]
	    if {$ptlb == ""} {
		set ptlb $tlb
	    }
	    set ptlbw $ptlb
	    set bbb [self]
	    update
	    set idbut [[$bbb config -menu]  menuhide 0]
	    set ptlb [winfo toplevel [$idbut canvas]]
	    set ptlbw $ptlb
	    if {[tk busy status $ptlb]} {
		set sttlb 1
	    } else {
		tk busy hold $ptlb
		if {$ptlb == "." } {
		    set wbm ""
		} else {
		    set wbm $ptlb
		}
#puts "wbm=$wbm wbm1=$wbm1 bm1=$bm1 self=[self]"
		bind ${wbm}._Busy <ButtonRelease> [list [$bbb config -menu] menuhide]
	    }
	    set brel ""
	    lassign [split [wm geometry $tlm] "+"]  wh rx ry
#puts "WFrom tlm=$tlm wh=$wh rx=$rx ry=$ry"
	    set mfin [lindex [[my config -menu] menulist] 0]
	    set mtag [$mfin tag]
	    lassign [[$mfin canvas] bbox $mtag] x1 y1 x2 y2
	    set wid [expr {$x2 + $x1}]
	    set hei [expr {$y2 + $y1}]
#Скриншот под меню
	    set screenwin [image create photo -width $wid -height $hei]
	    if {[info command ::tkp::loupe] == ""} {
		loupe $screenwin [expr {$rx + $wid / 2}] [expr {$ry + $hei / 2}] $wid $hei
	    } else {
		::tkp::loupe $screenwin [expr {$rx + $wid / 2}] [expr {$ry + $hei / 2}] $wid $hei
	    }
	    set wc [[my config -menu] canvas]
	    $wc delete "fon"
	    set wfon [$wc create [set pimage] 0 0 -image $screenwin -anchor nw  -tags {fon} ]
	    $wc lower $wfon
#puts "WFON wc=$wc width=$wid height=$hei rx=$rx ry=$ry"
	    wm state $tlm normal
	    raise $tlm
	  } else {
	    wm state $tlm "withdraw"
	    bind [set tlm] <FocusOut> {}
	  }
	    return "$rootx $rooty"
	} elseif {[[my config -menu] canvastype] == "shared"} {
#Координаты кнопки
#puts "SHOWMENU: RETURN shared rootx=$rootx rooty=$rooty x=$x y=$y"
	    set cc [[my config -menu] canvas]
	    set rx [winfo rootx $cc]
	    set ry [winfo rooty $cc]
	    set trx [winfo rootx [winfo toplevel $cc]]
	    set try [winfo rooty [winfo toplevel $cc]]
	    return "[expr {$x - ($rx - $trx)}] [expr {$y - ($ry - $try)}]"
	} else {
#puts "Method showmenu  2: mtype=$mtype"
		if {[my config -displaymenu] == "enter"} {
		    set tbind "<Enter>"
		} else {
		    set tbind "<ButtonRelease>"		
		}

	    if {[tk busy status $tlb]} {
		set sttlb 1
		set tlbw [winfo toplevel $tlb]
		if {$tlbw != $tlb ||  $tlb == "."} {
		    set brel "[bind [set tlb]_Busy $tbind]"
		} else {
		    set brel "[bind [set tlb]._Busy $tbind]"
		}
	    } else {
		set bbb [self]
			    set idbut [[$bbb config -menu]  menuhide 0]
	    set ptlb [winfo toplevel [$idbut canvas]]
	    set ptlbw $ptlb
	    if {[tk busy status $ptlb]} {
		set sttlb 1
	    } else {
		tk busy hold $ptlb
		if {$ptlb == "." } {
		    set wbm ""
		} else {
		    set wbm $ptlb
		}
#puts "wbm=$wbm wbm1=$wbm1 bm1=$bm1 self=[self]"
		bind ${wbm}._Busy <ButtonRelease> [list [$bbb config -menu] menuhide]
	    }

		tk busy hold $tlb
#		raise [my canvas]
		set brel ""
	    }
	    if {[place info [[my config -menu] canvas]] == ""} {
		set oom [my config -menu]
#puts "Method showmenu  3: oom=$oom"
		set clm [$oom class]
		$oom place -x $x -y $y
		raise [$oom canvas]
		if {[info class instances $clm $oom] == ""} {
		    return "-1 -1"
		}
		set winm [[my config -menu] canvas]
		set bconf [bind [set tlb] <Configure>]
		set tlbw [winfo toplevel $tlb]
		lappend ::svgwidget::treemenu $winm
		set ::svgwidget::treemenu [lsort -unique $::svgwidget::treemenu]

	    } else {
#puts "SHOWMNU bиз normal в hidden: SELF=[self] wcan=$wcan canvastype=[[my config -menu] canvastype] place=[[my config -menu] config -place] "
		set oom [my config -menu]
		$oom config -state hidden
	    }
#puts "SHOWMENU: RETURN unique rootx=$rootx rooty=$rooty x=$x y=$y"
	    return "$x $y"
	}
  }
}
set ::methscaleGroup {
  method scaleGroup {w h} {
    set onemm2px [winfo pixels $wcan 5m]
    set wxc [::svgwidget::fpix $wcan $w]
    set hyc [::svgwidget::fpix $wcan $h]
    if {$wxc < $onemm2px || $hyc < $onemm2px} {
	return
    }

    if {![info exist Canv(W)]} {
	set Canv(W) [winfo width $wcan]
	set Canv(H) [winfo height $wcan]
	set Canv(X) [winfo rootx $wcan]
	set Canv(Y) [winfo rooty $wcan]
	set Canv(X1) [expr {$Canv(X) + $Canv(W)}]
	set Canv(Y1) [expr {$Canv(Y) + $Canv(H)}]
	set Canv(xscale) 1
	return
    }
    if {[$wcan bbox "canvasb"] == "" } {
	return
    }
    set onemm2px [::svgwidget::fpix $wcan 1m]
   foreach id "[$wcan find withtag canvasb] [$wcan find withtag canvasi] [$wcan find withtag boxText]" {
      set type [$wcan type $id]
#puts "Canvasb id=$id type=$type"
      if {$type == "group"} {
	continue
      }
      if {[catch {$wcan itemcget $id -fontsize} result]==0} {
	    set u $id
            set FontS($u,fontsize) $result
      }
    }
#Ловим перемещение
    if {$Canv(X) != [winfo rootx $wcan] && $Canv(Y) != [winfo rooty $wcan] && $Canv(X1) != [expr {[winfo rootx $wcan] + [winfo width $wcan]}] && $Canv(Y1) != [expr {[winfo rooty $wcan] + [winfo height $wcan]}]} {
	if {$Canv(H) == $h && $Canv(W) == $w} {
	    set Canv(X) [winfo rootx $wcan]
	    set Canv(Y) [winfo rooty $wcan]
	    set Canv(W) [winfo width $wcan]
	    set Canv(H) [winfo height $wcan]
	    set Canv(X1) [expr {$Canv(X) + $Canv(W)}]
	    set Canv(Y1) [expr {$Canv(Y) + $Canv(H)}]
	    return
	}
    }

    set bbox [$wcan bbox "canvasb"]
    set BBox(x1) [lindex $bbox 0]
    set BBox(y1) [lindex $bbox 1]
    set BBox(x2) [lindex $bbox 2]
    set BBox(y2) [lindex $bbox 3]
    set BBox(action) ""
#Scale через canvasb
    set dw [expr {$w - $Canv(W)}]
    set dh [expr {$h - $Canv(H)}]
    set xScaleW [expr {($BBox(x2) - $BBox(x1) + $dw) * 1.0 / ($BBox(x2) - $BBox(x1))}]
    set yScaleW [expr {($BBox(y2) - $BBox(y1) + $dh) * 1.0 / ($BBox(y2) - $BBox(y1))}]

    set x1 [winfo width $wcan]
    set y1 [winfo height $wcan]
    set x [winfo rootx $wcan]
    set y [winfo rooty $wcan]

    set Canv(H) $h
    set Canv(W) $w
    set Canv(X) [winfo rootx $wcan]
    set Canv(Y) [winfo rooty $wcan]
    set Canv(X1) [expr {$Canv(X) + $Canv(W)}]
    set Canv(Y1) [expr {$Canv(Y) + $Canv(H)}]
    set BBox(action) se

    set xOrigin $BBox(x1)
    set yOrigin $BBox(y1)
    set xScale $xScaleW
    set yScale $yScaleW

   set Canv(xscale) $xScale

   foreach id "[$wcan find withtag canvasb] [$wcan find withtag canvasi] [$wcan find withtag boxText]" {
        set type [$wcan type $id]
#puts "Canvasb id=$id type=$type  xScale=$xScale yScale=$yScale"
	set idgr [$wcan itemcget $id -parent]
	if {[lindex [$wcan itemcget $idgr -tag] 0] == "isvg"} {
		continue
	}

      if {$type == "group"} {
    	    set taggr [$wcan itemcget $id -tag]
    	    if {[lindex $taggr  0] != "isvg"} {
    		continue
    	    }
    	    set objgr "::oo::[string range [lindex $taggr  3] 7 end-5]"
    	    if {[$objgr type] == "ibutton"} {
    		set padgr [$objgr config -pad]
    	    } else {
    		set padgr [$objgr config -ipad]
    	    }
	    foreach {pxl pxr pyl pyr} $padgr {break}
	    set pxl [expr {[::svgwidget::fpix $wcan $pxl] * $xScale }]
	    set pxr [expr {[::svgwidget::fpix $wcan $pxr] * $xScale }]
	    set pyl [expr {[::svgwidget::fpix $wcan $pyl] * $yScale }]
	    set pyr [expr {[::svgwidget::fpix $wcan $pyr] * $yScale }]
    	    if {[$objgr type] == "ibutton"} {
		$objgr config -pad "$pxl $pxr $pyl $pyr"
    	    } else {
;
#		$objgr config -ipad "$pxl $pxr $pyl $pyr"
    	    }

    	    set gtag [lindex [lindex  [$wcan itemcget $id -tag] 4] 0]
    	    foreach {rx1 ry1 rx2 ry2} [$wcan bbox "$gtag rect"] {break}
    	    set scalex $xScale
    	    set scaley $yScale
#Изменение размеров - ширины и высоты
#Используется пакет tkpath
	if {$tkpath == "::tkp::canvas"} {
	    foreach {width height xy} [$wcan itemcget $id -matrix] {
		foreach {w1 w0} $width {
		    set w1 [expr {$w1 * $scalex}]
		}
		foreach {h0 h1} $height {
		    set h1 [expr {$h1 * $scaley}]
		}
		$wcan itemconfigure $id -matrix [list "$w1 $w0" "$h0 $h1" "$xy"]
	    }
	    if {[$wcan bbox $id] != ""} {
    		foreach {snx1 sny1 snx2 sny2} [$wcan bbox $id] {break}
#Перемещение по x и y
		foreach {width height xy} [$wcan itemcget $id -matrix] {
		    foreach {x y} $xy {
			set x [expr {$x + $rx1 - $snx1 + $pxl }]
			set y [expr {$y + $ry1 - $sny1 + $pyl}]
		    }
		    $wcan itemconfigure $id -matrix [list "$width" "$height" "$x $y"]
		}
	    }
	} else {
#Для пакета tko
	    if {[$wcan bbox $id] != ""} {
    		foreach {snx1 sny1 snx2 sny2} [$wcan bbox $id] {break}
		lassign [$wcan itemcget $id -matrix]  w1 w0 h0 h1 x y
		set w1 [expr {$w1 * $scalex}]
		set h1 [expr {$h1 * $scaley}]
		set x [expr {$x + $rx1 - $snx1 + $pxl }]
		set y [expr {$y + $ry1 - $sny1 + $pyl}]
		$wcan itemconfigure $id -matrix "$w1 $w0 $h0 $h1 $x $y"		
	    }
	}
	
	continue
      }
      
      if {[catch {$wcan itemcget $id -strokewidth} result]==0} {
	set stw [$wcan itemcget $id -strokewidth]
#        $wcan itemconfigure $id -strokewidth [expr {$stw * $yScale * $xScale}]
        $wcan itemconfigure $id -strokewidth [expr {$stw * sqrt($xScale * $yScale)}]      
      }

      if {$type != [set pimage] && $type != "polyline" && $type != "path"} {
#puts "wcan=$wcan scale id=$id xOrigin=$xOrigin yOrigin=$yOrigin xScale=$xScale yScale=$yScale"
	    if {$xScale != 0 && $yScale != 0} {
		$wcan scale $id $xOrigin $yOrigin $xScale $yScale
		if {$type == [set ptext]} {
    		    $wcan coords $id [$wcan coords $id]
    		}
    	    }
      } elseif {$type == "polyline" || $type == "path"} {
	    set st [$wcan itemcget $id -startarrow]
	    set et [$wcan itemcget $id -endarrow]
	    set aw [$wcan itemcget $id -startarrowwidth]
	    set al [$wcan itemcget $id -startarrowlength]
	    set af [$wcan itemcget $id -startarrowfill]
	
	    $wcan itemconfigure $id -startarrow 0
	    $wcan itemconfigure $id -endarrow 0
	    if {$xScale != 0 && $yScale != 0} {
		$wcan scale $id $xOrigin $yOrigin $xScale $yScale
		$wcan itemconfigure $id  -startarrow $st -startarrowlength [expr {$al * $xScale}] -startarrowwidth [expr {$aw * $yScale}] 
		$wcan itemconfigure $id -endarrow $et -endarrowlength [expr {$al * $xScale}] -endarrowwidth [expr {$aw * $yScale}]
	    }
      }
#Добавить в tksvgpaint
#      if {$type == "prect"} { }
      if {$type == [set prect]} {
	set rx [$wcan itemcget $id -rx]
	set ry [$wcan itemcget $id -ry]
	$wcan itemconfigure $id -rx [expr {$rx * $xScale}] -ry [expr {$ry * $yScale}]
#Сюда вставим обработку entry
	set tagr [$wcan itemcget $id -tags]
	set centry [lsearch $tagr "centry"]
	if {$centry == -1} {
	    set centry [lsearch $tagr "cspin"]
	}
	if {$centry == -1} {
	    set centry [lsearch $tagr "ccombo"]
	}
	if {$centry > -1} {
	    set obj [string range [lindex $tagr 3] 7 end]
	    set sto [$wcan itemcget [lindex $tagr 5] -state]
	    if {$sto != "hidden"} {
		foreach {rx0 ry0 rx1 ry1} [$wcan coords [lindex $tagr 5]] {
#			puts "TAGS=$tagr obj=$obj"
		    place configure $wcan.entry$obj -width [expr {$rx1 - $rx0 - $onemm2px * 4}] -height [expr {$ry1 - $ry0 - $onemm2px * 2 }] -y [expr {$ry0 + $onemm2px  }] -x [expr {$rx0 + $onemm2px * 2 }]
		}
	    }
	}
      }
#      if {$type == "pimage"} { }
      if {$type == [set pimage]} {
#puts "PIMAGE id=$id"
	set name [$wcan itemcget $id  -image]
	set anch [$wcan itemcget $id  -anchor]
	set width [image width $name]
	set height [image height $name]
	set reg [$wcan itemcget $id  -srcregion]
	if {$reg == ""} {
	   set yScaleLast 1
	   set xScaleLast 1
	} else {
	    set wreg [lindex $reg 2]
	    set hreg [lindex $reg 3]
	    set wimg [$wcan itemcget $id  -width]
	    set himg [$wcan itemcget $id  -height]
	    if {$wimg == 0} {
		set xScaleLast 1.0
	    } else {
		set xScaleLast [expr {$wimg * 1.0 / $wreg}]
	    }
	    if {$himg == 0} {
		set yScaleLast 1.0
	    } else {
		set yScaleLast [expr {(1.0 * $himg) / (1.0 * $hreg)}]
	    }
	}
	set iwidth [expr {$width * $xScale * $xScaleLast}]
	set iheight [expr {$height * $yScale * $yScaleLast}]
#puts "PIMAGE xScale=$xScale yScale=$yScale xScaleLast=$xScaleLast  yScaleLast=$yScaleLast action=$BBox(action) width=$width height=$height iwidth=$iwidth iheight=$iheight"

	foreach {mx0  my0 mx1 my1} [$wcan bbox $id] {break}
	foreach {xc  yc} [::svgwidget::id2center $wcan $id] {break}

	$wcan itemconfigure $id  -width $iwidth -height $iheight -srcregion [list 0  0  $width $height]

	set tags "[$wcan itemcget $id -tags]"
	set ind [lsearch -regexp "$tags" {^canvasbObj}]
	if {$ind == -1} {
#	    set ind [lsearch -regexp "$tags" {^canvasb::}]
	    set ind [lsearch -regexp "$tags" {^canvasb.}]
	}
	set oid [lindex "$tags" $ind]
	if {[$wcan type "$oid image"] != ""} {
	    foreach {xr yr} [::svgwidget::id2center $wcan "$oid rect"] {break}
	    foreach {xi yi} [::svgwidget::id2center $wcan $id] {break}
	    if {[info exist xr]} {
		$wcan move "$oid image" [expr {$xr - $xi }] [expr {$yr - $yi }]
	    }
	} else {
#puts "PIMAGE=$oid tags=$tags"
	    foreach {xi yi} [$wcan coords "$oid pimage"] {break}
	    foreach {x1 y1 x2 y2} [$wcan coords "$oid rect"] {break}

#Плясать от ipad и side
	    foreach {xr yr} [::svgwidget::id2center $wcan "$oid rect"] {break}
	    foreach {xi yi} [::svgwidget::id2center $wcan $id] {break}
	    foreach {xr yr xr1 yr1} [$wcan coords "$oid rect"] {break}
	    foreach {xi yi xi1 yi1} [$wcan bbox "$oid pimage"] {break}
	    if {[info exist xr]} {
		$wcan move "$oid pimage" [expr {$xr - $xi * $xScale}] [expr {$yr - $yi * $yScale }]
	    }
	} 
    }
#Масштабирования шрифта
    if {[catch {$wcan itemcget $id -fontsize} result]==0} {
#puts "scaleGroup: [lindex [$wcan itemcget $id -tag] 3]"
	set u $id
        set fsize [expr {$FontS($u,fontsize)*$Canv(xscale)}]
        if {$fsize != $result} {
            $wcan itemconfigure $id -fontsize $fsize
	}
	set ootag [$wcan itemcget $id -tag]
	if {[lindex $ootag 0] == "boxText"} {
	    set idtag [lindex [lindex $ootag 1] 1]
	} else {
	    set idtag [lindex $ootag 3]
	}
	set obj "[string range $idtag 7 end]"
#puts "scaleGroup: $wcan=$wcan id=$id tag=$ootag OBJ=$obj"
	if {[string range $obj 0 2 ] == "Obj"} {
	    set rid "::oo::$obj"
	} else {
	    set rid "::$obj"
	}
    }
   }
    catch {unset FontS}
  }
  method onConfigure {w h} {
    my scaleGroup $w $h
    my resize $w $h 0
#Клон градиента должен считаться, когда геометрия устоялась. На момент
#<Configure> родителя позиции потомков (winfo rootx/rooty в mapPoint)
#ещё старые — центр клона уезжает на величину сдвига потомка, заметнее
#всего на radial. Откладываем fonGradAll до idle: idle-коллбеки
#выполняются после всех накопившихся событий, включая <Configure>
#потомков. Предыдущий отложенный вызов отменяем — серия Configure
#даёт один пересчёт (заодно меньше churn клонов при ресайзе).
    variable fgaid
    if {[info exists fgaid]} {catch {after cancel $fgaid}}
    set fgaid [after idle [list apply {{o} {catch {$o fonGradAll}}} [self]]]
  }

  method resizeGroup {} {
    bind $wcan <Configure> [list [self] onConfigure %w %h]
  }
}
oo::define ibutton {
    eval $::methshowmenu
    eval $::methscaleGroup
}
oo::define cbutton {
    eval $::methshowmenu
    eval $::methscaleGroup
    eval $::methfonGradAll
}
oo::class create mbutton {
  variable tkpath
  variable ptext
  variable pline
  variable prect
  variable ppolygon
  variable matrix
  variable pimage
#iidt - текст
#idr - прямоугольник вокруг кнопки
#idm - маркер radio/check button
#idbg - прямоугольник для эмуляции -background у холста
#idg - группв, объединяющая idr,idt и $idm
#Переменные для check и radio должны быть глобальными, т.е. начинаться с ::  !!!!!!

  variable wcan
  variable idr
  variable idm
  variable idt
  variable idg
  variable idbg
  variable tbut
  variable cbut
  variable cbut1
  variable sepfe
  variable nexttag
  variable onemm2px
  variable canvasb
  variable btag
  variable Options
  variable wclass
  variable mplace
#fr = 0 кнопки создаются на внешнем холсте
#fr - 1 кнопки создаются на внутреннем холсте для внешнего фрейма
  variable fr
  
  constructor {w {args "-text mbutton"}} {
    if {[catch {package present tko}]}  {
#Используется пакет tkpath
	set tkpath "::tkp::canvas"
	set ptext "ptext"
	set pline "pline"
	set prect "prect"
	set ppolygon "ppolygon"
	set matrix "::tkp::matrix"
	set pimage "pimage"
    } else {
#Используется пакет tko
	set tkpath "::tko::path"
	set ptext "text"
	set pline "line"
	set prect "rect"
	set ppolygon "polygon"
	set matrix "::tko::matrix"
	set pimage "image"
    }
    set mplace "canvas"
    set ind [lsearch $args "-place"]
    if {$ind > -1} {
	incr ind
	set mplace [lindex $args $ind]
    }
    if {$mplace != "canvas" && $mplace != "window"} {
	error "cmanu: bad type=$mplace: must be -place  canvas|window (default canvas)"
    }
#puts "CMENU w=$w mplace=$mplace args=$args"
    if {$mplace == "window"} {
	if {[winfo exists $w]} {
	    error "cmenu: nbutton $w already exist"
	}
	toplevel $w 
	wm state $w withdraw
	wm overrideredirect $w 1
	set w  "[set w][set w]"
    }

    set wcan $w
    set type "msg"
    set ind [lsearch $args "-type"]
    if {$ind > -1} {
	incr ind
	set type [lindex $args $ind]
    }
    set tbut $type
    catch {unset Options}
    set Options(-x) 0
    set Options(-y) 0

    set wclass "mbutton"
    set nexttag 0
    set Options(-place) $mplace
    set Options(-state) normal
    set Options(-width) 4c
    set Options(-height) 1c
    set Options(-strokewidth) 1
    set Options(-direction) $type
    set Options(-strokeopacity) 1.0
    set Options(-fillopacity) 1.0
    set Options(-bgopacity) 1.0
    set Options(-filloverstroke) 0
#    set Options(-variable) ::_mbut
    set Options(-variable) [self]_mbut
#    set ::_mbut ""
    set [set Options(-variable)] ""

    set fr 0
    set canvasb "canvasb"
    set ind [lsearch $args "-strokewidth"]
    if {$ind > -1} {
	incr ind
	set Options(-strokewidth) [lindex $args $ind]
    }
    if {![winfo exists $wcan]} {
#	tkp::canvas $wcan -bd 0 -highlightt 0
	[set tkpath] $wcan -bd 0 -highlightthickness 0
	if {$mplace == "window" } {
	    pack $wcan
	}
	set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
	set cwidth [::svgwidget::fpix $wcan $Options(-width)]
	set cheight [::svgwidget::fpix $wcan $Options(-height)] 
        $wcan configure -bg [[winfo parent $wcan] cget -bg]
#        set Options(-x) $strwidth
#        set Options(-y) $strwidth
        set fr 1
        append canvasb "fr"
    }
    set g4 [$wcan gradient create linear -method pad -units bbox -stops { { 0.00 #ffffff 1} { 1.00 #dbdbdb 1}} -lineartransition {0.00 0.00 0.00 1.00} ]
#puts "MBUTTON fr=$fr costructor: w=\"$w\""
    set defx [::svgwidget::fpix $w 25m]
    set defy [::svgwidget::fpix $w 7m]
    set defrx [::svgwidget::fpix $w 3.5m]
    set defry [::svgwidget::fpix $w 12.5m]
    set twomm2px [::svgwidget::fpix $w 2m]
    set onemm2px [::svgwidget::fpix $w 1m]
    set Options(-fontfamily) $::svgwidget::tfont(-family)
    set Options(-fontweight) $::svgwidget::tfont(-weight)
    set Options(-fontslant) "normal"
#    set Options(-textanchor) "nw"
    set Options(-textanchor) "n"
    set tremm2px [::svgwidget::fpix $w 3m]
#    set Options(-fontsize) "[string range [expr {$::svgwidget::tfont(-size) / $onemm2px}] 0 4]m"
    set Options(-fontsize) $tremm2px

#puts "type=$type args=\"$args\""
#    set Options(-fillnormal) white
    set Options(-fillnormal) $g4
#    set Options(-fillnormal) "#e9eeef"
    set Options(press) 0
    set Options(-fillenter) skyblue

    set Options(-fillpress) green

#    set Options(-stroke) gray40
    set Options(-stroke) #00bcd4

    set  Options(-rx) 2m

    set Options(-tongue) [list 0.45 0.5 0.55 5m]
    switch $type {
	msg -
	yesno {
	    set Options(-text) "Yes\ No"
	    set Options(-fillpress) "##"
	    set Options(-fillenter) "##"
	}
	left -
	right -
	down -
	up {
	
	    set Options(-text) "Callout\ $type"
	}
	none {
	    set Options(-tongue) [list 0.45 0.5 0.55 0]
	    set Options(-text) "Callout\ None"
	    set type "down"
	}
	default {
	    if {$fr == 1} {
		destroy $wcan
	    }
    	    error "mbutton: Unknown type=$type: must be msg, yesno, left, right, down, up, none"
	}
    } 

    set Options(-command) {}
    set btag "canvasb[string range [self] [expr {[string last "::" [self]] + 2}] end]"

    my config $args
    set x1 [::svgwidget::fpix $wcan $Options(-x)]
    set y1 [::svgwidget::fpix $wcan $Options(-y)]
    set strw [::svgwidget::fpix $wcan $Options(-strokewidth)]
    set rx [::svgwidget::fpix $wcan $Options(-rx)]
    set x1 [expr {$x1 + $strw / 2.0}]
    set y1 [expr {$y1 + $strw / 2.0}]
    set Options(-width) [expr {[::svgwidget::fpix $wcan $Options(-width)] - $strw}]
    set Options(-height) [expr {[::svgwidget::fpix $wcan $Options(-height)] - $strw}]
    lassign $Options(-tongue) p1x p2x p3x theight
    set htongue [::svgwidget::fpix $wcan $theight]

    if {$Options(-text) != "" } {
#Размеры текста
	lassign [my btext "$Options(-text)"] bwt bht
	if {$type == "msg" || $type == "yesno"} {
	    set hyesno [::svgwidget::fpix $wcan "8m"]
	    if {$type == "msg"} { 
		lassign [my btext "  Yes  "] bwtb bhtb
	    } else {
		lassign [my btext " Yes   _No_"] bwtb bhtb
	    }
	    set bwtb [expr {$bwtb + 4 * $onemm2px + 2 * $rx}]
	    if {$bwtb > $bwt} {
		set bwt $bwtb
	    } 
	    set bht [expr {$bht + $hyesno + 3 * $strw + 2 * $rx}]
	} else {
	    set bwt [expr {$bwt + $strw}]
	    set bht [expr {$bht + $strw}]
	}
	if {$type == "right" || $type == "left"} {
	    if {[expr {$bwt + $htongue}] > $Options(-width)} {
		set Options(-width) [expr {$bwt + $htongue}]
	    }
	} else {
	    if {$bwt > $Options(-width)} {
		set Options(-width) $bwt
	    }
	}
	if {$type == "down" || $type == "up"} {
	    if {[expr {$bht + 2 * $htongue}] > $Options(-height)} {
		set Options(-height) [expr {$bht + $htongue}]
	    }
	} else {
	    if {$bht > $Options(-height)} {
		set Options(-height) $bht
	    }
	}
    }

    set anc $Options(-textanchor)
    switch $type {
	msg -
	yesno {
	    set Options(-tongue) [list 0.5 0.5 0.5 0]
		set x2 [expr {$x1 + [::svgwidget::fpix $wcan $Options(-width)]}]
#2m - это расстояние до нижней границы Подумать
		set hyesno [::svgwidget::fpix $wcan "8m"]
		set y2 [expr {$y1 + [::svgwidget::fpix $wcan $Options(-height)]}]
#Метка кнопки
#set testfont "sans-serif 12 normal"
		set xt [expr { $x1 + $rx}]
		set yt [expr { $y1 + $rx }]
	    }
	left {
		set x2 [expr {$x1 + [::svgwidget::fpix $wcan $Options(-width)] - $htongue}]
		set y2 [expr {$y1 + [::svgwidget::fpix $wcan $Options(-height)]}]
#Метка кнопки
#set testfont "sans-serif 12 normal"
		set xt [expr { $x1 + $rx }]
		set yt [expr { $y1 + $rx }]
	
	}
	right {
		set x2 [expr {$x1 + [::svgwidget::fpix $wcan $Options(-width)] - $htongue}]
		set y2 [expr {$y1 + [::svgwidget::fpix $wcan $Options(-height)]}]
#Метка кнопки
#set testfont "sans-serif 12 normal"
		set xt [expr { $x1 + $rx }]
		set yt [expr { $y1 + $rx }]
	
	}
	down {
		set x2 [expr {$x1 + [::svgwidget::fpix $wcan $Options(-width)]}]
		set y2 [expr {$y1 + [::svgwidget::fpix $wcan $Options(-height)] - $htongue}]
#Метка кнопки
#set testfont "sans-serif 12 normal"
		set xt [expr { $x1 + $rx }]
		set yt [expr { $y1 + $rx }]
	    }
	up {
		set x2 [expr {$x1 + [::svgwidget::fpix $wcan $Options(-width)]}]
#		set y2 [expr {$y1 + [winfo fpixels $wcan $Options(-height)] + 30}]
		set y2 [expr {$y1 + [::svgwidget::fpix $wcan $Options(-height)] - $htongue}]
#Метка кнопки
#set testfont "sans-serif 12 normal"
		set xt [expr { $x1 + $rx }]
		set yt [expr { $y1 + $rx + $htongue}]
	    }
	default {
	    if {$fr == 1} {
		destroy $wcan
	    }
    	    error "mbutton 1: Unknown type=$type: must be msg, yesno, left, right, down, up"
	} 
    }   
#puts "TYPE=$type x1=$x1 y1=$y1 x2=$x2 y2=$y2"

    set d [my coordspath "$x1 $y1" "$x2 $y2" $rx "$Options(-tongue)" $type]
    if {$fr} {
#Эмуляция background для холста
	set idbg [$wcan create [set prect] $x1 $y1 $x2 $y2 -stroke {} -strokewidth 0 -fill red -tags [list Background obj $canvasb $btag [linsert $btag end swgbg]]] 
	if {[info exist Options(-background)]} {
	    $wcan itemconfigure $idbg -fill $Options(-background)
	}
    }
    set idr [$wcan create path  "$d" -stroke {} -strokewidth 0] 
    set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
    $wcan itemconfigure $idr -fill white -stroke black -strokewidth $strwidth -tags [list Rectangle obj $canvasb $btag [linsert $btag end frame] utag$idr]
    set idr "utag$idr"
#puts "MBUTTON: btag=$btag"
    set tbox [my placetext $wcan "$Options(-text)" $xt $yt $anc]
    set idt $tbox
    set tbox [$wcan bbox $idt]
    $wcan itemconfigure $idt -tags [list text obj $canvasb $btag [linsert $btag end text] text$btag]
    set idt text$btag
    $wcan delete IDOR
    set idor [$wcan create path  "$d" -stroke {} -strokewidth $strwidth -fill yellow -fillopacity 0 -tag IDOR] 
    $wcan bind $idor <Enter> [list [self] enter]
    $wcan bind $idor <Leave> [list [self] leave]
    $wcan bind $idor <ButtonPress-1> [list [self] press %W]
    $wcan bind $idor <ButtonRelease-1> [list [self] release %X %Y]

    $wcan itemconfigure $idr -fill $Options(-fillnormal) -stroke $Options(-stroke)
#Сдвигается почему-то idr?????
    set wbd $strwidth
#puts "hyesno=$hyesno self=[self] Yes=$cbut No=$cbut1 OK"
	set usercmd $Options(-command)
    if {$type == "msg" || $type == "yesno"} {
	set wyesno [expr {$x2 - $x1}]
#puts "hyesno=$hyesno wyesno=$wyesno y2=$y2 yt=$yt self=[self]"
	set fontsize [::svgwidget::fpix $wcan 3.5m]
	foreach {xr1 yr1 xr2 yr2} [$wcan bbox $idr] {break}
	if {$xr1 < 0} {
	    set xr1 0
	}
#puts "xr1=$xr1 yr1=$yr1 xr2=$xr2 yr2=$yr2 idr=$idr height=[my config -height]"
	if {$fr == 1} {
	    set yr2 [winfo pixels $wcan [my config -height]]
	}

	set idtyn [$w create [set ptext] $xr1 [expr {$yr2 - ( $hyesno / 2)}] -textanchor c -text "Нет" -fontfamily $Options(-fontfamily) -fontsize $fontsize]
	set boxyn [$wcan bbox $idtyn]
	lassign $boxyn tx1 ty1 tx2 ty2
	set wyes [expr {$tx2 - $tx1 + $onemm2px}]
	set hyes [expr {$ty2 - $ty1 - $onemm2px}]

	$wcan delete $idtyn
	set xsep [expr {$xr1 + $wbd / 1.0}]
	set ysep [expr {$yr2 - $hyesno - $wbd * 1.5 - 2 * $onemm2px}]
	if {$wbd == 0} {
	    set hsep 1
	} else {
	    set hsep $wbd
	}
	set sepfe [cbutton new "$wcan" -type rect -x $xsep  -y $ysep  -text "" -height $hsep -width $wyesno -stroke {} -strokewidth 0]
	$sepfe config  -fillenter "##" -fillpress "##"  -fillnormal $Options(-stroke) -fillopacity $Options(-fillopacity) -command ""
	if {$type == "yesno"} {
	    set dx [expr {($xr2 - $xr1 - ($tx2 - $tx1) * 2) / 3.0}]
	} else {
	    set dx [expr {($xr2 - $xr1 - ($tx2 - $tx1) * 1) / 2.0}]
	}
	set cbut [cbutton new "$wcan" -type round -x [expr {$xr1 + $dx}] -y [expr {$ysep + $hsep + $onemm2px + $rx}] -text [mc "Yes"] -fontfamily $Options(-fontfamily) -fontsize $fontsize -width $wyes -height $hyes -rx $onemm2px]
	if {$type == "yesno"} {
	    set cbut1 [cbutton new "$wcan" -type round -x [expr {$xr1 + $dx * 2 + ($tx2 - $tx1)}] -y [expr {$ysep + $hsep + $onemm2px + $rx}] -text " [mc No]" -fontfamily $Options(-fontfamily) -fontsize $fontsize -width $wyes -height $hyes -rx $onemm2px]
	    $cbut config -command [list ::svgwidget::runmbut [self] $Options(-variable) yes [list $cbut $cbut1] $usercmd]
	    $cbut1 config -command [list ::svgwidget::runmbut [self] $Options(-variable) no [list $cbut $cbut1] $usercmd]
	} else {
	    $cbut config -command [list ::svgwidget::runmbut [self] $Options(-variable) yes [list $cbut] $usercmd]
	}
	my config -state disabled
	$cbut config -state normal
	if {$type == "yesno"} {
	    $cbut1 config -state normal
	}
    } else {
		my config -command [list ::svgwidget::runmbut [self] $Options(-variable) yes {} $usercmd]
    }
    
    my config -strokeopacity $Options(-strokeopacity) -fillopacity $Options(-fillopacity)
#Приводим в соответствие размеры холста с размерами mbutton 
    if {$fr} {
	set x1 [expr {[my config -width] + $strw}]
	set y1 [expr {[my config -height] + $strw}]
	if {$tbut == "left"} {
	    foreach {p1x p2x p3x theight } $Options(-tongue) {break}
	    set htongue [::svgwidget::fpix $wcan $theight]
	    $wcan move 0 [expr {$htongue - 2 }] 0
	    $wcan configure -width [expr {$x1 - 2}] -height [expr {$y1}]
	} else {
	    $wcan configure -width [expr {$x1}] -height [expr {$y1}]
	}
	$wcan lower $idbg $idr
    } else {
	$wcan delete IDOR
    }
    if {$::svgwidget::tkpath == "::tkp::canvas"} {
	$wcan raise $idor $idt
    }
#    puts "[self]"
  }
  
  method coordspath {p1 p2 rx ton type} {
    foreach {x1 y1} $p1 {break}
    foreach {x2 y2} $p2 {break}
    foreach {p1x p2x p3x theight } $ton {break}
    set p1y [::svgwidget::fpix $wcan $theight]

    if { $p1y < 0} {
#puts "coordspath error 1"
	return -1
    }
    switch $type {
	down {
	    set y2 [expr {$y2 + $p1y}]
	    ;
	}
	up {
	    set y2 [expr {$y2 + 2 * $p1y}]
		set y1_1 $y1
		set y1 [expr {$y2 - $p1y}]
		set y2 $y1_1
	}
	left -
	right  {
	    if {$type == "left"} {
		set x1_1 $x1
		set x1 $x2
		set x2 $x1_1
		set rx [expr {$rx * -1.0}]
		set my [expr {$y1 - $rx}]
	    } else {
		set my [expr {$y1 + $rx}]
	    }
	    
	    set mx $x1
#Первая вершина
	    set q1_1x $x1
	    set q1_1y $y1
	    set q1_2x [expr {$x1 + $rx}]
	    set q1_2y $y1
#Отрезок между первой и второй вершиной
    	    set l1_x [expr {$x2 - $rx}]
	    set l1_y $y1
#Вторая  вершина
	    set l2_x $x2
	    set q2_1x $x2
	    set q2_1y $y1
	    set q2_2x $x2

	    if {$type == "right"} {
		set l2_y [expr {$y2 + $rx}]
		set q2_2y [expr {$y1 + $rx}]
	    } else {
		set l2_y [expr {$y2 - $rx}]
		set q2_2y [expr {$y1 - $rx}]
	    }

#puts "Вторая вершина type=$type "
#Отрезок между второй вершиной и верхней точкой язычка
	    set t1   [expr {($y2 - $y1) * $p1x + $y1}]
	    set l3_x $x2
	    set l3_y $t1
#Вершина язычка - вторая точка язычка
	    if {$type == "right"} {
		set l4_x [expr {$x2 + $p1y}]
	    } else {
		set l4_x [expr {$x2 - $p1y}]
	    }
	    set l4_y [expr {($y2 - $y1) * $p2x + $y1}]
#Первая/нижняя точка язычка
	    set l5_x $x2
	    set l5_y [expr {($y2 - $y1) * $p3x + $y1}]
#puts "l5_y=$l5_y l5_x=$l5_x y2=$y2 y1=$y1 p1x=$p1x"
#Отрезок между нижней/первой вершиной язычка и третьей вершиной прямоугольника
	    set l6_x $x2
#Третья  вершина
	    set q3_1x $x2
	    set q3_1y $y2

	    set q3_2x [expr {$x2 - $rx}]
	    set q3_2y $y2 
#Отрезок между третьей и четвёртой вершиной прямоугольника
	    if {$type == "right"} {
		set l6_y [expr {$y2 - $rx }]
		set q4_2y [expr {$y2 - $rx}]
	    } else {
		set l6_y [expr {$y2 + $rx }]
		set q4_2y [expr {$y2 + $rx}]
	    }
	    set l7_x [expr {$x1 + $rx}]
	    set l7_y $y2
#Четвёртая вершина
	    set q4_1x $x1
	    set q4_1y $y2
	    set q4_2x $x1
	    set coords [list M $mx $my Q $q1_1x $q1_1y $q1_2x $q1_2y L $l1_x $l1_y Q $q2_1x $q2_1y $q2_2x $q2_2y L $l3_x $l3_y $l4_x $l4_y $l5_x $l5_y $l6_x $l6_y Q $q3_1x $q3_1y $q3_2x $q3_2y L $l7_x $l7_y Q $q4_1x $q4_1y $q4_2x $q4_2y Z]
#puts "RIGHT=$coords"
	    return $coords

	}
    }
    set y2orig $y2
#Начальная точка
    set mx $x1
#puts "x2=$x2 > x1=$x1 && y2=$y2 < y1=$y1"
    if {($x2 > $x1 && $y2 < $y1) || ($x2 < $x1 && $y2 > $y1)} {
	set my [expr {$y1 - $rx}]
	set y2 [expr {$y2 + $p1y}]
    } else {
	set my [expr {$y1 + $rx}]
	set y2 [expr {$y2 - $p1y}]
    }
#Первая вершина
    set q1_1x $x1
    set q1_1y $y1
    set q1_2x [expr {$x1 + $rx}]
    set q1_2y $y1
#Отрезок между первой и второй вершиной
    set l1_x [expr {$x2 - $rx}]
    set l1_y $y1
#Вторая  вершина
    set q2_1x $x2
    set q2_1y $y1
    set q2_2x $x2
    if {($x2 > $x1 && $y2 < $y1) || ($x2 < $x1 && $y2 > $y1)} {
	set q2_2y [expr {$y1 - $rx}]
    } else {
	set q2_2y [expr {$y1 + $rx}]
    }
#Отрезок между второй и третьей вершиной
    set l2_x $x2
    if {($x2 > $x1 && $y2 < $y1) || ($x2 < $x1 && $y2 > $y1)} {
	set l2_y [expr {$y2 + $rx}]
    } else {
	set l2_y [expr {$y2 - $rx}]
    }
#Третья  вершина
    set q3_1x $x2
    set q3_1y $y2
    set q3_2x [expr {$x2 - $rx}]
    set q3_2y $y2 
#Отрезок между третьей и правой точкой язычка
    set t1   [expr {($x2 - $x1) * $p3x + $x1}]
    set l3_x $t1
    set l3_y $y2
#Вершина язычка - вторая точка язычка
    set l4_x [expr {($x2 - $x1) * $p2x + $x1}]
    set l4_y $y2orig
#Первая/левая точка язычка
    set l5_x [expr {($x2 - $x1) * $p1x + $x1}]
    set l5_y $y2
#Отрезок между левой/первой вершиной язычка и четвёртой вершиной прямоугольника
    set l6_x [expr {$x1 + $rx}]
    set l6_y $y2
#Четвёртая вершина
    set q4_1x $x1
    set q4_1y $y2
    set q4_2x $x1
    if {($x2 > $x1 && $y2 < $y1) || ($x2 < $x1 && $y2 > $y1)} {
	set q4_2y [expr {$y2 + $rx}]
    } else {
	set q4_2y [expr {$y2 - $rx}]
    }
#Отрезок между четвёртой вершиной и начальной точкой
#Замыкаем path	    Z
    set coords [list M $mx $my Q $q1_1x $q1_1y $q1_2x $q1_2y L $l1_x $l1_y Q $q2_1x $q2_1y $q2_2x $q2_2y L $l2_x $l2_y Q $q3_1x $q3_1y $q3_2x $q3_2y L $l3_x $l3_y $l4_x $l4_y $l5_x $l5_y $l6_x $l6_y Q $q4_1x $q4_1y $q4_2x $q4_2y Z]
    return $coords
  }

  method canvas {} {
    return $wcan
  }

  method type {} {
    return "$tbut"
  }
  method class {} {
    return $wclass
  }

  method mcoords {} {
#Добавляем 0.5 для сохранения позиции???
    set crds {}
    foreach {x0 y0 x1 y1} [$wcan coords $idr] {
	lappend crds "[expr {int(($x0 + 0.5) / $onemm2px)}]m"
	lappend crds "[expr {int(($y0 + 0.5) / $onemm2px)}]m"
    }
    set Options(-width) "[expr {($x1 - $x0) / $onemm2px}]m"
    set Options(-height) "[expr {($y1 - $y0) / $onemm2px}]m"
    return $crds
  }
  
  method state {stat} {
#stat - normal|disabled|hidden
    switch $stat {
	normal -
	disabled -
	hidden {
	    my config -state $stat
	}
	default {
	    error "Bad state=$stat: must be normal, disabled, hidden"
	}
    }
  }
  
  method move {dx dy} {
#    $wcan move $idr  $dx $dy
#    $wcan move $idt  $dx $dy
#    $wcan move "boxText"  $dx $dy
    $wcan move $btag  $dx $dy

    if {$tbut == "yesno"} {
	$cbut move $dx $dy
	$cbut1 move $dx $dy
	$sepfe move $dx $dy
    } elseif {$tbut == "msg"} {
	$cbut move $dx $dy
	$sepfe move $dx $dy
    }
    return $btag
  }

  method options {} {
    if {[info exists Options(-rx)]} {
	    set Options(-rx) [$wcan itemcget $idr -rx]
    }
    if {[info exists Options(-ry)]} {
	    set Options(-ry) [$wcan itemcget $idr -ry]
    }
    if {$tbut != "check" && $tbut != "radio"} {
	set Options(-strokewidth) [$wcan itemcget $idr -strokewidth]
    }
    set Options(-fontfamily) [$wcan itemcget $idt -fontfamily]
    set Options(-fontsize) "[string range [expr {[$wcan itemcget $idt -fontsize] / $onemm2px } ] 0 4]m"

    return [array get Options]
  }

  method enter {} {
	variable Options
	set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
	if {$tbut == "check" || $tbut == "radio"} {
	    set fok [$wcan itemcget $idr -fill] 
	    if {$fok == $Options(-fillok)} {
		return
	    }
	    $wcan itemconfigure $idr -strokewidth [expr {$strwidth + $strwidth / 2.0}]
	}
	if {[my config -state] == "disabled" } {
	    return
	}
	if {$Options(-fillenter) != "##"} {
	    my changestrwidth [expr {$strwidth + $strwidth / 2.0}]
	    $wcan itemconfigure $idr -fill $Options(-fillenter) -stroke $Options(-stroke)
	}
  }
  
  method leave {} {
    variable Options
    if {$tbut == "check" || $tbut == "radio"} {
	    set fok [$wcan itemcget $idr -fill] 
	    if {$fok == $Options(-fillok)} {
		return
	    }
	    if {$tbut == "radio"} {
		$wcan itemconfigure $idm -fill $Options(-fillnormal)
	    }
    }
    if {!$Options(press)} {
	my changestrwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
	$wcan itemconfigure $idr  -stroke $Options(-stroke)  -fill $Options(-fillnormal)
    }
#    set Options(press) 0
  }
  method press {w} {
	variable Options
	if {[my config -state] == "disabled" } {
	    return
	}
	set Options(press) 1
	if {$tbut != "check" && $tbut != "radio"} {
	    if {$Options(-fillpress) != "##"} {
		$wcan itemconfigure $idr -fill $Options(-fillpress)
	    }
	}
  }
  method release {x y} {
    variable Options
    if {[my config -state] == "disabled" } {
	return
    }
    set tfr 1
    if {$fr || !$fr} {
	set x1 [winfo rootx $wcan]
	set x2 [expr {$x1 + [winfo width $wcan]}] 
	set y1 [winfo rooty $wcan]
	set y2 [expr {$y1 + [winfo height $wcan]}] 
	if {$x < $x1 || $x > $x2 || $y < $y1 || $y > $y2} {
	    set tfr 0
	    set Options(press) 0
	}
    }

    if {$Options(press) && $tfr} {
	set Options(press) 0
	uplevel #0 $Options(-command)
    } else {
	$wcan itemconfigure $idr -fill $Options(-fillnormal)
    }
  }
  method invoke {} {
	uplevel #0 $Options(-command)
  }
  method methodplace {} {
	return $mplace
  }

  method placetext {can text xt yt {textanchor nw} } {
    set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
    if {$text == ""} {
	return ""
    }
    set rx [::svgwidget::fpix $wcan $Options(-rx)]

    set sfont [winfo pixels $wcan $Options(-fontsize)]
    set ltext [split "$text" "\n"]
    set ystr [expr {$yt + $strwidth / 2.0}]
    set grt [$can create group]
    $can delete "boxText $btag"
    set i 0
    foreach {x0 y0 x1 y1} [$can bbox [set btag]] {break}
    set wmbut [::svgwidget::fpix $wcan $Options(-width)]
    if {$tbut == "right" || $tbut == "left"} {
	lassign $Options(-tongue) p1x p2x p3x theight
	set htongue [::svgwidget::fpix $wcan $theight]
    }
    foreach {txt}  "$ltext" {
	if {$txt == ""} {
	    set txt " "
	}
	    switch $textanchor {
		"nw" {
		    set xtn [expr {$xt + $strwidth / 2.0}]
		}
		"n" {
		    set xtn [expr {$xt + $wmbut / 2.0 - 0 * $strwidth - $rx}]
		    if {$tbut == "right" || $tbut == "left"} {
			set xtn [expr {$xtn - 0.5 * $htongue}]
		    }
		}
		"ne" {
#puts "PLACETEXT: tbut=$tbut can=$can fr=$fr xt=$xt x1=$x1 wmbut=$wmbut"
		    set xtn [expr {$xt + $wmbut - 0.5 * $strwidth - 2 * $rx}]
		    if {$tbut == "right" || $tbut == "left"} {
			set xtn [expr {$xtn - $htongue}]
		    }
		}
	    }
	set tekb [$can create [set ptext] $xtn $ystr -text "[set txt]" -fontfamily $Options(-fontfamily) -fontweight $Options(-fontweight) -fontsize $sfont -fontslant $Options(-fontslant) -textanchor $textanchor]
	$can itemconfigure $tekb -parent $grt  -tag "boxText$i"
	lassign [$can bbox $tekb] x0t  y0t x1t y1t
	set ystr $y1t
	incr i
    }
    return "$grt"
  }

  method btext {text} {
	set rx [::svgwidget::fpix $wcan $Options(-rx)]
	set sw [::svgwidget::fpix $wcan $Options(-strokewidth)]
	set  sfont [::svgwidget::fpix $wcan $Options(-fontsize)]
	set tbox [my placetext $wcan $text 0 0]
	foreach {x0 y0 x1 y1} [$wcan bbox $tbox] {break}
	$wcan delete $tbox
	set w "[expr {($x1 - $x0 + 2 * $rx)}]"
	set h "[expr {($y1 - $y0 + 2 * $rx)}]"
	foreach {p1x p2x p3x theight } $Options(-tongue) {break}
#Возвращается высота ширина и высота блока для текста в мм 
# с учетом загруглённости углов
# высота (длина) язычка
# и скругление углов
#	return [list $w $h $theight $Options(-rx)]
	return [list $w $h $theight $rx]
  }

  method config args {
    variable Options
#    set svgtype [list circle ellipse group path  pline polyline ppolygon prect ptext]
#pimage - это делается отдельно
    if {[llength $args] == 1} {
	set args [lindex "$args" 0]
    }
#puts "Config args=$args length=[llength $args]"
    if {[llength $args] == 0} {
	return [array get Options]
    }
    if {[llength $args] % 2 != 0} {
#Чтение значения аттрибута
	if {[llength $args] == 1} {
#puts "config $args : $Options($args)"
	    if {$args == "-bg"} {
		return $Options(-background)
	    } else {
		return $Options($args)
	    }
	}
#puts "Error args length: $args"
      error "use is: <object> config ?-option value?...\nargs=$args" 
    }
#puts "MBUTTON CONFIG args=$args"
    foreach {option value} $args {
        switch -exact  $option \
        {
    	    -frommenu {
		set  Options($option) $value
    	    }
	    -background -
	    -bg {
		if {$fr} {
		    set  Options(-background) $value
    		    if {[info exists idbg]} {
			set oldfill ""
			catch {set oldfill [$wcan itemcget $idbg -fill]}
			$wcan itemconfigure $idbg -fill $value
			::svgwidget::delGradBg $wcan $oldfill
		    }
		}
	    }
	    -bgopacity {
		if {$fr} {
		    set  Options(-bgopacity) $value
    		    if {[info exists idbg]} {
			$wcan itemconfigure $idbg -fillopacity $value
		    }
		}
	    }
	    -place -
    	    -type -
    	    -direction {
    		continue
    	    }
	    -x -
	    -y {
    		if {[info exists idr] || $fr} {
    		    continue
    		}
		set  Options($option) $value
	    }
	    -state {
		switch $value {
		    normal -
		    disabled -
		    hidden {
			set  Options($option) $value
			if {[info exists idr]} {
	   		    $wcan itemconfigure $btag -state $value
			    $wcan itemconfigure "boxText $btag" -state $value
			    if {$tbut ==  "yesno" || $tbut == "msg"} {
				if {[info class instances cbutton $cbut] != ""} {
				    $cbut config -state $value
				} 
			    }
			    if {$tbut ==  "yesno" } {
				if {[info class instances cbutton $cbut1] != ""} {
				    $cbut1 config -state $value
				}
			    }
			}
		    }
		    default {
			error "Bad state=$value: must be normal, disabled, hidden"
		    }
		}
	    }
	    -textanchor {
    		if {[lsearch [list "nw" "n" "ne"] $value] == -1} {
    		    error "Error for textanchor ($value): -compound \[ nw | n | ne \]"
		    continue
    		}
		set  Options($option) $value
	    }
	    -height -
	    -width {
		set valold [::svgwidget::fpix $wcan $Options($option)]
		set val [::svgwidget::fpix $wcan $value]
		set Options($option) $val
		set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
		if {[info exists idr]} {
		    if {$fr == 1} {
			set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
    			set x1 $strwidth
    			set y1 $strwidth
		    } else {
			foreach {m x1 y1 last} [$wcan coords $idr] {break}
    			set x1 [expr {$strwidth * 2}]
    			set y1 [expr {$strwidth * 2}]
		    }
#puts "x1=$x1\ny1=$y1\nlast=$last"
		    switch $tbut {
			msg -
			yesno -
			right -
			left -
			up -
			down {
			    set rx [::svgwidget::fpix $wcan $Options(-rx)]
			    set x2 [expr {$x1 + [::svgwidget::fpix $wcan $Options(-width)] - $strwidth * 0 }]
			    set y2 [expr {$y1 + [::svgwidget::fpix $wcan $Options(-height)] - $strwidth * 0 }]
			    set d [my coordspath "$x1 $y1" "$x2 $y2" $rx "$Options(-tongue)" $tbut]
#Переставитьь текст!!!!
			}
    			default {
    			    puts "nbutton: conffig Unknown type $tbut"
    			}
		    }
		    foreach {x0 y0 x1 y1} [$wcan bbox $idr] {break}
		    $wcan coords $idr "$d"
		    foreach {x0n y0n x1n y1n} [$wcan bbox $idr] {break}
		    $wcan move $idr [expr {$x0 - $x0n}] [expr {$y0 - $y0n}]
		}
		if {$fr} {
		    set xx [::svgwidget::fpix $wcan $value]
		    set xx [expr {$xx + $strwidth * 2.0 }]
		    $wcan configure $option $xx
			if {[info exists idbg]} {
			    lassign [$wcan coords $idbg] x1 y1 x2 y2
			    set x2 [expr {$x1 + $val}]
			    $wcan coords $idbg $x1 $y1 [$wcan cget -width] [$wcan cget -height]
			} 
		}
	    }
	    -deselect {
		if { $tbut != "check" && $tbut != "radio"} {
    		    error "Bad option $option for mbutton type=$tbut" 
		    return
		}
	    }
	    -select {
		if { $tbut != "check" && $tbut != "radio"} {
    		    error "Bad option $option for mbutton type=$tbut" 
		    return
		}
	    }
	    -variable {
		variable $value
    		set Options($option) $value
    		if {![info exists $value]} {
    		    set $value 0
    		}
#puts "VALUE ($value) -variable: [subst $$value]"
	    }
	    -tintamount -
	    -value -
	    -command -
    	    -fillenter -
    	    -fillok -
    	    -fillpress {
    		set Options($option) $value
    	    }
    	    -fillnormal {
    		set Options($option) $value
		if {[info exists idr]} {
		    if { $tbut != "check" && $tbut != "radio"} {
			$wcan itemconfigure $idr -fill $value
    		    }
		}
    	    }
	    -strokewidth {
    		set Options($option) $value
		if {[info exists idr]} {
		    set sval [::svgwidget::fpix $wcan $value]
		    $wcan itemconfigure $idr -strokewidth $sval
		    if {$tbut == "msg" || $tbut == "yesno"} {
			if {$sval == 0} {
			    $sepfe config -height 1			
			} else {
			    $sepfe config -height $sval
			}
    		    } 
		}
    	    }
	    -rx {
		    set Options($option) $value
		    if {[info exists idr]} {
#			$wcan itemconfigure $idr $option [winfo fpixels $wcan $value]
		    }
	    }
	    -filloverstroke -
	    -fillopacity -
    	    -fill {
    		set Options($option) $value
		if {[info exists idr]} {
		    $wcan itemconfigure $idr $option $value
		}
	    }        
	    -text {
    		set Options($option) $value
		if {[info exists idt]} {
		    $wcan itemconfigure $idt $option $value
    		    $wcan raise $idt $idr
		    if {$fr == 1} {
#			foreach {x1 y1 x2 y2} [$wcan bbox $canvasb] {break}
			foreach {x1 y1 x2 y2} [$wcan bbox 0] {break}
			$wcan configure -width $x2 -height $y2
		    }
		} 
	    }
	    -fontfamily -
	    -fontsize -
	    -fontslant -
	    -fontweight {
    		set Options($option) $value
		if {[info exists idt]} {
		    if {$option == "-fontsize"} {
		    	$wcan itemconfigure $idt $option [winfo pixels $wcan $Options(-fontsize)]
		    } else {
		    	$wcan itemconfigure $idt $option $value
		    }
		    if {$fr == 1} {
			foreach {x1 y1 x2 y2} [$wcan bbox $canvasb] {break}
			$wcan configure -width $x2 -height $y2
		    }
		} 
	    }
	    -stroke {
    		set Options($option) $value
		if {[info exists idr]} {
		    if { $tbut != "check" && $tbut != "radio"} {
			$wcan itemconfigure $idr -stroke $value
    		    }
		    if {$tbut == "msg" || $tbut == "yesno"} {
			$sepfe config -fillnormal $value
    		    } 
		}
	    }
	    -strokeopacity {
    		set Options($option) $value
		if {[info exists idr]} {
		    if { $tbut != "check" && $tbut != "radio"} {
			$wcan itemconfigure $idr -strokeopacity $value
    		    }
		    if {$tbut == "msg" || $tbut == "yesno"} {
			$sepfe config -fillopacity $value
    		    } 
		}
	    }
	    press {
		;
	    }
	    -tongue {
		if {$tbut != "msg" && $tbut != "yesno"} {
    		    set Options($option) $value
    		    my config -width $Options(-width)
    		} 
	    }
    	    default {
    		puts "mbutton: Bad option $option args=$args"
    	    }
        }
    }
  }

  destructor {
    unset [set Options(-variable)] 
    if {$mplace == "window"} {
	set mwin [winfo toplevel $wcan]
    }
    if {$tbut == "yesno"} {
    	    catch {$sepfe destroy}
    	    catch {$cbut destroy}
    	    catch {$cbut1 destroy}
    } elseif {$tbut == "msg"} {
    	    catch {$sepfe destroy}
    	    catch {$cbut destroy}
    }
    if {[winfo exists $wcan]} { 
	foreach it "idt idr" {
	    if {[info exist $it]} {
    		$wcan delete [set [set it]]
	    }
	}

        $wcan delete IDOR "boxText $btag" $btag
	set par [winfo parent $wcan]
	if {$fr == 1} {
	    ::svgwidget::delfon $wcan
	    ::svgwidget::flushgrad $wcan
	    destroy $wcan 
	}
	if {[winfo class $par] == "femenu"} {
	    destroy $par
	}
	if {$mplace == "window"} {
	    destroy $mwin
	}
    }
  }
}

oo::class create cmenu {
  variable tkpath
  variable ptext
  variable pline
  variable prect
  variable ppolygon
  variable pimage
  variable matrix
  variable btag

  variable wcan
  variable Options
  variable listmenu
  variable xc
  variable yc
  variable dx
  variable dy
  variable m3
  variable idr
  variable wclass
  variable erlib
  variable tpmenu
  variable plmenu
#fr = 0 кнопки создаются на внешнем холсте
#fr - 1 кнопки создаются на внутреннем холсте для внешнего фрейма
  variable fr

  constructor {w {args ""}} {
    if {[catch {package present tko}]}  {
#Используется пакет tkpath
	set tkpath "::tkp::canvas"
	set ptext "ptext"
	set pline "pline"
	set prect "prect"
	set ppolygon "ppolygon"
	set pimage "pimage"
	set matrix "::tkp::matrix"
    } {
#Используется пакет tko
	set tkpath "::tko::path"
	set ptext "text"
	set pline "line"
	set prect "rect"
	set ppolygon "polygon"
	set pimage "image"
	set matrix "::tko::matrix"
    }
    set btag {}
    set tpmenu "canvas"
    set ind [lsearch $args "-place"]
    if {$ind > -1} {
	incr ind
	set tpmenu [lindex $args $ind]
    }
    if {$tpmenu != "canvas" && $tpmenu != "window"} {
	error "cmanu: bad type=$tpmenu: must be -place  canvas|window (default canvas)"
    }
#puts "CMENU w=$w tpmenu=$tpmenu args=$args"
    if {$tpmenu == "window"} {
	if {[winfo exists $w]} {
	    error "cmenu: cmenu $w already exist"
	}
#	toplevel $w -class femenu
	toplevel $w 
	wm state $w withdraw
	wm overrideredirect $w 1
	set w  "[set w][set w]"
    }
    if {[winfo exists $w]} {
	if {[winfo class $w] != "PathCanvas" && [winfo class $w] != "TkoPath"} {
	    error "cmenu: cmenu $w already exist; tpmenu=$tpmenu"
	}
    }

    set erlib ""
    set wcan $w
    set plmenu " -x 0 -y 0"
    set fr 0
    if {![winfo exists $wcan]} {
	set fr 1
#	tkp::canvas $wcan -bd 0 -highlightt 0
	[set tkpath] $wcan -bd 0 -highlightthickness 0
    }
    set wclass "cmenu"
    catch {unset Options}
    set Options(-place) $tpmenu
    set Options(-width) 7m
    set Options(-height) 5m
    set Options(-filloverstroke) 0
    set Options(-fillnormal) white
    set Options(-fontsize) 3m
    set Options(-strokewidth) 1
    set Options(-stroke) ""
    set Options(-command) ""
#    set Options(-state) "normal"
    set Options(-state) "hidden"
    set Options(-pad) 1m
    set Options(-rx) 1m
    set Options(-ipad) [list 1m 5m 1m 5m]
    set Options(-direction) "up"
#Кнорка по которой вызывается дааное меню
    set Options(-bmenu) ""
#Блокирукмое окно при отображении меню
    set Options(-tongue) [list 0.45 0.5 0.55 5m]
    set m3 [::svgwidget::fpix $wcan 3m]
    set listmenu [list]
    set dx 0
    set dy 0
    if {$fr == 0} {
	set Options(-x) 0
	set Options(-y) 0
    }
    my config $args
    set xc [::svgwidget::fpix $wcan $Options(-strokewidth)]
    set yc [expr {$m3 / 3.0 * 2.0}]
    set yc [::svgwidget::fpix $wcan $Options(-strokewidth)]

#puts "cmenu constructor: Options(-strokewidth)=$Options(-strokewidth)"
    set xc [expr {$xc + [::svgwidget::fpix $wcan $Options(-strokewidth)]}]
    set yc [expr {$yc + [::svgwidget::fpix $wcan $Options(-strokewidth)] + [::svgwidget::fpix $wcan $Options(-rx)]}]

    lassign "$Options(-tongue)" p1x p2x p3x theight
    set htongue [expr {int ([::svgwidget::fpix $wcan $theight])}]
    set direction $Options(-direction)
    if {$direction == "up"} {
	set yc [expr {$yc + $htongue}]
    }
    return [self]
  }

  method menuhide {{hidden 1}} {
    set oom [self]
    set oomf $oom
    while {1} {
	set ret [catch {$oom config -bmenu} bm]
	if {$ret == 1} {
	    break
	}
	set bm1 $bm
	set ret [catch {$bm config -frommenu} erm]
	if {$ret == 1} {
	    break
	}
#puts "HIDEmenu: bm=$bm erm=$erm"
	set oom $erm
    }
	if {$hidden == 1} {
	foreach mch [$oomf menuchain] { 
	    $mch config -state hidden
	}
	if {[info exists bm1] && $bm1 ne "" && [info command $bm1] ne ""} {
	    set wbm [winfo toplevel [$bm1 canvas]]
	    set wbm1 $wbm
	    if {$wbm == "." } {
		set wbm ""
	    } 
	    if {[$bm1 config -menu] == [self]} {
		if {[winfo exist [set wbm]._Busy]} {
		    tk busy forget $wbm1
		}
	    }
	}
    }
    return [expr {[info exists bm1] ? $bm1 : ""}]
  }

  method menuchain { {lll ""} } {
    set mn [self]
    if {$lll == ""} {
	catch {unset ::_chain}
	catch {unset ::_iii}
    }
    if {[$mn type] != "cmenu"} {
	set ret [catch {$mn config -menu} erm]
	if {$ret == 1} {
    	    return ""
	}
    } else {
	set erm $mn
    }
    if {![info exist ::_chain]} {
	set ::_chain {}
	set ::_iii 0
	set lll "::_chain"
    }
    append  [set lll] " $erm"
    foreach zz [$erm menulist] {
        set ret [catch {$zz config -menu} erm]
        if {$ret == 1} {
            continue
        }
	incr ::_iii
        $erm menuchain "[set lll]"
	incr ::_iii -1
    }
    if {$::_iii == 0 } {
	set lret [set $lll]
	unset ::_iii
	unset ::_chain
	return "[set lret]"
    }
    return "[set $lll]"
  }

  method resize {} {
    if {$fr == 1} {
	set wx [$wcan cget -width]
#Два справа???
	set hy [$wcan cget -height]
    } else {
	set wx [::svgwidget::fpix $wcan $Options(-width)]
	set hy [::svgwidget::fpix $wcan $Options(-height)]
    }

    foreach {x0 y0 x1 y1} [$wcan coords $idr] {break}
#puts "x0=$x0 y0=$y0 x1=$x1 y1=$y1"
    set swidth [$wcan itemcget $idr -strokewidth]
    if {$fr == 1} {
	set x1 [expr {$wx - $swidth}]
	set y1 [expr {$hy - $swidth}]
#puts "NEW x0=$x0 y0=$y0 x1=$x1 y1=$y1"
    } else {
	set x1 [expr {$x0 + $wx - $swidth}]
	set y1 [expr {$y0 + $hy - $swidth}]
    }

    $wcan coords $idr $x0 $y0 $x1 $y1
#    puts "1 WX=$wx HY=$hy"
  }

  method canvas {} {
    return $wcan
  }

  method type {} {
    return "cmenu"
  }
  
  method add {type {args "-text [self]"}} {
    set m2_s [::svgwidget::fpix $wcan 2m]
    set m2 [::svgwidget::fpix $wcan 2m]
    set m1 [::svgwidget::fpix $wcan 1m]
#set m2 0
#    set xc [winfo fpixels $wcan 3m]
#puts "add type=$type args=$args m2=$m2 xc=$xc yc=$yc"
    set srect [$wcan create [set prect] 0 0 10 10 -stroke ""]
    if {[llength $args] == 1} {
	set args [lindex "$args" 0]
    }
#puts "args=\"$args\""
    set cbut ""
    switch $type {
	check {
#puts "check=$type args=[lindex $args 0]"	
    	    set cbut [cbutton new $wcan -type check -x $xc -y $yc -stroke $Options(-stroke) {*}$args -height $Options(-height) -fontsize $Options(-fontsize)]
	    lappend listmenu $cbut
	}
	radio {
#puts "radio=$type"	
    	    set cbut [cbutton new $wcan -type radio -x $xc -y $yc -stroke $Options(-stroke) {*}$args -height $Options(-height) -fontsize $Options(-fontsize)]
	    lappend listmenu $cbut
	}
	submenu -
	cascade {
#puts "cascade|submenu=$type"
	    set ind [lsearch $args "-menu"]
    	    if {$ind > -1} {
#		incr ind
		set args [lreplace $args $ind $ind]
		set menu [lindex $args $ind]
		set args [lreplace $args $ind $ind]

    		set cbut [cbutton new $wcan -type rect -x $xc -y $yc -ipad $Options(-pad) -stroke $Options(-stroke) -frommenu [self] {*}$args]
#    		$cbut config -image "$wcan $srect"
		lappend listmenu $cbut
#Ниже две строки равнозначны.
#Сгененить конанду при наведении появляется меня или оставить при нажатии
#		eval "$cbut config -command {puts \\\"Submenu menu=$menu\\\"}"
#		$cbut config -command "[subst {puts \\\{Submenu menu=[set menu] but=[set cbut]\\\}}]"

#		set cmd "set wc \[winfo width $wcan\];set xc \[winfo width $wcan\];;set yc [winfo width $wcan] "

	    } else {
#puts "metod add cascade: нет опции -menu"
		error "cmanu: bad add cascade: add cascade -menu ..."
	    }
#puts "cascade|submenu: cmenubut=[self] menu=$menu args=$args win=[my canvas] wcan=$wcan but=$cbut"
	    
	}
	command {
#puts "command=$type"	
    	    set cbut [cbutton new $wcan -type rect -x $xc -y $yc -ipad $Options(-ipad) -stroke $Options(-stroke) -frommenu [self] {*}$args -width $Options(-width)]

	    lappend listmenu $cbut
	}
	separator {
    	    set cbut [cbutton new "$wcan" -type rect -x $xc -y [expr {$yc + $m1}] -command "" -text "" -height 0.5m -fillenter "##" -fillpress "##" -fillnormal gray80 -stroke gray80 -width $Options(-width)]
	    $cbut config $args
	    lappend listmenu $cbut
	}
	callout -
	finish {
	    set old 0
#Определяем список объектов с тэгом canvasbXXX, которые входят в меню
	    set listtag ""
	    foreach obj $listmenu {
		append listtag "[$obj tag] "
	    }
#Высчитываем размеры холста сообщения
# 0 - группа, которая включает в себя все объекты холста
#    foreach {x0 y0 x1 y1} [$wcan bbox 0] {}
#    foreach {x0 y0 x1 y1} [$wcan bbox canvasb] {}
#puts "FINISH: listtag=$listtag"

#Учесть толщину строки
	    set  strw [winfo pixels $wcan $Options(-strokewidth)]

	    if {[my canvastype] == "shared"} {
		lassign [$wcan bbox {*}$listtag] x0 y0 x1 y1
	    } else {
		lassign [$wcan bbox all] x0 y0 x1 y1
	    }
#puts "cmenu place: wcan=$wcan x0=$x0 x1=$x1 y0=$y0 y1=$y1 listtag=$listtag"
	    set wx [expr {$x1 - $x0 }]
	    set wxAll [expr {$x1 - $x0 }]
	    set hy [expr {$y1 - $y0 }]
	    lassign "$Options(-tongue)" p1x p2x p3x theight
	    set htongue [expr {int ([::svgwidget::fpix $wcan $theight])}]
#Возврат в начальную точку
	    if {$fr == 1} {
		lassign [$wcan bbox all]  bx0 by0 bx1 by1
	    } else {
		lassign [$wcan bbox {*}$listtag] bx0 by0 bx1 by1
	    }
#puts "Смещение bx0=$bx0 by0=$by0 bx1=$bx1 by1=$by1 old=$old"
	    set direction $Options(-direction)
	    set  strw2 [expr {$strw / 2.0}]
	    set rrxx [::svgwidget::fpix $wcan $Options(-rx)]
	    if {$direction == "up"} {
		set cbut [mbutton new $wcan -type $direction -x $strw2 -y $strw2 -fillnormal $Options(-fillnormal) -fillenter "##" -fillpress "##" -strokewidth $Options(-strokewidth) -stroke $Options(-stroke) \
		    -command "$Options(-command)" -tongue "$Options(-tongue)" -rx $Options(-rx) -text "" -width [expr {$wx + $bx0 + $strw + 1}] -height [expr {$hy + $by0 + $rrxx - 0 * $htongue}]]
	    } elseif {$direction == "left"} {
		set cbut [mbutton new $wcan -type $direction -x $strw2 -y $strw2 -fillnormal $Options(-fillnormal) -fillenter "##" -fillpress "##" -strokewidth $Options(-strokewidth) -stroke $Options(-stroke) \
		    -command "$Options(-command)" -tongue "$Options(-tongue)" -rx $Options(-rx) -text "" -width [expr {$wx + $bx0 * 0 + $strw * 2 + $htongue}] -height [expr {$hy + $by0 * 0 + $rrxx}]]
	    } elseif {$direction == "right"} {
		set cbut [mbutton new $wcan -type $direction -x $strw2 -y $strw2 -fillnormal $Options(-fillnormal) -fillenter "##" -fillpress "##" -strokewidth $Options(-strokewidth) -stroke $Options(-stroke) \
		    -command "$Options(-command)" -tongue "$Options(-tongue)" -rx $Options(-rx) -text "" -width [expr {$wx + $bx0 + $strw + 1 + $htongue}] -height [expr {$hy + $by0 + $rrxx}]]
	    } elseif {$direction == "down"} {
		set cbut [mbutton new $wcan -type $direction -x $strw2 -y $strw2 -fillnormal $Options(-fillnormal) -fillenter "##" -fillpress "##" -strokewidth $Options(-strokewidth) -stroke $Options(-stroke) \
		    -command "$Options(-command)" -tongue "$Options(-tongue)" -rx $Options(-rx) -text "" -width [expr {$wx + $bx0 + $strw + 1}] -height [expr {$hy + $by0 + $rrxx + $htongue}]]
	    } else {
		set cbut [mbutton new $wcan -type $direction -x $strw2 -y $strw2 -fillnormal $Options(-fillnormal) -fillenter "##" -fillpress "##" -strokewidth $Options(-strokewidth) -stroke $Options(-stroke) \
		    -command "$Options(-command)" -tongue "$Options(-tongue)" -rx $Options(-rx) -text "" -width [expr {$wx + $bx0 + $strw + 1}] -height [expr {$hy + $by0 + $rrxx}]]
	    }
	    $cbut  config  -frommenu [self]
#puts "cmenu finish: wcan=$wcan cbut=$cbut IDOR=[$wcan find withtag IDOR]"
	    set wmax [expr {$wx + $bx0 }]
#puts "Place wx=$wx bx0=$bx0 m2=$m2 wmax=$wmax tongue=\"$Options(-tongue)\""
#Длина разделителя - separator
	    set wstr [::svgwidget::fpix $wcan $Options(-strokewidth)]
	    foreach {obj} $listmenu {
		set hs [$obj config -text]
		if {$hs == "separator"} {
		    $obj config -width $wmax -text ""
		} else {
		    set tp [$obj type]
		    if {$tp != "check" && $tp != "radio"} {
			$obj config -width [expr {$wx - abs($bx0) - $wstr * 1 }]
			if {$tp == "rect" && [$obj config -image] != ""} {
			    $obj config -image [$obj config -image]
			}
		    }
#подвески строк в меню Цвет - #3584e4 синий
#Создание прямоугольника над строкой меню
		    set bcol "#3584e4"
		    set otag "canvasb[string range $obj 6 end]"
		    if {[$obj type] == "rect"} {
			foreach {x0 y0 x1 y1} [$wcan bbox "$otag rect"] {break}
		    } else {
			foreach {x0 y0 x1 y1} [$wcan bbox "canvasb[string range $obj 6 end]"] {break}
		    }
		    $wcan raise $otag
if {[$obj class] == "cbutton"} {
		    $wcan lower "$otag isvg" "$otag idor"
}
		    if {[$obj config -fillenter] != "##"} {
			set btago "canvasb[string range [set obj] [expr {[string last "::" [set obj]] + 2}] end]"

			set brect [[$obj canvas] create [set prect] 0 [expr {$y0 + 2}] $wmax [expr {$y1 - 2}] -fill {} -fillopacity 0.2 -strokeopacity 0.2 -stroke {} -strokewidth 0 -tags $btago]
#Курсор на строке, вне ее, щелчек по кнопке
			set scv [$obj canvas]
			if {$tp != "check" && $tp != "radio"} {
			    $scv bind $brect <Enter> [list apply {{c r col o x y} {
				$c itemconfigure $r -fill $col -stroke $col
				$o enter $x $y
			    }} $scv $brect $bcol $obj %X %Y]
			    $scv bind $brect <Leave> [list apply {{c r o} {
				$c itemconfigure $r -fill {} -stroke {}
				$o leave
			    }} $scv $brect $obj]
			} else {
			    $scv bind $brect <Enter> [list $scv itemconfigure $brect -fill $bcol -stroke $bcol]
			    $scv bind $brect <Leave> [list $scv itemconfigure $brect -fill {} -stroke {}]
			}
			set scv [$obj canvas]
			$scv bind $brect <ButtonPress-1> [list $obj press]
			$scv bind $brect <ButtonRelease-1> [list $obj release %X %Y]
		    }
		}
	    }
	    set idr $cbut
	    lappend listmenu $cbut
	    set lmenu  $cbut
	    append lmenu " $listmenu"
	    set listmenu $lmenu
#puts "CMENU place wcan=$wcan listmenu=$listmenu"
#Устанавливаем размеры холста
	    if {$fr == 1}  {
		set wx [expr {[$cbut config -width] + $strw}]
#puts "PLACE wx=$wx hy=$hy canvas=[$erlib canvas] htongue=$htongue direction=$direction"
		if {$direction == "right" || $direction == "left"} {
		    set wx [expr {$wx + $htongue}]
		}
		if {$direction == "left" } {
		    $wcan move 0 $htongue 0
		}
		set hy [expr {[$cbut config -height] + $strw}]
#puts "PLACE wx=$wx hy=$hy canvas=[$erlib canvas]"
		lassign [$wcan bbox [$cbut tag]] xm0 ym0 xm1 ym1
		$wcan configure -width [expr {$xm1 - abs($xm0)}] -height [expr {$ym1 - abs($ym0)}]
	    } else {
#puts "MOVE self=[self]  -x=$Options(-x) -y=$Options(-y)"
		if {$Options(-x) != 0 && $Options(-y) != 0} {
		    my move $Options(-x) $Options(-y)
		}
	    }
	    set erlib $cbut
#	    my config -state hidden
	}
	default {
	    error "cmanu: bad type=$type for add"
	}
    }
    $wcan delete $srect
    if {$cbut == ""} {
	return $cbut
    }
    if {$type != "separator" } {
	foreach {x0 y0 x1 y1} [[$cbut canvas] bbox all] {break}
	set yc [expr {$yc + [::svgwidget::fpix $wcan [$cbut config -height]]}]

    } else {
	set yc [expr {$yc + [::svgwidget::fpix $wcan [$cbut config -height]] + $m1 }]
    }
    return $cbut
  }

  method class {} {
    return $wclass
  }

  method menulist {} {
    return $listmenu
  }

  method methodplace {} {
	return $tpmenu
  }

  method invoke {} {
    if {[winfo manager $wcan] != ""} {
	if {[my config -command] != ""} {
		uplevel #0 [my config -command]
	}
    }
  }

  method move {mdx mdy} {
    if {$fr == 1} {
	return
    }
    set i 0
    if {$mdx == 0 && $mdy == 0} {
#Return previous position
	set mdx1 [expr {$dx * -1.0}]
	set mdy1 [expr {$dy * -1.0}]
    } else {
	set mdx1 $mdx
	set mdy1 $mdy
	set dx $mdx
	set dy $mdy
    }
    foreach objmenu $listmenu {
#puts "CMENU move: objmenu=$objmenu"
	if {$i == 0} {
	    set i 1
	    continue
	}
	$objmenu move $mdx1 $mdy1
    }
    return
  }
  method state {stat} {
    my config -state $stat
  }

  method config args {
    variable Options
#    set svgtype [list circle ellipse group path  pline polyline ppolygon prect ptext]
#pimage - это делается отдельно
    if {[llength $args] == 1} {
	set args [lindex "$args" 0]
    }
#puts "Config args=$args length=[llength $args]"
    if {[llength $args] == 0} {
	return [array get Options]
    }
    if {[llength $args] % 2 != 0} {
#Чтение значения аттрибута
	if {[llength $args] == 1} {
#puts "config $args : $Options($args)"
	    if {$args == "-bg"} {
		return $Options(-background)
	    } else {
		return $Options($args)
	    }
	}
#puts "cframe Error args length: $args"
      error "use is: <object> config ?-option value?...\nargs=$args" 
    }
    foreach {option value} $args {
        switch $option {
	    -place -
	    -type {
	    }
	    -rx -
	    -bmenu -
    	    -height -
    	    -width {
    		set Options($option) $value
    	    }
	    -pad -
	    -ipad -
	    -strokewidth {
    		set Options($option) $value
    	    }
    	    -direction -
    	    -tongue {
    		set Options($option) $value
    	    }
    	    -menu {
    		set Options($option) $value
    	    }
    	    -command {
    		set Options($option) $value
		if {$fr == 1 && [winfo manager $wcan] != ""} {
		    $erlib config $option $value
		}
    	    }
	    -filloverstroke -
	    -stroke -
    	    -fillnormal {
    		set Options($option) $value
		if {$fr == 1 && [winfo manager $wcan] != ""} {
		    $erlib config $option "$value"
		}
    	    }
	    -x -
	    -y {
    		if {$fr == 1} {
    		    continue
    		}
		set  Options($option) [::svgwidget::fpix $wcan $value]
	    }
	    -state {
		if {$fr == 1} {
		    if {$value == "hidden"} {
			set  Options($option) $value
			if {[my config -place] == "canvas"} {
			    set plmenu [place info [my canvas]]
			}
			set xer [my forget]
			return
		    } elseif {$value == "normal"} {
			set  Options($option) $value
			if {[my config -place] == "window"} {
			    wm state [winfo toplevel [my canvas]] "normal"
			} else {
			    my place {*}$plmenu
			}
		    } else {
		    }
		    return
		}
		switch $value {
		    normal -
		    disabled -
		    hidden {
			set  Options($option) $value
#puts "CMENU STAT listmenu=$listmenu erlib=$erlib"
			if {[llength $listmenu] > 1 && ([lindex $listmenu 0] == [lindex $listmenu end])} {
			    set i 0
			    foreach objmenu $listmenu {
#puts "CMENU state: objmenu=$objmenu"
				if {$i == 0} {
				    set i 1
				    continue
				}
				$objmenu config -state $value
			    }
			}
		    }
		    default {
			error "Bad state=$value: must be normal, disabled, hidden"
		    }
		}
	    }
    	    default {
    		puts "cmenu: Bad option $option args=$args"
    	    }
	}
    }
  }    
  destructor {
#Кеш градиентов чистим всегда, даже если холст уже уничтожен
#вместе с toplevel: flushgrad работает только с массивом
    if {[info exists fr] && $fr == 1} {
		::svgwidget::flushgrad $wcan
    }
    if {$tpmenu == "window"} {
	set wmenu [winfo toplevel $wcan]
    }
    if {[info exist Options(-bmenu)]} { 
	set bm [my config -bmenu]
	if {$bm != "" && [info class instances cbutton $bm] != ""} {
    	    $bm config -menu ""
	}
    }

    foreach objmenu [lsort -unique $listmenu] {
	if {$objmenu ne [self] && [info command $objmenu] ne ""} {
	    catch {$objmenu destroy}
	}
    }
    set listmenu {}
    if {[winfo exists $wcan]} {
	::svgwidget::delfon $wcan
	if {$fr == 1} {
	    destroy $wcan
	}
    }
    if {$tpmenu == "window" && [info exists wmenu] && [winfo exists $wmenu]} {
	destroy $wmenu
    }
  }
}

oo::class create cframe {
  variable tkpath
  variable ptext
  variable pline
  variable prect
  variable ppolygon
  variable pimage
  variable matrix

  variable wcan
  variable wentry
  variable Options
  variable Canv
  variable listmenu
  variable xc
  variable yc
  variable canvasb
  variable btag
  variable tbut
#idt - текст
#idr - прямоугольник вокруг кнопки
#idbg - прямоугольник для эмуляции -background у холста
#idg - группв, объединяющая idr,idt и $idm
  variable idr
  variable idt
  variable bidt
  variable idtb
  variable idbg
  variable geotop 
  variable wclass
  variable onemm2px
  variable boxargs
#fr = 0 кнопки создаются на внешнем холсте
#fr - 1 кнопки создаются на внутреннем холсте для внешнего фрейма
  variable fr
  variable relwdt

  constructor {w {args ""}} {
    if {[catch {package present tko}]}  {
#Используется пакет tkpath
	set tkpath "::tkp::canvas"
	set ptext "ptext"
	set pline "pline"
	set prect "prect"
	set ppolygon "ppolygon"
	set pimage "pimage"
	set matrix "::tkp::matrix"
    } {
#Используется пакет tko
	set tkpath "::tko::path"
	set ptext "text"
	set pline "line"
	set prect "rect"
	set ppolygon "polygon"
	set pimage "image"
	set matrix "::tko::matrix"
    }
    set boxargs ""
    set wcan $w
    set fr 0
    set wclass "cframe"
    set xc0 0
    set yc0 0
    set type "frame"
    set ind [lsearch $args "-type"]
    if {$ind > -1} {
	incr ind
	set type [lindex $args $ind]
    }

    catch {unset Options}
    if {![winfo exists $wcan]} {
#	tkp::canvas $wcan -bd 0 -highlightthickness 0
	[set tkpath] $wcan -bd 0 -highlightthickness 0
	set Options(-background) [[winfo parent $wcan] cget -background]
	$wcan configure -background $Options(-background)
	set fr 1
    } else {
	set ind [lsearch $args "-x"]
	if {$ind > -1} {
	    incr ind
	    set xc0 [lindex $args $ind]
	}
	set ind [lsearch $args "-y"]
	if {$ind > -1} {
	    incr ind
	    set yc0 [lindex $args $ind]
	}
	set xc0 [::svgwidget::fpix $wcan $xc0]
	set yc0 [::svgwidget::fpix $wcan $yc0]
    }
    set onemm2px [::svgwidget::fpix $w 1m]
#Запоминаем геометрию главного окна
    set topw [winfo toplevel $wcan]
    set geotop ""
#Вставить проверку wcan на canvas!!

    set tbut $type
#puts "CFRAME: type=$type tbut=$tbut args=$args fr=$fr "
    set Options(-strokewidth) 	0.5m
    set Options(-rx) 		2m
    set Options(-fillnormal) 	""
    set Options(-filloverstroke) 0
    set Options(-stroke)	cyan
    set Options(-strokeopacity) 1.0
#    set Options(-width)		10c
#    set Options(-height)	7c
    set Options(-width)		10m
    set Options(-height)	7m
    set Options(-state) "normal"
    set Options(press) 0
    switch -- $::tcl_platform(platform) {
	"windows"        {
		set svgFont "Arial Narrow"
	    }
	"unix" - default {
		set svgFont "Nimbus Sans Narrow"
	    }
    }
    switch $type {
	clframe {
	    set Options(-fontfamily) "$svgFont"
	    set Options(-text) "label frame"
	    set Options(-fontsize) 3m
	    set Options(-filltext) "black"
	    set Options(-stroketext) "black"
	    set Options(-strokewidthtext) 0
	    set Options(-width)		10m
	    set Options(-height)	7m
	    set Options(-fillopacity)	1.0
	    set Options(-bgopacity)	1.0
	    $wcan gradient create linear -stops { { 0.05 "#87ceeb" 1.00} { 0.17 "#ffffff" 1.00} { 0.29 skyblue 1.00} { 0.87 "#ffffff" 1.00} { 1.00 skyblue 1.00}} -lineartransition {1.00 0.00 0.75 1.00}
	}
	ccombo -
	cspin -
	centry {
	    set Options(-rx)	1.5m
	    set Options(-text) ""
	    set  Options(-values) ""
	    if {[string range $::tcl_platform(machine) 0 2] != "arm"} {
		set  Options(-fontsize) 3m
	    } else {
		set  Options(-fontsize) 1m
	    }
	}
	roundframe -
	frame {
	    set Options(-text) ""
	    set  Options(-fontsize) 0
	    set Options(-fillopacity)	1.0
	    set Options(-bgopacity)	1.0
	    set gradCloud [$wcan gradient create linear -stops { { 0.05 "#87ceeb" 1.00} { 0.17 "#ffffff" 1.00} { 0.29 skyblue 1.00} { 0.87 "#ffffff" 1.00} { 1.00 skyblue 1.00}} -lineartransition {1.00 0.00 0.75 1.00}]
	}
	default {
	    if {$fr == 1} {
		destroy $wcan
	    }
    	    error "cframe: Unknown type=$type: must be clframe, ccombo, cspin, centry, frame"
	}
    }
    my config $args
    if {![info exists Options(-fillbox)]} {
	set Options(-fillbox) $Options(-fillnormal)
    }
    set strwidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
    if {$fr == 1} {
	set entwidth [::svgwidget::fpix $wcan $Options(-width)]
	$wcan configure -width [expr {$strwidth + $entwidth}]
    }
#    set obje [string range [self] [string first "Obj" [self]] end]
    set obje [string range [self] [expr {[string last "::" [self]] + 2}] end]
    set wentry "$wcan.entry$obje"
    switch $type {
	clframe {
	    set fontsize [::svgwidget::fpix $wcan $Options(-fontsize)]
#	    set idt [$wcan create [set ptext] 0 0 -textanchor nw -text $Options(-text) -fontsize $fontsize -fontfamily $Options(-fontfamily) ]
	    set idt [$wcan create [set ptext] [expr {$strwidth / 2.0}] [expr {$strwidth / 1.0}] -textanchor nw -text $Options(-text) -fontsize $fontsize -fontfamily $Options(-fontfamily) ]
	    foreach {xy0 yt0 xt1 yt1} [$wcan bbox $idt] {break}
	    $wcan delete $idt
	    set ycoords [expr {$strwidth / 1.0}]
	}
	centry {
	    set fonte "Helvetica [winfo pixels $wcan $Options(-fontsize)]"
#puts "CENTRY font=$fonte="
	    set ycoords $strwidth
	    if {[info exists Options(-textvariable)]} {
		set cent [entry $wentry -background snow -bd 0 -highlightthickness 0 -font "$fonte" -highlightbackground gray85 -highlightcolor skyblue -justify left -relief sunken -readonlybackground snow -textvariable $Options(-textvariable)]
	    } else {
		set cent [entry $wentry -background snow -bd 0 -highlightthickness 0 -font "$fonte" -highlightbackground gray85 -highlightcolor skyblue -justify left -relief sunken -readonlybackground snow ]
	    }
	    if {$fr == 1 } {
		pack $wentry -in $wcan -fill x -expand 1 -padx $Options(-rx)  -pady 1.0m
	    } else {
		set entwidth [::svgwidget::fpix $wcan $Options(-width)]
		set entheight [::svgwidget::fpix $wcan $Options(-height)]
		place $wentry -in $wcan -x [expr {$xc0 + $onemm2px }] -y [expr {$yc0 + $ycoords}] -width [expr {$entwidth - $onemm2px * 2}] -height [expr {$entheight - $ycoords * 2}]
	    }
	    raise $wentry
	}
	cspin {
	    set fonte "Helvetica [winfo pixels $wcan $Options(-fontsize)]"
#puts "CSPIN font=$fonte="
	    set ycoords $strwidth
	    if {[info exists Options(-textvariable)]} {
		set cent [spinbox $wentry -background snow -bd 0 -highlightthickness 0 -font "$fonte" -highlightbackground gray85 -highlightcolor skyblue -justify left -relief sunken -readonlybackground snow -textvariable $Options(-textvariable)]
	    } else {
		set cent [spinbox $wentry -background snow -bd 0 -highlightthickness 0 -font "$fonte" -highlightbackground gray85 -highlightcolor skyblue -justify left -relief sunken -readonlybackground snow ]
	    }
	    if {$fr == 1 } {
		pack $wentry -in $wcan -fill x -expand 1 -padx $Options(-rx)  -pady 1.0m
	    } else {
		set entwidth [::svgwidget::fpix $wcan $Options(-width)]
		set entheight [::svgwidget::fpix $wcan $Options(-height)]
		place $wentry -in $wcan -x [expr {$xc0 + $onemm2px }] -y [expr {$yc0 + $ycoords}] -width [expr {$entwidth - $onemm2px * 2}] -height [expr {$entheight - $ycoords * 2}]
	    }
	    raise $wentry
	}
	ccombo {
	    set fonte "Helvetica [winfo pixels $wcan $Options(-fontsize)]"
#puts "CCOMBO font=$fonte="
	    set ycoords $strwidth
	    ttk::style configure My.TCombobox -borderwidth 0 -fieldbackground white -focuscolor white -selectbackground white -selectborderwidth 0 -selectforeground black -padding 0 -arrowsize 5m -background white
	    ttk::style map My.TCombobox -fieldbackground { readonly white}
	    ttk::style map My.TCombobox -selectbackground {readonly white}
	    ttk::style map My.TCombobox -selectforeground {readonly black}
	    ttk::style map My.TCombobox -background {readonly white}
	    ttk::style map My.TCombobox -foreground {readonly black}
	    ttk::style map My.TCombobox -fieldbackground [list "readonly" "white"]
#Для Windows -focusfill == -fieldbackground
	    ttk::style map My.TCombobox -focusfill [list "readonly focus" "white"]

	    if {[info exists Options(-textvariable)]} {
		set cent [ttk::combobox $wentry -style My.TCombobox -values "$Options(-values)" -font "$fonte" -textvariable $Options(-textvariable)]
	    } else {
		set cent [ttk::combobox $wentry -style My.TCombobox -values "$Options(-values)" -font "$fonte"]
	    }
	    if {$fr == 1 } {
		pack $wentry -in $wcan -fill x -expand 1 -padx $Options(-rx)  -pady 1.0m
	    } else {
		set entwidth [::svgwidget::fpix $wcan $Options(-width)]
		set entheight [::svgwidget::fpix $wcan $Options(-height)]
		place $wentry -in $wcan -x [expr {$xc0 + $onemm2px }] -y [expr {$yc0 + $ycoords}] -width [expr {$entwidth - $onemm2px * 2}] -height [expr {$entheight - $ycoords}]
	    }
	    raise $wentry
	}
	default {
	    set ycoords $strwidth
	}
    }
    set crx [::svgwidget::fpix $wcan $Options(-rx)]
    set canvasb "canvasb"

    if {$fr} {    
	set ch [$wcan cget -height]
	set cw [$wcan cget -width]
    } else {
	set ch [::svgwidget::fpix $wcan $Options(-height)]
	set cw [::svgwidget::fpix $wcan $Options(-width)]
    }
#puts "ch=$ch cw=$cw ycoords=$ycoords xc0=$xc0 yc0=$yc0 strwidth=$strwidth"
    set btag "canvasb[string range [self] [expr {[string last "::" [self]] + 2}] end]"
    if {$fr} {
	set ch [$wcan cget -height]
	set cw [$wcan cget -width]	
#Эмуляция background для холста
	set idbg [$wcan create [set prect] $xc0 $yc0 [expr {$xc0 + $cw}] [expr {$yc0 + $ch}] -stroke {} -strokewidth 0 -fill $Options(-background) -tags [list Background obj $canvasb $btag [linsert $btag end swgbg]]] 
    }
    if {$fr == 1 || $tbut == "clframe" } {
	set idr [$wcan create [set prect] $xc0 [expr {$yc0 + $ycoords}] [expr {$xc0 + $cw}] [expr {$yc0 + $ch - $ycoords}] -stroke {} -strokewidth 0] 
    } else {
	set idr [$wcan create [set prect] $xc0 $yc0 [expr {$xc0 + $cw}] [expr {$yc0 + $ch + $ycoords}] -stroke {} -strokewidth 0] 
    }
    my changestrwidth

    $wcan itemconfigure $idr -fill $Options(-fillnormal) -stroke $Options(-stroke) -rx $crx -tags [list Rectangle obj $canvasb $btag $tbut [linsert $btag end $tbut] utag$idr]
    my changestrwidth $strwidth
    $wcan itemconfigure $idr -stroke $Options(-stroke)
    if {$tbut == "centry" || $tbut == "cspin" || $tbut == "ccombo"} {
	set bg [$wentry cget -background]
	if {$bg == ""} {
	    set bg "white"
	}
	$wcan itemconfigure $idr -fill $bg
    }
    set idr "utag$idr"
#Заголовок
    if {$tbut == "clframe"} {
	set idt [$wcan create [set ptext] [expr {$xc0 + ($cw - $strwidth * 2) / 2.0}] [expr {$yc0 + 1}] -textanchor n -text $Options(-text) -fontsize $fontsize -fontfamily $Options(-fontfamily) -tags [list Text obj $canvasb "$btag"]]
    }
    if {$fr == 1} {
	if {$tbut == "frame" || $tbut == "clframe"} {
#puts "CFRAME=[self]: coords=[$wcan coords $idr] idr=$idr"
	    bind $wcan <Configure> [list [self] onConfigure %w %h]
	} else {
	    bind $wcan <Configure> [list [self] resize %w %h 0]
	}
#	lassign [$wcan coords $idbg] x0 y0 x1 y1
	$wcan coords $idbg 0 0 [my config -width] [my config -height]
	$wcan lower $idbg $idr
    }
#puts "[self]"
    return [self]
  }
  method entry {} {
	if {$tbut != "centry" && $tbut != "cspin" && $tbut != "ccombo"} {
	    return ""
	}
	return "$wentry"
  }

  method resize {wx hy {from 1}} {
#puts "cframe resize: self=[self] fr=$fr wx=$wx hy=$hy"
    set topw [winfo toplevel $wcan]
    set geotek [wm geometry $topw]
    set geotop $geotek
    
    if {$fr == 1} {
	set wx1 [winfo width $wcan]
#Два справа???
	set hy1 [winfo height $wcan]
    } else {
	set wx1 [::svgwidget::fpix $wcan $Options(-width)]
	set hy1 [::svgwidget::fpix $wcan $Options(-height)]
    }
#puts "cframe resize: fr=$fr wx=$wx hy=$hy wx1=$wx1 hy1=$hy1  idr=$idr"

    foreach {x0 y0 x1 y1} [$wcan coords $idr] {break}
#puts "x0=$x0 y0=$y0 x1=$x1 y1=$y1"
    set swidth [$wcan itemcget $idr -strokewidth]
    if {$fr == 1} {
	if {$hy1 <= [expr {$swidth * 2.0}] || $wx1 <= [expr {$swidth * 2.0}]} {
	    return
	}
	set x1 [expr {$wx - $swidth / 2.0}]
	set y1 [expr {$hy - $swidth / 2.0}]
	if {$tbut == "clframe"} {
#Масштабирование шрифта
	    lassign [$wcan bbox $idt] tx0 ty0 tx1 ty1
	    lassign [$wcan bbox $idr] rx0 ry0 rx1 ry1
	    if {[expr {$tx1 - $tx0}] > [expr {$rx1 - $rx0}] || [expr {$ty1 - $y0}] > [expr {$ry1 - $ry0}] } {
		$wcan itemconfigure $idt -fontsize [::svgwidget::fpix $wcan $Options(-fontsize)]
	    }
	    $wcan itemconfigure $idr -strokewidth [::svgwidget::fpix $wcan $Options(-strokewidth)]
	    set fonts [$wcan itemcget $idt -fontsize]
	    set wstr [$wcan itemcget $idr -strokewidth]
	    $wcan coords $idr [expr {$wstr / 2.0}] [expr {($fonts + $wstr) / 2.0}] $x1 $y1
	} else {
	    $wcan coords $idr [expr {$swidth / 2.0}] [expr {$swidth / 2.0}] $x1 $y1
	}
    } else {
	set x1 [expr {$x0 + $wx}]
	set y1 [expr {$y0 + $hy}]
	$wcan coords $idr $x0 $y0 $x1 $y1
    }

    if {$fr == 0 && ($tbut == "centry" || $tbut == "cspin" || $tbut == "ccombo")} {
	place configure $wentry -width [expr {$wx - $onemm2px * 2}] -height [expr {$hy - $onemm2px * 2 }]
	return
    }
    
    if {[info exists idr] && $tbut == "clframe"} {
	foreach {xc yc } [$wcan coords $idt] {break}
	if {$fr == 1} {
	    $wcan coords $idt [expr {($wx - $swidth * 2) / 2.0 }]   $yc
	} else {
	    $wcan coords $idt [expr {($x0 + $wx - $swidth * 2 * 0) / 2.0 }]   $yc
	}
    }
    if {[info exists bidt]} {
	my boxtext
    }
    if {$from && $fr} {
	foreach {x1 y1 x2 y2} [$wcan bbox $btag] {break}
	$wcan configure -width [expr {$x2 + $x1}] -height [expr {$y2 + $y1}]
    }
    if {[info exists idbg] && $fr == 1} {
	$wcan coords $idbg 0 0 [winfo width $wcan] [winfo height $wcan]
    } 
  }

  method canvas {} {
    return $wcan
  }
  method boxtext {args} {
    if {$tbut != "clframe"} {
	return
    }
    if {$args != "" && [expr {[llength $args] % 2}]} {
	error "metod boxtext, args missing: <obj clframe> boxtext \[option value... \[option value]] "
    }
    if {$args != ""} {
	set boxargs $args
    } else {
	set args $boxargs
    }
    set ipadx [::svgwidget::fpix $wcan 1m]
    set ipady 0
	set ind [lsearch $args "-ipadx"]
	if {$ind > -1} {
	    incr ind
	    set ipadx [::svgwidget::fpix $wcan [lindex $args $ind]]
	}
	set ind [lsearch $args "-ipady"]
	if {$ind > -1} {
	    incr ind
	    set ipady [::svgwidget::fpix $wcan [lindex $args $ind]]
	}
    if {$fr == 1} {
	lassign [$wcan coords $idt] xc yc
	$wcan coords $idt $xc 0
    }
    foreach {xt0 yt0 xt1 yt1} [$wcan bbox $idt] {break}
    if {[info exist yt1]} {
	set swid [$wcan itemcget $idr -strokewidth]
	set xt0 [expr {$xt0 - $ipadx}]
	set xt1 [expr {$xt1 + $ipadx}]
	set yt0 [expr {$yt0 + $swid}]
	set yt1 [expr {$yt1 + $ipady * 2}]
	lassign [$wcan coords $idt] xc yc
	$wcan coords $idt $xc [expr {$yc + $ipady + $swid / 2}]
	array set ararg $args
	foreach elm "-ipadx -ipady" {
	    if {[info exist ararg($elm)]} {
		unset ararg($elm)
	    }
	}
	foreach elm "-rx -strokewidth" {
	    if {[info exist ararg($elm)]} {
		set ararg($elm) [::svgwidget::fpix $wcan $ararg([set elm])]
	    }
	}
	if {![info exist ararg(-strokewidth)]} {
	    set ararg(-strokewidth) [$wcan itemcget $idr -strokewidth]
	}
	if {![info exist ararg(-stroke)]} {
	    set ararg(-stroke) "[$wcan itemcget $idr -stroke]"
	}
	if {![info exist ararg(-fill)]} {
	    set ararg(-fill) $Options(-fillbox)
	}
	if {[info exists bidt]} {
#	    $wcan coords $bidt $xt0 $yt0 $xt1 $yt1
	    set swid [$wcan itemcget $idr -strokewidth]
	    $wcan itemconfigure $bidt {*}[array get ararg]
	    set swidN [$wcan itemcget $bidt -strokewidth]
#puts "BOXTEXT: xt0=$xt0 yt0=$yt0"
if {$yt0 < 0.0} {
    set yt1 [expr {$yt1 + abs($yt0)}]
    set yt0 0
}
	    $wcan coords $bidt $xt0 [expr {$yt0 + $swid + ($swidN - $swid) / 2.0}] $xt1 [expr {$yt1 + $swid + ($swidN - $swid) / 2.0}]
	$wcan coords $idt $xc [expr {$yc + $ipady + $swid + ($swidN - $swid) / 2}]
	    
	} else {
	    set bidt [$wcan create [set prect] $xt0 $yt0 $xt1 $yt1 {*}[array get ararg] -tags [list Boxtext $canvasb $btag {*}[linsert $btag end boxtext]]]
	    $wcan lower $bidt $idt
	}
	if {[info exists idt]} {
	    lassign [$wcan coords $idr] x0 y0 x1 y1
	    set fonts [$wcan itemcget $idt -fontsize]
	    set wstr [$wcan itemcget $idr -strokewidth]
	    lassign [$wcan coords $idt] x0t y0t
	    if {$fr == 1 } {
		$wcan coords $idr $x0  [expr {$fonts / 2.0 + $wstr }] $x1 $y1
	    } else {
		$wcan coords $idr $x0  [expr {$y0t + $fonts / 2.0 + $wstr }] $x1 $y1
	    }
	}
    }
  }

  method type {} {
    return "$tbut"
  }
  method config args {
    variable Options
#    set svgtype [list circle ellipse group path  pline polyline ppolygon prect ptext]
#pimage - это делается отдельно
    if {[llength $args] == 1} {
	set args [lindex "$args" 0]
    }
#puts "Config args=$args length=[llength $args]"
    if {[llength $args] == 0} {
	return [array get Options]
    }
    if {[llength $args] % 2 != 0} {
#Чтение значения аттрибута
	if {[llength $args] == 1} {
#puts "config $args : $Options($args)"
	    if {$args == "-bg"} {
		return $Options(-background)
	    } else {
		return $Options($args)
	    }
	}
#puts "cframe Error args length: $args"
      error "use is: <object> config ?-option value?...\nargs=$args" 
    }
    foreach {option value} $args {
        switch $option {
	    -background -
	    -bg {
		if {$fr} {
		    set  Options(-background) $value
    		    if {[info exist idbg]} {
			set oldfill ""
			catch {set oldfill [$wcan itemcget $idbg -fill]}
			$wcan itemconfigure $idbg -fill $value
			::svgwidget::delGradBg $wcan $oldfill
		    }
		}
	    }
	    -bgopacity {
		if {$fr} {
		    set  Options(-bgopacity) $value
    		    if {[info exists idbg]} {
			$wcan itemconfigure $idbg -fillopacity $value
		    }
		}
	    }
	    -x -
	    -y {
    		if {[info exists idr] || $fr} {
    		    continue
    		}
		set  Options($option) $value
	    }
	    -type {
    		if {[info exists idr]} {
    		    continue
    		}
		set  Options($option) $value
	    }
    	    -relwidth {
    		    set Options($option) $value
    		    if {$value > 0 && $value <= 1.0} {
    			set relwdt $value
    		    } else {
    			set relwdt [winfo pixels $wcan $value]
    			set Options($option) $relwdt
    		    }
	    }
    	    -width -
    	    -height {
    		set Options($option) $value
		if {[info exists idr]} {
		    my resize [winfo pixels $wcan $Options(-width)] [winfo pixels $wcan $Options(-height)]
#		    my resize $Options(-width) $Options(-height)
		}
    	    }
        
    	    -fontsize {
    		if {$tbut == "clframe"} {
    		    set Options($option) $value
		    if {[info exists idt]} {
    foreach {x0 y0 x1 y1} [$wcan coords $idr] {break}
#puts "x0=$x0 y0=$y0 x1=$x1 y1=$y1"
    set swidth [$wcan itemcget $idr -strokewidth]
			$wcan itemconfigure $idt -fontsize [::svgwidget::fpix $wcan $value]
			if {[info exists bidt]} {
			    my boxtext
			}

	    set fonts [$wcan itemcget $idt -fontsize]
	    set wstr [$wcan itemcget $idr -strokewidth]
	    lassign [$wcan coords $idt] x0t y0t
	    $wcan coords $idr [expr {$x0 - $swidth / 2.0 + $wstr / 2.0}] [expr {$y0t + ($fonts + $wstr) / 2.0}] $x1 $y1

		    }
		} elseif {$tbut == "centry" || $tbut == "cspin" || $tbut == "ccombo"} {
    		    set Options($option) $value
		}
    	    }
	    -filloverstroke -
    	    -stroke {
    		set Options($option) $value
		if {[info exists idr]} {
		    $wcan itemconfigure $idr $option $value
		}
    	    }
    	    -text {
    		if {$tbut == "clframe"} {
    		    set Options($option) $value
		    if {[info exists idt]} {
			$wcan itemconfigure $idt -text $value
		    }
		    if {[info exists bidt]} {
			my boxtext
		    }
		}
    	    }
    	    -values {
    		if {$tbut != "ccombo"} {
    		    return
    		}
    		set Options($option) $value
    	    }
	    -strokeopacity {
    		if {$tbut == "clframe" || $tbut == "frame"} {
    		    set Options($option) $value
		    if {[info exists idr]} {
			$wcan itemconfigure $idr $option $value
		    }
		}
    	    }
    	    -fillopacity {
		if {[info exists idr] } {
    		    set Options($option) $value
		    if {[info exists idr]} {
			$wcan itemconfigure $idr $option $value
			if {$tbut == "clframe" || $tbut == "frame"} {
			    my fonGradAll
			}
		    }
		}
    	    }
    	    -fillnormal {
    		set Options($option) $value
		if {[info exists idr]} {
		    $wcan itemconfigure $idr -fill $value
		    if {$tbut == "clframe" || $tbut == "frame"} {
			my fonGradAll
		    }
		}
    	    }
    	    -fillbox {
    		if {$tbut == "clframe"} {
    		    set Options($option) $value
		    if {[info exists bidt]} {
			$wcan itemconfigure $bidt -fill $value
		    }
		}
    	    }
	    -strokewidth {
    		set Options($option) $value
		if {[info exists idr]} {
		    my changestrwidth [::svgwidget::fpix $wcan $value]
#		    my changestrwidth
		}
    	    }
	    -textvariable {
		variable $value
    		set Options($option) $value
    		if {![info exists $value]} {
    		    set $value ""
    		}
#puts "VALUE textvariable ($value) -variable: [subst $$value]"
	    }
	    -rx {
		    set Options($option) $value
		    if {[info exists idr]} {
			$wcan itemconfigure $idr $option [::svgwidget::fpix $wcan $value]
		    }
	    }
	    -state {
    		if {$tbut == "clframe"} {
		    switch $value {
			normal -
			disabled -
			hidden {
			    set  Options($option) $value
			    if {[info exists idr]} {
	   			$wcan itemconfigure $btag -state $value
			    }
			}
			default {
			    error "Bad state=$value: must be normal, disabled, hidden"
			}
		    }
		} else {
		    switch $value {
			normal {
			    if {[info exists idr]} {
	   			$wcan itemconfigure $btag -state $value
	   			$wentry configure -state $value
				if {$Options($option) == "hidden"} {
				    foreach {rx0 ry0 rx1 ry1} [$wcan coords $idr] {
					place configure $wentry -width [expr {$rx1 - $rx0 - $onemm2px * 4}] -height [expr {$ry1 - $ry0 - $onemm2px * 2 }] -y [expr {$ry0 + $onemm2px  }] -x [expr {$rx0 + $onemm2px * 2 }]
				    }
				}
			    }
			    set  Options($option) $value
			}
			disabled {
			    set  Options($option) $value
			    if {[info exists idr]} {
	   			$wcan itemconfigure $btag -state $value
	   			$wentry configure -state $value
			    }			
			}
			hidden {
			    set  Options($option) $value
			    if {[info exists idr]} {
	   			$wcan itemconfigure $btag -state $value
	   			place forget $wentry 
			    }
			}
			default {
			    error "Bad state=$value: must be normal, disabled, hidden"
			}
		    }
		}
	    }
    	    default {
    		puts "cframe: Bad option $option"
    	    }
	}
    }	

  }
  method move {dx dy} {
    if {$fr == 0} {
	$wcan move $btag $dx $dy
    }
    return $btag
  }

  destructor {
#Кеш градиентов чистим всегда, даже если холст уже уничтожен
#вместе с toplevel: flushgrad работает только с массивом
    if {[info exists fr] && $fr == 1} {
		::svgwidget::flushgrad $wcan
    }
    if {[winfo exist $wcan]} {
	$wcan delete $btag
	if {$fr == 1} {
	    bind $wcan  <Configure> {}
	    ::svgwidget::delfon $wcan
	    destroy $wcan
	} else {
	    if {$fr == 0 && ($tbut == "centry" || $tbut == "cspin" || $tbut == "ccombo")} {
		destroy $wentry
	    }
	}
    }
  }

}

oo::define mbutton {
    eval $::methodman
}
oo::define cframe {
    eval $::methodman
    eval $::methscaleGroup
    eval $::methfonGradAll
}
oo::define cmenu {
    eval $::methodman
}

package provide svgwidgets 0.9.2
