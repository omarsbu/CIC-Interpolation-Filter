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

module CIC_INTEGRATOR #(parameter REG_WIDTH = 8)
(
    input wire i_clk,
    input wire i_reset,
    input wire signed [REG_WIDTH-1:0] i_data,
    output wire signed [REG_WIDTH-1:0] o_data
);

    reg signed [REG_WIDTH-1:0] in_reg;  // Input register
    reg signed [REG_WIDTH-1:0] out_reg; // Output register

    always @(posedge i_clk) begin
        if (i_reset) begin
            in_reg  <= {REG_WIDTH{1'b0}};
            out_reg <= {REG_WIDTH{1'b0}};
        end
        else begin
            in_reg  <= i_data;
            out_reg <= in_reg + out_reg;
        end
    end

    assign o_data = out_reg;
endmodule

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


module CIC_FILTER #(
    parameter DATA_WIDTH = 8,
    parameter N = 3
)
(
    input wire clk,
    input wire i_sample_clk_en,
    input wire i_reset,

    input wire [4:0] log_2_R,
    input wire signed [DATA_WIDTH-1:0] i_data,

    output wire m_axis_data_tvalid,
    output wire signed [DATA_WIDTH-1:0] o_data
);

    // Allocate sufficient bits for CIC growth
    localparam REG_ALLOC = DATA_WIDTH + 31*N;

    // Internal pipelines
    wire signed [REG_ALLOC-1:0] comb_pipeline [0:N];
    wire signed [REG_ALLOC-1:0] integrator_pipeline [0:N];

    // Zero-stuffer output
    wire signed [REG_ALLOC-1:0] zero_stuffer_out;

    // Input register
    reg signed [DATA_WIDTH-1:0] in_reg;

    // Output register
    reg signed [DATA_WIDTH-1:0] out_reg;

    // Register input data
    always @(posedge clk) begin
        if (i_reset)
            in_reg <= {DATA_WIDTH{1'b0}};
        else
            in_reg <= i_data;
    end

    // First comb stage input (sign extension)
    assign comb_pipeline[0] = {
        {(REG_ALLOC-DATA_WIDTH){in_reg[DATA_WIDTH-1]}},
        in_reg
    };

    // Generate COMB stages
    genvar i;
    generate
        for (i = 0; i < N; i = i + 1) begin : COMB_STAGE

            CIC_COMB #(
                .REG_WIDTH(REG_ALLOC)
            ) COMB (
                .i_clk(clk),
                .i_sample_clk_en(i_sample_clk_en),
                .i_reset(i_reset),
                .i_data(comb_pipeline[i]),
                .o_data(comb_pipeline[i+1])
            );

        end
    endgenerate

    // Zero-stuffer
    ZERO_STUFFER #(
        .REG_WIDTH(REG_ALLOC)
    ) ZERO_STUFFER (
        .i_clk(clk),
        .i_reset(i_reset),
        .i_sample_clk_en(i_sample_clk_en),
        .i_log_2_R(log_2_R),
        .i_data(comb_pipeline[N]),
        .o_data(zero_stuffer_out)
    );

    // First integrator stage input
    assign integrator_pipeline[0] = zero_stuffer_out;

    // Generate INTEGRATOR stages
    generate
        for (i = 0; i < N; i = i + 1) begin : INTEGRATOR_STAGE

            CIC_INTEGRATOR #(
                .REG_WIDTH(REG_ALLOC)
            ) INTEGRATOR (
                .i_clk(clk),
                .i_reset(i_reset),
                .i_data(integrator_pipeline[i]),
                .o_data(integrator_pipeline[i+1])
            );

        end
    endgenerate

    // Output scaling
    always @(posedge clk) begin
        if (i_reset)
            out_reg <= {DATA_WIDTH{1'b0}};
        else
            out_reg <= integrator_pipeline[N] >>> (N * log_2_R);
    end

    assign o_data = out_reg;

    assign m_axis_data_tvalid = 1'b1;

endmodule
