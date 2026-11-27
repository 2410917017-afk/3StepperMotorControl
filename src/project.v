`default_nettype none

// 1. Módulo base (avanza 1 paso cada vez que recibe un pulso en step_pulse)
module single_stepper (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       en,
    input  wire       dir,
    input  wire       step_pulse, // Pulso de 1 ciclo de reloj para dar un paso
    output reg  [3:0] coils
);
    reg [1:0] state;
    localparam Estado1 = 2'b00, Estado2 = 2'b01, Estado3 = 2'b10, Estado4 = 2'b11;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= Estado1;
        end else if (en && step_pulse) begin
            if (dir)
                state <= state + 2'b01;
            else
                state <= state - 2'b01;
        end
    end

    always @(*) begin
        if (!en) begin
            coils = 4'b0000;
        end else begin
            case (state)
                Estado1: coils = 4'b1100;
                Estado2: coils = 4'b0110;
                Estado3: coils = 4'b0011;
                Estado4: coils = 4'b1001;
                default: coils = 4'b0000;
            endcase
        end
    end
endmodule

// 2. Módulo Top con la plantilla exacta de Tiny Tapeout
module tt_um_stepper_controller3 (
    input  wire [7:0] ui_in,    // Entradas dedicadas
    output wire [7:0] uo_out,   // Salidas dedicadas
    input  wire [7:0] uio_in,   // IOs: Entrada
    output wire [7:0] uio_out,  // IOs: Salida
    output wire [7:0] uio_oe,   // IOs: Habilitación (1=salida, 0=entrada)
    input  wire       ena,      // Siempre 1 cuando el diseño está activo
    input  wire       clk,      // Reloj del sistema
    input  wire       rst_n     // Reset activo en bajo
);

    wire [3:0] coils1, coils2, coils3;

    // Asignación de pines de entrada (ui_in)
    // Motor 1: ui_in[0]=en, ui_in[1]=dir, ui_in[2]=step
    // Motor 2: ui_in[3]=en, ui_in[4]=dir, ui_in[5]=step
    // Motor 3: ui_in[6]=en, ui_in[7]=dir, uio_in[0]=step
    single_stepper motor1 (
        .clk(clk), .rst_n(rst_n),
        .en(ui_in[0]), .dir(ui_in[1]), .step_pulse(ui_in[2]),
        .coils(coils1)
    );

    single_stepper motor2 (
        .clk(clk), .rst_n(rst_n),
        .en(ui_in[3]), .dir(ui_in[4]), .step_pulse(ui_in[5]),
        .coils(coils2)
    );

    single_stepper motor3 (
        .clk(clk), .rst_n(rst_n),
        .en(ui_in[6]), .dir(ui_in[7]), .step_pulse(uio_in[0]),
        .coils(coils3)
    );

    // Asignación de salidas (12 bobinas en total)
    assign uo_out  = {coils2, coils1};       // 8 bits: Motor 2 (bits 7:4) y Motor 1 (bits 3:0)
    assign uio_out = {4'b0000, coils3};      // 4 bits bajos para Motor 3
    assign uio_oe  = 8'b0000_1111;           // uio[3:0] como salidas, uio[7:4] como entradas

    // Evitar warnings de señales sin usar
    wire _unused = &{ena, uio_in[7:1], 1'b0};

endmodule
