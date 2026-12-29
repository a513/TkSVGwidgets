package require svgwidgets
#package require wm
variable b1
variable clfrv
variable went 
variable xgrad 
variable tkpfr
variable vrc1
variable vrc3
variable vrc4

variable z1
variable z2
if {[winfo exist .dsvg]} {
catch {package require wm}
    tk busy hold .dsvg
} else {
    set ::listO ""
}
proc selectwsvg {win x y} {
    puts "$win $x $y"
    set x0 $x
    incr x0 -1
    set x1 $x
    incr x1
    set y0 $y
    incr y0 -1
    set y1 $y
    incr y1
    lassign [$win bbox 0] xr0 yr0 xr1 yr1
    set ::rid -1
    foreach id [$win find overlapping $x0 $y0 $x1 $y1] {
	foreach {xt0 yt0 xt1 yt1} [$win bbox $id] {
	    if {$xt0 >= $xr0 && $yt0 >= $yr0 && $xt1 <= $xr1 && $yt1 <= $yr1} {
		set ::rid $id
	    }
	}
    }
    if {$::rid > -1} {
	if {[llength [$win itemcget $::rid -tags]] > 3} {
	    set idtag "[lindex [$win itemcget $::rid -tags] 3]"
	} else {
	    set idtag "[lindex [$win itemcget $::rid -tags] 0]"
	}
	set obj "[string range $idtag 7 end]"
	if {[string range $obj 0 2 ] == "Obj"} {
	    set ::rid "::oo::$obj"
	} else {
	    set ::rid "::$obj"
	}
    }
    puts "Selected svg-widget: $::rid"
}

proc updategrad {obj} {
    set w [$obj canvas]
    set gr [$obj config -fillnormal]
    set oldgr {}
    if {[svgwidget::valkind $w $gr] == "gradient"} {
	set gg [gengrad::generateGradient $w $gr]
	set oldgr [$obj config -fillnormal]
    } else {
	set gg [gengrad::generateGradient ]
    }
    if {$gg == ""} {
	return
    }
    set newgr [eval [set w] [set gg]]
    $obj config -fillnormal $newgr
    if {$oldgr != ""} {
	[$obj canvas] gradient delete $oldgr
	set oldgr {}
    }
}

proc folderbrown {canv} {
    set grfolder [$canv create group]
    set path1 [$canv create path "M 2 3 L 2 10 L 1 10 L 1 29 L 12 29 L 13 29 L 31 29 L 31 8 L 30 8 L 30 5 L 16 5 L 14 3 L 2 3 z "]
    $canv itemconfigure $path1 -parent $grfolder -fill "#8b6039" -strokewidth 0
    set path2 [$canv create path "m 2 3 0 7 9 0  L 13 8 30 8 30 5 16 5 14 3 2 3 Z"]
    $canv itemconfigure $path2  -parent $grfolder -fillopacity 0.33 -fillrule "evenodd" -fill black -strokewidth 0
    set path3 [$canv create path "M 14 3 L 15 6 L 30 6 L 30 5 L 16 5 L 14 3 z M 13 8 L 11 10 L 1 10 L 1 11 L 12 11 L 13 8 z"]
    $canv itemconfigure $path3 -parent $grfolder -fillopacity 0.2 -fillrule "evenodd" -fill "#ffffff"  -strokewidth 0
    set path4 [$canv create path "M 13 8 L 11 9 L 2 9 L 2 10 L 11 10 L 13 8 z M 1 28 L 1 29 L 31 29 L 31 28 L 1 28 z"]
    $canv itemconfigure $path4 -parent $grfolder -fillopacity 0.2 -stroke "#614d2e" -fill "#614d2e" -fillrule "evenodd" -strokewidth 0
    return $grfolder
}

proc foldercolor {canv fcol} {
    set grfolder [$canv create group]
    set path1 [$canv create path "M 0.0 0.0 L 0.0 1.0 L 0.0 16.0 L 1.0 16.0 L 16.0 16.0 L 16.0 15.0 L 16.0 2.0 L 9.0 2.0 L 7.0 0.0 L 7.0 0.0 L 7.0 0.0 L 1.0 0.0 L 0.0 0.0 Z \
	    M 1.0 1.0 L 4.0 1.0 L 6.6 1.0 L 7.6 2.0 L 3.6 6.0 L 3.6 6.0 L 1.0 6.0 L 1.0 1.0 Z \
	    M 6.0 5.0 L 15.0 5.0 L 15.0 15.0 L 1.0 15.0 L 1.0 7.0 L 2.6 7.0 L 4.0 7.0 L 4.0 7.0 L 4.0 7.0 L 6.0 5.0 Z"]
    $canv itemconfigure $path1 -parent $grfolder -fill $fcol -strokewidth 1 -stroke $fcol
    return $grfolder
}

proc exitcanvas {t {mestok "XAXA"}} {
	variable ::erm
	set erlib [mbutton new "$t.message" -type yesno  -fillnormal white -text "$mestok" ]
	set herlib [expr {int([winfo fpixels "$t.message" [$erlib config -height]])}]
	set werlib [expr {int([winfo fpixels "$t.message" [$erlib config -width]])}]
	wm resizable $t 0 0
	set werlib [expr {[winfo width $t.c] / 2 - $werlib / 2}]
	set herlib [expr {[winfo height $t.c] / 4 }]
	set rr [$erlib place -in $t -x $werlib -y $herlib]
	wm resizable $t 1 1
	if {$rr != "yes"} {
	    return
	}
	set allo "[info class instances cbutton] [info class instances ibutton] [info class instances mbutton] [info class instances cmenu]  [info class instances cframe]"
	foreach {oo} $allo {
	    set ind 0
	    foreach omain $::listO {
		if {"$oo" != "$omain"} {
		    continue
		}
		set ind 1
		break
	    }
	    if {$ind == 0} {
		if {[string rang [$oo canvas] 0 2] != ".st"} {
		    $oo destroy
		}
	    }
	}
	destroy $t
	puts "Example scriptButtonCanvas.tcl ended"
	if {[winfo exist .dsvg]} {
	    tk busy forget .dsvg
	}
	return
}
proc createMenu {} {
#Menu
    variable t
    if {[$::butm1 config -menu] !=""} {
	[$::butm1 config -menu] destroy
	$::butm1 config -menu {}
    }
    variable dtype
    set menu [cmenu new $t.c -direction $dtype]
    $menu add check -text check1 -variable z2
    $menu add command -text [mc Command] -command {puts "Enter Button Command"}
    $menu add radio -text radio1 -variable z1 -value 0
    $menu add radio -text radio2 -variable z1 -value 1
    set mbut [$menu add finish]
    $menu config -state hidden
    $mbut config -stroke chocolate
    $::butm1 config -menu $menu
    return $menu
}


wm state . withdraw
variable t
set t ".test"
destroy $t
toplevel $t

wm geometry $t 800x550+50+50
wm minsize $t 700 500
wm title $t "SVG-widgets: all to one canvas with resize"

set tkpfr [cbutton new $t.c -type frame -strokewidth 0 -stroke "" -fillnormal yellow]
#или
#set tkpfr [cframe new $t.c -type frame -strokewidth 0 -stroke "" -fillnormal yellow]

#canvas::gradient $t.c -direction x -color1 cyan -color2 yellow
#Обязательно выполнить update !!!!
update
pack $t.c -in $t -fill both -expand 1 -padx 3m -pady 3m
set bb [bind $t.c <Configure> ]
#Включаем масштабирование содержимого холста
#$tkpfr resizeGroup
#bind $t.c <Configure> "scaleGroup %W %w %h %x %y;[set bb]"

set went [cframe new $t.c -type centry -rx 2m -height 7m  -x 110 -y 40 -width 500]
[$went entry] delete 0 end
[$went entry] insert 0 [mc {To generate the gradient code, use the "Update Gradient" button.}]

#SVG-фрейм
set b1 [cbutton new $t.c -type frame -rx 5m -y 90 -height 340 -x 40 -width 260]
set hrect 130
set xa1 [cbutton create Прямоугольник $t.c -type rect  -text [mc Rectangle] -fontweight bold -x 80 -width 180 -y $hrect -height 45]
set hrect [expr {$hrect + 45 + 20}]
set xa2 [cbutton new $t.c -type round  -text [mc Semicircular] -fontsize 3m -x 80 -width 180 -y $hrect -height 45]
set hrect [expr {$hrect + 45 + 20}]
set xa3 [cbutton new $t.c -type ellipse  -text [mc Ellipse] -fontsize 5m -fontslant italic -x 80 -width 180 -y $hrect -height 45]
set hrect [expr {$hrect + 45 + 20}]
set xa4 [cbutton new $t.c -type rect  -text [mc Rounded] -fontsize 4m -rx 2m  -compound none -x 80 -width 180 -y $hrect -height 45 -ipad "1m 7m  3m 7m"]
eval  [subst {$xa4 config -command {puts "Закруглеённый=[set xa4] Левый фрейм=[set b1]"}}]
set img [foldercolor [$xa4 canvas] "blue" ]
$xa4 config -image "[$xa4 canvas] $img"
[$xa4 canvas] delete $img

set clfrv [cframe new $t.c -type clframe -text "radio/check [mc buttons]" -rx 1m -strokewidth 1 -stroke red -fillnormal snow -width 220 -height 340]
$clfrv move 430 90
$clfrv boxtext
$clfrv config -fontsize 3.5m -fillbox cyan

set hrect 130
set dy 8
set rc1 [cbutton new $t.c -type radio  -text Radio1 -variable vrc1 -value 1 -x 500 -y $hrect]
set hrect [expr {$hrect + 28 + $dy}]
set rc2 [cbutton new $t.c -type radio  -text Radio2 -variable vrc1 -value 0 -x 500 -y $hrect]
set hrect [expr {$hrect + 28 + $dy}]
set rc3 [cbutton new $t.c -type check  -text Check1 -variable vrc3 -x 500 -y $hrect]
set hrect [expr {$hrect + 28 + $dy}]
set rc4 [cbutton new $t.c -type check  -text Check2 -variable vrc4 -x 470 -y $hrect]
set hrect [expr {$hrect + 28 + $dy}]
set rc5 [cbutton new $t.c -type circle  -text [mc Circle] -x 500 -y $hrect]
set hrect [expr {$hrect + 28 + $dy}]
set rc7 [ibutton create Картинка $t.c -width 2c -height 1c -text [mc Image] -pad "1m 1m 1m 1m" -x 470 -y $hrect -image "::tk::icons::error"]
set hrect [expr {$hrect + 28 + $dy + 15}]
set rc6 [cbutton new $t.c -type square  -text [mc Square] -ipad "1m 1m 1m 1m" -x 470 -y $hrect]
eval  [subst {$rc6 config -command {puts "Квадрат=[set rc6] Правый фрейм=[set clfrv]"}}]
set img [folderbrown [$rc6 canvas]]
$rc6 config -image "[$rc6 canvas] $img"
$rc6 config -fillnormal cyan
puts "Квадрат=$rc6"
[$rc6 canvas] delete $img

if {$svgwidget::tkpath != "::tko::path"} {
    $tkpfr config -fillnormal gradient1
} else {
    $tkpfr config -fillnormal ::tko::gradient25
}
update
#Кнопка смены драдиента нв основном фрейме
set xgrad [cbutton new $t.c -type round -x 2m -y 2m  -text [mc "Update gradient"] -width 150 -height 25 -command {updategrad $tkpfr}]

set dd [file dirname [info script]]
set fsrc [file join $dd scriptButtonCanvas.tcl]
set bsrc [cbutton new $t.c -type round -x 550 -y 2m  -text [mc "Source the GUI"] -textstrokewidth 0.5 -fontsize 3.5m -textstroke gray0 -command "sourceScript ._zsrc 0 [set fsrc]" -width 150 -height 25]

set ::butm1 [cbutton new $t.c -x 320 -y 260 -text viewMenu -menu {}]

set yrm 300
foreach rmbut "up down left right" {
    set rc1 [cbutton new $t.c -type radio  -text $rmbut -variable dtype -value $rmbut -x 330 -y $yrm -command {createMenu}]
    incr yrm 30
}

#.test.c gradient names
set gradFon [[$b1 canvas] gradient create radial -method pad -units bbox -stops {{0.00 "#00bcd4" 1.00} {0.35 "#fefa1e" 1.00} {0.71 "#dc0e21" 1.00} {1.00 "#87ce71" 1.00}} -radialtransition {0.50 0.50 1.00 0.50 0.50}]
$tkpfr config -fillnormal $gradFon
if {$svgwidget::tkpath != "::tko::path"} {
    $clfrv config -fillnormal gradient2
} else {
    $clfrv config -fillnormal ::tko::gradient29
}
set gradCloud [[$b1 canvas] gradient create linear -method pad -units bbox -stops { { 0.05 "#87ceeb" 1.00} { 0.17 "#ffffff" 1.00} { 0.29 skyblue 1.00} { 0.87 "#ffffff" 1.00} { 1.00 skyblue 1.00}} -lineartransition {1.00 0.00 0.75 1.00} ]

$b1 config -fillnormal $gradCloud

set vrc1 0
set vrc4 1
set z1 0
set z2 1
bind $t.c <ButtonRelease-3> {selectwsvg %W %x %y}
bind [$went entry] <ButtonRelease-3> "puts \"Selected svg-widget: $went\""
set tg [mc "Are you sure you\nwant to quit?"]
wm protocol $t WM_DELETE_WINDOW "exitcanvas [set t]  \"[set tg]\""
focus -force [$went entry]
set dtype "up"
