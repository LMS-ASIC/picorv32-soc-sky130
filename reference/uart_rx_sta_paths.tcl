# Keep OpenLane's normal parasitics, corner metrics, and report setup.
set exit_on_error 1
source [file join $::env(SCRIPTS_DIR) openroad sta corner.tcl]

set rx [get_ports {uart_rx}]
set reset [get_ports {resetn}]
set d1 [get_pins {_13983_/D}]
set q1 [get_pins {_13983_/Q}]
set d2 [get_pins {_13984_/D}]
foreach points [list $rx $reset $d1 $q1 $d2] {
    if {[llength $points] != 1} {
        error "UART audit expected each startpoint or endpoint to resolve uniquely"
    }
}

set endpoint_names {}
foreach endpoint [get_fanout -from $rx -flat -endpoints_only -trace_arcs all] {
    lappend endpoint_names [get_full_name $endpoint]
}
puts "%OL_CREATE_REPORT uart_rx_scope.rpt"
puts "Structural endpoints reachable from uart_rx: [join $endpoint_names {, }]"
puts "First synchronizer D: [get_full_name $d1]"
puts "Second synchronizer D: [get_full_name $d2]"
puts "%OL_END_REPORT"
if {[lsort -unique $endpoint_names] ne [list [get_full_name $d1]]} {
    error "UART RX fanout does not end exclusively at the first synchronizer D pin"
}

proc audit_uart_path {report from to delay expect_path} {
    global corner
    puts "%OL_CREATE_REPORT $report.rpt"
    report_checks -from $from -to $to -path_delay $delay -corner [$corner name] \
        -group_count 1 -format full_clock_expanded
    puts "%OL_END_REPORT"

    set paths [find_timing_paths -from $from -to $to -path_delay $delay \
        -corner [$corner name] -group_count 1]
    if {([llength $paths] > 0) != $expect_path} {
        error "Unexpected timing path coverage in $report.rpt"
    }
}

set before_exception [expr {!$::env(SOC_UART_RX_ASYNC)}]
foreach {check delay} {setup max hold min} {
    audit_uart_path uart_rx_to_stage1_$check $rx $d1 $delay $before_exception
    audit_uart_path stage1_to_stage2_$check $q1 $d2 $delay 1
    audit_uart_path resetn_to_stage1_$check $reset $d1 $delay 1
}

if {!$before_exception} {
    # Prove the exception is active even when the old input delay is present.
    set clk [get_clocks {clk}]
    set input_delay [expr {$::env(CLOCK_PERIOD) * $::env(IO_DELAY_CONSTRAINT) / 100.0}]
    set_input_delay $input_delay -clock $clk $rx
    foreach {check delay} {setup max hold min} {
        audit_uart_path uart_rx_exception_probe_$check $rx $d1 $delay 0
        puts "UART exception probe excludes $check with the old $input_delay ns input delay restored."
    }
    unset_input_delay -clock $clk $rx
}
