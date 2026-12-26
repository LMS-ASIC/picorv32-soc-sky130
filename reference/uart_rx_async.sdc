# Extend the frozen run's OpenLane base constraints for an independent UART sender.
# The endpoint is specific to this routed PicoRV32 SoC netlist.
source [file join $::env(SCRIPTS_DIR) base.sdc]

set uart_rx_port [get_ports {uart_rx}]
set uart_rx_first_d [get_pins {_13983_/D}]
if {[llength $uart_rx_port] != 1 || [llength $uart_rx_first_d] != 1} {
    error "UART RX port or first synchronizer D pin did not resolve uniquely"
}
unset_input_delay -clock [get_clocks {clk}] $uart_rx_port
set_false_path -from $uart_rx_port -to $uart_rx_first_d
