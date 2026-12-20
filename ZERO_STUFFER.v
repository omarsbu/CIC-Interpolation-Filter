module ZERO_STUFFER #(parameter REG_WIDTH = 8)
(
    input wire i_clk,
    input wire i_reset,
    input wire i_sample_clk_en,
    input wire [4:0] i_log_2_R,
    input wire signed [REG_WIDTH-1:0] i_data,
    output wire signed [REG_WIDTH-1:0] o_data
);

    reg signed [REG_WIDTH-1:0] out_reg; // Output register

    always @(posedge i_clk) begin
        if (i_reset)
            out_reg <= {REG_WIDTH{1'b0}};
        else if (i_sample_clk_en)
            out_reg <= i_data;
        else
            out_reg <= {REG_WIDTH{1'b0}};
    end
    assign o_data = out_reg;
endmodule
