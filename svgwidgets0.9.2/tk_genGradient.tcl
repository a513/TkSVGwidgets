#Блок 1
namespace eval ::gengrad {
    variable i 0
    variable Gradient
    variable mbutgrad ""
    variable lmenu ""
    variable ltsp ""
    variable varpos ""

    if {[catch {image type ::gengrad::icongrad}]} {
        image create photo ::gengrad::icongrad -data {
            iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAIAAAD8GO2jAAAEwElEQVRIx11WW5IkuQ0DQPWsb+xj+AA+6XYSgD+U1TNeRUWFIiNTpEjiwf/899/7pf119tf46+w5+9f4
            6+v7X18+k1+zv772nP06OQOyIlPZ59nz/Xw9y7+X9l/fO0/m7+/z/Zwn+n5+/b18fNq2BdoWKQAAbZke127dqMc1AwoFGrnjMpWrgAFSpkzv5+8hwGmtalveSC1S1vIp
            o4dShguAPVArwhlbu2erDW1tkLZlwZTNjYT0sGisKMV89k2b1q2qeB4UmxSiSKSKtZFXn8TZMv7kV6IEhBylBVgoQSxTblRMgXDIJafi0U2fRAuHNlIkSNGOrVTxFAqU
            ymZx5NZVXLOsVMXHtANonhRohT63wxBvuccdRxu5cG9XZj+R3CmYHsUxuQRDkozEcM9zGtz2cxIREsmSbZW8p7ja1NGGG/r+W2mdcc+tGlqlcCMjUgobgQtALMJWJQnx
            zpvSE3CjDWu0ipl3TO4LaM/dcUOsSAXjBVWg4viAgkASGnwWG7Z06chmyuc5t2j3Nt46TM9xFzv6IhvmAKCAoOmwXWQ4LFCFZFAWAKbgRrFSpMfVE21mI/tTvT3zLHCw
            m55g3QMsKqTY6WmUDAtVJHlBBECx3NsJ1NqMc55oV5vZ1WNtDh1xReHNHaUOBQ+mrTS0VQYAxLdGqQDFb5UK2NpofesDh96THiQoGNArCICodubwAjslEIglmPcG7P1F
            /jDEPnL5LFN66SipcxTXEQ6AFsAKp6doKSXUToYFSAIMoVuld5YsFy28cmfDmH6vot1zdtlZLHHApkAeRSY4jZiJlqXwxvisGK1ctizqjHe23CiR92y0OdoAKJkuOASA
            WQTchkcnYYkygP6YogDQO+9mWviC7jgXYuPSPXhMZxyes1/tDttfq+cYYmmGJQGQv3Hw6YTpskV6AthoYZ+9dBtuzjzBkVmyQDxEAPWUFavGhG6M/IRpK+RHA9Rq01ap
            cgnqJY9zdhPSxylmdFoSGk7LiSARZKUXw3deAaZomNIVwA3qF3G7F2Vsj3Yl5oKgTUgdqAjLjBixnP6cy99QYDvND/MwRc0PkuXl5mhdSXg1jWJVkFMByJBimN/nVm/+
            rQK2sgGMryBa7sRy5gmao8eY5q3qk1scUWFFGNAMk/d8AX53l83z8r6atnAUX6mgg/TMLkz56KuRomKnYoclKYApoZdK/TNIKhAT0O3BvUFWrtrZwKv0nCcdlcYDTCFB
            ZegyxOFELO/g/wNruekjVUHvR5Az+4o223P2u54sNRNxZyhB4iBAx7oq9kNz6M8UsWCrQMBlf6bTHBsbZJEebKienoWFOXCKtpMKSgjRBKl/BLhIZiGXHyuFenw7Ubp1
            ztdjiFGP6QlEHZdzR94GyNEUwf8vfi6h12z5Qlofe8G9Tf5+oNE0QzodNSz3CiTFUj8g+MfSFQZfcvWLZL/G4pqao5R1GloUk2BZMUqJ4VQp/w8BP7r2+rgbJm6vuvX6
            otvwg9wCM7hMwhAgqUIMA71iphq4dgB56egzQoXyuls2b9tbFucPo9AWSIcsO9f/6So8fxDwpyS8ZrSXwH/bZ/4xCeemxE9NryW+n10RDtDL1jcUgffJq8yvJxc/Rv19
            iWTR/wE5KW53Qusm+AAAAABJRU5ErkJggg==
        }
    }

    if {[string range $::tcl_platform(machine) 0 2] ne "arm" && [lsearch [ttk::style element names] My.downarrow] == -1} {
        variable Imy
        array set Imy {}
        set Imy(arrow-down-prelight) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAABmJLR0QA/wD/AP+gvaeTAAAAk0lEQVQokc2PsQ3CMBRE/32WwF2moDJgsUFSIBgxCGImQBaiYop0RlkB
            4aMCWQkCGiSuPL13+l/kP+N8LL5l4HwsbtQzkZan0oRXsPXRgboZIU00lKaloAK1njWXRR+e77spqDWEq1CaFs+VprMQ7iBcH6vx4QGnxG3eIV/LJahe+/BAyO8VEXn3
            10CyPrqP4E9yB2s4SU1wZK6JAAAAAElFTkSuQmCC
        }]
        set Imy(arrow-down-insens) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAABmJLR0QA/wD/AP+gvaeTAAAAqUlEQVQokc2QsQrCMBiErybBoaMmBgriE/yQtXZy8cWl4OLQ9gkUoSmW
            Tjq0JjiJWoW6CN78fcdxwH+GiMJvGUZEoefjtZaL2trD+TMcK8+DlZbTPbPWdpGenRxziZrMm6o6vkjGGOmYS9DyNM93DQOAsiwvkda15375LBljZBcECVqRFsXWAkDQ
            b7sDQrS+D78Jj71dAgCjq9hkWVoNHQKiWBHFahD8SW5gekeBcxjv0wAAAABJRU5ErkJggg==
        }]
        set Imy(arrow-down) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAABmJLR0QA/wD/AP+gvaeTAAAApElEQVQokc2PTQqCUBSFz9Vd9Axdghi8HvgEVxG4Ra0tRIPIn4G2g8AU
            GzaPvE0fGdUk6Iy/73AO8J/xlfK+ZchXyqPRrtii1bHY717DOqaRU7bu0r503VU4bg7mbCbm9dCfTyYcyDACIyNw0pR5YwPA0LetcNyCgdSUAhlGDKwJnNTVYQsAZLYt
            llqPzBsCJwDdnuGJYO4FgHe/JpKvdPwR/Eke6FFKPMIYKegAAAAASUVORK5CYII=
        }]
        set Imy(scrollbar-slider-horiz) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAAB4AAAAUCAYAAACaq43EAAAABmJLR0QA/wD/AP+gvaeTAAAAfElEQVRIie3NsRHCMBAAwXtZQwFICW6BmgxdmMzMQCnK6IcWHFlUIHgH
            DFSAlPCbXHhgjPkR2d/um20XrwgDsKv8mwVSLsvkg48XhbHy8KNXOAUfcQqHRtMvhaN7ty2BpxNIrccvNPlclin4iMIA9JWfs0B6lHyu/DHmn6xkVh1tCWue8gAAAABJ
            RU5ErkJggg==
        }]
        set Imy(scrollbar-slider-vert) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAABQAAAAeCAYAAAAsEj5rAAAABmJLR0QA/wD/AP+gvaeTAAAAmElEQVRIie3WsQ3CMBCF4d9gMQB2ATNkH7rAFkAVJBglHftkBKgSBogs
            jsoSCslJQHuvuye9z60dSoprs1jO4wVHCYiDuktt1WyKfmrjNTD4eBbY51vgEHwEOE5tZhoosB3pdtpGBYH1SLf6B/w6BhpooIEGGmhgzn1YOLj9DDqoh90T+ejeo/5t
            utRWwUcEyvzAI3UnbfMCMEIfS/u3nUUAAAAASUVORK5CYII=
        }]
        set Imy(scrollbar-trough-horiz-active) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAADgAAAAUCAYAAADY6P5TAAAABmJLR0QA/wD/AP+gvaeTAAAAy0lEQVRYhe3TuwrCQBAF0DsTQxQNsfHV24mSD7CwzT9bWPgBabRKaaGC
            jyCCGDdro5IoFkI0BuZ0O9PcyzKAEEII8RY9D1x3VEfp1INhOFrHnEeoTxFxDKVCXMoz35/skzsj+eh6nmWej0MQVQH9Uv5/aQJRBYbq2IP+YhsE6r5J/ZC9DNsAzJ/n
            y47prA+t5CBVkJn1b/N8X6pg2LRXAKKcsmQhunV4SN3gNghUp9HdEKsaMVtFuUMijknrHUWWP5+Oj3nnEUIIURhXog40I5tPlhsAAAAASUVORK5CYII=
        }]
        set Imy(scrollbar-slider-horiz-active) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAAB4AAAAUCAYAAACaq43EAAAABmJLR0QA/wD/AP+gvaeTAAAAeUlEQVRIie3SMRKCMBBA0b8ZBvqYRu6G3kI7dOAoORNXoEL6OOMsDXoC
            k4Z9F/jNB2PMn8hzmurTO4woHXDO3JsV4tosfeVTGIBb5uBXK3D3KeAELoWiPwJXB2jpMPBxCrF8V2O1NkvvU0CgA9rMxX2u1yNzx5gj2QA2vRzmr3lMjwAAAABJRU5E
            rkJggg==
        }]
        set Imy(scrollbar-trough-vert-active) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAABQAAAA4CAYAAAD959hAAAAABmJLR0QA/wD/AP+gvaeTAAAAsUlEQVRYhe3XoQ7CMBQF0NuNUgzZFPwACswcFrsvnsXiZkDxA6BYMJSy
            DoNYUtYtDYbsPnn77kntA0Y3om9hlecqud6XAFAt5pdzUehgMMt2aTPVWwDyExnxVIey3N+6OpH3e5PHpoUBgITUa1/FD8Zx4jaiNBhsGuu8f8sGgyFDkCBBggQJEiRI
            kCBBgn8FChHZIdlgEHVdOZm1nZdoP/iaHQGYVmJg1MlX+fkBPsJ5A6faL2J/SI4TAAAAAElFTkSuQmCC
        }]
        set Imy(scrollbar-slider-vert-active) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAABQAAAAeCAYAAAAsEj5rAAAABmJLR0QA/wD/AP+gvaeTAAAAkElEQVRIie3WsQ3CMBCF4d8I4d64gBkyU2ALoAoRjJKZMgJUwb3TmMqi
            uZwEtPe6e9L73NqhpB/HzXaOdwotUAoMyU9d3zTz0matgSHHG3Cqt4NzyBHgsrRZaaCDg9AdtY0KAnuh2/0Dfh0DDTTQQAMNNLDmKXSPn8ECg9AK3Sfq3yb5qQs54qCt
            DyT/umqbN9ezHkQrVDt+AAAAAElFTkSuQmCC
        }]
        set Imy(scrollbar-slider-insens) [image create photo -data {
            iVBORw0KGgoAAAANSUhEUgAAAAYAAAAeCAYAAAAPSW++AAAABmJLR0QA/wD/AP+gvaeTAAAACXBIWXMAAAsTAAALEwEAmpwYAAAANUlEQVQoz2NkYGBgsFnz8j8DEjgS
            Is7IiC4IA0wMOMBQk2DCoZrpHxaJf8PJ58NdghFXogYAqmYNCjdUXn0AAAAASUVORK5CYII=
        }]
        ttk::style element create My.downarrow \
            image [list $Imy(arrow-down) \
                active   $Imy(arrow-down-prelight) \
                pressed  $Imy(arrow-down-prelight) \
                disabled $Imy(arrow-down-insens) \
            ] -border 4 -sticky {}
        ttk::style layout My.TCombobox {
            Combobox.field -sticky nswe -children {
                My.downarrow -side right -sticky ns
                Combobox.padding -expand 1 -sticky nswe -children {
                    Combobox.textarea -sticky nswe
                }
            }
        }

        ttk::style element create HorizontalMY.Scrollbar.trough image $Imy(scrollbar-trough-horiz-active) -border {4 0 4 0} -sticky ew
        ttk::style element create HorizontalMY.Scrollbar.thumb \
            image [list $Imy(scrollbar-slider-horiz) \
                {active !disabled} $Imy(scrollbar-slider-horiz-active) \
                disabled           $Imy(scrollbar-slider-insens) \
            ] -border {6 0 6 0} -sticky ew

        ttk::style element create VerticalMY.Scrollbar.trough image $Imy(scrollbar-trough-vert-active) -border {0 4 0 4} -sticky ns
        ttk::style element create VerticalMY.Scrollbar.thumb \
            image [list $Imy(scrollbar-slider-vert) \
                {active !disabled} $Imy(scrollbar-slider-vert-active) \
                disabled           $Imy(scrollbar-slider-insens) \
            ] -border {0 6 0 6} -sticky ns

        ttk::style layout My.Vertical.TScrollbar {
            VerticalMY.Scrollbar.trough -sticky ns -children {
                VerticalMY.Scrollbar.thumb -expand true
            }
        }
        ttk::style layout My.Horizontal.TScrollbar {
            HorizontalMY.Scrollbar.trough -sticky ew -children {
                HorizontalMY.Scrollbar.thumb -expand true
            }
        }
    }

    proc cleargengrad {{wsclass "cbutton ibutton mbutton cmenu cframe"}} {
        foreach wdclass $wsclass {
            if {[catch {info class instances $wdclass} listoo]} {
                error "svgwidget::cleargengrad: Unknown class=$wdclass"
            }
            foreach oo $listoo {
                if {[string match "::gengrad::*" $oo]} {
                    $oo destroy
                }
            }
        }
    }

    proc exitarm {t} {
        variable Gradient
        if {[winfo exists .viewrad]} { wm withdraw .viewrad }
        set t1 [expr {$t eq "." ? "" : $t}]

        set erlib [mbutton create ::gengrad::mesend "$t1.message" -type yesno -fillnormal white -text [mc "Are you sure you\nwant to quit?"] -textanchor n -strokewidth 3]
        set g4 [$t1.message gradient create linear -method pad -units bbox -stops {{0.00 "#ffffff" 1} {1.00 "#dbdbdb" 1}} -lineartransition {0.00 0.00 0.00 1.00}]
        $erlib config -fillnormal $g4
        set herlib [expr {int([winfo fpixels "$t1.message" [$erlib config -height]])}]
        set werlib [expr {int([winfo fpixels "$t1.message" [$erlib config -width]])}]

        wm resizable $t 0 0
        tk busy hold $t
        set werlib [expr {[winfo width $t] / 2 - $werlib / 2}]
        set herlib [expr {[winfo height $t] / 4}]
        set rr [$erlib place -in $t -x $werlib -y $herlib]
        if {[tk busy status $t]} { tk busy forget $t }

        if {$rr ne "yes"} {
            wm resizable $t 1 1
            return
        }
        cleargengrad
        if {[winfo exists .viewrad]} { destroy .viewrad }
        if {[winfo exists $t]} { destroy $t }
    }

    proc setRadial {ind wcan} {
        variable Gradient
        if {$ind > 8 || $Gradient(type) ne "radial"} { return }
        switch $ind {
            0 { set Gradient(cx) 0.50; set Gradient(cy) 0.50; set Gradient(r) 0.50; set Gradient(fx) 0.50; set Gradient(fy) 0.50 }
            1 { set Gradient(cx) 0.50; set Gradient(cy) 0.00; set Gradient(r) 1.00; set Gradient(fx) 0.50; set Gradient(fy) 0.00 }
            2 { set Gradient(cx) 1.00; set Gradient(cy) 0.00; set Gradient(r) 1.00; set Gradient(fx) 1.00; set Gradient(fy) 0.00 }
            3 { set Gradient(cx) 1.00; set Gradient(cy) 0.50; set Gradient(r) 1.00; set Gradient(fx) 1.00; set Gradient(fy) 0.50 }
            4 { set Gradient(cx) 1.00; set Gradient(cy) 1.00; set Gradient(r) 1.00; set Gradient(fx) 1.00; set Gradient(fy) 1.00 }
            5 { set Gradient(cx) 0.50; set Gradient(cy) 1.00; set Gradient(r) 1.00; set Gradient(fx) 0.50; set Gradient(fy) 1.00 }
            6 { set Gradient(cx) 0.00; set Gradient(cy) 1.00; set Gradient(r) 1.00; set Gradient(fx) 0.00; set Gradient(fy) 1.00 }
            7 { set Gradient(cx) 0.00; set Gradient(cy) 0.50; set Gradient(r) 1.00; set Gradient(fx) 0.00; set Gradient(fy) 0.50 }
            8 { set Gradient(cx) 0.00; set Gradient(cy) 0.00; set Gradient(r) 1.00; set Gradient(fx) 0.00; set Gradient(fy) 0.00 }
        }
        changetransition .tpgradient.frameFirst.canvas18
    }
    proc setLinear {ind wcan} {
        variable Gradient
        if {$ind > 7 || $Gradient(type) ne "linear"} { return }
        switch $ind {
            0 { set Gradient(x0) 0.00; set Gradient(y0) 0.00; set Gradient(x1) 0.00; set Gradient(y1) 1.00 }
            1 { set Gradient(x0) 1.00; set Gradient(y0) 0.00; set Gradient(x1) 0.00; set Gradient(y1) 1.00 }
            2 { set Gradient(x0) 1.00; set Gradient(y0) 0.00; set Gradient(x1) 0.00; set Gradient(y1) 0.00 }
            3 { set Gradient(x0) 1.00; set Gradient(y0) 1.00; set Gradient(x1) 0.00; set Gradient(y1) 0.00 }
            4 { set Gradient(x0) 0.00; set Gradient(y0) 1.00; set Gradient(x1) 0.00; set Gradient(y1) 0.00 }
            5 { set Gradient(x0) 0.00; set Gradient(y0) 1.00; set Gradient(x1) 1.00; set Gradient(y1) 0.00 }
            6 { set Gradient(x0) 0.00; set Gradient(y0) 0.00; set Gradient(x1) 1.00; set Gradient(y1) 0.00 }
            7 { set Gradient(x0) 0.00; set Gradient(y0) 0.00; set Gradient(x1) 1.00; set Gradient(y1) 1.00 }
        }
        changetransition .tpgradient.frameFirst.canvas18
    }

    proc TP_selcolorgr {but ind} {
        variable Gradient
        set tekbg [$but cget -background]
        set color [tk_chooseColor -title "Color" -initialcolor $tekbg -parent .tpgradient]
        if {$color eq ""} { set color $tekbg }
        $but configure -background $color
        set Gradient(color$ind) $color
        changestops .tpgradient.frameFirst.canvas18
    }

    proc updategradient {} {
        variable Gradient
        set can ".tpgradient.frameFirst.canvas18"
        set oldgr [expr {[info exists Gradient(newgr)] ? $Gradient(newgr) : ""}]
        set Gradient(newgr) [creategradient $can]
        if {[info exists Gradient(viewgr)]} {
            $can itemconfigure $Gradient(viewgr) -fill $Gradient(newgr)
            if {$oldgr ne "" && $oldgr ne $Gradient(newgr)} {
                catch {$can gradient delete $oldgr}
            }
        }
    }

    proc _buildGradCmd {targetCan} {
        set wcan ".tpgradient.frameFirst.canvas18"
        foreach grad [$wcan gradient names] {
            if {[$wcan gradient inuse $grad] == 0} { continue }
            set type [$wcan gradient type $grad]
            set cmd [list $targetCan gradient create $type]
            foreach option [$wcan gradient configure $grad] {
                set optval [lindex $option 4]
                if {$optval ne {}} {
                    lappend cmd [lindex $option 0] $optval
                }
            }
            return $cmd
        }
        return ""
    }

    proc viewgradient {can} {
        set cmd [_buildGradCmd .viewrad.can]
        if {$cmd ne "" && [info exists ::vgrad] && [winfo exists [$::vgrad canvas]]} {
            wm state .viewrad normal
            set oldfill [$::vgrad config -fillnormal]
            if {[string match "gradient*" $oldfill]} {
                catch {.viewrad.can gradient delete $oldfill}
            }
            set newg [{*}$cmd]
            $::vgrad config -fillnormal $newg

            .viewrad.cmd delete 0.0 end
            set idx [string first "gradient create" $cmd]
            .viewrad.cmd insert 0.0 [string range $cmd $idx end]
        }
        changetransition $can
        changestops $can
    }

    proc okgradient {} {
        variable Gradient
        set cmd [_buildGradCmd .viewrad.can]
        set Gradient(ret) ""
        if {$cmd ne ""} {
            set idx [string first "gradient create" $cmd]
            set Gradient(ret) [string range $cmd $idx end]
        }
        if {[info exists ::vgrad]} {
            catch {$::vgrad destroy}
            unset ::vgrad
        }
        exitarm .tpgradient
    }

    proc cancelgradient {} {
        variable Gradient
        set Gradient(ret) ""
        if {[info exists ::vgrad]} {
            catch {$::vgrad destroy}
            unset ::vgrad
        }
        exitarm .tpgradient
    }

    proc deletestop {w} {
        variable Gradient
        if {$Gradient(i) < 3} { return }
        set i [expr {$Gradient(i) - 1}]
        unset Gradient(offset$i) Gradient(color$i) Gradient(opacity$i)
        ::gengrad::spin1r$i destroy
        ::gengrad::spin2r$i destroy
        destroy $w.frame$i
        set Gradient(i) $i
        set prev [expr {$i - 1}]
        [::gengrad::spin1r$prev entry] configure -to 1.0
        updategradient
    }
    proc settransition {} {
        variable Gradient
        set f0 .tpgradient.frameFirst.frame0
        if {$Gradient(type) eq "linear"} {
            pack forget $f0.frame4 $f0.fbboxr $f0.radial
            if {$Gradient(unitssel) == 1} {
                pack forget $f0.fbboxl
                pack $f0.frame3 -anchor n -expand 1 -fill x -pady 0 -side top
                pack $f0.label1 $f0.frame2 $f0.frame3 $f0.linear -in $f0 -anchor w
            } else {
                pack forget $f0.frame3
                pack $f0.fbboxl -anchor n -expand 1 -fill x -pady 0 -side top
                pack $f0.label1 $f0.frame2 $f0.fbboxl $f0.linear -in $f0 -anchor w
            }
            pack configure $f0.linear -anchor center
        } else {
            pack forget $f0.fbboxl $f0.frame3 $f0.linear
            if {$Gradient(unitssel) == 1} {
                pack forget $f0.fbboxr
                pack $f0.frame4 -anchor n -expand 1 -fill x -pady 0 -side top
                pack $f0.label1 $f0.frame2 $f0.frame4 $f0.radial -in $f0 -anchor w
            } else {
                pack forget $f0.frame4
                pack $f0.fbboxr -anchor n -expand 1 -fill x -pady 0 -side top
                pack $f0.label1 $f0.frame2 $f0.fbboxr $f0.radial -in $f0 -anchor w
            }
            pack configure $f0.radial -anchor center -pady {0 0.5}
        }
    }

    proc setuserspace {} {
        variable Gradient
        set Gradient(units) [expr {$Gradient(unitssel) == 1 ? "userspace" : "bbox"}]
        settransition
        updategradient
    }

    proc createstop {wfr idx} {
        variable Gradient
        set w $wfr.frame$idx
        frame $w -borderwidth 2 -relief flat -height 30 -width 30 -background gray95
        if {![info exists Gradient(color$idx)]} {
            set Gradient(color$idx) skyblue
            set Gradient(offset$idx) 1.0
            set Gradient(opacity$idx) 1.0
        }

        button $w.button1 -activebackground #d6d2d0 -background $Gradient(color$idx) -padx 2 -pady 0 -width 4 \
            -command [list ::gengrad::TP_selcolorgr $w.button1 $idx]
        label $w.label1 -background gray95 -borderwidth 0 -foreground #221f1e -padx 0 -pady 0 -text {Offset:}
        label $w.label2 -background gray95 -borderwidth 0 -foreground #221f1e -padx 0 -pady 0 -relief flat -text {Color:}
        label $w.label3 -background gray95 -borderwidth 0 -foreground #221f1e -relief flat -text {Opacity:}
        label $w.label4 -background gray95 -borderwidth 0 -foreground #221f1e -padx 0 -pady 0 -text "Stop $idx:"

        set min [expr {$idx == 0 ? 0 : $Gradient(offset[expr {$idx - 1}])}]
        set max [expr {$idx < ($Gradient(i) - 1) ? $Gradient(offset[expr {$idx + 1}]) : 1.0}]

        cframe create ::gengrad::spin1r$idx $w.spinbox1 -type cspin -background gray95 -stroke orange -strokewidth 0.5m
        [::gengrad::spin1r$idx entry] configure -from $min -increment 0.01 -to $max -width 4 \
            -textvariable ::gengrad::Gradient(offset$idx) \
            -command [list ::gengrad::changestops .tpgradient.frameFirst.canvas18 $idx $wfr.frame]

        cframe create ::gengrad::spin2r$idx $w.spinbox2 -type cspin -background gray95 -stroke gray70
        [::gengrad::spin2r$idx entry] configure -from 0.0 -increment 0.01 -to 1.0 -width 4 \
            -textvariable ::gengrad::Gradient(opacity$idx) \
            -command [list ::gengrad::changestops .tpgradient.frameFirst.canvas18]
        set e1 [::gengrad::spin1r$idx entry]
        $e1 configure -from $min -increment 0.01 -to $max -width 4 \
            -textvariable ::gengrad::Gradient(offset$idx) \
            -command [list ::gengrad::changestops .tpgradient.frameFirst.canvas18 $idx $wfr.frame]
        bind $e1 <Return> [list ::gengrad::changestops .tpgradient.frameFirst.canvas18 $idx $wfr.frame]
        bind $e1 <FocusOut> [list ::gengrad::changestops .tpgradient.frameFirst.canvas18 $idx $wfr.frame]

        set e2 [::gengrad::spin2r$idx entry]
        $e2 configure -from 0.0 -increment 0.01 -to 1.0 -width 4 \
            -textvariable ::gengrad::Gradient(opacity$idx) \
            -command [list ::gengrad::changestops .tpgradient.frameFirst.canvas18]
        bind $e2 <Return> [list ::gengrad::changestops .tpgradient.frameFirst.canvas18]
        bind $e2 <FocusOut> [list ::gengrad::changestops .tpgradient.frameFirst.canvas18]

        pack $w.label4 -anchor center -expand 0 -fill none -padx 5 -pady 0 -side left
        pack $w.label1 -anchor center -expand 0 -fill none -padx 0 -pady 0 -side left
        pack $w.spinbox1 -anchor center -expand 0 -fill none -padx 4 -pady 0 -side left
        pack $w.label2 -anchor center -expand 0 -fill none -padx 0 -pady 0 -side left
        pack $w.button1 -anchor center -expand 0 -fill none -padx 4 -pady 0 -side left
        pack $w.label3 -anchor center -expand 0 -fill none -padx 0 -pady 0 -side left
        pack $w.spinbox2 -anchor center -expand 0 -fill none -padx 0 -pady 0 -side left
        pack $w -anchor center -expand 0 -fill x -padx 2m -pady 0 -side top

        if {$idx >= $Gradient(i)} {
            incr Gradient(i)
        }
    }

    proc creategradient {can} {
        variable Gradient
        if {$Gradient(type) eq "linear"} {
            set tran [list -lineartransition [list $Gradient(x0) $Gradient(y0) $Gradient(x1) $Gradient(y1)]]
        } else {
            set tran [list -radialtransition [list $Gradient(cx) $Gradient(cy) $Gradient(r) $Gradient(fx) $Gradient(fy)]]
        }
        set stops [list]
        for {set k 0} {$k < $Gradient(i)} {incr k} {
            lappend stops [list $Gradient(offset$k) $Gradient(color$k) $Gradient(opacity$k)]
        }
        return [$can gradient create $Gradient(type) {*}$tran -units $Gradient(units) -stops $stops]
    }
    proc changetransition {can} {
        variable Gradient
        if {$Gradient(type) eq "linear"} {
            set tran [list -lineartransition [list $Gradient(x0) $Gradient(y0) $Gradient(x1) $Gradient(y1)]]
        } else {
            set tran [list -radialtransition [list $Gradient(cx) $Gradient(cy) $Gradient(r) $Gradient(fx) $Gradient(fy)]]
        }
        $can gradient configure $Gradient(newgr) {*}$tran
    }

    proc changestops {can {ind -1} {w ""}} {
        variable Gradient
        set stops [list]
        for {set k 0} {$k < $Gradient(i)} {incr k} {
            lappend stops [list $Gradient(offset$k) $Gradient(color$k) $Gradient(opacity$k)]
        }
        $can gradient configure $Gradient(newgr) -stops $stops
        if {$ind > -1} {
            set prev [expr {$ind - 1}]
            if {$prev >= 0} {
                [::gengrad::spin1r$prev entry] configure -to $Gradient(offset$ind)
            }
            set next [expr {$ind + 1}]
            if {$next < $Gradient(i)} {
                [::gengrad::spin1r$next entry] configure -from $Gradient(offset$ind)
            }
        }
    }

    proc parsegradient {can grad} {
        array set gradArr {}
        set gradArr(type) [$can gradient type $grad]
        set gradArr(units) [$can gradient cget $grad -units]
        if {$gradArr(type) eq "linear"} {
            lassign [$can gradient cget $grad -lineartransition] gradArr(x0) gradArr(y0) gradArr(x1) gradArr(y1)
        } else {
            lassign [$can gradient cget $grad -radialtransition] gradArr(cx) gradArr(cy) gradArr(r) gradArr(fx) gradArr(fy)
        }
        set k 0
        foreach stop [$can gradient cget $grad -stops] {
            lassign $stop offset color opacity
            set gradArr(offset$k) $offset
            set gradArr(color$k) $color
            set gradArr(opacity$k) [expr {$opacity eq "" ? 1.00 : $opacity}]
            incr k
        }
        set gradArr(unitssel) [expr {$gradArr(units) eq "bbox" ? 0 : 1}]
        set gradArr(i) $k
        return [array get gradArr]
    }

    proc setmatrixstart {w id} {
        if {$::svgwidget::matrix eq "::tkp::matrix"} {
            $w itemconfigure $id -m [list {1.0 0.0} {-0.0 1.0} {0.0 0.0}]
        } else {
            $w itemconfigure $id -m [list 1.0 0.0 -0.0 1.0 0.0 0.0]
        }
    }

    proc createConfigMenu {oow fm direct {mtype 0}} {
        variable mbutgrad
        variable i
        set arraydir {"Top to Bottom" "Top-Right to Bottom-Left" "Right to Left" "Bottom-Right to Top-Left" "Bottom to Top" "Bottom-Left to Top-Right" "Left to Right" "Top-Left to Bottom-Right"}

        if {$mbutgrad ne ""} {
            catch {$mbutgrad destroy}
        }

        set placeMode [expr {$mtype == 1 ? "window" : "canvas"}]
        set mbutgrad [cmenu create "::gengrad::Obj[incr i]" $fm -tongue {0.45 0.5 0.55 2m} -direction $direct -strokewidth 2 -pad 1m -command "" -fillnormal GhostWhite -stroke gray70 -height 6m -place $placeMode]
        if {$mtype == 1} {
            set fm "${fm}${fm}"
        }
        set createdItems [list]
        for {set idx 0} {$idx < 8} {incr idx} {
            set dirName [lindex $arraydir $idx]
            set procName [lindex $dirName 0]
            set pl [$procName $fm ""]
            lappend createdItems $pl

            $mbutgrad add command -text $dirName \
                -command [list ::gengrad::setLinear $idx .tpgradient.frameFirst.canvas18] \
                -image [list $fm $pl] -compound left -ipad {1m 6m 1m 6m}
        }
        $mbutgrad add separator
        $mbutgrad add finish

        foreach item $createdItems {
            $fm delete $item
        }

        $oow config -menu $mbutgrad -displaymenu release
        return $mbutgrad
    }    
    proc Top {fm {gr ""}} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {18.89763779527559 3.779527560055118 18.89763779527559 32.340730136005725} -stroke "#FF6347" -strokewidth 6.0 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrow 1 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }
    proc Top-Right {fm gr} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {30.236220472440944 3.779527560055118 5.575449216878349 31.96326613684094} -stroke "#FF6347" -strokewidth 6.0 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrow 1 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }
    proc Right {fm gr} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {6.506800286327845 18.89763779527559 34.01574803149606 18.89763779527559} -stroke "#FF6347" -strokewidth 6.0 -startarrow 1 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }
    proc Bottom-Right {fm gr} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {9.354976775933467 5.832009453710239 32.21982637367283 31.96326613684094} -stroke "#FF6347" -strokewidth 6.0 -startarrow 1 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }
    proc Bottom {fm gr} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {18.89763779527559 6.506800286327845 18.89763779527559 35.06800286327845} -stroke "#FF6347" -strokewidth 6.0 -startarrow 1 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }
    proc Bottom-Left {fm gr} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {28.440298814617712 5.8320094537102385 3.779527560055118 34.01574803149606} -stroke "#FF6347" -strokewidth 6.0 -startarrow 1 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }
    proc Left {fm gr} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {3.779527560055118 18.89763779527559 31.288475304223333 18.89763779527559} -stroke "#FF6347" -strokewidth 6.0 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrow 1 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }
    proc Top-Left {fm gr} {
        set pOpt [expr {$gr ne "" ? [list -parent $gr] : {}}]
        return [$fm create polyline {7.560055118110236 3.779527560055118 32.21982637367283 31.96326613684094} -stroke "#FF6347" -strokewidth 6.0 -startarrowwidth 11.0 -startarrowfill 0.4 -endarrow 1 -endarrowwidth 11.0 -endarrowfill 0.4 {*}$pOpt]
    }

    proc generateGradient {{args ""}} {
        package require scrollutil_tile
        variable Gradient
        variable i
        variable lmenu
        variable ltsp
        variable varpos
        cleargengrad
        catch {destroy .tpgradient}
        catch {destroy .viewrad}
        array unset Gradient


        if {$args eq "" || [llength $args] != 2} {
            array set Gradient {
                type linear
                color0 "#57f1b3" color1 "#c63e31"
                offset0 0.0 offset1 1.0
                opacity0 1.0 opacity1 1.0
                x0 0 x1 1 y0 0 y1 0
                cx 0.5 cy 0.5 r 1.00 fx 0.50 fy 0.50
                units bbox unitssel 0 i 2
            }
        } else {
            array set Gradient [parsegradient [lindex $args 0] [lindex $args 1]]
            if {$Gradient(type) eq "linear"} {
                array set Gradient {cx 0.5 cy 0.5 r 1.00 fx 0.50 fy 0.50}
            } else {
                array set Gradient {x0 0 x1 1 y0 0 y1 0}
            }
        }

        set svgFont [expr {$::tcl_platform(platform) eq "windows" ? "Arial Narrow" : "Nimbus Sans Narrow"}]

        toplevel .tpgradient -background "#dcdcdc" -highlightbackground "#dcdcdc"
        wm maxsize .tpgradient 660 640
        wm minsize .tpgradient 600 430
        wm geometry .tpgradient 600x440+500+300
        wm title .tpgradient "SVGWIDGETS: [mc {gradient generation}]"
        wm protocol .tpgradient WM_DELETE_WINDOW {::gengrad::cancelgradient}

        frame .tpgradient.frameFirst -borderwidth 1 -relief raised -background "#d6d2d0" -height 30 -width 30
        $::svgwidget::tkpath .tpgradient.frameFirst.canvas18 -background "#FFE4C4" -height 87 -highlightthickness 0 -selectborderwidth 0 -width 100
        pack .tpgradient.frameFirst.canvas18 -anchor n -expand 0 -fill none -padx {0 1m} -pady {2m 0} -side right

        frame .tpgradient.frameFirst.frame0 -borderwidth 2 -relief flat -background "#d6d2d0" -height 30 -width 30
        frame .tpgradient.frameFirst.frame0.frame2 -borderwidth 2 -relief flat -background "#d6d2d0" -height 30 -width 30

        set blin [cbutton create "::gengrad::Obj[incr i]" .tpgradient.radiobutton3 -background "#d6d2d0" -type radio -text {Linear} \
             -value linear -variable ::gengrad::Gradient(type)]
        set brad [cbutton create "::gengrad::Obj[incr i]" .tpgradient.radiobutton4 -background "#d6d2d0" -type radio -text {Radial} \
             -value radial -variable ::gengrad::Gradient(type)]

        cbutton create "::gengrad::Obj[incr i]" .tpgradient.frameFirst.frame0.frame2.checkunits -type check \
            -variable ::gengrad::Gradient(unitssel) -text {userspace:} -command {::gengrad::setuserspace} -state disabled


        $blin pack -anchor center -expand 1 -fill none -padx 2.5m -pady 0 -side left -in .tpgradient.frameFirst.frame0.frame2
	$blin config -command {::gengrad::settransition; ::gengrad::updategradient}
        raise [$blin canvas]
        $brad pack -anchor center -expand 1 -fill none -padx 2.5m -pady 0 -side left -in .tpgradient.frameFirst.frame0.frame2
	$brad config -command {::gengrad::settransition; ::gengrad::updategradient}
        raise [$brad canvas]
        pack .tpgradient.frameFirst.frame0.frame2.checkunits -anchor center -expand 1 -fill none -padx 10 -pady 0 -side left
        pack .tpgradient.frameFirst.frame0.frame2 -anchor n -expand 0 -fill x -padx 40 -pady 0 -side top
        # Userspace: Linear transition
        set wtrl ".tpgradient.frameFirst.frame0.frame3"
        frame $wtrl -borderwidth 2 -relief flat -background "#d6d2d0" -height 10
        label $wtrl.l1 -text {Transition:} -background "#d6d2d0"
        pack $wtrl.l1 -side left
        foreach {lbl key idx} {x0: x0 2 y0: y0 4 x1: x1 3 y1: y1 5} {
            label $wtrl.l$idx -background "#d6d2d0" -borderwidth 0 -foreground "#221f1e" -text $lbl
            entry $wtrl.e$idx -background white -textvariable ::gengrad::Gradient($key) -borderwidth 0 -foreground "#221f1e" -width 5 -highlightthickness 0
            bind $wtrl.e$idx <Return> {::gengrad::changetransition .tpgradient.frameFirst.canvas18}
            bind $wtrl.e$idx <FocusOut> {::gengrad::changetransition .tpgradient.frameFirst.canvas18}
            pack $wtrl.l$idx $wtrl.e$idx -anchor center -expand 0 -padx 1 -side left
        }
        # Userspace: Radial transition
        set wtrr ".tpgradient.frameFirst.frame0.frame4"
        frame $wtrr -borderwidth 2 -relief flat -background "#d6d2d0" -height 10
        label $wtrr.l1 -text {Transition:} -background "#d6d2d0"
        pack $wtrr.l1 -side left
        foreach {lbl key idx} {cx: cx 2 cy: cy 3 r: r 4 fx: fx 5 fy: fy 6} {
            label $wtrr.l$idx -background "#d6d2d0" -borderwidth 0 -foreground "#221f1e" -text $lbl
            entry $wtrr.e$idx -background white -textvariable ::gengrad::Gradient($key) -borderwidth 0 -foreground "#221f1e" -width 4 -highlightthickness 0
            bind $wtrr.e$idx <Return> {::gengrad::changetransition .tpgradient.frameFirst.canvas18}
            bind $wtrr.e$idx <FocusOut> {::gengrad::changetransition .tpgradient.frameFirst.canvas18}
            pack $wtrr.l$idx $wtrr.e$idx -anchor center -expand 0 -padx 1 -side left
        }
        # Bbox: Linear transition
        set wtrlb ".tpgradient.frameFirst.frame0.fbboxl"
        frame $wtrlb -borderwidth 2 -relief flat -background "#d6d2d0" -height 10
        label $wtrlb.l1 -text {Transition:} -background "#d6d2d0"
        pack $wtrlb.l1 -side left
        foreach {lbl key idx} {x0: x0 2 y0: y0 4 x1: x1 3 y1: y1 5} {
            label $wtrlb.l$idx -background "#d6d2d0" -borderwidth 0 -foreground "#221f1e" -text $lbl
            spinbox $wtrlb.e$idx -background white -textvariable ::gengrad::Gradient($key) -borderwidth 0 -highlightthickness 0 -buttonbackground "#d6d2d0" -foreground "#221f1e" -increment 0.01 -from 0.0 -to 1.0 -width 5 \
                -command {::gengrad::changetransition .tpgradient.frameFirst.canvas18}
            pack $wtrlb.l$idx $wtrlb.e$idx -anchor center -expand 0 -padx 1 -side left
        }
        # Bbox: Radial transition
        set wtrrb ".tpgradient.frameFirst.frame0.fbboxr"
        frame $wtrrb -borderwidth 2 -relief flat -background "#d6d2d0" -height 10
        label $wtrrb.l1 -text {Transition:} -background "#d6d2d0"
        pack $wtrrb.l1 -side left
        foreach {lbl key idx} {cx: cx 2 cy: cy 3 r: r 4 fx: fx 5 fy: fy 6} {
            label $wtrrb.l$idx -background "#d6d2d0" -borderwidth 0 -foreground "#221f1e" -text $lbl
            spinbox $wtrrb.e$idx -background white -textvariable ::gengrad::Gradient($key) -borderwidth 0 -highlightthickness 0 -buttonbackground "#d6d2d0" -foreground "#221f1e" -increment 0.01 -from 0.0 -to 1.0 -width 4 \
                -command {::gengrad::changetransition .tpgradient.frameFirst.canvas18}
            pack $wtrrb.l$idx $wtrrb.e$idx -anchor center -expand 0 -padx 1 -side left
        }
        label .tpgradient.frameFirst.frame0.label1 -background "#d6d2d0" -foreground "#221f1e" -relief flat -text [mc {Gradient type}]
        pack .tpgradient.frameFirst.frame0.label1 -anchor n -expand 0 -fill none -padx 0 -pady 0 -side top

        frame .tpgradient.frameFirst.frame0.linear -borderwidth 2 -relief flat -background yellow
        set lmenu [cbutton create ::gengrad::mlin .tpgradient.frameFirst.frame0.linear.direction -type rect -text [mc "Direction patterns"] -fontsize 3.5m -compound left]

        set w ".tpgradient.frameFirst.frame0.linear.direction"
        set gr [$w create group]
        $w create path {M 0 511.874 V 341.069 l 53.101 53.101 l 92.948 -91.948 c 7.661 13.198 16.904 25.254 27.627 35.977 c 10.84 10.84 22.866 20.112 35.903 27.686 l -91.875 91.89 l 53.101 54.101 H 0 V 511.874 z} -fill "#7986E8" -stroke {} -parent $gr
        $w create path {M 341.195 511.874 l 53.101 -54.101 l -91.948 -91.948 c 13.198 -7.661 25.239 -16.89 35.962 -27.612 c 10.811 -10.781 20.068 -22.822 27.686 -35.947 L 458.9 394.17 l 53.1 -53.101 v 170.805 H 341.195 z} -fill "#4C5CE1" -stroke {} -parent $gr
        $w create path {M 458.899 118.828 l -92.948 91.948 c -7.661 -13.198 -16.904 -25.254 -27.627 -35.977 c -10.84 -10.84 -22.866 -20.112 -35.903 -27.686 l 91.875 -93.89 L 341.195 0.124 H 512 v 171.805 L 458.899 118.828 z} -fill "#4C5CE1" -stroke {} -parent $gr
        $w create path {M 0 0.124 h 170.805 l -53.101 53.101 l 91.948 93.948 c -13.198 7.661 -25.254 16.904 -35.977 27.627 c -10.84 10.84 -20.098 22.852 -27.686 35.903 l -92.89 -91.875 L 0 171.929 V 0.124 z} -fill "#7986E8" -stroke {} -parent $gr
        $w create path {M 380.263 203.345 c -6.636 -16.069 -16.304 -30.527 -28.755 -42.979 s -26.909 -22.119 -42.729 -28.652 c -33.516 -14.546 -71.997 -14.59 -105.308 -0.103 c -16.069 6.636 -30.527 16.304 -42.979 28.755 s -22.119 26.909 -28.652 42.729 c -14.561 33.545 -14.561 72.012 -0.103 105.308 c 6.636 16.069 16.304 30.527 28.755 42.979 s 26.909 22.119 42.729 28.652 c 16.802 7.295 34.834 10.928 52.852 10.928 c 17.93 0 35.845 -3.604 52.456 -10.825 c 16.069 -6.636 30.527 -16.304 42.979 -28.755 c 12.422 -12.407 22.075 -26.836 28.711 -42.861 C 394.721 275.02 394.706 236.597 380.263 203.345 z} -fill "#FF3333" -stroke {} -parent $gr
        $w create path {M 351.508 160.366 c -12.451 -12.451 -26.909 -22.119 -42.729 -28.652 c -16.772 -7.28 -34.788 -10.922 -52.778 -10.933 v 270.174 c 0.024 0 0.049 0.007 0.073 0.007 c 17.93 0 35.845 -3.604 52.456 -10.825 c 16.069 -6.636 30.527 -16.304 42.979 -28.755 c 12.422 -12.407 22.075 -26.836 28.711 -42.861 c 14.502 -33.501 14.487 -71.924 0.044 -105.176 C 373.627 187.275 363.959 172.817 351.508 160.366 z} -fill "#FD3018" -stroke {} -parent $gr
        $w create path {M 256 330.405 c -20.039 0 -39.36 -7.837 -53.027 -21.504 c -14.165 -14.15 -21.958 -32.988 -21.958 -53.027 s 7.793 -38.877 21.958 -53.027 c 14.15 -14.165 32.988 -21.958 53.027 -21.958 s 38.877 7.793 53.027 21.958 c 14.165 14.15 21.958 32.988 21.958 53.027 s -7.793 38.877 -21.958 53.027 C 295.36 322.568 276.039 330.405 256 330.405 z} -fill "#FEDB41" -stroke {} -parent $gr
        $w create path {M 309.027 308.901 c 14.165 -14.15 21.958 -32.988 21.958 -53.027 s -7.793 -38.877 -21.958 -53.027 c -14.15 -14.165 -32.988 -21.958 -53.027 -21.958 v 149.517 C 276.039 330.405 295.36 322.568 309.027 308.901 z} -fill "#FCBF29" -stroke {} -parent $gr
        $lmenu config -isvg [list $w $gr]
        $w delete $gr

        set mmlin [createConfigMenu $lmenu ".gmenu" up 1]
        $lmenu config -menu $mmlin -displaymenu release
        pack .tpgradient.frameFirst.frame0.linear.direction -expand 0 -fill none -padx 0 -side top -anchor e
        set arraypos {"Center" "Top" "Top-Right" "Right" "Bottom-Right" "Bottom" "Bottom-Left" "Left" "Top-Left"}
        frame .tpgradient.frameFirst.frame0.radial -borderwidth 0 -relief flat -background yellow
        label .tpgradient.frameFirst.frame0.radial.lab -background "#d6d2d0" -foreground "#221f1e" -relief flat -text "[mc Position]: "
        set varpos [lindex $arraypos 0]
        set ltsp [cframe create "::gengrad::Obj[incr i]" .tpgradient.frameFirst.frame0.radial.position -type ccombo -stroke orange -strokewidth 0.5m -fontsize 3.5m -rx 1m -textvariable ::gengrad::varpos -values $arraypos]
        [$ltsp entry] configure -font {helvetica 12}
        bind [$ltsp entry] <<ComboboxSelected>> {::gengrad::setRadial [[$::gengrad::ltsp entry] current] .tpgradient.frameFirst.canvas18}

        pack .tpgradient.frameFirst.frame0.radial.lab -expand 0 -fill none -padx 0.5m -pady 0 -side left
        pack .tpgradient.frameFirst.frame0.radial.position -expand 0 -fill none -padx 0 -pady 0 -side top -anchor e
        pack .tpgradient.frameFirst.frame0 -anchor nw -expand 1 -fill x -padx 0 -pady 0 -side left
        pack .tpgradient.frameFirst -anchor ne -expand 1 -fill both -padx 0 -pady 0 -side right
        pack .tpgradient.frameFirst.frame0 .tpgradient.frameFirst.canvas18 -in .tpgradient.frameFirst

        frame .tpgradient.frameStops -borderwidth 2 -relief raised -background "#d6d2d0"
        set f [frame .tpgradient.frame6 -borderwidth 0 -relief flat -background lightblue]
        set sa [scrollutil::scrollarea $f.sa]
        set sf [scrollutil::scrollableframe $sa.sf]
        $sa setwidget $sf
        scrollutil::createWheelEventBindings all
        set cf [$sf contentframe]

        label $cf.label5 -background snow -foreground "#221f1e" -relief flat -text [mc "Gradient components"]
        pack $cf.label5 -expand 0 -fill none -padx 0 -pady 1m -side top -anchor center

        set k 0
        createstop $cf $k
        incr k
        createstop $cf $k

        set Gradient(newgr) [creategradient .tpgradient.frameFirst.canvas18]
        set rectCmd [expr {$::svgwidget::is_tko ? "rect" : "prect"}]
        set Gradient(viewgr) [.tpgradient.frameFirst.canvas18 create $rectCmd 0 0 100 87 -fill $Gradient(newgr) -tags {viewgr} -stroke "" -strokewidth 0]

        set buts ".tpgradient.frameStops.buts"
        frame $buts -borderwidth 2 -relief flat -background "#d6d2d0"
        cbutton create ::gengrad::addst $buts.butadd -type round -text [mc {Add layer}] -strokenormal skyblue -strokewidth 0.5m -fontsize 4m -fontfamily $svgFont
        ::gengrad::addst config  -command [list apply {{cf} { ::gengrad::createstop $cf $::gengrad::Gradient(i) }} $cf]
        cbutton create ::gengrad::view $buts.butview -rx 2m -command {::gengrad::viewgradient .tpgradient.frameFirst.canvas18} -text [mc {Gradient preview}] -strokenormal skyblue -strokewidth 0.5m -fontsize 4m -fontfamily $svgFont
        cbutton create ::gengrad::ok $buts.butok -type ellipse -command {::gengrad::okgradient} -text [mc "Accept"] -strokenormal skyblue -strokewidth 0.5m -fontsize 4m -fontfamily $svgFont
        cbutton create ::gengrad::canc $buts.butcan -type round -command {::gengrad::cancelgradient} -text [mc "Cancel"] -strokenormal skyblue -strokewidth 0.5m -fontsize 4m -fontfamily $svgFont
        cbutton create ::gengrad::delst $buts.butdel -command [list ::gengrad::deletestop $cf] -text [mc {Remove last layer}] -strokenormal skyblue -strokewidth 0.5m -fontsize 4m -fontfamily $svgFont

        pack $buts.butview $buts.butadd $buts.butdel -anchor ne -expand 0 -fill x -padx 1m -pady 1m -side top
        pack $buts.butcan $buts.butok -anchor center -expand 0 -fill none -padx 1m -pady 1m -side top
        pack $buts -anchor center -expand 1 -fill both -side right -in .tpgradient.frameStops
        pack .tpgradient.frameStops -anchor center -expand 1 -fill both -side bottom
        $f.sa.vsb configure -style My.Vertical.TScrollbar
        $f.sa.hsb configure -style My.Horizontal.TScrollbar
        pack $sa -fill both -expand 1 -padx 2m -pady 2m
        pack .tpgradient.frame6 -anchor center -expand 1 -fill both -padx 0 -pady 0 -side left -in .tpgradient.frameStops
        pack .tpgradient.frameStops .tpgradient.frameFirst -in .tpgradient

        if {$args ne "" && $Gradient(i) > 2} {
            set rem [expr {$Gradient(i) - 2}]
            set j 2
            while {$rem > 0} {
                createstop $cf $j
                incr rem -1
                incr j
            }
        }
        set ::gengrad::Gradient(type) $::gengrad::Gradient(type)
        settransition
        updategradient

        set wgrad ".viewrad"
        toplevel $wgrad -bg snow
        wm title $wgrad [mc "Gradient code generation"]
        wm withdraw $wgrad
        wm protocol $wgrad WM_DELETE_WINDOW [list after 0 [list wm withdraw $wgrad]]
        wm iconphoto $wgrad ::gengrad::icongrad
        wm iconphoto .tpgradient ::gengrad::icongrad
        wm geometry $wgrad 600x440+100+50

        set ::vgrad [cframe create "::gengrad::Obj[incr i]" $wgrad.can -type clframe -text [mc {Gradient preview}] -fontsize 5m -fillnormal yellow -bg snow -strokewidth 1m -stroke cyan]
        $::vgrad boxtext
        pack $wgrad.can -fill both -expand 1 -padx 1m -pady {1m 0m}
        update

        text $wgrad.cmd -yscrollcommand [list $wgrad.scroll set] -setgrid 1 -height 5 -undo 1 -autosep 1 -highlightcolor cyan -highlightbackground cyan -highlightthickness 2
        ttk::scrollbar $wgrad.scroll -command [list $wgrad.cmd yview] -style My.Vertical.TScrollbar
        pack $wgrad.scroll -side right -fill y -pady 1m -padx {0 1m}
        pack $wgrad.cmd -expand 0 -fill both -pady 1m -padx {1m 0}
        update
	bind .tpgradient <Configure> {catch {wm state .gmenu withdraw}; catch {tk busy forget .tpgradient}}
        settransition
        updategradient
        tkwait window .tpgradient
        set ret $Gradient(ret)
        array unset Gradient
        return $ret
    }
}
