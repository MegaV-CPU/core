`ifndef __LOGIC_UNIT_SV__
`define __LOGIC_UNIT_SV__

`include "cells/and2.sv"
`include "cells/or2.sv"
`include "cells/mux4.sv"
`include "cells/nand8.sv"
`include "cells/nor4.sv"
`include "cells/xor2.sv"

/*
 * A logic unit that performs OR, AND, XOR, and equality operations.
 */
module logic_unit(
    input [31:0] a, // Input A
    input [31:0] b, // Input B
    input [1:0] output_select, // Output select (00=XOR, 10=OR, 11=AND)
    output [31:0] out, // Logic result
    output eq_result // Equality result
);

    /* Bitwise Operations */
    wire [31:0] xor_result;
    xor2 #(.BITS($bits(xor_result))) xor_result_xor(
        .a(a),
        .b(b),
        .out(xor_result)
    );
    wire [31:0] or_result;
    or2 #(.BITS($bits(or_result))) or_result_or(
        .a(a),
        .b(b),
        .out(or_result)
    );
    wire [31:0] and_result;
    and2 #(.BITS($bits(and_result))) and_result_and(
        .a(a),
        .b(b),
        .out(and_result)
    );

    /* Equality */
    wire [7:0] xor_result_nibble_is_zero;
    nor4 #(.BITS($bits(xor_result_nibble_is_zero))) xor_result_nibble_is_zero_nor(
        .a(xor_result[7:0]),
        .b(xor_result[15:8]),
        .c(xor_result[23:16]),
        .d(xor_result[31:24]),
        .out(xor_result_nibble_is_zero)
    );
    wire eq_result_n;
    nand8 eq_result_nand(
        .a(xor_result_nibble_is_zero[0]),
        .b(xor_result_nibble_is_zero[1]),
        .c(xor_result_nibble_is_zero[2]),
        .d(xor_result_nibble_is_zero[3]),
        .e(xor_result_nibble_is_zero[4]),
        .f(xor_result_nibble_is_zero[5]),
        .g(xor_result_nibble_is_zero[6]),
        .h(xor_result_nibble_is_zero[7]),
        .out(eq_result_n)
    );
    assign eq_result = ~eq_result_n;

    /* Output */
    mux4 #(.BITS($bits(out))) out_mux(
        .d1(xor_result),
        .d2(32'b0), // Unused
        .d3(or_result),
        .d4(and_result),
        .select(output_select),
        .out(out)
    );

`ifdef FORMAL
    /* Validate logic */
    always_comb begin
        case (output_select)
            2'b00: assert(out == (a ^ b));
            2'b10: assert(out == (a | b));
            2'b11: assert(out == (a & b));
        endcase
        assert(eq_result == (a == b));
    end
`endif

endmodule

`endif
