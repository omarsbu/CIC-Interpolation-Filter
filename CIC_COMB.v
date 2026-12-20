module CLK_DIVIDER (
    input wire clk,
    input wire i_reset,
    input wire [4:0] i_timebase,
    output reg o_clk_en
);

    reg [31:0] counter_reg;
    reg [31:0] max_cnt;

    always @(posedge clk) begin

        if (i_reset) begin
            counter_reg <= 32'd0;
            o_clk_en <= 1'b1;
        end

        else if (counter_reg >= max_cnt - 1'b1) begin
            max_cnt <= 32'd1 << i_timebase;
            counter_reg <= 32'd0;
            o_clk_en <= 1'b1;
        end

        else begin
            max_cnt <= 32'd1 << i_timebase;
            o_clk_en <= 1'b0;
            counter_reg <= counter_reg + 1'b1;
        end
    end
endmodule
