module picorv32_soc #(
    parameter UART_ECHO = 1,
    parameter USE_SRAM_MACRO = 1
) (
    input  wire clk,
    input  wire resetn,
    input  wire uart_rx,
    output wire uart_tx,
    output wire trap
);
    localparam [31:0] RESET_ADDR = 32'h0000_0000;
    localparam [31:0] RAM_BASE = 32'h0001_0000;
    localparam [31:0] UART_DIV_ADDR = 32'h0200_0004;
    localparam [31:0] UART_DATA_ADDR = 32'h0200_0008;

    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    wire [31:0] rom_data;
    wire [31:0] uart_div_data;
    wire [31:0] uart_rx_data;
    wire        uart_wait;
    wire [31:0] ram_data;
    reg         ram_ready;
    reg  [1:0]  uart_rx_sync;

    wire request = resetn && mem_valid;
    wire writing = |mem_wstrb;
    wire rom_read = request && (mem_addr[31:6] == RESET_ADDR[31:6]) && !writing;
    wire ram_select = request && !mem_instr && (mem_addr[31:10] == RAM_BASE[31:10]);
    wire ram_access = ram_select && !ram_ready;
    wire uart_div_select = request && !mem_instr && (mem_addr == UART_DIV_ADDR);
    wire uart_data_select = request && !mem_instr && (mem_addr == UART_DATA_ADDR);

    // Keep the UART write request asserted while the transmitter is busy.
    // The CPU store completes on the same edge that the UART accepts it.
    assign mem_ready = rom_read || (ram_select && ram_ready) ||
                       uart_div_select || (uart_data_select && !uart_wait);

    always @(posedge clk) begin
        if (!resetn) begin
            ram_ready <= 1'b0;
            uart_rx_sync <= 2'b11;
        end else begin
            // Give synchronous RAM one clock before completing the CPU request.
            ram_ready <= ram_access;
            uart_rx_sync <= {uart_rx_sync[0], uart_rx};
        end
    end

    always @* begin
        mem_rdata = 32'b0;
        if (rom_read)
            mem_rdata = rom_data;
        else if (ram_select)
            mem_rdata = ram_data;
        else if (uart_div_select)
            mem_rdata = uart_div_data;
        else if (uart_data_select)
            mem_rdata = uart_rx_data;
    end

    picorv32 #(
        .PROGADDR_RESET(RESET_ADDR)
    ) u_cpu (
        .clk(clk),
        .resetn(resetn),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_instr(mem_instr),
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .pcpi_wr(1'b0),
        .pcpi_rd(32'b0),
        .pcpi_wait(1'b0),
        .pcpi_ready(1'b0),
        .irq(32'b0)
    );

    boot_rom #(.UART_ECHO(UART_ECHO)) u_boot_rom (
        .word_addr(mem_addr[5:2]),
        .data(rom_data)
    );

    soc_ram #(.USE_SRAM_MACRO(USE_SRAM_MACRO)) u_ram (
        .clk(clk),
        .enable(ram_access),
        .word_addr(mem_addr[9:2]),
        .wstrb(mem_wstrb),
        .wdata(mem_wdata),
        .rdata(ram_data)
    );

    simpleuart u_uart (
        .clk(clk),
        .resetn(resetn),
        .ser_tx(uart_tx),
        .ser_rx(uart_rx_sync[1]),
        .reg_div_we(uart_div_select ? mem_wstrb : 4'b0000),
        .reg_div_di(mem_wdata),
        .reg_div_do(uart_div_data),
        .reg_dat_we(uart_data_select && mem_wstrb[0]),
        .reg_dat_re(uart_data_select && !writing),
        .reg_dat_di(mem_wdata),
        .reg_dat_do(uart_rx_data),
        .reg_dat_wait(uart_wait)
    );
endmodule
