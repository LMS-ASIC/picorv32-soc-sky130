`timescale 1ns/1ps

module tb_picorv32_echo #(
    parameter integer CLOCK_PERIOD_NS = 20,
    parameter integer BAUD = 115200,
    parameter USE_SRAM_MACRO = 0
);
    localparam integer CLOCK_HZ = 1_000_000_000 / CLOCK_PERIOD_NS;
    localparam integer BIT_CYCLES = (CLOCK_HZ + BAUD / 2) / BAUD;
    localparam integer BIT_NS = CLOCK_PERIOD_NS * BIT_CYCLES;
    localparam [31:0] UART_DIV_ADDR = 32'h0200_0004;
    localparam [31:0] UART_DATA_ADDR = 32'h0200_0008;
    localparam [31:0] RAM_ADDR = 32'h0001_0000;

    reg clk = 1'b0;
    reg resetn = 1'b0;
    reg uart_rx = 1'b1;
    wire uart_tx;
    wire trap;
    reg divider_set = 1'b0;
    reg [7:0] expected;
    integer phase = 0;

    picorv32_soc #(.USE_SRAM_MACRO(USE_SRAM_MACRO)) dut (
        .clk(clk),
        .resetn(resetn),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx),
        .trap(trap)
    );

    always #(CLOCK_PERIOD_NS / 2) clk = ~clk;

    always @(posedge clk) begin
        if (resetn) begin
            if (trap !== 1'b0)
                $fatal(1, "CPU trapped during the echo test.");

            if (dut.mem_valid && dut.mem_ready && !dut.mem_instr) begin
                case (dut.mem_addr)
                    UART_DIV_ADDR: begin
                        if (dut.mem_wstrb !== 4'b1111 || dut.mem_wdata !== BIT_CYCLES - 2)
                            $fatal(1, "Invalid UART divider transaction.");
                        divider_set <= 1'b1;
                    end
                    UART_DATA_ADDR: begin
                        if (!dut.writing && dut.mem_rdata !== 32'hffff_ffff) begin
                            if (phase != 0 || dut.mem_rdata !== {24'b0, expected})
                                $fatal(1, "Unexpected UART RX read 0x%08h in phase %0d.", dut.mem_rdata, phase);
                            $display("UART_RX_LOAD value=0x%02h", dut.mem_rdata[7:0]);
                            phase <= 1;
                        end else if (dut.writing) begin
                            if (phase != 3 || dut.mem_wstrb !== 4'b1111 || dut.mem_wdata !== {24'b0, expected})
                                $fatal(1, "Unexpected UART TX store in phase %0d.", phase);
                            $display("UART_TX_STORE value=0x%02h", dut.mem_wdata[7:0]);
                            phase <= 4;
                        end
                    end
                    RAM_ADDR: begin
                        if (dut.writing) begin
                            if (phase != 1 || dut.mem_wstrb !== 4'b1111 || dut.mem_wdata !== {24'b0, expected})
                                $fatal(1, "Unexpected RAM store in phase %0d.", phase);
                            $display("RAM_STORE addr=0x%08h value=0x%08h", dut.mem_addr, dut.mem_wdata);
                            phase <= 2;
                        end else begin
                            if (phase != 2 || dut.mem_rdata !== {24'b0, expected})
                                $fatal(1, "Unexpected RAM load 0x%08h in phase %0d.", dut.mem_rdata, phase);
                            $display("RAM_LOAD  addr=0x%08h value=0x%08h", dut.mem_addr, dut.mem_rdata);
                            phase <= 3;
                        end
                    end
                    default: $fatal(1, "Unexpected CPU data address 0x%08h.", dut.mem_addr);
                endcase
            end
        end
    end

    task automatic drive_rx(input [7:0] value);
        integer bit_index;
        begin
            @(negedge clk);
            uart_rx = 1'b0;
            #(BIT_NS);
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
                uart_rx = value[bit_index];
                #(BIT_NS);
            end
            uart_rx = 1'b1;
            #(BIT_NS);
        end
    endtask

    task automatic check_tx(input [7:0] value);
        reg [7:0] received;
        integer bit_index;
        begin
            @(negedge uart_tx);
            #(BIT_NS / 2);
            if (uart_tx !== 1'b0)
                $fatal(1, "TX start bit must be low.");
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
                #(BIT_NS);
                received[bit_index] = uart_tx;
            end
            #(BIT_NS);
            if (uart_tx !== 1'b1 || received !== value || phase != 4)
                $fatal(1, "TX returned 0x%02h, expected 0x%02h after the RAM read.", received, value);
            $display("ECHO_BYTE rx=0x%02h tx=0x%02h", value, received);
        end
    endtask

    task automatic echo_byte(input [7:0] value);
        begin
            expected = value;
            phase = 0;
            fork
                drive_rx(value);
                check_tx(value);
            join
            #(BIT_NS);
        end
    endtask

    initial begin
        $dumpfile("uart_echo.vcd");
        $dumpvars(1, tb_picorv32_echo);
        $dumpvars(1, dut);
        repeat (5) @(negedge clk);
        resetn = 1'b1;
        wait (divider_set);

        echo_byte(8'ha5);
        echo_byte(8'hff);
        $display("PASS UART_RAM_ECHO bytes=2 clock_period_ns=%0d bit_cycles=%0d baud_nominal=%0d sram_macro=%0d",
                 CLOCK_PERIOD_NS, BIT_CYCLES, BAUD, USE_SRAM_MACRO);
        $finish;
    end

    initial begin
        #600000;
        $fatal(1, "UART RAM echo test timed out after 600 us.");
    end
endmodule
