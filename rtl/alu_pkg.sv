// Paquete con los códigos de la ALU. Va SIEMPRE antes que alu.sv en el orden de compilación.
package alu_pkg;
    typedef enum logic [3:0] {
        OP_ADD  = 4'b0000,
        OP_SUB  = 4'b0001,
        OP_AND  = 4'b0010,
        OP_OR   = 4'b0011,
        OP_XOR  = 4'b0100,
        OP_SLL  = 4'b0101,   // Shift Left Logical
        OP_SRL  = 4'b0110,   // Shift Right Logical
        OP_SRA  = 4'b0111,   // Shift Right Arithmetic
        OP_SLT  = 4'b1000,   // Set Less Than (con signo)
        OP_SLTU = 4'b1001    // Set Less Than Unsigned
    } alu_op_t;
endpackage
