module soc_ram #(
    parameter USE_SRAM_MACRO = 0
) (
    input  wire        clk,
    input  wire        enable,
    input  wire [7:0]  word_addr,
    input  wire [3:0]  wstrb,
    input  wire [31:0] wdata,
    output wire [31:0] rdata
);
    generate
        if (USE_SRAM_MACRO) begin : gen_sram
`ifdef SOC_BUFFER_SRAM_READ
            wire [31:0] sram_rdata;

            for (genvar bit_index = 0; bit_index < 32; bit_index = bit_index + 1) begin : gen_read_buffer
                (* keep *) sky130_fd_sc_hd__buf_2 u_buf (
                    .A(sram_rdata[bit_index]),
                    .X(rdata[bit_index])
                );
            end
`endif

            // Port 0 latches requests at the rising edge. Its read data is
            // available before the next rising edge where the CPU accepts it.
            sky130_sram_1kbyte_1rw1r_32x256_8 u_sram (
                .clk0(clk),
                .csb0(!enable),
                .web0(~|wstrb),
                .wmask0(wstrb),
                .addr0(word_addr),
                .din0(wdata),
`ifdef SOC_BUFFER_SRAM_READ
                .dout0(sram_rdata),
`else
                .dout0(rdata),
`endif
                .clk1(1'b0),
                .csb1(1'b1),
                .addr1(8'b0),
                .dout1()
            );
        end else begin : gen_model
            reg [31:0] words [0:255];
            reg [31:0] read_data;
            integer byte_index;

            assign rdata = read_data;

            always @(posedge clk) begin
                if (enable) begin
                    if (wstrb == 4'b0000) begin
                        read_data <= words[word_addr];
                    end else begin
                        for (byte_index = 0; byte_index < 4; byte_index = byte_index + 1)
                            if (wstrb[byte_index])
                                words[word_addr][8*byte_index +: 8] <= wdata[8*byte_index +: 8];
                    end
                end
            end
        end
    endgenerate
endmodule
