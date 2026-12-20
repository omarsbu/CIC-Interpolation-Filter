module CIC_COMB #(parameter REG_WIDTH = 8)
(
    input wire i_clk, 
    input wire i_sample_clk_en,
    input wire i_reset,
    input wire signed [REG_WIDTH-1:0] i_data,
    output wire signed [REG_WIDTH-1:0] o_data
);

    reg signed [REG_WIDTH-1:0] in_reg;      // Input register
    reg signed [REG_WIDTH-1:0] delay_reg;   // Delay-Line Register
    reg signed [REG_WIDTH-1:0] out_reg;     // Output Register

    always@(posedge i_clk) begin
        if (i_reset) begin
            delay_reg <= {REG_WIDTH{1'b0}};
            in_reg <= {REG_WIDTH{1'b0}}; 
            out_reg <= {REG_WIDTH{1'b0}};  
        end
        else if (i_sample_clk_en) begin        
            in_reg <= i_data;
            delay_reg <= in_reg;
            out_reg <= in_reg - delay_reg;
        end        
    end    
    
    assign o_data = out_reg; 
endmodule
