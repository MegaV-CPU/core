`include "adder32.sv"
`include "logic_unit.sv"
`include "shifter.sv"
`include "cells/and2.sv"
`include "cells/nand8.sv"
`include "cells/dffe.sv"
`include "cells/or2.sv"
`include "cells/or4.sv"
`include "cells/mux2.sv"
`include "cells/mux4.sv"
`include "cells/mux8.sv"
`include "cells/nor4.sv"
`include "cells/xor2.sv"
`include "include/alu_microcode.sv"
`include "include/types.sv"

/*
 * An ALU which can perform all the math / branch operations (opcodes 0b0010011, 0b0110011, and 1100011) of the RV31I/E instruction set.
 */
module alu(
    input alu_microcode_t microcode, // Microcode
    input [31:0] in_a, // Input data (bus A)
    input [31:0] in_b, // Input data (bus B)
    output [31:0] out // Output data
);

    /* Adder */
    wire [31:0] adder_in_b;
    xor2 #(.BITS($bits(adder_in_b))) adder_in_b_xor(
        .a(in_b),
        .b({32{microcode.is_add_n}}),
        .out(adder_in_b)
    );
    wire [31:0] adder_sum;
    adder32 adder_module(
        .a(in_a),
        .b(adder_in_b),
        .carry_in(microcode.is_add_n),
        .sum(adder_sum)
    );

    /* Shifter */
    wire [31:0] shift_result;
    shifter shifter_module(
        .in(in_a),
        .amount(in_b[4:0]),
        .op(microcode.shifter_op),
        .out(shift_result)
    );

    /* Logic Unit */
    wire [31:0] logic_out;
    wire eq_result;
    logic_unit logic_unit_module(
        .a(in_a),
        .b(in_b),
        .output_select(microcode.output_select[1:0]),
        .out(logic_out),
        .eq_result(eq_result)
    );

    /* Branch / SLT / SLTU */
    wire lt_ltu_result = ((in_a[31] ^ microcode.is_sltu_bltu_bgeu) & ~(in_b[31] ^ microcode.is_sltu_bltu_bgeu)) | (~(in_a[31] ^ in_b[31]) & adder_sum[31] & ~eq_result);
    wire eq_lt_ltu_result;
    mux2 eq_lt_ltu_result_mux(
        .a(lt_ltu_result),
        .b(eq_result),
        .select(microcode.is_beq_bne),
        .out(eq_lt_ltu_result)
    );
    wire [31:0] branch_slt_sltu_result = {31'b0, eq_lt_ltu_result ^ microcode.is_bge_bgeu_bne};

    /* Arithmetic / Branch Output */
    wire [31:0] arith_branch_out;
    mux4 #(.BITS($bits(arith_branch_out))) arith_branch_out_mux(
        .d1(adder_sum),
        .d2(shift_result),
        .d3(branch_slt_sltu_result),
        .d4(branch_slt_sltu_result),
        .select(microcode.output_select[1:0]),
        .out(arith_branch_out)
    );

    /* Output */
    mux2 #(.BITS($bits(out))) out_mux(
        .a(arith_branch_out),
        .b(logic_out),
        .select(microcode.output_select[2]),
        .out(out)
    );

`ifdef FORMAL
    /* Validate logic */
    always_comb begin
        case (microcode)
            `ALU_MICROCODE_ADD:
                assert(out == (in_a + in_b));
            `ALU_MICROCODE_SLL:
                assert(out == (in_a << in_b[4:0]));
            `ALU_MICROCODE_SLT:
                assert(out == (($signed(in_a) < $signed(in_b)) ? 1 : 0));
            `ALU_MICROCODE_SLTU:
                assert(out == ((in_a < in_b) ? 1 : 0));
            `ALU_MICROCODE_XOR:
                assert(out == (in_a ^ in_b));
            `ALU_MICROCODE_SRL:
                assert(out == (in_a >> in_b[4:0]));
            `ALU_MICROCODE_OR:
                assert(out == (in_a | in_b));
            `ALU_MICROCODE_AND:
                assert(out == (in_a & in_b));
            `ALU_MICROCODE_SUB:
                assert(out == (in_a - in_b));
            `ALU_MICROCODE_SRA:
                assert($signed(out) == ($signed(in_a) >>> in_b[4:0]));
            `ALU_MICROCODE_BEQ:
                assert(out == ((in_a == in_b) ? 1'b1 : 1'b0));
            `ALU_MICROCODE_BNE:
                assert(out == ((in_a != in_b) ? 1'b1 : 1'b0));
            `ALU_MICROCODE_BLT:
                assert(out == (($signed(in_a) < $signed(in_b)) ? 1'b1 : 1'b0));
            `ALU_MICROCODE_BGE:
                assert(out == (($signed(in_a) >= $signed(in_b)) ? 1'b1 : 1'b0));
            `ALU_MICROCODE_BLTU:
                assert(out == ((in_a < in_b) ? 1'b1 : 1'b0));
            `ALU_MICROCODE_BGEU:
                assert(out == ((in_a >= in_b) ? 1'b1 : 1'b0));
        endcase
    end
`endif

endmodule
