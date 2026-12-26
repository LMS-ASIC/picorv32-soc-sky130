source $::env(SCRIPTS_DIR)/openroad/common/io.tcl
read_current_odb

if { $::env(SOC_SPLIT_SLOW_NET) } {
    set source_net _03676_
    set buffer_name soc_slow_net_buf
    set branch_net soc_slow_net_branch
    set far_loads {fanout74/A _08627_/S}
    set expected_pins {_08576_/Y _08602_/A2 _08627_/S fanout73/A fanout74/A}

    # Synthesized names are scoped to the read-buffer baseline.
    set block [ord::get_db_block]
    set db_net [$block findNet $source_net]
    set driver [$block findInst _08576_]
    if { $db_net eq "NULL" || $driver eq "NULL" } {
        error "Slow-net split requires the SRAM read-buffer baseline."
    }
    set actual_pins {}
    foreach terminal [$db_net getITerms] {
        lappend actual_pins "[[$terminal getInst] getName]/[[$terminal getMTerm] getName]"
    }
    if { [lsort $actual_pins] ne [lsort $expected_pins] ||
         [[$driver getMaster] getName] ne "sky130_fd_sc_hd__a211oi_4" ||
         [llength [$db_net getBTerms]] != 0 } {
        error "Slow-net split: placement netlist differs from the checked baseline."
    }

    make_instance $buffer_name [get_lib_cells */sky130_fd_sc_hd__buf_4]
    make_net $branch_net
    foreach pin $far_loads {
        disconnect_pin $source_net $pin
        connect_pin $branch_net $pin
    }
    connect_pin $source_net $buffer_name/A
    connect_pin $branch_net $buffer_name/X

    set buffer [$block findInst $buffer_name]
    lassign [$driver getLocation] x y
    set dbu [$block getDbUnitsPerMicron]
    $buffer setLocation [expr {$x + 5 * $dbu}] $y
    $buffer setPlacementStatus PLACED
    global_connect
    puts "Slow-net split: $source_net drives $buffer_name/A; $branch_net drives $far_loads"
}

source $::env(SCRIPTS_DIR)/openroad/common/dpl.tcl
check_placement -verbose

if { $::env(SOC_SPLIT_SLOW_NET) } {
    lassign [$driver getLocation] x y
    lassign [$buffer getLocation] bx by
    set distance [expr {abs($bx - $x) + abs($by - $y)}]
    puts "Slow-net split: legalized buffer is [expr {$distance / double($dbu)}] um from the driver."
}

write_views
report_design_area_metrics
