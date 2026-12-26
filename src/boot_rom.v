module boot_rom #(
    parameter UART_ECHO = 1
) (
    input  wire [3:0]  word_addr,
    output reg  [31:0] data
);
    always @* begin
        case (word_addr)
            4'd0: data = 32'h020000b7;  // lui  x1, 0x02000       UART base
            4'd1: data = 32'h1b000113;  // addi x2, x0, 432      UART bit time
            4'd2: data = 32'h0020a223;  // sw   x2, 4(x1)       Write divider
            4'd3: data = UART_ECHO ? 32'h000101b7 : 32'h04100113; // RAM base / 'A'
            4'd4: data = UART_ECHO ? 32'h0080a103 : 32'h0020a423; // Receive / send 'A'
            4'd5: data = UART_ECHO ? 32'hfe014ee3 : 32'h0000006f; // Retry when RX is empty / wait
            4'd6: data = 32'h0021a023;  // sw   x2, 0(x3)       Save RX byte to RAM
            4'd7: data = 32'h0001a203;  // lw   x4, 0(x3)       Read it back from RAM
            4'd8: data = 32'h0040a423;  // sw   x4, 8(x1)       Send the RAM value
            4'd9: data = 32'hfedff06f;  // jal  x0, -20         Back to RX polling
            default: data = 32'h00000000;
        endcase
    end
endmodule
